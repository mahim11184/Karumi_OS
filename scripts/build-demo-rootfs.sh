#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-$ROOT/out}"
ROOTFS="$OUT/rootfs"
SUITE=trixie
KERNEL_PACKAGE_VERSION=6.12.122-1
KERNEL_PACKAGE=linux-image-6.12.122+deb13-amd64
NETSURF_PACKAGE_VERSION=3.11-2

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run this script as root (for example: sudo bash scripts/build-demo-rootfs.sh)." >&2
  exit 2
fi

command -v debootstrap >/dev/null || { echo "debootstrap is required." >&2; exit 2; }
command -v cpio >/dev/null || { echo "cpio is required." >&2; exit 2; }
command -v dpkg-deb >/dev/null || { echo "dpkg-deb is required." >&2; exit 2; }

rm -rf "$ROOTFS"
mkdir -p "$OUT"
debootstrap --arch=amd64 --variant=minbase --include=ca-certificates "$SUITE" "$ROOTFS" https://deb.debian.org/debian

cat >> "$ROOTFS/etc/apt/sources.list" <<'EOF'
deb https://security.debian.org/debian-security trixie-security main
EOF

RESOLV_SOURCE=/etc/resolv.conf
if grep -q 'nameserver 127.0.0.53' /etc/resolv.conf && [[ -r /run/systemd/resolve/resolv.conf ]]; then
  RESOLV_SOURCE=/run/systemd/resolve/resolv.conf
fi
rm -f "$ROOTFS/etc/resolv.conf"
cp "$RESOLV_SOURCE" "$ROOTFS/etc/resolv.conf"

chroot "$ROOTFS" apt-get update
DEBIAN_FRONTEND=noninteractive chroot "$ROOTFS" apt-get install -y --no-install-recommends \
  "netsurf-fb=$NETSURF_PACKAGE_VERSION" fonts-dejavu-core kmod

# Extract the pinned official kernel package instead of installing it with
# maintainer scripts. This avoids generating a second initrd or running hooks.
chroot "$ROOTFS" sh -c "cd /tmp && apt-get download '$KERNEL_PACKAGE=$KERNEL_PACKAGE_VERSION'"
KERNEL_DEB="$(find "$ROOTFS/tmp" -maxdepth 1 -type f -name 'linux-image-*.deb' -print -quit)"
if [[ -z "$KERNEL_DEB" || ! -s "$KERNEL_DEB" ]]; then
  echo "Could not download the pinned prebuilt kernel package." >&2
  exit 1
fi
dpkg-deb -x "$KERNEL_DEB" "$ROOTFS"
rm -f "$KERNEL_DEB"

KERNEL_RELEASE="$(basename "$(find "$ROOTFS/lib/modules" -mindepth 1 -maxdepth 1 -type d -print -quit)")"
if [[ -z "$KERNEL_RELEASE" ]]; then
  echo "The prebuilt kernel package contains no module directory." >&2
  exit 1
fi
KERNEL_CONFIG="$ROOTFS/boot/config-$KERNEL_RELEASE"
for option in CONFIG_FB=y CONFIG_FB_EFI=y; do
  grep -qx "$option" "$KERNEL_CONFIG" || {
    echo "Pinned kernel lacks required UEFI framebuffer support: $option" >&2
    exit 1
  }
done
chroot "$ROOTFS" depmod -a "$KERNEL_RELEASE"

# Keep only modules required for framebuffer console and QEMU PS/2 input.
# EFI framebuffer itself is built into the pinned kernel.
MODULE_DIR="$ROOTFS/lib/modules/$KERNEL_RELEASE"
MODULE_LIST="$OUT/required-modules.list"
: > "$MODULE_LIST"
for module in fbcon evdev i8042 atkbd psmouse; do
  chroot "$ROOTFS" modprobe --show-depends "$module" 2>/dev/null \
    | awk '$1 == "insmod" { print $2 }' >> "$MODULE_LIST" || true
