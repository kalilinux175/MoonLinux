#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# MOON LINUX - SINGLE-FILE ALL-IN-ONE BUILDER (DEBIAN LIVE-BUILD)
# ==============================================================================

WORK_DIR="${WORK_DIR:-$PWD/moonlinux-build}"
DEBIAN_DIST="${DEBIAN_DIST:-trixie}"
ARCH="${ARCH:-amd64}"
LIVE_USER="${LIVE_USER:-moon}"
LIVE_PASS="${LIVE_PASS:-moon}"

echo "[*] Initializing Moon Linux workspace at: $WORK_DIR"
mkdir -p "$WORK_DIR/config/package-lists" \
         "$WORK_DIR/config/hooks/live" \
         "$WORK_DIR/config/packages.chroot" \
         "$WORK_DIR/config/includes.chroot/root/MoonLinux/boot4" \
         "$WORK_DIR/config/includes.chroot/root/MoonLinux/scripts" \
         "$WORK_DIR/config/includes.chroot/usr/local/bin" \
         "$WORK_DIR/config/includes.chroot/usr/share/applications" \
         "$WORK_DIR/config/includes.chroot/etc/systemd/system"

# 1. Minimal Debian package list (lean base + KDE UI + Wi-Fi + Firefox + Terminal + Splash media + fetch tools)
cat << 'EOF' > "$WORK_DIR/config/package-lists/moonlinux.list.chroot"
live-boot
live-config
systemd-sysv
sudo
curl
ca-certificates
git
python3
network-manager
plasma-nm
sddm
plasma-desktop
plasma-workspace
konsole
dolphin
firefox-esr
mpv
ffmpeg
imagemagick
neofetch
fastfetch
EOF

# 2. Boot4 splash runner (/root/MoonLinux/boot4): static PNG/JPG vs looping MP4/GIF
cat << 'EOF' > "$WORK_DIR/config/includes.chroot/usr/local/bin/moonlinux-splash.sh"
#!/usr/bin/env bash
set -euo pipefail

BOOT_DIR="/root/MoonLinux/boot4"
SPLASH_URL="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel/images/splash/default.png"
FALLBACK_IMG="$BOOT_DIR/default.png"
PID_FILE="/run/moonlinux-splash.pid"

mkdir -p "$BOOT_DIR"

if ! find "$BOOT_DIR" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.mp4" -o -iname "*.gif" \) | grep -q .; then
    curl -fsSL "$SPLASH_URL" -o "$FALLBACK_IMG" || true
fi

MEDIA_FILE="$(find "$BOOT_DIR" -maxdepth 1 -type f \( -iname "*.mp4" -o -iname "*.gif" \) | head -n 1 || true)"
if [ -z "${MEDIA_FILE:-}" ]; then
    MEDIA_FILE="$(find "$BOOT_DIR" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) | head -n 1 || true)"
fi

[ -z "${MEDIA_FILE:-}" ] && exit 0

EXT="${MEDIA_FILE##*.}"
EXT_LOWER="${EXT,,}"

stop_splash() {
    if [ -f "$PID_FILE" ]; then
        kill "$(cat "$PID_FILE")" 2>/dev/null || true
        rm -f "$PID_FILE"
    fi
}

case "$EXT_LOWER" in
    mp4|gif)
        mpv --fs --no-audio --loop-file=inf --really-quiet "$MEDIA_FILE" >/dev/null 2>&1 &
        echo $! > "$PID_FILE"
        trap stop_splash EXIT TERM INT
        wait "$(cat "$PID_FILE")" 2>/dev/null || true
        ;;
    png|jpg|jpeg)
        mpv --fs --no-audio --image-display-duration=inf --really-quiet "$MEDIA_FILE" >/dev/null 2>&1 &
        echo $! > "$PID_FILE"
        trap stop_splash EXIT TERM INT
        wait "$(cat "$PID_FILE")" 2>/dev/null || true
        ;;
esac
EOF

# 3. Systemd service for boot4 splash screen
cat << 'EOF' > "$WORK_DIR/config/includes.chroot/etc/systemd/system/moonlinux-splash.service"
[Unit]
Description=Moon Linux Boot4 Splash Screen
DefaultDependencies=no
After=local-fs.target
Before=display-manager.service

[Service]
Type=simple
ExecStart=/usr/local/bin/moonlinux-splash.sh
ExecStop=/bin/sh -c 'if [ -f /run/moonlinux-splash.pid ]; then kill $(cat /run/moonlinux-splash.pid) 2>/dev/null || true; rm -f /run/moonlinux-splash.pid; fi'
StandardOutput=tty
TTYPath=/dev/tty7
TTYReset=yes
TTYVHangup=yes

[Install]
WantedBy=display-manager.service
EOF

# 4. /root/MoonLinux data store & custom .sh runner app
cat << 'EOF' > "$WORK_DIR/config/includes.chroot/usr/local/bin/moonlinux-app"
#!/usr/bin/env bash
set -euo pipefail

