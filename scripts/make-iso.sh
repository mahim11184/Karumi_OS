#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${OUT_DIR:-$ROOT/out}"
LIMINE_DIR="${LIMINE_DIR:-$OUT/limine}"
ISO_ROOT="$OUT/iso-root"
ISO="$OUT/karumi-os-demo-x86_64.iso"

for required in "$OUT/kernel/vmlinuz" "$OUT/initramfs.cpio.gz" "$ROOT/desktop/index.html"; do
  [[ -s "$required" ]] || { echo "Missing build input: $required" >&2; exit 2; }
done
for required in \
  "$LIMINE_DIR/limine-uefi-cd.bin" \
  "$LIMINE_DIR/limine-bios-cd.bin" \
  "$LIMINE_DIR/limine-bios.sys" \
  "$LIMINE_DIR/BOOTX64.EFI" \
  "$LIMINE_DIR/limine"; do
  [[ -s "$required" ]] || { echo "Missing Limine hybrid-boot input: $required" >&2; exit 2; }
done

rm -rf "$ISO_ROOT"
mkdir -p "$ISO_ROOT/boot/limine" "$ISO_ROOT/EFI/BOOT" "$ISO_ROOT/desktop"
install -m 0644 "$OUT/kernel/vmlinuz" "$ISO_ROOT/boot/vmlinuz"
install -m 0644 "$OUT/initramfs.cpio.gz" "$ISO_ROOT/boot/initramfs.cpio.gz"
install -m 0644 "$ROOT/boot/limine/limine.conf" "$ISO_ROOT/boot/limine/limine.conf"
install -m 0644 "$LIMINE_DIR/limine-uefi-cd.bin" "$ISO_ROOT/boot/limine/limine-uefi-cd.bin"
install -m 0644 "$LIMINE_DIR/limine-bios-cd.bin" "$ISO_ROOT/boot/limine/limine-bios-cd.bin"
install -m 0644 "$LIMINE_DIR/limine-bios.sys" "$ISO_ROOT/boot/limine/limine-bios.sys"
install -m 0644 "$LIMINE_DIR/BOOTX64.EFI" "$ISO_ROOT/EFI/BOOT/BOOTX64.EFI"
install -m 0644 "$ROOT/desktop/index.html" "$ISO_ROOT/desktop/index.html"

# Build a BIOS + UEFI hybrid ISO and expose the EFI image as a GPT system partition.
# Pass the FAT image file directly to xorriso instead of resolving the El Torito
# image indirectly; this also creates the partition table required by bios-install.
xorriso -as mkisofs \
  -R -r -J -V KARUMI_OS_DEMO \
  -b boot/limine/limine-bios-cd.bin \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  -hfsplus -apm-block-size 2048 \
  --efi-boot boot/limine/limine-uefi-cd.bin \
  -efi-boot-part "$ISO_ROOT/boot/limine/limine-uefi-cd.bin" \
  --protective-msdos-label \
  "$ISO_ROOT" -o "$ISO"

"$LIMINE_DIR/limine" bios-install "$ISO"
echo "Created BIOS + UEFI hybrid demo ISO: $ISO"