done
sort -u "$MODULE_LIST" -o "$MODULE_LIST"
if [[ -s "$MODULE_LIST" ]]; then
  REDUCED="$OUT/reduced-modules/$KERNEL_RELEASE"
  mkdir -p "$REDUCED"
  while IFS= read -r module_path; do
    source_path="$ROOTFS$module_path"
    relative_path="${module_path#/lib/modules/$KERNEL_RELEASE/}"
    if [[ -s "$source_path" ]]; then
      install -D -m 0644 "$source_path" "$REDUCED/$relative_path"
    fi
  done < "$MODULE_LIST"
  for metadata in modules.builtin modules.builtin.modinfo modules.order; do
    if [[ -f "$MODULE_DIR/$metadata" ]]; then
      install -m 0644 "$MODULE_DIR/$metadata" "$REDUCED/$metadata"
    fi
  done
  rm -rf "$MODULE_DIR"
  mkdir -p "$(dirname "$MODULE_DIR")"
  mv "$REDUCED" "$MODULE_DIR"
  chroot "$ROOTFS" depmod -a "$KERNEL_RELEASE"
else
  rm -rf "$MODULE_DIR"
fi
rm -rf "$OUT/reduced-modules" "$MODULE_LIST"

KERNEL_IMAGE="$ROOTFS/boot/vmlinuz-$KERNEL_RELEASE"
if [[ ! -s "$KERNEL_IMAGE" ]]; then
  echo "The pinned kernel image is missing: $KERNEL_IMAGE" >&2
  exit 1
fi
install -D -m 0644 "$KERNEL_IMAGE" "$OUT/kernel/vmlinuz"
printf '%s\n' "$KERNEL_RELEASE" > "$OUT/kernel/version"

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
echo "KARUMI OS: initializing UEFI framebuffer and input."

modprobe efifb 2>/dev/null || true
modprobe fbcon 2>/dev/null || true
modprobe evdev 2>/dev/null || true
modprobe i8042 2>/dev/null || true
modprobe atkbd 2>/dev/null || true
modprobe psmouse 2>/dev/null || true

n=0
while [ ! -e /dev/fb0 ] && [ "$n" -lt 8 ]; do
  sleep 1
  n=$((n + 1))
done

export HOME=/root
export NETSURFRES=/usr/share/netsurf

if [ -e /dev/fb0 ] && command -v netsurf-fb >/dev/null 2>&1; then
  echo "KARUMI OS: starting temporary NetSurf Linux-framebuffer runtime."
  netsurf-fb -f linux file:///usr/share/karumi/desktop/index.html
  echo "KARUMI OS: NetSurf exited; entering rescue shell."
else
  echo "KARUMI OS: framebuffer or NetSurf runtime unavailable; entering rescue shell."
fi
exec /bin/sh
EOF
chmod 0755 "$ROOTFS/init"

# Remove build metadata and documentation; keep the selected kernel modules.
rm -rf "$ROOTFS/var/cache/apt" "$ROOTFS/var/lib/apt/lists" "$ROOTFS/usr/share/doc" \
  "$ROOTFS/usr/share/man" "$ROOTFS/usr/share/info" "$ROOTFS/usr/share/lintian" \
  "$ROOTFS/usr/share/bug" "$ROOTFS/usr/src"
find "$ROOTFS/var/log" -type f -delete 2>/dev/null || true
rm -f "$ROOTFS/etc/resolv.conf"

(
  cd "$ROOTFS"
  find . -xdev -path './boot' -prune -o -print0 | sort -z | cpio --null -o --format=newc 2>/dev/null | gzip -6
) > "$OUT/initramfs.cpio.gz"

echo "Kernel: $KERNEL_RELEASE"
echo "Root filesystem: $(du -sh "$ROOTFS" | cut -f1)"
echo "Initramfs: $(du -h "$OUT/initramfs.cpio.gz" | cut -f1)"
