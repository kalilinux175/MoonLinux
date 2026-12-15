#!/usr/bin/env bash
# Runs the Moon Linux ISO inside a window (QEMU) so you can test it without rebooting.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ISO="${1:-$HERE/MoonLinux-1.0-amd64.iso}"
[ -f "$ISO" ] || { echo "ISO not found: $ISO (run build.sh first)" >&2; exit 1; }

ACCEL=""
[ -w /dev/kvm ] && ACCEL="-enable-kvm -cpu host"

exec qemu-system-x86_64 $ACCEL \
  -name "Moon Linux" \
  -m 4096 -smp 2 \
  -cdrom "$ISO" -boot d \
  -vga virtio -display gtk \
  -device virtio-net-pci,netdev=n0 -netdev user,id=n0
