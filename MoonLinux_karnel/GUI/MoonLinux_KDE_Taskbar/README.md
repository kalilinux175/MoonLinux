# Moon Linux KDE Plasma Taskbar Theme

A Moon Linux dark-and-electric-blue color scheme for KDE Plasma, designed to
work with Plasma's native taskbar widgets.

## Requirements
- KDE Plasma (Plasma 6 recommended)
- `plasma-apply-colorscheme` is optional

## Install
Extract the archive, open a terminal in the extracted folder, and run:

```bash
./install.sh
```

## Configure the working taskbar
1. Right-click the existing panel and choose **Enter Edit Mode**.
2. Set the panel edge to **Bottom**.
3. Enable **Floating** if your Plasma version provides it.
4. Set its height to approximately **48–56 px**.
5. Arrange native widgets in this order:
   - Application Launcher
   - Icons-only Task Manager
   - System Tray
   - Digital Clock
6. Add spacers between groups.
7. Pin apps by right-clicking their icons in the task manager.
8. Exit Edit Mode.

The native Icons-only Task Manager keeps running-window indicators and pinned
apps functional. The native System Tray and Digital Clock remain fully
integrated with Plasma.

## Uninstall the color scheme
```bash
rm -f ~/.local/share/color-schemes/MoonLinux.colors
```
Then choose another scheme in System Settings > Colors & Themes > Colors.

## Note
This package installs the Moon Linux color scheme and provides the panel
layout. It deliberately uses KDE's native panel/widgets rather than replacing
Plasma's internal panel configuration.
