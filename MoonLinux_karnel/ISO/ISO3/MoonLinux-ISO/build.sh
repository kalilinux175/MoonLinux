#!/usr/bin/env bash
# Moon Linux ISO builder. Run on a Debian/Ubuntu machine with internet, as root:
#   sudo ./build.sh
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run as root: sudo ./build.sh" >&2
  exit 1
fi

HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-/tmp/moonlinux-build}"

apt-get update
apt-get install -y live-build debootstrap xorriso squashfs-tools grub-pc-bin grub-efi-amd64-bin mtools qemu-system-x86 ovmf

rm -rf "$WORK"
mkdir -p "$WORK"
cp -a "$HERE/config" "$WORK/config"
cd "$WORK"

lb config \
  --distribution bookworm \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --bootloaders grub-efi,syslinux \
  --debian-installer none \
  --iso-application "Moon Linux" \
  --iso-publisher "Moon Linux Project" \
  --iso-volume "MOONLINUX" \
  --image-name "MoonLinux-1.0" \
  --linux-flavours amd64 \
  --archive-areas "main contrib non-free non-free-firmware" \
  --bootappend-live "boot=live components quiet splash username=moon hostname=moonlinux" \
  --memtest none

lb build 2>&1 | tee "$WORK/build.log"

ISO="$(ls "$WORK"/*.iso | head -n1)"
cp "$ISO" "$HERE/MoonLinux-1.0-amd64.iso"
echo
echo "Done: $HERE/MoonLinux-1.0-amd64.iso"
echo "Test in a window with: sudo ./run-in-window.sh"
