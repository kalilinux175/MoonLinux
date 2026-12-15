#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this build script with sudo: sudo ./build.sh" >&2
  exit 1
fi

if ! command -v lb >/dev/null 2>&1; then
  echo "live-build is missing. Install it with: apt install live-build" >&2
  exit 1
fi

if [[ ! -f config/includes.chroot/usr/share/color-schemes/MoonLinux.colors ]]; then
  echo "MoonLinux.colors is missing from the project." >&2
  exit 1
fi

lb clean --purge || true

lb config \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --binary-image iso-hybrid \
  --archive-areas "main contrib non-free non-free-firmware" \
  --debian-installer false \
  --iso-application "Moon Linux" \
  --iso-publisher "TokemekiAi" \
  --iso-volume "MOON_LINUX" \
  --bootappend-live "boot=live components username=moon hostname=moonlinux"

lb build

OUTPUT="$(find "$ROOT" -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$OUTPUT" ]]; then
  echo "Build finished but no ISO was found. Check the live-build log." >&2
  exit 1
fi

FINAL="$ROOT/../moonlinux-amd64.iso"
cp -f "$OUTPUT" "$FINAL"
sha256sum "$FINAL" > "$FINAL.sha256"
echo
echo "Moon Linux ISO created:"
echo "$FINAL"
echo "SHA256:"
cat "$FINAL.sha256"
