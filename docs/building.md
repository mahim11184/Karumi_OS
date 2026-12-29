# Building KARUMI OS

The demo target is **x86_64 PC**. GitHub Actions assembles the image so a local Linux workstation is not required.

## Pinned components

- Debian Trixie kernel package: **6.12.122-1** (`linux-image-6.12.122+deb13-amd64`), extracted as a prebuilt binary; no kernel compilation.
- NetSurf framebuffer package: **3.11-2** (`netsurf-fb`).
- Limine binary release: **12.12.0**, downloaded from the official release asset and checked against SHA-256 `112c67884dcd7c9d3c2305fa039776915ac1bd7d3eb971cb3e744ebb9218ad30`.
- Early userspace: minimal Debian Trixie root filesystem, pruned before packing.
- Image format: **BIOS + UEFI hybrid ISO**.

The kernel and NetSurf package versions are pinned in `scripts/build-demo-rootfs.sh`. Limine's version and digest are pinned in `.github/workflows/build-iso.yml`.

## Build with GitHub Actions

1. Open the repository's **Actions** tab.
2. Select **Build KARUMI OS Demo ISO**.
3. Run it on the `fresh-start` branch.
4. Download the `karumi-os-demo-x86_64` artifact.

The workflow downloads the prebuilt kernel package and extracts its kernel/modules; it does not compile Linux. It downloads the official prebuilt Limine BIOS and UEFI boot binaries. It builds only the small host-side `limine` utility from the source included in that release archive because Limine requires this utility to install BIOS boot stages into a hybrid ISO. It does not compile the Limine bootloader. It then creates the userspace, packs the initramfs, creates the hybrid ISO, installs the BIOS stages, and verifies the boot catalog and visible desktop HTML.

## Local build

On a Debian/Ubuntu x86_64 machine, install `build-essential`, `debootstrap`, `cpio`, `curl`, `xorriso`, and `xz-utils`. Run `scripts/build-demo-rootfs.sh`, download and verify the Limine 12.12.0 binary archive using the SHA-256 above, and extract it to `out/limine-download`. Copy `BOOTX64.EFI`, `limine-uefi-cd.bin`, `limine-bios-cd.bin`, and `limine-bios.sys` into `out/limine/`. Build the small host utility with `make` in the extracted Limine release directory and copy its executable to `out/limine/limine`. Then run:

```sh
bash ./scripts/make-iso.sh
```

The output is `out/karumi-os-demo-x86_64.iso`.

## Visible desktop HTML

The ISO contains `/desktop/index.html` as a normal file for inspection. The booted runtime uses the matching copy embedded in the initramfs at `/usr/share/karumi/desktop/index.html`.

## Temporary desktop runtime

NetSurf's framebuffer frontend is used only to prove the boot-to-HTML path. It is not a modern Chromium/Gecko replacement and does not promise compatibility with complex JavaScript applications. The demo desktop therefore uses local HTML/CSS and link navigation. The runtime can later be replaced without redesigning KARUMI's system services.

## QEMU

Use an x86_64 machine. The hybrid ISO should boot with either legacy BIOS or UEFI firmware. Give the VM at least 1 GB RAM and attach the ISO as a CD/DVD drive. The graphical demo uses the framebuffer and NetSurf Linux framebuffer surface; a serial-only VM cannot display it. QEMU's default PS/2 keyboard and mouse are the expected input devices for this first preview.
