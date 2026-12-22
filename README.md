# Omarchy Setup

A state-of-the-art [Omarchy](https://omarchy.org/) Linux desktop configuration: Hyprland
keybindings and look, the Omarchy shell (bar/plugins/theming), terminal, editor, prompt,
fonts/icons, input device tuning, a curated package list, and app launchers.

This is the **desktop layer only** — no accounts, API keys, business scripts, or AI agent
memory/config are in here. Bring your own `claude` / `opencode` setup and authenticate it
yourself after running this.

## Quick start (fresh Omarchy install)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/<you>/omarchy-setup/main/setup.sh)
```

Or clone and run manually:

```bash
git clone https://github.com/<you>/omarchy-setup.git ~/.omarchy-setup
cd ~/.omarchy-setup
./setup.sh
```

## What's in here

| Path | What |
|---|---|
| `config/hypr/` | Hyprland keybindings, window rules, look & feel |
| `config/omarchy/` | Omarchy shell config, plugins, hooks |
| `config/foot/`, `config/starship/` | Terminal + prompt |
| `config/nvim/` | Neovim config |
| `config/btop/`, `config/yazi/`, `config/fcitx5/`, `config/voxtype/` | App configs — system monitor, file browser, IME, dictation |
| `config/fontconfig/`, `config/icons/`, `config/libinput/`, `config/limine/` | Fonts, icon theme, input device tuning, boot config |
| `config/herdr/config.toml` | [Herdr](https://github.com/herdrdev/herdr) (terminal workspace manager for AI agents) keybindings/theme — no saved machines or layout, those are personal |
| `config/git/config` | Git aliases + `delta` diff setup (no name/email — set your own) |
| `config/applications/` | LINE and Element web-app launchers |
| `config/systemd-user/` | Timezone-follows-geolocation timer |
| `home/` | `.bashrc`, `.aliases` (generic shell quality-of-life — bat/eza/ripgrep swaps, clipboard helpers, dictation toggle, password-store helpers), `.inputrc`, `.XCompose`, `.blerc` |
| `bin/` | A few standalone utility scripts (exit-node toggle, idle/power helpers, line web-app launcher, timezone auto-detect, touchpad fix) |
| `packages.txt`, `packages-aur.txt` | The full package list |
| `system/` | Hardware-tuning examples (touchpad reprobe service, UKI module list) — written for a specific laptop's quirks, check before applying on different hardware |

## What's deliberately NOT in here

- Any API keys, tokens, or credentials
- SSH keys or saved machine lists
- AI agent memory, skills, or business automation (CTF/order processing, bridges to other
  machines, OpenClaw, etc.) — those are personal/business infrastructure, not desktop config
- Git identity (name/email) — set your own with `omarchy setup git` or directly in
  `~/.config/git/config`

## After running setup.sh

1. `omarchy setup git` (or edit `~/.config/git/config` yourself) to set your name/email
2. Install and log into your agent of choice: `claude` / `opencode auth login`
3. Reboot or open a new terminal
4. `touchpad` fixes trackpad issues without a reboot (if your hardware needs it — the quirks
   here were written for one specific laptop's I2C probe failure)
