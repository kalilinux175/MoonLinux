#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/.local/share/color-schemes"
mkdir -p "$DEST"
install -m 0644 "$HERE/colors/MoonLinux.colors" "$DEST/MoonLinux.colors"

if command -v plasma-apply-colorscheme >/dev/null 2>&1; then
  plasma-apply-colorscheme "Moon Linux" || true
fi

echo "Moon Linux color scheme installed."
echo "If it was not applied automatically, select it in:"
echo "System Settings > Colors & Themes > Colors > Moon Linux"
echo
echo "Now right-click your Plasma panel > Enter Edit Mode."
echo "Set it to Bottom, Floating (if available), and 48-56 px high."
echo "Arrange native widgets in this order:"
echo "Application Launcher | Icons-only Task Manager | System Tray | Digital Clock"
echo "Use spacers to separate the groups, then exit Edit Mode."
