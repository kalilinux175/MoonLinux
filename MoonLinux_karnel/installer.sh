#!/usr/bin/env bash

# ==========================================================
# Moon Linux 1.0 (Eclipse) — Lightweight Cybersecurity ISO Builder
# Base: Debian Bookworm | Custom Kernel Tuning | MoonLinux Repo Assets
# ==========================================================

set -e

DISTRO_NAME="Moon Linux"
DISTRO_CODENAME="Eclipse"
DISTRO_VERSION="1.0.0"
ISO_SLUG="Moon-Linux-1.0"
HOSTNAME="moon-linux"
TIMEZONE="Asia/Manila"
DEBIAN_RELEASE="bookworm"
ARCH="amd64"
KERNEL_FLAVOUR="amd64"
BUILD_DIR="$HOME/moon_linux_build"

REPO_RAW_BASE="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel"
WALLPAPER_URL="${REPO_RAW_BASE}/images/wallpaper/default.png"
SPLASH_URL="${REPO_RAW_BASE}/images/splash/default.png"
GUI_INSTALLER_URL="${REPO_RAW_BASE}/GUI/MoonLinux_KDE_Taskbar/install.sh"
COLORS_URL="${REPO_RAW_BASE}/GUI/MoonLinux_KDE_Taskbar/colors/MoonLinux.colors"

if [ "$EUID" -ne 0 ]; then
  echo "[!] Please run as root: sudo ./build_moon_linux.sh"
  exit 1
fi

echo "[*] Installing live-build, kernel headers, and bootloader dependencies..."
apt-get update
apt-get install -y live-build debootstrap xorriso isolinux syslinux-efi grub-efi-amd64-bin curl file

echo "[*] Setting up $DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) workspace at $BUILD_DIR..."
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

lb clean --purge 2>/dev/null || true

echo "[*] Configuring Debian $DEBIAN_RELEASE ($ARCH) with Custom Kernel & Bootloaders..."
lb config \
  --distribution "$DEBIAN_RELEASE" \
  --architectures "$ARCH" \
  --linux-flavours "$KERNEL_FLAVOUR" \
  --linux-packages "linux-image linux-headers" \
  --binary-images iso-hybrid \
  --bootloaders "syslinux grub-efi" \
  --uefi-secure-boot auto \
  --archive-areas "main contrib non-free non-free-firmware" \
  --bootappend-live "boot=live components hostname=$HOSTNAME username=moon timezone=$TIMEZONE net.ifnames=0 biosdevname=0 quiet splash" \
  --bootappend-live-failsafe "boot=live components hostname=$HOSTNAME username=moon timezone=$TIMEZONE noapic nolapic" \
  --iso-application "$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME)" \
  --iso-volume "$ISO_SLUG" \
  --apt-recommends false

