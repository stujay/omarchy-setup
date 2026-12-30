#!/bin/bash
# Bingo Night: install as a desktop app (this machine, or user@host over SSH). No sudo.
set -euo pipefail
SRC=$(cd "$(dirname "$0")" && pwd)
if [[ ${1:-} == *@* ]]; then
  ssh "$1" 'mkdir -p ~/.cache/bingo-night-install'
  scp -q "$SRC/index.html" "$SRC/icon.png" "$SRC/install.sh" "$1:.cache/bingo-night-install/"
  ssh "$1" 'bash ~/.cache/bingo-night-install/install.sh && rm -rf ~/.cache/bingo-night-install'
  exit
fi
APP=$HOME/.local/share/bingo-night
mkdir -p "$APP" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/256x256/apps"
cp "$SRC/index.html" "$APP/index.html"
cp "$SRC/icon.png" "$HOME/.local/share/icons/hicolor/256x256/apps/bingo-night.png"
cat > "$HOME/.local/share/applications/bingo-night.desktop" <<D
[Desktop Entry]
Version=1.0
Name=Bingo Night
Comment=Bingo caller: ball globe, master board, patterns, spoken calls
Exec=omarchy-launch-webapp "file://$APP/index.html"
Terminal=false
Type=Application
Icon=bingo-night
Categories=Game;
StartupNotify=true
D
update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
echo "Bingo Night ready on $(hostname)"
