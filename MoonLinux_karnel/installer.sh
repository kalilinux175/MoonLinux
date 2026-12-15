#!/usr/bin/env bash

# ==========================================================
# Moon Linux 1.0 (Eclipse) — Arch Linux (archiso) Builder
# ==========================================================

set -e

DISTRO_NAME="Moon Linux"
DISTRO_CODENAME="Eclipse"
DISTRO_VERSION="1.0.0"
ISO_NAME="Moon-Linux-1.0"
ISO_LABEL="MOON_LINUX_10"
HOSTNAME="moon-linux"
TIMEZONE="Asia/Manila"
ARCH="x86_64"

WORK_ROOT="$HOME/moon_arch_iso"
PROFILE_DIR="$WORK_ROOT/profile"
WORK_DIR="$WORK_ROOT/work"
OUT_DIR="$WORK_ROOT/out"

REPO_RAW_BASE="https://raw.githubusercontent.com/kalilinux175/MoonLinux/main/MoonLinux_karnel"
WALLPAPER_URL="${REPO_RAW_BASE}/images/wallpaper/default.png"
SPLASH_URL="${REPO_RAW_BASE}/images/splash/default.png"
GUI_INSTALLER_URL="${REPO_RAW_BASE}/GUI/MoonLinux_KDE_Taskbar/install.sh"
COLORS_URL="${REPO_RAW_BASE}/GUI/MoonLinux_KDE_Taskbar/colors/MoonLinux.colors"

if [ "$EUID" -ne 0 ]; then
  echo "[!] Run as root on Arch Linux: sudo ./build_moon_arch.sh"
  exit 1
fi

echo "[*] Installing archiso and build tools via pacman..."
pacman -Syu --needed --noconfirm archiso git curl file base-devel

echo "[*] Creating clean archiso workspace at $WORK_ROOT..."
rm -rf "$PROFILE_DIR" "$WORK_DIR"
mkdir -p "$PROFILE_DIR" "$WORK_DIR" "$OUT_DIR"

