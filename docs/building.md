# Building KARUMI OS

The first demo target is **x86_64 PC**. GitHub Actions assembles the image so a local Linux workstation is not required.

## Pinned components

- Debian Trixie kernel package: **6.12.122-1** (`linux-image-6.12.122+deb13-amd64`), extracted as a prebuilt binary; no kernel compilation.
- NetSurf framebuffer package: **3.11-2** (`netsurf-fb`).
- Limine binary release: **12.12.0**, downloaded from the official release asset and checked against SHA-256 `112c67884dcd7c9d3c2305fa039776915ac1bd7d3eb971cb3e744ebb9218ad30`.
- Early userspace: minimal Debian Trixie root filesystem, pruned before packing.
- Image format: **UEFI-only bootable ISO** for the first demo. BIOS support is deferred.

The kernel and NetSurf package versions are pinned in `scripts/build-demo-rootfs.sh`. Limine's version and digest are pinned in `.github/workflows/build-iso.yml`.

## Build with GitHub Actions

1. Open the repository's **Actions** tab.
2. Select **Build KARUMI OS Demo ISO**.
3. Run it on the `fresh-start` branch.
4. Download the `karumi-os-demo-x86_64` artifact.

The workflow downloads a prebuilt kernel package and extracts its kernel/modules; it does not compile Linux. It downloads the official prebuilt Limine binary archive and does not build Limine from source. It then creates the userspace, packs the initramfs, creates the ISO, and verifies its EFI boot catalog.

## Local build

On a Debian/Ubuntu x86_64 machine, install `debootstrap`, `cpio`, `curl`, `xorriso`, and `xz-utils`, then run:

```sh
sudo bash ./scripts/build-demo-rootfs.sh
mkdir -p out/limine-download out/limine
curl -fL https://github.com/Limine-Bootloader/Limine/releases/download/v12.12.0/limine-binary.tar.xz -o out/limine-binary.tar.xz
echo "112c67884dcd7c9d3c2305fa039776915ac1bd7d3eb971cb3e744ebb9218ad30  out/limine-binary.tar.xz" | sha256sum -c
tar -xJf out/limine-binary.tar.xz -C out/limine-download
LIMINE_EFI="$(find out/limine-download -type f -name BOOTX64.EFI -print -quit)"
LIMINE_CD="$(find out/limine-download -type f -name limine-uefi-cd.bin -print -quit)"
install -D -m 0644 "$LIMINE_EFI" out/limine/BOOTX64.EFI
install -D -m 0644 "$LIMINE_CD" out/limine/limine-uefi-cd.bin
bash ./scripts/make-iso.sh
```

The output is `out/karumi-os-demo-x86_64.iso`.

## Temporary desktop runtime

NetSurf's framebuffer frontend is used only to prove the boot-to-HTML path. It is not a modern Chromium/Gecko replacement and does not promise compatibility with complex JavaScript applications. The demo desktop therefore uses local HTML/CSS and link navigation. The runtime can later be replaced without redesigning KARUMI's system services.

## QEMU

Use an x86_64 machine and enable UEFI firmware for the first test. Give the VM at least 1 GB RAM and attach the ISO as a CD/DVD drive. The graphical demo uses the UEFI framebuffer and the NetSurf Linux framebuffer surface; a serial-only VM cannot display it. QEMU's default PS/2 keyboard and mouse are the expected input devices for this first preview.
