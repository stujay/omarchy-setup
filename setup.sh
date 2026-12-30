#!/bin/bash
# ═══════════════════════════════════════════════════════════════════
# omarchy-setup — Bootstrap Script
# ═══════════════════════════════════════════════════════════════════
# Usage: bash <(curl -fsSL https://raw.githubusercontent.com/<you>/omarchy-setup/main/setup.sh)
#
# Clones this repo, symlinks/copies configs, installs base packages on
# Omarchy. Designed for a fresh Omarchy install — run once after first boot.
#
# This is a desktop-layer setup only: Hyprland keybindings/look, the
# Omarchy shell, terminal, editor, prompt, fonts/icons, input device
# tuning, package list, and the Herdr app config. It does NOT include
# any personal accounts, API keys, business automation, or agent
# memory/config — bring your own agent setup (claude / opencode) and
# authenticate it yourself after this runs.
# ═══════════════════════════════════════════════════════════════════

set -euo pipefail

DOTFILES_REPO="${DOTFILES_REPO:-<set-this-to-your-fork>}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.omarchy-setup}"

echo "=== Omarchy Desktop Bootstrap ==="
echo ""

# ── 1. Install git & base tools if missing ──
if ! command -v git &>/dev/null; then
  echo "[1/5] Installing git and base tools..."
  sudo pacman -Syu --noconfirm git curl wget base-devel
else
  echo "[1/5] Git found, moving on."
fi

# ── 2. Clone this repo ──
if [ -d "$DOTFILES_DIR" ]; then
  echo "[2/5] Repo already exists at $DOTFILES_DIR, pulling..."
  cd "$DOTFILES_DIR" && git pull
else
  echo "[2/5] Cloning repo..."
  git clone --depth=1 "$DOTFILES_REPO" "$DOTFILES_DIR"
fi

# ── 3. Install packages ──
echo "[3/5] Installing packages..."
if [ -f "$DOTFILES_DIR/packages.txt" ]; then
  sudo pacman -S --noconfirm --needed - < "$DOTFILES_DIR/packages.txt" || \
    echo "  (Some packages failed — manual review needed)"
  if [ -s "$DOTFILES_DIR/packages-aur.txt" ] && command -v yay &>/dev/null; then
    yay -S --noconfirm --needed - < "$DOTFILES_DIR/packages-aur.txt" || echo "  (Some AUR packages failed)"
  fi
fi

# ── 4. Symlink/copy configs ──
echo "[4/5] Restoring configs..."

# Home directory dotfiles
for f in .bashrc .aliases .inputrc .XCompose .opencodeignore .blerc; do
  if [ -f "$DOTFILES_DIR/home/$f" ]; then
    [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ] && cp "$HOME/$f" "$HOME/$f.bak"
    rm -f "$HOME/$f" && cp "$DOTFILES_DIR/home/$f" "$HOME/$f"
    echo "  Restored $f"
  fi
done

# Config directories: copied (not symlinked) so the live machine and the repo stay
# independent.
for dir in nvim foot hypr fcitx5 btop git libinput fontconfig omarchy voxtype yazi starship systemd-user; do
  src="$DOTFILES_DIR/config/$dir"
  dst="$HOME/.config/$dir"
  if [ -d "$src" ]; then
    [ -L "$dst" ] && rm "$dst"
    [ -d "$dst" ] && cp -a "$dst" "$dst.bak.$(date +%s)" && echo "  Backed up $dst"
    mkdir -p "$dst" && cp -a "$src/." "$dst/"
    echo "  Restored config/$dir"
  fi
done
fc-cache -f >/dev/null 2>&1 || true

# ── Herdr (agent workspace manager) ──
if [ -f "$DOTFILES_DIR/config/herdr/config.toml" ]; then
  mkdir -p "$HOME/.config/herdr"
  [ -f "$HOME/.config/herdr/config.toml" ] && cp "$HOME/.config/herdr/config.toml" "$HOME/.config/herdr/config.toml.bak"
  cp "$DOTFILES_DIR/config/herdr/config.toml" "$HOME/.config/herdr/"
  echo "  Restored config/herdr/config.toml"
fi

# herdr-core (hc): separate runtime behind the Herdr mobile app. Installs beside herdr and
# never touches Herdr TUI sessions or their auto-resume. Pinned; skipped if already there.
if [ ! -x "$HOME/.local/bin/herdr-core" ] && ! command -v herdr-core >/dev/null 2>&1; then
  curl -fsSL https://releases.herdr.dev/core/install.sh | HC_VERSION=0.1.23 sh \
    || echo "  WARN: herdr-core not installed; run: curl -fsSL https://releases.herdr.dev/core/install.sh | sh"
fi