# Start from archiso's releng baseline profile
cp -r /usr/share/archiso/configs/releng/* "$PROFILE_DIR/"

# Remove default archiso installer motd/autologin if present so LightDM + Moon Console take over
rm -f "$PROFILE_DIR/airootfs/etc/systemd/system/getty@tty1.service.d/autologin.conf" 2>/dev/null || true

echo "[*] Configuring profiledef.sh for $DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME)..."
cat << EOF > "$PROFILE_DIR/profiledef.sh"
#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="$ISO_NAME"
iso_label="$ISO_LABEL"
iso_publisher="Moon Linux <https://github.com/kalilinux175/MoonLinux>"
iso_application="$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) Live/Rescue ISO"
iso_version="$DISTRO_VERSION"
install_dir="moonlinux"
buildmodes=('iso')
bootmodes=('bios.syslinux.mbr' 'bios.syslinux.eltorito' 'uefi-x64.systemd-boot.esp' 'uefi-x64.systemd-boot.eltorito')
arch="$ARCH"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'xz' '-Xbcj' 'x86' '-b' '1M' '-Xdict-size' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:0400"
  ["/etc/gshadow"]="0:0:0400"
  ["/etc/sudoers.d/moon-nopasswd"]="0:0:0440"
  ["/root"]="0:0:0750"
  ["/root/MoonLinux"]="0:0:0750"
  ["/root/MoonLinux/ui/moon_ui.sh"]="0:0:0755"
  ["/root/MoonLinux/ui/boot4_player.sh"]="0:0:0755"
  ["/root/MoonLinux/tools/sample_recon.sh"]="0:0:0755"
  ["/usr/local/bin/moon-app"]="0:0:0755"
  ["/usr/local/bin/moon-boot4"]="0:0:0755"
  ["/usr/local/bin/moon-wifi"]="0:0:0755"
  ["/usr/local/bin/moon-start"]="0:0:0755"
  ["/usr/local/bin/moon-kernel"]="0:0:0755"
)
EOF

echo "[*] Writing packages.x86_64..."
cat << 'EOF' > "$PROFILE_DIR/packages.x86_64"
base
linux
linux-headers
linux-firmware
networkmanager
wireless_tools
wpa_supplicant
net-tools
iproute2
curl
wget
git
ca-certificates
openssh
tmux
nano
jq
tzdata
htop
pciutils
usbutils
kmod
file
sudo

neofetch
fastfetch
firefox
mpv
python
python-pip

xorg-server
xorg-xinit
xorg-xsetroot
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
arc-gtk-theme
papirus-icon-theme
noto-fonts
EOF

echo "[*] Populating airootfs directories and /root/MoonLinux..."
AIROOTFS="$PROFILE_DIR/airootfs"

mkdir -p "$AIROOTFS/root/MoonLinux/boot4"
mkdir -p "$AIROOTFS/root/MoonLinux/data"
mkdir -p "$AIROOTFS/root/MoonLinux/tools"
mkdir -p "$AIROOTFS/root/MoonLinux/ui/kde_taskbar"
mkdir -p "$AIROOTFS/root/MoonLinux/logs"
mkdir -p "$AIROOTFS/root/MoonLinux/kernel"
mkdir -p "$AIROOTFS/usr/local/bin"
mkdir -p "$AIROOTFS/usr/share/applications"
mkdir -p "$AIROOTFS/usr/share/backgrounds"
mkdir -p "$AIROOTFS/usr/share/themes/MoonDark/openbox-3"
mkdir -p "$AIROOTFS/etc/skel/.config/openbox"
mkdir -p "$AIROOTFS/etc/skel/.config/tint2"
mkdir -p "$AIROOTFS/etc/skel/.config/picom"
mkdir -p "$AIROOTFS/etc/skel/.config/fastfetch"
mkdir -p "$AIROOTFS/etc/skel/.config/gtk-3.0"
mkdir -p "$AIROOTFS/etc/skel/Desktop"
mkdir -p "$AIROOTFS/etc/sudoers.d"
mkdir -p "$AIROOTFS/etc/lightdm"
mkdir -p "$AIROOTFS/etc/sysctl.d"

echo "$HOSTNAME" > "$AIROOTFS/etc/hostname"
echo "moon ALL=(ALL:ALL) NOPASSWD: ALL" > "$AIROOTFS/etc/sudoers.d/moon-nopasswd"

# OS Version & Branding
cat << EOF > "$AIROOTFS/etc/os-release"
NAME="$DISTRO_NAME"
PRETTY_NAME="$DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME)"
ID=moonlinux
ID_LIKE=arch
BUILD_ID=$DISTRO_VERSION
VERSION_CODENAME=$DISTRO_CODENAME
HOME_URL="https://github.com/kalilinux175/MoonLinux"
EOF

cat << EOF > "$AIROOTFS/etc/motd"

   __  ___                    __    _                 
  /  |/  /___  ____  ____    / /   (_)___  __  ___  __
 / /|_/ / __ \/ __ \/ __ \  / /   / / __ \/ / / / |/_/
/ /  / / /_/ / /_/ / / / / / /___/ / / / / /_/ />  <  
/_/  /_/\____/\____/_/ /_/ /_____/_/_/ /_/\__,_/_/|_|  
                                                       
  $DISTRO_NAME $DISTRO_VERSION "$DISTRO_CODENAME" | Arch Base
  Workspace: /root/MoonLinux | Boot4: /root/MoonLinux/boot4
  Login: root / moon  OR  moon / live | Run: moon-app

EOF

cat << 'EOF' > "$AIROOTFS/etc/skel/.config/fastfetch/config.jsonc"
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

# Custom Kernel Tuning
cat << 'EOF' > "$AIROOTFS/etc/sysctl.d/99-moon-kernel.conf"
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
cp "$AIROOTFS/etc/sysctl.d/99-moon-kernel.conf" "$AIROOTFS/root/MoonLinux/kernel/moon-kernel.conf"

cat << 'EOF' > "$AIROOTFS/usr/local/bin/moon-kernel"
#!/usr/bin/env bash
echo "=== Moon Linux 1.0 (Eclipse) — Kernel Control ==="
echo "Kernel Release : $(uname -r)"
echo "Kernel Version : $(uname -v)"
echo "Architecture   : $(uname -m)"
echo "Cmdline        : $(cat /proc/cmdline)"
echo "--------------------------------------------------"
sysctl vm.swappiness net.ipv4.ip_forward net.ipv4.tcp_congestion_control kernel.sysrq 2>/dev/null || true
EOF

# Pre-download wallpaper & splash from MoonLinux repo
WALL_OUT="$AIROOTFS/root/MoonLinux/boot4/wallpaper.png"
SPLASH_OUT="$AIROOTFS/root/MoonLinux/boot4/default.png"
SYS_WALL="$AIROOTFS/usr/share/backgrounds/moon-wallpaper.png"

echo "[*] Downloading wallpaper from ${WALLPAPER_URL}..."
if curl -fsSL --max-time 25 "$WALLPAPER_URL" -o "$WALL_OUT" && [ -s "$WALL_OUT" ]; then
  cp "$WALL_OUT" "$SYS_WALL"
else
  python3 - << 'PYEOF'
import struct, zlib
w, h = 1280, 720
raw = bytearray()
for y in range(h):
    raw.append(0)
    for _ in range(w):
        raw.extend((11, min(255, 18 + (y * 35 // h)), min(255, 32 + (y * 75 // h))))
def chunk(tag, data):
    return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", zlib.crc32(tag + data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack("!IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")
with open("/tmp/moon_fallback.png", "wb") as f:
    f.write(png)
PYEOF
  cp /tmp/moon_fallback.png "$WALL_OUT"
  cp /tmp/moon_fallback.png "$SYS_WALL"
fi

echo "[*] Downloading splash asset from ${SPLASH_URL}..."
if ! curl -fsSL --max-time 25 "$SPLASH_URL" -o "$SPLASH_OUT" || [ ! -s "$SPLASH_OUT" ]; then
  cp "$WALL_OUT" "$SPLASH_OUT"
fi

# Download MoonLinux.colors and KDE Taskbar install.sh
UI_DIR="$AIROOTFS/root/MoonLinux/ui/kde_taskbar"
echo "[*] Downloading MoonLinux.colors and install.sh..."
if ! curl -fsSL --max-time 25 "$COLORS_URL" -o "$UI_DIR/MoonLinux.colors" || [ ! -s "$UI_DIR/MoonLinux.colors" ]; then
  cat << 'EOF' > "$UI_DIR/MoonLinux.colors"
[General]
ColorScheme=MoonLinux
Name=MoonLinux
EOF
fi

if ! curl -fsSL --max-time 25 "$GUI_INSTALLER_URL" -o "$UI_DIR/install.sh" || [ ! -s "$UI_DIR/install.sh" ]; then
  cat << 'EOF' > "$UI_DIR/install.sh"
#!/usr/bin/env bash
echo "[*] MoonLinux KDE Taskbar UI initialized."
EOF
fi
chmod +x "$UI_DIR/install.sh"

# Boot4 splash runner (no animation for png/jpg; loops video/gif during boot)
cat << 'EOF' > "$AIROOTFS/root/MoonLinux/boot4/loader.conf"
SPLASH_ASSET="/root/MoonLinux/boot4/default.png"
SPLASH_HOLD_SECONDS="3"
SPLASH_MAX_SECONDS="25"
MUTE_AUDIO="no"
EOF

cat << 'EOF' > "$AIROOTFS/root/MoonLinux/ui/boot4_player.sh"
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

[ -z "$TARGET" ] || [ ! -f "$TARGET" ] && exit 0

MIME_TYPE=$(file -b --mime-type "$TARGET" 2>/dev/null || echo "")
EXT_LOWER=$(echo "${TARGET##*.}" | tr '[:upper:]' '[:lower:]')

is_animated_media() {
  case "$MIME_TYPE" in video/*|image/gif) return 0 ;; esac
  case "$EXT_LOWER" in mp4|webm|mkv|mov|avi|gif) return 0 ;; esac
  return 1
}

is_static_image() {
  case "$MIME_TYPE" in image/png|image/jpeg|image/webp) return 0 ;; esac
  case "$EXT_LOWER" in png|jpg|jpeg|webp) return 0 ;; esac
  return 1
}

if is_animated_media; then
  MPV_ARGS=(--fs --no-border --ontop --loop-file=inf --keep-open=no --osd-level=0 --msg-level=all=no)
  [ "$MUTE_AUDIO" = "yes" ] && MPV_ARGS+=(--mute=yes)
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

# Data store & Moon UI
cat << EOF > "$AIROOTFS/root/MoonLinux/data/config.json"
{
  "os_name": "$DISTRO_NAME",
  "codename": "$DISTRO_CODENAME",
  "version": "$DISTRO_VERSION",
  "workspace": "/root/MoonLinux",
  "boot4_dir": "/root/MoonLinux/boot4",
  "data_dir": "/root/MoonLinux/data",
  "tools_dir": "/root/MoonLinux/tools",
  "kernel_dir": "/root/MoonLinux/kernel"
}
EOF

cat << 'EOF' > "$AIROOTFS/root/MoonLinux/data/notes.db"
# Moon Linux 1.0 (Eclipse) Local Data Store
2026-01-01 00:00:00 | SYSTEM | Moon Linux 1.0 (Eclipse) initialized on Arch base.
EOF

cat << 'EOF' > "$AIROOTFS/usr/local/bin/moon-wifi"
#!/usr/bin/env bash
wifi_cli() {
  while true; do
    clear
    echo "=== Moon Linux Wi-Fi Manager ==="
    nmcli device status
    echo "--------------------------------"
    nmcli -f IN-USE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null || true
    echo "--------------------------------"
    echo "[1] Scan Wi-Fi  [2] Connect SSID  [3] Disconnect  [0] Exit"
    read -rp "moon-wifi > " opt
    case "$opt" in
      1) nmcli device wifi rescan 2>/dev/null || true; sleep 1 ;;
      2)
        read -rp "SSID: " ssid
        read -rsp "Password: " pass
        echo ""
        [ -n "$ssid" ] && { [ -n "$pass" ] && nmcli device wifi connect "$ssid" password "$pass" || nmcli device wifi connect "$ssid"; read -rp "Press Enter..."; }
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
  CHOSEN=$(echo "$LIST" | yad --list --title="Moon Linux Wi-Fi Manager" --width=460 --height=320 --center --button="Connect:0" --button="Cancel:1" --column="SSID":TEXT --column="Signal":TEXT --column="Security":TEXT 2>/dev/null | cut -d'|' -f1)
  if [ -n "$CHOSEN" ]; then
    PASS=$(yad --entry --title="Wi-Fi Password" --text="Password for <b>$CHOSEN</b>:" --hide-text --center 2>/dev/null)
    [ -n "$PASS" ] && nmcli device wifi connect "$CHOSEN" password "$PASS" || nmcli device wifi connect "$CHOSEN"
  fi
}
[ "$1" = "--gui" ] && wifi_gui || wifi_cli
EOF

cat << 'EOF' > "$AIROOTFS/usr/local/bin/moon-start"
#!/usr/bin/env bash
ACTION=$(yad --list --title="Moon Linux 1.0 (Eclipse) — Start" --width=420 --height=380 --center --button="Open:0" --button="Close:1" --column="App":TEXT --column="Description":TEXT \
  "Moon Console" "Terminal UI, Data Store & Full System Control" \
  "Wi-Fi Manager" "Scan & connect wireless networks" \
  "System & Kernel Info" "Run fastfetch, neofetch & moon-kernel" \
  "Firefox" "Open Firefox browser" \
  "Terminal" "Open bash terminal" \
  "Boot4 Splash" "Run /root/MoonLinux/boot4 splash asset" \
  "Lock / Power" "Lock screen, reboot, or shut down" \
  2>/dev/null | cut -d'|' -f1)
case "$ACTION" in
  "Moon Console") lxterminal --title="Moon Linux Console" --geometry=96x30 -e "moon-app" & ;;
  "Wi-Fi Manager") moon-wifi --gui & ;;
  "System & Kernel Info") lxterminal --title="Moon Linux System Info" -e "bash -c 'fastfetch 2>/dev/null || neofetch; echo \"\"; moon-kernel; read -rp \"Press Enter...\"'" & ;;
  "Firefox") firefox & ;;
  "Terminal") lxterminal & ;;
  "Boot4 Splash") moon-boot4 & ;;
  "Lock / Power") moon-app --sysmenu & ;;
esac
EOF

cat << 'EOF' > "$AIROOTFS/root/MoonLinux/ui/moon_ui.sh"
#!/usr/bin/env bash
BASE_DIR="/root/MoonLinux"
DATA_FILE="$BASE_DIR/data/notes.db"
TOOLS_DIR="$BASE_DIR/tools"
LOG_FILE="$BASE_DIR/logs/session.log"
BOOT4_DIR="$BASE_DIR/boot4"
mkdir -p "$BASE_DIR/data" "$TOOLS_DIR" "$BASE_DIR/logs" "$BOOT4_DIR"
touch "$DATA_FILE" "$LOG_FILE"

draw_header() {
  clear
  echo "================================================================"
  echo "  Moon Linux 1.0.0 (Eclipse) | Kernel: $(uname -r)"
  echo "  User: $(whoami)@$(hostname) | IP: $(hostname -I | awk '{print $1}') | Time: $(date '+%H:%M:%S %Z')"
  echo "================================================================"
}

system_full_control() {
  while true; do
    draw_header
    echo "=== SYSTEM & KERNEL FULL CONTROL ==="
    echo "[1] Wi-Fi Manager (CLI)    [2] Wi-Fi Manager (GUI)"
    echo "[3] Kernel Info & Tuning   [4] Systemd Service Control"
    echo "[5] Live Process Monitor   [6] Lock Screen"
    echo "[7] Reboot                 [8] Shutdown"
    echo "[0] Back"
    read -rp "moon-control > " sc
    case "$sc" in
      1) moon-wifi ;;
      2) moon-wifi --gui ;;
      3) moon-kernel; read -rp "Press Enter..." ;;
      4) systemctl list-units --type=service --state=running --no-pager | head -n 20; read -rp "Service: " s; [ -n "$s" ] && { read -rp "Action [start|stop|restart|status]: " a; systemctl "$a" "$s" --no-pager || true; read -rp "Press Enter..."; } ;;
      5) htop ;;
      6) dm-tool switch-to-greeter 2>/dev/null || loginctl lock-session ;;
      7) reboot ;;
      8) poweroff ;;
      0) break ;;
    esac
  done
}

[ "$1" = "--sysmenu" ] && { system_full_control; exit 0; }

while true; do
  draw_header
  echo "[1] Store Data (/root/MoonLinux/data)"
  echo "[2] Get / Search Data"
  echo "[3] Custom Tools (/root/MoonLinux/tools)"
  echo "[4] Open Root Shell in /root/MoonLinux"
  echo "[5] System & OS Fetch (fastfetch / neofetch)"
  echo "[6] Boot4 Splash Loader"
  echo "[7] Launch Firefox"
  echo "[8] New Terminal Window"
  echo "[9] System Full Control"
  echo "[0] Exit"
  read -rp "moon@linux > " ch
  case "$ch" in
    1)
      read -rp "Category: " catg
      read -rp "Entry: " val
      [ -n "$val" ] && { echo "$(date '+%Y-%m-%d %H:%M:%S') | ${catg^^} | $val" >> "$DATA_FILE"; echo "[+] Saved."; sleep 1; }
      ;;
    2)
      cat "$DATA_FILE"
      read -rp "Filter keyword (or Enter): " q
      [ -n "$q" ] && { grep -i "$q" "$DATA_FILE" || echo "No matches."; read -rp "Press Enter..."; }
      ;;
    3)
      ls -1 "$TOOLS_DIR"
      read -rp "Run tool filename (or Enter): " tn
      [ -n "$tn" ] && [ -f "$TOOLS_DIR/$tn" ] && { chmod +x "$TOOLS_DIR/$tn"; "$TOOLS_DIR/$tn"; read -rp "Press Enter..."; }
      ;;
    4) cd "$BASE_DIR" && bash ;;
    5) fastfetch 2>/dev/null || neofetch 2>/dev/null || true; read -rp "Press Enter..." ;;
    6) /root/MoonLinux/ui/boot4_player.sh ;;
    7) DISPLAY=:0 setsid firefox >/dev/null 2>&1 < /dev/null & ;;
    8) DISPLAY=:0 setsid lxterminal >/dev/null 2>&1 < /dev/null & ;;
    9) system_full_control ;;
    0) exit 0 ;;
  esac
done
EOF

cat << 'EOF' > "$AIROOTFS/root/MoonLinux/tools/sample_recon.sh"
#!/usr/bin/env bash
ip -brief addr
EOF

cat << 'EOF' > "$AIROOTFS/usr/local/bin/moon-app"
#!/usr/bin/env bash
exec sudo /root/MoonLinux/ui/moon_ui.sh "$@"
EOF

cat << 'EOF' > "$AIROOTFS/usr/local/bin/moon-boot4"
#!/usr/bin/env bash
exec sudo /root/MoonLinux/ui/boot4_player.sh "$@"
EOF

# Desktop entries, LightDM, Picom, Tint2, Openbox autostart
cat << 'EOF' > "$AIROOTFS/usr/share/applications/moon-start.desktop"
[Desktop Entry]
Type=Application
Name=Start
Exec=moon-start
Icon=start-here
Terminal=false
EOF

cat << 'EOF' > "$AIROOTFS/usr/share/applications/moon-console.desktop"
[Desktop Entry]
Type=Application
Name=Moon Linux Console
Exec=lxterminal --title="Moon Linux Console" -e "moon-app"
Icon=utilities-terminal
Terminal=false
EOF

cat << 'EOF' > "$AIROOTFS/usr/share/applications/moon-firefox.desktop"
[Desktop Entry]
Type=Application
Name=Firefox
Exec=firefox
Icon=firefox
Terminal=false
EOF

cp "$AIROOTFS/usr/share/applications/moon-console.desktop" "$AIROOTFS/etc/skel/Desktop/"
cp "$AIROOTFS/usr/share/applications/moon-firefox.desktop" "$AIROOTFS/etc/skel/Desktop/"

cat << 'EOF' > "$AIROOTFS/etc/lightdm/lightdm.conf"
[Seat:*]
greeter-session=lightdm-gtk-greeter
greeter-hide-users=false
greeter-show-manual-login=true
allow-guest=false
user-session=openbox
EOF

cat << 'EOF' > "$AIROOTFS/etc/lightdm/lightdm-gtk-greeter.conf"
[greeter]
background=#0b0f19
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=Noto Sans Bold 11
show-clock=true
clock-format=%Y-%m-%d  %H:%M:%S
EOF

cat << 'EOF' > "$AIROOTFS/etc/skel/.config/gtk-3.0/settings.ini"
[Settings]
gtk-theme-name=Arc-Dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Noto Sans 10
gtk-application-prefer-dark-theme=1
EOF

cat << 'EOF' > "$AIROOTFS/etc/skel/.config/picom/picom.conf"
backend = "xrender";
vsync = true;
fading = true;
fade-in-step = 0.06;
fade-out-step = 0.06;
fade-delta = 8;
corner-radius = 8;
EOF

cat << 'EOF' > "$AIROOTFS/etc/skel/.config/tint2/tint2rc"
rounded = 4
border_width = 1
background_color = #0f172a 92
border_color = #1e293b 100
panel_items = LTS
panel_size = 100% 40
panel_position = bottom horizontal
panel_layer = top
panel_background_id = 1
launcher_item_app = /usr/share/applications/moon-start.desktop
launcher_item_app = /usr/share/applications/moon-console.desktop
launcher_item_app = /usr/share/applications/moon-firefox.desktop
launcher_icon_theme = Papirus-Dark
launcher_icon_size = 24
launcher_background_id = 1
taskbar_mode = single_desktop
taskbar_background_id = 1
task_text = 1
task_icon = 1
task_font = Noto Sans 9
task_font_color = #cbd5e1 100
systray = 1
systray_icon_size = 20
time1_format = %I:%M %p
time1_font = Noto Sans Bold 9
time2_format = %b %d, %Y
time2_font = Noto Sans 8
clock_font_color = #f8fafc 100
clock_background_id = 1
EOF

cat << 'EOF' > "$AIROOTFS/etc/skel/.config/openbox/autostart"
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
/root/MoonLinux/ui/boot4_player.sh &
lxterminal --title="Moon Linux Console" --geometry=96x30 -e "moon-app" &
sleep 3
touch /run/moonlinux-boot-ready
EOF

# Customize profile's pacman hook / customize_airootfs.sh to set passwords, timezone, and services
cat << EOF > "$PROFILE_DIR/airootfs/root/customize_airootfs_moon.sh"
#!/usr/bin/env bash
set -e

ln -sf /usr/share/zoneinfo/$TIMEZONE /etc/localtime
hwclock --systohc || true

echo "root:moon" | chpasswd
if ! id "moon" &>/dev/null; then
  useradd -m -G wheel,network,audio,video,storage -s /bin/bash moon
fi
echo "moon:live" | chpasswd

mkdir -p /root/.config /root/Desktop
cp -r /etc/skel/.config/* /root/.config/ 2>/dev/null || true
cp -r /etc/skel/Desktop/* /root/Desktop/ 2>/dev/null || true

systemctl enable NetworkManager.service || true
systemctl enable systemd-timesyncd.service || true
systemctl enable lightdm.service || true

if [ -x /root/MoonLinux/ui/kde_taskbar/install.sh ]; then
  (cd /root/MoonLinux/ui/kde_taskbar && bash ./install.sh) || true
fi
EOF
chmod +x "$AIROOTFS/root/customize_airootfs_moon.sh"

# Run customize_airootfs_moon.sh automatically during mkarchiso via a systemd oneshot service
mkdir -p "$AIROOTFS/etc/systemd/system/multi-user.target.wants"
cat << 'EOF' > "$AIROOTFS/etc/systemd/system/moonlinux-firstboot.service"
[Unit]
Description=Moon Linux First-Boot Environment Setup
After=local-fs.target

[Service]
Type=oneshot
ExecStart=/root/customize_airootfs_moon.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
ln -sf /etc/systemd/system/moonlinux-firstboot.service "$AIROOTFS/etc/systemd/system/multi-user.target.wants/moonlinux-firstboot.service"

echo "[*] Building $DISTRO_NAME $DISTRO_VERSION ($DISTRO_CODENAME) ISO with mkarchiso..."
mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE_DIR"

echo "[+] Done! ISO output directory: $OUT_DIR"
ls -lh "$OUT_DIR"/*.iso