MOON_DIR="/root/MoonLinux"
SCRIPTS_DIR="$MOON_DIR/scripts"
STORE_FILE="$MOON_DIR/store.json"

mkdir -p "$SCRIPTS_DIR" "$MOON_DIR/boot4"

if [ ! -f "$STORE_FILE" ]; then
    cat << 'JSONEOF' > "$STORE_FILE"
{
  "os_name": "Moon Linux",
  "last_action": "initialized",
  "notes": []
}
JSONEOF
fi

if [ "${1:-}" != "--cli" ] && { [ -z "${TERM:-}" ] || { [ -n "${DISPLAY:-}" ] && [ ! -t 0 ]; }; }; then
    if command -v konsole >/dev/null 2>&1; then
        exec konsole --title "Moon Linux Control & SH Runner" -e "$0" --cli
    fi
fi

while true; do
    clear
    echo "=========================================="
    echo "       MOON LINUX - CONTROL & SH RUNNER   "
    echo "=========================================="
    echo "Data Store : $STORE_FILE"
    echo "Boot Media : $MOON_DIR/boot4"
    echo "SH Scripts : $SCRIPTS_DIR"
    echo "------------------------------------------"
    echo "1) Run a .sh script"
    echo "2) Save note/data to /root/MoonLinux/store.json"
    echo "3) View /root/MoonLinux/store.json"
    echo "4) Open interactive terminal shell"
    echo "5) Run fastfetch / neofetch"
    echo "6) Exit"
    echo "------------------------------------------"
    read -rp "Select option [1-6]: " choice

    case "$choice" in
        1)
            ls -1 "$SCRIPTS_DIR"/*.sh 2>/dev/null || echo "No .sh scripts in $SCRIPTS_DIR"
            read -rp "Enter path to .sh script: " sh_path
            if [ -f "$sh_path" ]; then
                chmod +x "$sh_path"
                "$sh_path" || true
                python3 -c '
import json, sys, datetime
p, act = sys.argv[1], sys.argv[2]
with open(p, "r") as f: d = json.load(f)
d["last_action"] = f"ran {act} at {datetime.datetime.utcnow().isoformat()}Z"
with open(p, "w") as f: json.dump(d, f, indent=2)
' "$STORE_FILE" "$sh_path"
            else
                echo "Script not found: $sh_path"
            fi
            read -rp "Press Enter to continue..."
            ;;
        2)
            read -rp "Enter note/data to store: " note_txt
            python3 -c '
import json, sys, datetime
p, txt = sys.argv[1], sys.argv[2]
with open(p, "r") as f: d = json.load(f)
d.setdefault("notes", []).append({"time": datetime.datetime.utcnow().isoformat() + "Z", "entry": txt})
d["last_action"] = "saved note"
with open(p, "w") as f: json.dump(d, f, indent=2)
' "$STORE_FILE" "$note_txt"
            echo "Saved."
            read -rp "Press Enter to continue..."
            ;;
        3)
            cat "$STORE_FILE"
            echo ""
            read -rp "Press Enter to continue..."
            ;;
        4)
            bash --login
            ;;
        5)
            if command -v fastfetch >/dev/null 2>&1; then
                fastfetch
            else
                neofetch
            fi
            read -rp "Press Enter to continue..."
            ;;
        6)
            exit 0
            ;;
        *)
            echo "Invalid option."
            sleep 1
            ;;
    esac
done
EOF

# 5. Desktop entry for Moon Linux Runner
cat << 'EOF' > "$WORK_DIR/config/includes.chroot/usr/share/applications/moonlinux-app.desktop"
[Desktop Entry]
Type=Application
Name=Moon Linux Runner
Comment=Run custom SH scripts and manage /root/MoonLinux data
Exec=/usr/local/bin/moonlinux-app
Icon=utilities-terminal
Terminal=false
Categories=System;Utility;
EOF

# 6. Wallpaper, splash download, MoonLinux KDE Taskbar + Colors, SDDM login & autostart
cat << 'EOF' > "$WORK_DIR/config/includes.chroot/usr/local/bin/moonlinux-desktop-setup.sh"
#!/usr/bin/env bash
set -euo pipefail

WALLPAPER_URL="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel/images/wallpaper/default.png"
SPLASH_URL="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel/images/splash/default.png"
INSTALL_SH_URL="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel/GUI/MoonLinux_KDE_Taskbar/install.sh"
COLORS_URL="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel/GUI/MoonLinux_KDE_Taskbar/colors/MoonLinux.colors"

WALLPAPER_PATH="/usr/share/wallpapers/MoonLinux/contents/images/default.png"
SPLASH_DEFAULT_PATH="/root/MoonLinux/boot4/default.png"
COLOR_SCHEME_PATH="/usr/share/color-schemes/MoonLinux.colors"

mkdir -p "$(dirname "$WALLPAPER_PATH")" "/root/MoonLinux/boot4" "/root/MoonLinux/scripts" "/usr/share/color-schemes"

if ! curl -fsSL "$WALLPAPER_URL" -o "$WALLPAPER_PATH"; then
    convert -size 1920x1080 xc:"#0d1117" -fill "#58a6ff" -pointsize 64 -gravity center -annotate +0+0 "Moon Linux" "$WALLPAPER_PATH"
fi

if ! curl -fsSL "$SPLASH_URL" -o "$SPLASH_DEFAULT_PATH"; then
    cp "$WALLPAPER_PATH" "$SPLASH_DEFAULT_PATH"
fi

curl -fsSL "$COLORS_URL" -o "$COLOR_SCHEME_PATH" || true
if curl -fsSL "$INSTALL_SH_URL" -o /tmp/moonlinux-taskbar-install.sh; then
    chmod +x /tmp/moonlinux-taskbar-install.sh
    /tmp/moonlinux-taskbar-install.sh || true
    rm -f /tmp/moonlinux-taskbar-install.sh
fi

mkdir -p /etc/sddm.conf.d /usr/share/sddm/themes/breeze
cat << 'SDDMEOF' > /etc/sddm.conf.d/moonlinux.conf
[Theme]
Current=breeze
SDDMEOF

cat << THEMEEOF > /usr/share/sddm/themes/breeze/theme.conf.user
[General]
type=image
background=$WALLPAPER_PATH
THEMEEOF

for target_home in /root /etc/skel; do
    mkdir -p "$target_home/.config/autostart" "$target_home/.local/share/color-schemes"

    if [ -f "$COLOR_SCHEME_PATH" ]; then
        cp "$COLOR_SCHEME_PATH" "$target_home/.local/share/color-schemes/MoonLinux.colors"
        kwriteconfig6 --file "$target_home/.config/kdeglobals" --group General --key ColorScheme "MoonLinux" 2>/dev/null || true
    fi

    cat << PLASMAEOF > "$target_home/.config/plasma-org.kde.plasma.desktop-appletsrc"
[Containments][1]
activityId=
formfactor=2
immutability=1
lastScreen=0
location=4
plugin=org.kde.panel

[Containments][2]
activityId=
formfactor=0
immutability=1
lastScreen=0
location=0
plugin=org.kde.plasma.folder
wallpaperplugin=org.kde.image

[Containments][2][Wallpaper][org.kde.image][General]
Image=file://$WALLPAPER_PATH
FillMode=2
PLASMAEOF

    cat << 'FFEOF' > "$target_home/.config/autostart/moonlinux-firefox.desktop"
[Desktop Entry]
Type=Application
Name=Firefox Live
Exec=/usr/bin/firefox-esr
X-KDE-autostart-after=panel
FFEOF

    cat << 'TERMEOF' > "$target_home/.config/autostart/moonlinux-terminal.desktop"
[Desktop Entry]
Type=Application
Name=Moon Linux Terminal
Exec=/usr/bin/konsole -e /bin/bash -c "fastfetch 2>/dev/null || neofetch; exec bash"
X-KDE-autostart-after=panel
TERMEOF
done
EOF

# 7. Chroot build hook for Moon Linux identity, services & full sudo access
cat << 'EOF' > "$WORK_DIR/config/hooks/live/0999-moonlinux-setup.chroot"
#!/usr/bin/env bash
set -euo pipefail

cat << 'OSREL' > /etc/os-release
PRETTY_NAME="Moon Linux 1.0 (Debian)"
NAME="Moon Linux"
ID=moonlinux
ID_LIKE=debian
VERSION_ID="1.0"
VERSION="1.0 (Moon Linux)"
HOME_URL="https://github.com/kalilinux175/MoonLinux"
OSREL

echo "moonlinux" > /etc/hostname

systemctl enable NetworkManager
systemctl enable sddm
systemctl enable moonlinux-splash.service

chmod +x /usr/local/bin/moonlinux-splash.sh /usr/local/bin/moonlinux-app /usr/local/bin/moonlinux-desktop-setup.sh
/usr/local/bin/moonlinux-desktop-setup.sh

if [ -f /etc/sudoers ]; then
    sed -i 's/^%sudo\tALL=(ALL:ALL) ALL/%sudo\tALL=(ALL:ALL) NOPASSWD: ALL/' /etc/sudoers
fi
EOF

# 8. Install live-build tools, configure ISO, and build
echo "[*] Installing live-build and cdebootstrap..."
sudo apt update
sudo apt install -y live-build cdebootstrap

cd "$WORK_DIR"
lb clean --purge || true

lb config \
  --distribution "$DEBIAN_DIST" \
  --architectures "$ARCH" \
  --archive-areas "main contrib non-free non-free-firmware" \
  --bootappend-live "boot=live components username=${LIVE_USER} hostname=moonlinux" \
  --debian-installer live \
  --iso-application "Moon Linux" \
  --iso-publisher "MoonLinux" \
  --iso-volume "MOON_LINUX"

echo "[*] Building Moon Linux ISO..."
sudo lb build

echo "[+] Done! Output ISO is located in: $WORK_DIR"
ls -lh "$WORK_DIR"/*.iso 2>/dev/null || true
