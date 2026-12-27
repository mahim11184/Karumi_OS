#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-$ROOT/out}"
LIMINE_DIR="${LIMINE_DIR:-$OUT/limine}"
ISO_ROOT="$OUT/iso-root"
ISO="$OUT/karumi-os-demo-x86_64.iso"

for required in "$OUT/kernel/vmlinuz" "$OUT/initramfs.cpio.gz"; do
  [[ -s "$required" ]] || { echo "Missing build input: $required" >&2; exit 2; }
done
[[ -s "$LIMINE_DIR/limine-uefi-cd.bin" ]] || { echo "Missing Limine UEFI CD image." >&2; exit 2; }
[[ -s "$LIMINE_DIR/BOOTX64.EFI" ]] || { echo "Missing Limine BOOTX64.EFI." >&2; exit 2; }

rm -rf "$ISO_ROOT"
mkdir -p "$ISO_ROOT/boot/limine" "$ISO_ROOT/EFI/BOOT"
install -m 0644 "$OUT/kernel/vmlinuz" "$ISO_ROOT/boot/vmlinuz"
install -m 0644 "$OUT/initramfs.cpio.gz" "$ISO_ROOT/boot/initramfs.cpio.gz"
install -m 0644 "$ROOT/boot/limine/limine.conf" "$ISO_ROOT/boot/limine/limine.conf"
install -m 0644 "$LIMINE_DIR/limine-uefi-cd.bin" "$ISO_ROOT/boot/limine/"
install -m 0644 "$LIMINE_DIR/BOOTX64.EFI" "$ISO_ROOT/EFI/BOOT/BOOTX64.EFI"

xorriso -as mkisofs \
  -R -r -J -V KARUMI_OS_DEMO \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part --efi-boot-image --protective-msdos-label \
  "$ISO_ROOT" -o "$ISO"
echo "Created UEFI-only demo ISO: $ISO"
