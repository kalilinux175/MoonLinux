# Moon Linux — Debian Live ISO starter

Moon Linux is a KDE Plasma live image based on Debian 13 (Trixie), amd64.

Developer: Elijah Atienza  
Company: TokemekiAi

## Important
This is a **live ISO starter**, not a completed or tested ISO image. The build downloads Debian packages and creates the ISO on a Debian 13 amd64 build machine. The resulting image boots into a live KDE Plasma desktop; this starter does not add a hard-drive installer.

## Build machine
Use a clean Debian 13 (Trixie) amd64 machine or VM with internet access and at least 25 GB free disk space.

```bash
sudo apt update
sudo apt install -y live-build debootstrap xorriso squashfs-tools   grub-pc-bin grub-efi-amd64-bin mtools dosfstools git
```

## Build
From this directory:

```bash
chmod +x build.sh
sudo ./build.sh
```

The generated ISO will be in `../` and named similar to `moonlinux-amd64.iso` (the exact filename is printed at the end).

## Moon Linux color scheme
Replace `config/includes.chroot/usr/share/color-schemes/MoonLinux.colors`
with your final KDE color-scheme file if you already have one. The included file is a starter palette.

The image includes:
- Debian 13 (Trixie), amd64
- KDE Plasma desktop and SDDM
- Dolphin, Konsole, Firefox ESR, NetworkManager
- Moon Linux color scheme installed system-wide
- Moon Linux theme installer at `/usr/local/bin/moonlinux-theme-install`

After booting, open System Settings → Colors & Themes → Colors and select **Moon Linux**. You can also run:

```bash
moonlinux-theme-install
```

## Safety
Build in a disposable VM if possible. Test the ISO in a virtual machine before writing it to USB or installing it on hardware. Always back up important data.