echo "[*] Customizing isolinux bootloader menu..."
mkdir -p config/bootloaders/isolinux
if [ -d /usr/share/live/build/bootloaders/isolinux ]; then
  cp -r /usr/share/live/build/bootloaders/isolinux/* config/bootloaders/isolinux/
fi

cat << EOF > config/bootloaders/isolinux/isolinux.cfg
include menu.cfg
default vesamenu.c32
prompt 0
timeout 50

menu title $DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) — Boot Menu

label moonlinux
  menu label ^$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) [Live]
  menu default
  kernel /live/vmlinuz
  append initrd=/live/initrd.img boot=live components hostname=$HOSTNAME username=moon timezone=$TIMEZONE net.ifnames=0 biosdevname=0 quiet splash

label moonlinux-failsafe
  menu label ^$DISTRO_NAME $DISTRO_VERSION (Safe Mode)
  kernel /live/vmlinuz
  append initrd=/live/initrd.img boot=live components hostname=$HOSTNAME username=moon timezone=$TIMEZONE noapic nolapic
EOF

mkdir -p config/packages.chroot

echo "[*] Defining minimal package list..."
mkdir -p config/package-lists

cat << 'EOF' > config/package-lists/moon-minimal.list.chroot
# Core System, Kernel Tools, Time & Networking
network-manager
wireless-tools
wpasupplicant
net-tools
iproute2
curl
wget
git
ca-certificates
openssh-client
tmux
nano
jq
tzdata
systemd-timesyncd
htop
pciutils
usbutils
kmod
build-essential
file

# System Fetch Tools
neofetch
fastfetch

# Browser & Media Loader
firefox-esr
mpv

# Python Runtime for Custom Tools
python3
python3-pip
python3-venv

# Smooth Windows-Style Desktop, Compositor & GUI Dialogs
xorg
openbox
obconf
lxterminal
lightdm
lightdm-gtk-greeter
tint2
picom
feh
yad
zenity
arc-theme
papirus-icon-theme
fonts-noto
EOF

echo "[*] Creating Moon Linux directory structure and /root/MoonLinux..."
CHROOT="config/includes.chroot"

mkdir -p "$CHROOT/root/MoonLinux/boot4"
mkdir -p "$CHROOT/root/MoonLinux/data"
mkdir -p "$CHROOT/root/MoonLinux/tools"
mkdir -p "$CHROOT/root/MoonLinux/ui/kde_taskbar"
mkdir -p "$CHROOT/root/MoonLinux/logs"
mkdir -p "$CHROOT/root/MoonLinux/kernel"
mkdir -p "$CHROOT/usr/local/bin"
mkdir -p "$CHROOT/usr/share/applications"
mkdir -p "$CHROOT/usr/share/backgrounds"
mkdir -p "$CHROOT/usr/share/themes/MoonDark/openbox-3"
mkdir -p "$CHROOT/etc/skel/.config/openbox"
mkdir -p "$CHROOT/etc/skel/.config/tint2"
mkdir -p "$CHROOT/etc/skel/.config/picom"
mkdir -p "$CHROOT/etc/skel/.config/fastfetch"
mkdir -p "$CHROOT/etc/skel/.config/gtk-3.0"
mkdir -p "$CHROOT/etc/skel/Desktop"
mkdir -p "$CHROOT/etc/sudoers.d"
mkdir -p "$CHROOT/etc/lightdm"
mkdir -p "$CHROOT/etc/sysctl.d"

echo "$HOSTNAME" > "$CHROOT/etc/hostname"
echo "moon ALL=(ALL:ALL) NOPASSWD: ALL" > "$CHROOT/etc/sudoers.d/moon-nopasswd"
chmod 0440 "$CHROOT/etc/sudoers.d/moon-nopasswd"

# ==========================================================
# OS Version, Name & Identity Branding
# ==========================================================
cat << EOF > "$CHROOT/etc/os-release"
PRETTY_NAME="$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME)"
NAME="$DISTRO_NAME"
VERSION_ID="$DISTRO_VERSION"
VERSION="$DISTRO_VERSION ($DISTRO_CODENAME)"
VERSION_CODENAME=$DISTRO_CODENAME
ID=moonlinux
ID_LIKE=debian
HOME_URL="https://moonlinux.local"
EOF

cat << EOF > "$CHROOT/etc/lsb-release"
DISTRIB_ID=MoonLinux
DISTRIB_RELEASE=$DISTRO_VERSION
DISTRIB_CODENAME=$DISTRO_CODENAME
DISTRIB_DESCRIPTION="$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME)"
EOF

cat << EOF > "$CHROOT/etc/issue"
$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) \n \l

EOF

cat << EOF > "$CHROOT/etc/motd"

   __  ___                    __    _                 
  /  |/  /___  ____  ____    / /   (_)___  __  ___  __
 / /|_/ / __ \/ __ \/ __ \  / /   / / __ \/ / / / |/_/
/ /  / / /_/ / /_/ / / / / / /___/ / / / / /_/ />  <  
/_/  /_/\____/\____/_/ /_/ /_____/_/_/ /_/\__,_/_/|_|  
                                                       
  $DISTRO_NAME $DISTRO_VERSION "$DISTRO_CODENAME" | Custom Tuned Kernel
  Workspace: /root/MoonLinux | Boot4: /root/MoonLinux/boot4
  Login: root / moon  OR  moon / live | Run: moon-app

EOF

cat << 'EOF' > "$CHROOT/etc/skel/.config/fastfetch/config.jsonc"
{
  "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "modules": [
    "title",
    "separator",
    { "type": "os", "key": "OS", "format": "Moon Linux 1.0.0 (Eclipse) x86_64" },
    { "type": "kernel", "key": "Kernel" },
    { "type": "uptime", "key": "Uptime" },
    { "type": "packages", "key": "Packages" },
    { "type": "shell", "key": "Shell" },
    { "type": "wm", "key": "Window Manager" },
    { "type": "theme", "key": "UI Theme" },
    { "type": "cpu", "key": "CPU" },
    { "type": "memory", "key": "Memory" },
    { "type": "localip", "key": "Local IP" }
  ]
}
EOF

# ==========================================================
# Custom Kernel Tuning & Kernel Control Utility
# ==========================================================
cat << 'EOF' > "$CHROOT/etc/sysctl.d/99-moon-kernel.conf"
kernel.sysrq = 1
kernel.kptr_restrict = 1
kernel.dmesg_restrict = 0
vm.swappiness = 10
vm.vfs_cache_pressure = 50
net.ipv4.ip_forward = 1
net.ipv4.tcp_syncookies = 1
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr
EOF

cp "$CHROOT/etc/sysctl.d/99-moon-kernel.conf" "$CHROOT/root/MoonLinux/kernel/moon-kernel.conf"

cat << 'EOF' > "$CHROOT/usr/local/bin/moon-kernel"
#!/usr/bin/env bash
echo "=== Moon Linux 1.0 (Eclipse) — Kernel Control ==="
echo "Kernel Release : $(uname -r)"
echo "Kernel Version : $(uname -v)"
echo "Architecture   : $(uname -m)"
echo "Cmdline        : $(cat /proc/cmdline)"
echo "--------------------------------------------------"
echo "Active Custom Sysctl Parameters:"
sysctl vm.swappiness net.ipv4.ip_forward net.ipv4.tcp_congestion_control kernel.sysrq 2>/dev/null || true
EOF
chmod +x "$CHROOT/usr/local/bin/moon-kernel"

# ==========================================================
# Smooth Compositor (Picom) & Windows-Style Openbox Theme
# ==========================================================
cat << 'EOF' > "$CHROOT/etc/skel/.config/picom/picom.conf"
backend = "xrender";
vsync = true;

fading = true;
fade-in-step = 0.06;
fade-out-step = 0.06;
fade-delta = 8;

shadow = true;
shadow-radius = 12;
shadow-opacity = 0.45;
shadow-offset-x = -10;
shadow-offset-y = -10;

corner-radius = 8;
rounded-corners-exclude = [
  "window_type = 'dock'",
  "window_type = 'desktop'"
];
EOF

cat << 'EOF' > "$CHROOT/etc/skel/.config/gtk-3.0/settings.ini"
[Settings]
gtk-theme-name=Arc-Dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Noto Sans 10
gtk-application-prefer-dark-theme=1
EOF

cat << 'EOF' > "$CHROOT/usr/share/themes/MoonDark/openbox-3/themerc"
window.active.title.bg: flat solid
window.active.title.bg.color: #162033
window.active.label.text.color: #38bdf8
window.active.button.unpressed.image.color: #e2e8f0
window.active.button.hover.bg: flat solid
window.active.button.hover.bg.color: #2563eb
window.active.button.close.hover.bg: flat solid
window.active.button.close.hover.bg.color: #dc2626

window.inactive.title.bg: flat solid
window.inactive.title.bg.color: #0f172a
window.inactive.label.text.color: #64748b
window.inactive.button.unpressed.image.color: #64748b

border.width: 1
window.active.border.color: #38bdf8
window.inactive.border.color: #1e293b
padding.width: 8
padding.height: 5
window.label.text.justify: Left
EOF

cat << 'EOF' > "$CHROOT/etc/skel/.config/openbox/rc.xml"
<?xml version="1.0" encoding="UTF-8"?>
<openbox_config xmlns="http://openbox.org/3.4/rc" xmlns:xi="http://www.w3.org/2001/XInclude">
  <resistance><strength>10</strength><screen_edge_strength>20</screen_edge_strength></resistance>
  <focus><focusNew>yes</focusNew><followMouse>no</followMouse></focus>
  <placement><policy>Smart</policy><center>yes</center></placement>
  <theme>
    <name>MoonDark</name>
    <titleLayout>NLIMC</titleLayout>
    <keepBorder>yes</keepBorder>
    <animateIconify>yes</animateIconify>
    <font place="ActiveWindow"><name>Noto Sans</name><size>10</size><weight>Bold</weight><slant>Normal</slant></font>
    <font place="InactiveWindow"><name>Noto Sans</name><size>10</size><weight>Normal</weight><slant>Normal</slant></font>
  </theme>
  <desktops><number>2</number><firstdesk>1</firstdesk><names><name>Desktop 1</name><name>Desktop 2</name></names></desktops>
  <keyboard>
    <keybind key="A-Tab"><action name="NextWindow"/></keybind>
    <keybind key="A-F4"><action name="Close"/></keybind>
    <keybind key="W-e"><action name="Execute"><command>lxterminal</command></action></keybind>
    <keybind key="W-r"><action name="Execute"><command>moon-start</command></action></keybind>
  </keyboard>
</openbox_config>
EOF

# ==========================================================
# Graphical Login Screen Configuration (LightDM)
# ==========================================================
cat << 'EOF' > "$CHROOT/etc/lightdm/lightdm.conf"
[Seat:*]
greeter-session=lightdm-gtk-greeter
greeter-hide-users=false
greeter-show-manual-login=true
allow-guest=false
user-session=openbox
EOF

cat << 'EOF' > "$CHROOT/etc/lightdm/lightdm-gtk-greeter.conf"
[greeter]
background=#0b0f19
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=Noto Sans Bold 11
show-clock=true
clock-format=%Y-%m-%d  %H:%M:%S
indicators=~host;~spacer;~clock;~spacer;~session;~power
position=50%,center 50%,center
default-user-image=#avatar-default
EOF

# ==========================================================
# Windows-Style Bottom Taskbar & Start Menu
# ==========================================================
cat << 'EOF' > "$CHROOT/etc/skel/.config/tint2/tint2rc"
rounded = 4
border_width = 1
background_color = #0f172a 92
border_color = #1e293b 100

panel_items = LTS
panel_size = 100% 40
panel_position = bottom horizontal
panel_layer = top
panel_background_id = 1
wm_menu = 1

launcher_item_app = /usr/share/applications/moon-start.desktop
launcher_item_app = /usr/share/applications/moon-linux-app.desktop
launcher_item_app = /usr/share/applications/moon-firefox.desktop
launcher_icon_theme = Papirus-Dark
launcher_icon_size = 24
launcher_padding = 6 4 6
launcher_background_id = 1

taskbar_mode = single_desktop
taskbar_padding = 6 3 6
taskbar_background_id = 1
taskbar_active_background_id = 1
task_text = 1
task_icon = 1
task_centered = 0
task_font = Noto Sans 9
task_font_color = #cbd5e1 100
task_active_font_color = #38bdf8 100

systray = 1
systray_padding = 6 3 6
systray_icon_size = 20

time1_format = %I:%M %p
time1_font = Noto Sans Bold 9
time2_format = %b %d, %Y
time2_font = Noto Sans 8
clock_font_color = #f8fafc 100
clock_padding = 10 2
clock_background_id = 1
EOF

cat << 'EOF' > "$CHROOT/usr/local/bin/moon-start"
#!/usr/bin/env bash

ACTION=$(yad --list \
  --title="Moon Linux 1.0 (Eclipse) — Start" \
  --window-icon="start-here" \
  --width=420 \
  --height=390 \
  --center \
  --button="Open:0" \
  --button="Close:1" \
  --column="App":TEXT \
  --column="Description":TEXT \
  "Moon Console" "Terminal UI, Data Store & Full System Control" \
  "Wi-Fi Manager" "Scan & connect to wireless networks" \
  "System & Kernel Info" "Run fastfetch, neofetch & kernel status" \
  "Firefox ESR" "Open web browser" \
  "Terminal" "Open bash terminal window" \
  "Boot4 Splash Loader" "Run /root/MoonLinux/boot4 splash asset" \
  "Lock / Power" "Lock screen, reboot, or shut down" \
  2>/dev/null | cut -d'|' -f1)

case "$ACTION" in
  "Moon Console") lxterminal --title="Moon Linux Console" --geometry=96x30 -e "moon-app" & ;;
  "Wi-Fi Manager") moon-wifi --gui & ;;
  "System & Kernel Info") lxterminal --title="Moon Linux 1.0 — System Info" -e "bash -c 'fastfetch 2>/dev/null || neofetch; echo \"\"; moon-kernel; echo \"\"; read -rp \"Press Enter...\"'" & ;;
  "Firefox ESR") firefox-esr & ;;
  "Terminal") lxterminal & ;;
  "Boot4 Splash Loader") moon-boot4 & ;;
  "Lock / Power") moon-app --sysmenu & ;;
esac
EOF
chmod +x "$CHROOT/usr/local/bin/moon-start"

cat << 'EOF' > "$CHROOT/usr/share/applications/moon-start.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Start
Comment=Moon Linux Start Menu
Exec=moon-start
Icon=start-here
Terminal=false
Categories=System;
EOF
chmod +x "$CHROOT/usr/share/applications/moon-start.desktop"

# ==========================================================
# Dedicated Wi-Fi Manager (CLI + GUI via moon-wifi)
# ==========================================================
cat << 'EOF' > "$CHROOT/usr/local/bin/moon-wifi"
#!/usr/bin/env bash

wifi_cli() {
  while true; do
    clear
    echo "=== Moon Linux 1.0 Wi-Fi Manager ==="
    nmcli device status
    echo "------------------------------------"
    nmcli -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null || true
    echo "------------------------------------"
    echo "[1] Refresh / Scan Wi-Fi"
    echo "[2] Connect to SSID"
    echo "[3] Disconnect Wi-Fi"
    echo "[0] Exit"
    read -rp "moon-wifi > " opt
    case "$opt" in
      1) nmcli device wifi rescan 2>/dev/null || true; sleep 1 ;;
      2)
        read -rp "SSID: " ssid
        read -rsp "Password (leave blank if open): " pass
        echo ""
        if [ -n "$ssid" ]; then
          if [ -n "$pass" ]; then
            nmcli device wifi connect "$ssid" password "$pass" || true
          else
            nmcli device wifi connect "$ssid" || true
          fi
          read -rp "Press Enter to continue..."
        fi
        ;;
      3)
        dev=$(nmcli -t -f DEVICE,TYPE device | awk -F: '$2=="wifi"{print $1; exit}')
        [ -n "$dev" ] && nmcli device disconnect "$dev" || true
        sleep 1
        ;;
      0) exit 0 ;;
    esac
  done
}

wifi_gui() {
  nmcli device wifi rescan 2>/dev/null || true
  LIST=$(nmcli -t -f SSID,SIGNAL,SECURITY device wifi list 2>/dev/null | awk -F: '$1!=""{print $1"|"$2"%|"$3}' | sort -u)
  CHOSEN=$(echo "$LIST" | yad --list \
    --title="Moon Linux 1.0 — Wi-Fi Manager" \
    --width=460 \
    --height=320 \
    --center \
    --button="Connect:0" \
    --button="Cancel:1" \
    --column="SSID":TEXT \
    --column="Signal":TEXT \
    --column="Security":TEXT \
    2>/dev/null | cut -d'|' -f1)

  if [ -n "$CHOSEN" ]; then
    PASS=$(yad --entry \
      --title="Wi-Fi Password" \
      --text="Enter password for <b>$CHOSEN</b> (leave blank if open):" \
      --hide-text \
      --center 2>/dev/null)
    if [ -n "$PASS" ]; then
      nmcli device wifi connect "$CHOSEN" password "$PASS" && yad --info --text="Connected to $CHOSEN" --center || yad --error --text="Failed to connect to $CHOSEN" --center
    else
      nmcli device wifi connect "$CHOSEN" && yad --info --text="Connected to $CHOSEN" --center || yad --error --text="Failed to connect to $CHOSEN" --center
    fi
  fi
}

if [ "$1" = "--gui" ]; then
  wifi_gui
else
  wifi_cli
fi
EOF
chmod +x "$CHROOT/usr/local/bin/moon-wifi"

# ==========================================================
# Boot4 Splash Loader (/root/MoonLinux/boot4)
# Static Image (png/jpg): no animation
# Video or GIF (mp4/gif/webm): loops during boot until ready
# ==========================================================
cat << 'EOF' > "$CHROOT/root/MoonLinux/boot4/loader.conf"
# Moon Linux Boot4 Splash Configuration
# SPLASH_ASSET defaults to /root/MoonLinux/boot4/default.png
# (can point to a .png, .jpg, .jpeg, .gif, or .mp4 file)
SPLASH_ASSET="/root/MoonLinux/boot4/default.png"
SPLASH_HOLD_SECONDS="3"
SPLASH_MAX_SECONDS="25"
MUTE_AUDIO="no"
EOF

cat << 'EOF' > "$CHROOT/root/MoonLinux/boot4/README.txt"
Wallpaper:
  /root/MoonLinux/boot4/wallpaper.png (downloaded from images/wallpaper/default.png)

Splash Asset:
  /root/MoonLinux/boot4/default.png (downloaded from images/splash/default.png, or replaced with .mp4/.gif/.jpg)
  - Static images (png/jpg/jpeg): shown without animation for SPLASH_HOLD_SECONDS.
  - Videos and GIFs (mp4/gif/webm/mkv): looped continuously until system/console startup finishes or SPLASH_MAX_SECONDS expires.
EOF

cat << 'EOF' > "$CHROOT/root/MoonLinux/ui/boot4_player.sh"
#!/usr/bin/env bash

BOOT4_DIR="/root/MoonLinux/boot4"
CONF_FILE="$BOOT4_DIR/loader.conf"
DEFAULT_SPLASH="$BOOT4_DIR/default.png"
BOOT_DONE_FLAG="/run/moonlinux-boot-ready"

SPLASH_ASSET="$DEFAULT_SPLASH"
SPLASH_HOLD_SECONDS="3"
SPLASH_MAX_SECONDS="25"
MUTE_AUDIO="no"

if [ -f "$CONF_FILE" ]; then
  # shellcheck disable=SC1090
  source "$CONF_FILE"
fi

TARGET=""
if [ -n "$SPLASH_ASSET" ] && [ -f "$SPLASH_ASSET" ]; then
  TARGET="$SPLASH_ASSET"
elif [ -f "$DEFAULT_SPLASH" ]; then
  TARGET="$DEFAULT_SPLASH"
else
  TARGET=$(find "$BOOT4_DIR" -maxdepth 1 -type f \( -iname "default.*" -o -iname "*.mp4" -o -iname "*.gif" -o -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) | sort | head -n 1)
fi

if [ -z "$TARGET" ] || [ ! -f "$TARGET" ]; then
  exit 0
fi

MIME_TYPE=$(file -b --mime-type "$TARGET" 2>/dev/null || echo "")
EXT_LOWER=$(echo "${TARGET##*.}" | tr '[:upper:]' '[:lower:]')

is_animated_media() {
  case "$MIME_TYPE" in
    video/*|image/gif) return 0 ;;
  esac
  case "$EXT_LOWER" in
    mp4|webm|mkv|mov|avi|gif) return 0 ;;
  esac
  return 1
}

is_static_image() {
  case "$MIME_TYPE" in
    image/png|image/jpeg|image/webp) return 0 ;;
  esac
  case "$EXT_LOWER" in
    png|jpg|jpeg|webp) return 0 ;;
  esac
  return 1
}

if is_animated_media; then
  MPV_ARGS=(
    --fs
    --no-border
    --ontop
    --loop-file=inf
    --keep-open=no
    --osd-level=0
    --msg-level=all=no
  )
  if [ "$MUTE_AUDIO" = "yes" ]; then
    MPV_ARGS+=(--mute=yes)
  fi

  mpv "${MPV_ARGS[@]}" "$TARGET" >/dev/null 2>&1 &
  MPV_PID=$!

  ELAPSED=0
  while kill -0 "$MPV_PID" 2>/dev/null; do
    if [ -f "$BOOT_DONE_FLAG" ] && [ "$ELAPSED" -ge 2 ]; then
      kill "$MPV_PID" 2>/dev/null || true
      break
    fi
    if [ "$ELAPSED" -ge "$SPLASH_MAX_SECONDS" ]; then
      kill "$MPV_PID" 2>/dev/null || true
      break
    fi
    sleep 1
    ELAPSED=$((ELAPSED + 1))
  done
  wait "$MPV_PID" 2>/dev/null || true
elif is_static_image; then
  feh --fullscreen --borderless --auto-zoom "$TARGET" >/dev/null 2>&1 &
  FEH_PID=$!
  sleep "$SPLASH_HOLD_SECONDS"
  kill "$FEH_PID" 2>/dev/null || true
  wait "$FEH_PID" 2>/dev/null || true
fi
EOF
chmod +x "$CHROOT/root/MoonLinux/ui/boot4_player.sh"

cat << 'EOF' > "$CHROOT/usr/local/bin/moon-boot4"
#!/usr/bin/env bash
exec sudo /root/MoonLinux/ui/boot4_player.sh "$@"
EOF
chmod +x "$CHROOT/usr/local/bin/moon-boot4"

# ==========================================================
# Data Store (/root/MoonLinux/data)
# ==========================================================
cat << EOF > "$CHROOT/root/MoonLinux/data/config.json"
{
  "os_name": "$DISTRO_NAME",
  "codename": "$DISTRO_CODENAME",
  "version": "$DISTRO_VERSION",
  "workspace": "/root/MoonLinux",
  "boot4_dir": "/root/MoonLinux/boot4",
  "data_dir": "/root/MoonLinux/data",
  "tools_dir": "/root/MoonLinux/tools",
  "kernel_dir": "/root/MoonLinux/kernel",
  "theme": "MoonLinux-KDE-Taskbar"
}
EOF

cat << 'EOF' > "$CHROOT/root/MoonLinux/data/notes.db"
# Moon Linux 1.0 (Eclipse) Local Data Store
# Format: TIMESTAMP | CATEGORY | ENTRY
2026-01-01 00:00:00 | SYSTEM | Moon Linux 1.0 (Eclipse) initialized with zero pre-installed bloat.
EOF

# ==========================================================
# Moon Linux Terminal UI + Full System & Kernel Control
# ==========================================================
cat << 'EOF' > "$CHROOT/root/MoonLinux/ui/moon_ui.sh"
#!/usr/bin/env bash

BASE_DIR="/root/MoonLinux"
DATA_FILE="$BASE_DIR/data/notes.db"
TOOLS_DIR="$BASE_DIR/tools"
LOG_FILE="$BASE_DIR/logs/session.log"
BOOT4_DIR="$BASE_DIR/boot4"

CYAN='\033[1;36m'
BLUE='\033[1;34m'
RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
GRAY='\033[0;37m'
NC='\033[0m'

mkdir -p "$BASE_DIR/data" "$TOOLS_DIR" "$BASE_DIR/logs" "$BOOT4_DIR"
touch "$DATA_FILE" "$LOG_FILE"

draw_header() {
    clear
    echo -e "${BLUE}================================================================${NC}"
    echo -e "${CYAN}   __  ___                    __    _                 ${NC}"
    echo -e "${CYAN}  /  |/  /___  ____  ____    / /   (_)___  __  ___  __${NC}"
    echo -e "${CYAN} / /|_/ / __ \/ __ \/ __ \  / /   / / __ \/ / / / |/_/${NC}"
    echo -e "${CYAN}/ /  / / /_/ / /_/ / / / / / /___/ / / / / /_/ />  <  ${NC}"
    echo -e "${CYAN}/_/  /_/\____/\____/_/ /_/ /_____/_/_/ /_/\__,_/_/|_|  ${NC}"
    echo -e "${BLUE}================================================================${NC}"
    echo -e " ${CYAN}OS:${NC} Moon Linux 1.0 (Eclipse)   ${GRAY}Kernel:${NC} $(uname -r)"
    echo -e " ${GRAY}User:${NC} $(whoami)@$(hostname)   ${GRAY}IP:${NC} $(hostname -I | awk '{print $1}')   ${GRAY}Time:${NC} $(date '+%H:%M:%S %Z')"
    echo -e "${BLUE}----------------------------------------------------------------${NC}"
}

store_data() {
    echo ""
    read -rp "Enter Category (e.g., TARGET, SCAN, NOTE): " category
    read -rp "Enter Data / Value to store: " entry
    if [ -n "$entry" ]; then
        timestamp=$(date '+%Y-%m-%d %H:%M:%S')
        echo "$timestamp | ${category^^} | $entry" >> "$DATA_FILE"
        echo "$timestamp - Saved entry under [${category^^}]" >> "$LOG_FILE"
        echo -e "${GREEN}[+] Data saved to $DATA_FILE${NC}"
    else
        echo -e "${RED}[!] Empty entry discarded.${NC}"
    fi
    sleep 1
}

get_data() {
    echo ""
    echo -e "${CYAN}--- Stored Data ($DATA_FILE) ---${NC}"
    if [ -s "$DATA_FILE" ]; then
        cat "$DATA_FILE"
    else
        echo "No records found."
    fi
    echo -e "${CYAN}------------------------------------------------${NC}"
    read -rp "Filter by keyword (or press Enter to return): " query
    if [ -n "$query" ]; then
        echo -e "\n${GREEN}Search Results for '$query':${NC}"
        grep -i "$query" "$DATA_FILE" || echo "No matches."
        echo ""
        read -rp "Press Enter to continue..."
    fi
}

list_and_run_tools() {
    echo ""
    echo -e "${CYAN}--- Custom Tools in $TOOLS_DIR ---${NC}"
    ls -1 "$TOOLS_DIR"
    echo -e "${CYAN}-------------------------------------------${NC}"
    read -rp "Enter script filename to execute (or Enter to cancel): " tool_name
    if [ -n "$tool_name" ] && [ -f "$TOOLS_DIR/$tool_name" ]; then
        chmod +x "$TOOLS_DIR/$tool_name"
        echo -e "${GREEN}[*] Launching $tool_name...${NC}\n"
        "$TOOLS_DIR/$tool_name"
        echo ""
        read -rp "Execution finished. Press Enter to return..."
    elif [ -n "$tool_name" ]; then
        echo -e "${RED}[!] Tool not found in $TOOLS_DIR${NC}"
        sleep 1
    fi
}

system_full_control() {
    while true; do
        draw_header
        echo -e " ${YELLOW}=== SYSTEM & KERNEL FULL CONTROL (ROOT) ===${NC}"
        echo -e "  ${CYAN}[1]${NC} Wi-Fi Manager (CLI)      (Scan & connect Wi-Fi via moon-wifi)"
        echo -e "  ${CYAN}[2]${NC} Wi-Fi Manager (GUI)      (Graphical Wi-Fi dialog)"
        echo -e "  ${CYAN}[3]${NC} Kernel Info & Tuning     (Inspect kernel params & modules)"
        echo -e "  ${CYAN}[4]${NC} Systemd Service Control  (Start / Stop / Restart services)"
        echo -e "  ${CYAN}[5]${NC} Live Process Monitor     (Launch htop task manager)"
        echo -e "  ${CYAN}[6]${NC} Lock Screen              (Return to Moon Linux Login Page)"
        echo -e "  ${YELLOW}[7]${NC} Reboot System"
        echo -e "  ${RED}[8]${NC} Shutdown System"
        echo -e "  ${GRAY}[0]${NC} Back to Main Menu"
        echo -e "${BLUE}----------------------------------------------------------------${NC}"
        read -rp "root@moon-control > " sys_choice

        case "$sys_choice" in
            1) moon-wifi ;;
            2) moon-wifi --gui ;;
            3)
                echo ""
                moon-kernel
                echo ""
                read -rp "Reload /etc/sysctl.d/99-moon-kernel.conf? [y/N]: " reload_k
                if [[ "$reload_k" =~ ^[Yy]$ ]]; then
                    sysctl -p /etc/sysctl.d/99-moon-kernel.conf
                fi
                read -rp "Press Enter to continue..."
                ;;
            4)
                echo ""
                systemctl list-units --type=service --state=running --no-pager | head -n 20
                echo ""
                read -rp "Service name (e.g., ssh, NetworkManager): " svc
                if [ -n "$svc" ]; then
                    read -rp "Action [start|stop|restart|status]: " act
                    systemctl "$act" "$svc" --no-pager || true
                    read -rp "Press Enter to continue..."
                fi
                ;;
            5) htop ;;
            6) dm-tool switch-to-greeter 2>/dev/null || loginctl lock-session ;;
            7) reboot ;;
            8) poweroff ;;
            0) break ;;
            *) echo -e "${RED}[!] Invalid option${NC}"; sleep 1 ;;
        esac
    done
}

if [ "$1" = "--sysmenu" ]; then
  system_full_control
  exit 0
fi

while true; do
    draw_header
    echo -e "  ${CYAN}[1]${NC} Store Data          (Save target/scan notes to /root/MoonLinux/data)"
    echo -e "  ${CYAN}[2]${NC} Get / Query Data    (View or search stored records)"
    echo -e "  ${CYAN}[3]${NC} Custom Tools        (List & run scripts in /root/MoonLinux/tools)"
    echo -e "  ${CYAN}[4]${NC} Open Root Shell     (Drop into /root/MoonLinux bash terminal)"
    echo -e "  ${CYAN}[5]${NC} System & OS Fetch   (fastfetch / neofetch, OS version & clock)"
    echo -e "  ${CYAN}[6]${NC} Boot4 Splash Loader (Run /root/MoonLinux/boot4 splash asset)"
    echo -e "  ${CYAN}[7]${NC} Launch Firefox ESR  (Open Firefox browser window)"
    echo -e "  ${CYAN}[8]${NC} New Terminal Window (Open a separate lxterminal window)"
    echo -e "  ${YELLOW}[9]${NC} System Full Control (Wi-Fi Manager, Kernel, Services & Power)"
    echo -e "  ${RED}[0]${NC} Exit App"
    echo -e "${BLUE}----------------------------------------------------------------${NC}"
    read -rp "moon@linux > " choice

    case "$choice" in
        1) store_data ;;
        2) get_data ;;
        3) list_and_run_tools ;;
        4) cd "$BASE_DIR" && bash ;;
        5)
            echo ""
            fastfetch 2>/dev/null || neofetch 2>/dev/null || true
            echo ""
            cat /etc/os-release
            echo ""
            read -rp "Press Enter to continue..."
            ;;
        6)
            /root/MoonLinux/ui/boot4_player.sh
            ;;
        7)
            DISPLAY=:0 setsid firefox-esr >/dev/null 2>&1 < /dev/null &
            echo -e "${GREEN}[*] Launching Firefox ESR...${NC}"
            sleep 1
            ;;
        8)
            DISPLAY=:0 setsid lxterminal >/dev/null 2>&1 < /dev/null &
            echo -e "${GREEN}[*] Opening new terminal window...${NC}"
            sleep 1
            ;;
        9)
            system_full_control
            ;;
        0) exit 0 ;;
        *) echo -e "${RED}[!] Invalid option${NC}"; sleep 1 ;;
    esac
done
EOF
chmod +x "$CHROOT/root/MoonLinux/ui/moon_ui.sh"

cat << 'EOF' > "$CHROOT/root/MoonLinux/tools/sample_recon.sh"
#!/usr/bin/env bash
echo "[*] Moon Linux 1.0 (Eclipse) — Sample Recon Script"
ip -brief addr
EOF
chmod +x "$CHROOT/root/MoonLinux/tools/sample_recon.sh"

cat << 'EOF' > "$CHROOT/usr/local/bin/moon-app"
#!/usr/bin/env bash
exec sudo /root/MoonLinux/ui/moon_ui.sh "$@"
EOF
chmod +x "$CHROOT/usr/local/bin/moon-app"

cat << 'EOF' > "$CHROOT/usr/share/applications/moon-linux-app.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Moon Linux Console
Comment=Custom Moon Linux Data Store & Toolkit UI
Exec=lxterminal --title="Moon Linux Console" -e "moon-app"
Icon=utilities-terminal
Terminal=false
Categories=System;Security;Utility;
EOF
chmod +x "$CHROOT/usr/share/applications/moon-linux-app.desktop"

cat << 'EOF' > "$CHROOT/usr/share/applications/moon-firefox.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=Firefox ESR
Comment=Web Browser on Moon Linux
Exec=firefox-esr
Icon=firefox-esr
Terminal=false
Categories=Network;WebBrowser;
EOF
chmod +x "$CHROOT/usr/share/applications/moon-firefox.desktop"

cp "$CHROOT/usr/share/applications/moon-linux-app.desktop" "$CHROOT/etc/skel/Desktop/"
cp "$CHROOT/usr/share/applications/moon-firefox.desktop" "$CHROOT/etc/skel/Desktop/"

cat << 'EOF' > "$CHROOT/etc/skel/.config/openbox/autostart"
rm -f /run/moonlinux-boot-ready

picom --config ~/.config/picom/picom.conf &

if [ -f /root/MoonLinux/boot4/wallpaper.png ]; then
  feh --bg-fill /root/MoonLinux/boot4/wallpaper.png &
elif [ -f /usr/share/backgrounds/moon-wallpaper.png ]; then
  feh --bg-fill /usr/share/backgrounds/moon-wallpaper.png &
else
  xsetroot -solid "#0b0f19" &
fi

tint2 &

# Start splash loader in background; animated video/GIF loops until /run/moonlinux-boot-ready is created
/root/MoonLinux/ui/boot4_player.sh &

# Launch console & mark boot/UI ready so any looping video/GIF splash exits smoothly
lxterminal --title="Moon Linux Console" --geometry=96x30 -e "moon-app" &
sleep 3
touch /run/moonlinux-boot-ready
EOF

# ==========================================================
# Chroot Hooks: Accounts, Online Assets & MoonLinux_KDE_Taskbar
# ==========================================================
mkdir -p config/hooks/live

cat << 'EOF' > config/hooks/live/01-moon-accounts.hook.chroot
#!/bin/bash
set -e

echo "root:moon" | chpasswd

if id "moon" &>/dev/null; then
  echo "moon:live" | chpasswd
  usermod -aG sudo,netdev,adm,video,audio moon || true
fi

mkdir -p /root/.config/openbox /root/.config/tint2 /root/.config/picom /root/.config/fastfetch /root/.config/gtk-3.0 /root/Desktop
cp -r /etc/skel/.config/* /root/.config/ 2>/dev/null || true
cp -r /etc/skel/Desktop/* /root/Desktop/ 2>/dev/null || true

sysctl --system || true

systemctl enable NetworkManager || true
systemctl enable systemd-timesyncd || true
systemctl enable lightdm || true
EOF
chmod +x config/hooks/live/01-moon-accounts.hook.chroot

cat << EOF > config/hooks/live/02-moon-online-assets.hook.chroot
#!/bin/bash
set -e

mkdir -p /root/MoonLinux/boot4 /usr/share/backgrounds
WALL_OUT="/root/MoonLinux/boot4/wallpaper.png"
SPLASH_OUT="/root/MoonLinux/boot4/default.png"
SYS_WALL="/usr/share/backgrounds/moon-wallpaper.png"

echo "[*] Fetching Moon Linux wallpaper from ${WALLPAPER_URL}..."
if curl -fsSL --max-time 25 "${WALLPAPER_URL}" -o "\${WALL_OUT}" && [ -s "\${WALL_OUT}" ]; then
  cp "\${WALL_OUT}" "\${SYS_WALL}"
  echo "[+] Wallpaper saved to \${WALL_OUT}"
else
  echo "[!] Remote wallpaper unavailable; generating fallback image."
  python3 - << 'PYEOF'
import struct, zlib
w, h = 1280, 720
raw = bytearray()
for y in range(h):
    raw.append(0)
    r = 11
    g = min(255, 18 + (y * 35 // h))
    b = min(255, 32 + (y * 75 // h))
    for _ in range(w):
        raw.extend((r, g, b))
def chunk(tag, data):
    return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack("!IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
with open("/usr/share/backgrounds/moon-wallpaper.png", "wb") as f:
    f.write(png)
PYEOF
  cp "\${SYS_WALL}" "\${WALL_OUT}"
fi

echo "[*] Fetching Moon Linux splash asset from ${SPLASH_URL}..."
if curl -fsSL --max-time 25 "${SPLASH_URL}" -o "\${SPLASH_OUT}" && [ -s "\${SPLASH_OUT}" ]; then
  echo "[+] Splash asset saved to \${SPLASH_OUT}"
else
  echo "[!] Remote splash unavailable; copying fallback image."
  cp "\${WALL_OUT}" "\${SPLASH_OUT}"
fi
EOF
chmod +x config/hooks/live/02-moon-online-assets.hook.chroot

cat << EOF > config/hooks/live/03-moon-kde-ui.hook.chroot
#!/bin/bash
set -e

UI_DIR="/root/MoonLinux/ui/kde_taskbar"
mkdir -p "\$UI_DIR"

echo "[*] Fetching MoonLinux.colors from ${COLORS_URL}..."
if curl -fsSL --max-time 25 "${COLORS_URL}" -o "\$UI_DIR/MoonLinux.colors" && [ -s "\$UI_DIR/MoonLinux.colors" ]; then
  echo "[+] Saved \$UI_DIR/MoonLinux.colors"
else
  cat << 'COLORS_EOF' > "\$UI_DIR/MoonLinux.colors"
[ColorEffects:Disabled]
Color=#0f172a
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=#162033
ColorAmount=0.05
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
IntensityAmount=0
IntensityEffect=0

[Colors:Button]
BackgroundAlternate=#1e293b
BackgroundNormal=#141e30
DecorationFocus=#38bdf8
DecorationHover=#2563eb
ForegroundActive=#38bdf8
ForegroundInactive=#94a3b8
ForegroundLink=#38bdf8
ForegroundNegative=#ef4444
ForegroundNeutral=#eab308
ForegroundNormal=#e2e8f0
ForegroundPositive=#22c55e
ForegroundVisited=#a855f7

[Colors:View]
BackgroundAlternate=#111827
BackgroundNormal=#0b0f19
DecorationFocus=#38bdf8
DecorationHover=#2563eb
ForegroundActive=#38bdf8
ForegroundInactive=#94a3b8
ForegroundLink=#38bdf8
ForegroundNegative=#ef4444
ForegroundNeutral=#eab308
ForegroundNormal=#f1f5f9
ForegroundPositive=#22c55e
ForegroundVisited=#a855f7

[Colors:Window]
BackgroundAlternate=#162033
BackgroundNormal=#0f172a
DecorationFocus=#38bdf8
DecorationHover=#2563eb
ForegroundActive=#38bdf8
ForegroundInactive=#94a3b8
ForegroundLink=#38bdf8
ForegroundNegative=#ef4444
ForegroundNeutral=#eab308
ForegroundNormal=#f8fafc
ForegroundPositive=#22c55e
ForegroundVisited=#a855f7

[General]
ColorScheme=MoonLinux
Name=MoonLinux
shadeSortColumn=true

[WM]
activeBackground=#162033
activeBlend=#38bdf8
activeForeground=#38bdf8
inactiveBackground=#0f172a
inactiveBlend=#1e293b
inactiveForeground=#64748b
COLORS_EOF
fi

echo "[*] Fetching MoonLinux_KDE_Taskbar install.sh from ${GUI_INSTALLER_URL}..."
if curl -fsSL --max-time 25 "${GUI_INSTALLER_URL}" -o "\$UI_DIR/install.sh" && [ -s "\$UI_DIR/install.sh" ]; then
  chmod +x "\$UI_DIR/install.sh"
  echo "[*] Running MoonLinux_KDE_Taskbar/install.sh..."
  (cd "\$UI_DIR" && bash ./install.sh) || echo "[!] install.sh exited non-zero; continuing build."
else
  echo "[!] Remote install.sh unavailable; wrote fallback placeholder at \$UI_DIR/install.sh"
  cat << 'INST_EOF' > "\$UI_DIR/install.sh"
#!/usr/bin/env bash
set -e
echo "[*] MoonLinux KDE Taskbar UI helper initialized with MoonLinux.colors"
INST_EOF
  chmod +x "\$UI_DIR/install.sh"
fi
EOF
chmod +x config/hooks/live/03-moon-kde-ui.hook.chroot

echo "[*] Compiling $DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) ISO..."
lb build

if [ -f "live-image-$ARCH.hybrid.iso" ]; then
  mv "live-image-$ARCH.hybrid.iso" "$BUILD_DIR/${ISO_SLUG}-${ARCH}.iso"
  echo "[+] SUCCESS! Moon Linux ISO created at:"
  echo "    $BUILD_DIR/${ISO_SLUG}-${ARCH}.iso"
else
  echo "[!] Build failed. Check $BUILD_DIR/build.log for details."
  exit 1
fi