# vimtutor: no classic vim on Omarchy, so point the usual command at Neovim's :Tutor
mkdir -p "$HOME/.local/bin"
printf '#!/bin/sh\nexec nvim +Tutor "$@"\n' > "$HOME/.local/bin/vimtutor" && chmod 755 "$HOME/.local/bin/vimtutor"

# Krita MCP helper (optional — only wires up if claude is installed)
if [ -d "$DOTFILES_DIR/share/krita-mcp" ]; then
  mkdir -p "$HOME/.local/share"
  cp -r "$DOTFILES_DIR/share/krita-mcp" "$HOME/.local/share/"
  command -v claude >/dev/null && { claude mcp get krita >/dev/null 2>&1 || claude mcp add -s user krita -- python3 "$HOME/.local/share/krita-mcp/server.py" >/dev/null; }
  echo "  Krita MCP helper installed"
fi

# Custom bin scripts
if [ -d "$DOTFILES_DIR/bin" ] && [ "$(ls -A "$DOTFILES_DIR/bin" 2>/dev/null)" ]; then
  mkdir -p "$HOME/.local/bin"
  cp "$DOTFILES_DIR/bin/"* "$HOME/.local/bin/"
  chmod +x "$HOME/.local/bin/"* 2>/dev/null
  echo "  Restored bin scripts → ~/.local/bin/"
fi

if [ -f "$DOTFILES_DIR/config/systemd-user/tz-auto.timer" ]; then
  systemctl --user daemon-reload 2>/dev/null
  systemctl --user enable --now tz-auto.timer 2>/dev/null
  echo "  Timezone-follows-geolocation timer installed and started (tz-auto.timer)"
fi

# ── 5. System-level fixes (require sudo) ──
echo "[5/5] Applying system-level fixes..."

# Touchpad: libinput quirk (if your trackpad needs the SYNA329D-style fix)
if [ -f "$DOTFILES_DIR/config/libinput/local.quirks" ]; then
  mkdir -p "$HOME/.config/libinput"
  cp "$DOTFILES_DIR/config/libinput/local.quirks" "$HOME/.config/libinput/local.quirks"
  echo "  Applied libinput touchpad quirk (check it matches your hardware)"
fi

# Touchpad: kernel cmdline for I2C probe timeout (same caveat — check your hardware)
if [ -f "$DOTFILES_DIR/config/limine/touchpad-timeout.conf" ]; then
  sudo mkdir -p /etc/limine-entry-tool.d
  sudo cp "$DOTFILES_DIR/config/limine/touchpad-timeout.conf" /etc/limine-entry-tool.d/touchpad-timeout.conf
  echo "  Applied touchpad kernel cmdline"
fi

# Touchpad: systemd reprobe service (safety net)
if [ -f "$DOTFILES_DIR/system/touchpad-reprobe.service" ]; then
  sudo cp "$DOTFILES_DIR/system/touchpad-reprobe.service" /etc/systemd/system/touchpad-reprobe.service
  sudo systemctl enable touchpad-reprobe.service 2>/dev/null || true
  echo "  Applied touchpad reprobe service"
fi

# LINE web app launcher (needs the LINE Chromium extension installed manually first)
if [ -f "$DOTFILES_DIR/config/applications/LINE.desktop" ]; then
  install -Dm644 "$DOTFILES_DIR/config/applications/LINE.desktop" "$HOME/.local/share/applications/LINE.desktop"
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
  echo "  LINE launcher installed (install the LINE extension from the Chrome Web Store for it to work)"
fi

# Music: Chrome Music Lab + Song Maker web apps, Neothesia (pinned official build; the AUR
# one fails to compile), basic settings. lmms + soundfonts come from packages*.txt.
# Set up another machine the same way: music-kit user@host
[ -x "$HOME/.local/bin/music-kit" ] && DOTFILES_DIR="$DOTFILES_DIR" "$HOME/.local/bin/music-kit" || true
# Bingo Night: 75-ball bingo caller app (offline page + launcher)
[ -f "$DOTFILES_DIR/apps/bingo-night/install.sh" ] && bash "$DOTFILES_DIR/apps/bingo-night/install.sh" || true
echo ""
echo "=== Bootstrap complete! ==="
echo "  Reboot or open a new terminal to apply."
echo ""
echo "  What this script deliberately did NOT do:"
echo "  - No accounts, API keys, or secrets of any kind"
echo "  - No agent memory/business config — install claude/opencode and log in yourself"
echo "  - Touchpad fixes above assume similar laptop hardware to the original machine — skip/adjust if yours differs"
echo ""
echo "  Post-setup:"
echo "  - Agents: run 'claude' (log in) and/or 'opencode auth login'"
echo "  - Voxtype dictation → voxtype setup --download --model Qwen3-ASR-0.6B-Q8_0.gguf --activate"
echo "  - Touchpad not working? → type 'touchpad' to fix without reboot"
echo ""
echo "  Repo: $DOTFILES_DIR"
