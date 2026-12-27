#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-$ROOT/out}"
ROOTFS="$OUT/rootfs"
SUITE=trixie
KERNEL_PACKAGE_VERSION=6.12.122-1
NETSURF_PACKAGE_VERSION=3.11-2

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run this script as root (for example: sudo bash scripts/build-demo-rootfs.sh)." >&2
  exit 2
fi

command -v debootstrap >/dev/null || { echo "debootstrap is required." >&2; exit 2; }
command -v cpio >/dev/null || { echo "cpio is required." >&2; exit 2; }

rm -rf "$ROOTFS"
mkdir -p "$OUT"
debootstrap --arch=amd64 --variant=minbase --include=ca-certificates "$SUITE" "$ROOTFS" https://deb.debian.org/debian

cat >> "$ROOTFS/etc/apt/sources.list" <<'EOF'
deb https://security.debian.org/debian-security trixie-security main
EOF

cp /etc/resolv.conf "$ROOTFS/etc/resolv.conf"
chroot "$ROOTFS" apt-get update
DEBIAN_FRONTEND=noninteractive chroot "$ROOTFS" apt-get install -y --no-install-recommends \
  "linux-image-amd64=$KERNEL_PACKAGE_VERSION" \
  "netsurf-fb=$NETSURF_PACKAGE_VERSION" \
  fonts-dejavu-core kmod

KERNEL_IMAGE="$(find "$ROOTFS/boot" -maxdepth 1 -type f -name 'vmlinuz-*' | sort -V | tail -n 1)"
if [[ -z "$KERNEL_IMAGE" || ! -s "$KERNEL_IMAGE" ]]; then
  echo "The pinned Debian kernel package did not install a kernel image." >&2
  exit 1
fi
install -D -m 0644 "$KERNEL_IMAGE" "$OUT/kernel/vmlinuz"
basename "$KERNEL_IMAGE" | sed 's/^vmlinuz-//' > "$OUT/kernel/version"

mkdir -p "$ROOTFS/usr/share/karumi/desktop" "$ROOTFS/run" "$ROOTFS/tmp" "$ROOTFS/dev/pts"
install -m 0644 "$ROOT/desktop/index.html" "$ROOTFS/usr/share/karumi/desktop/index.html"
cat > "$ROOTFS/etc/os-release" <<'EOF'
NAME="KARUMI OS"
PRETTY_NAME="KARUMI OS Demo"
ID=karumi
ID_LIKE=debian
VERSION_ID="0.1-demo"
HOME_URL="https://github.com/mahim11184/Karumi_OS"
EOF
printf '%s\n' 'karumi-demo' > "$ROOTFS/etc/hostname"

cat > "$ROOTFS/init" <<'EOF'
#!/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH

mount -t devtmpfs devtmpfs /dev 2>/dev/null || true
mount -t proc proc /proc 2>/dev/null || true
mount -t sysfs sysfs /sys 2>/dev/null || true
mount -t devpts devpts /dev/pts 2>/dev/null || true
mkdir -p /run /tmp

echo
echo "KARUMI OS: early userspace started."
echo "KARUMI OS: loading framebuffer graphics support."

modprobe simpledrm 2>/dev/null || true
modprobe bochs_drm 2>/dev/null || true
modprobe fbcon 2>/dev/null || true

n=0
while [ ! -e /dev/dri/card0 ] && [ ! -e /dev/fb0 ] && [ "$n" -lt 8 ]; do
  sleep 1
  n=$((n + 1))
done

export HOME=/root
export NETSURFRES=/usr/share/netsurf
export SDL_VIDEODRIVER=kmsdrm
export SDL_KMSDRM_DEVICE_INDEX=0
export SDL_KMSDRM_REQUIRE_DRM_MASTER=1

if command -v nsfb >/dev/null 2>&1; then
  echo "KARUMI OS: starting temporary NetSurf HTML runtime."
  nsfb -f sdl file:///usr/share/karumi/desktop/index.html
  echo "KARUMI OS: NetSurf exited; entering rescue shell."
else
  echo "KARUMI OS: NetSurf runtime is missing; entering rescue shell."
fi
exec /bin/sh
EOF
chmod 0755 "$ROOTFS/init"

# Keep the demo image lean. Kernel modules are retained for framebuffer/DRM
# bring-up; package metadata and documentation are not needed at runtime.
rm -rf "$ROOTFS/var/cache/apt" "$ROOTFS/var/lib/apt/lists" "$ROOTFS/usr/share/doc" \
  "$ROOTFS/usr/share/man" "$ROOTFS/usr/share/info" "$ROOTFS/usr/share/lintian" \
  "$ROOTFS/usr/share/bug" "$ROOTFS/usr/src"
find "$ROOTFS/var/log" -type f -delete 2>/dev/null || true
rm -f "$ROOTFS/etc/resolv.conf"

mkdir -p "$OUT"
(
  cd "$ROOTFS"
  find . -xdev -path './boot' -prune -o -print0 | sort -z | cpio --null -o --format=newc 2>/dev/null | gzip -6
) > "$OUT/initramfs.cpio.gz"

echo "Kernel: $(cat "$OUT/kernel/version")"
echo "Root filesystem: $(du -sh "$ROOTFS" | cut -f1)"
echo "Initramfs: $(du -h "$OUT/initramfs.cpio.gz" | cut -f1)"
