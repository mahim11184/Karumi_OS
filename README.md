# KARUMI OS

A PC-first operating-system project inspired by the application-first ideas of Boot to Gecko. KARUMI is its own project; it is not a Debian, Arch, Fedora, or other Linux distribution derivative.

**Target:** x86_64 PCs first  
**Bootloader:** Limine  
**Kernel:** prebuilt Debian Linux kernel for this temporary demo  
**Temporary HTML runtime:** NetSurf framebuffer  
**Final application runtime:** Gecko is planned; Blink remains an alternative under evaluation

## Current milestone: bootable desktop demo

The `fresh-start` branch builds a real **UEFI bootable ISO** that aims to:

1. Boot through Limine.
2. Start a prebuilt x86_64 Linux kernel without compiling it in GitHub Actions.
3. Start a small Debian-based initramfs userspace.
4. Initialize the UEFI framebuffer and launch NetSurf's framebuffer frontend.
5. Render the local KARUMI HTML desktop preview.

The desktop preview has a Start menu, File Manager, Settings, and About window. It is intentionally built with local HTML/CSS and link-based navigation so it does not depend on advanced JavaScript support in the temporary runtime.

NetSurf is a temporary renderer only. Its limited web-platform support is not the final KARUMI app platform. The runtime is kept behind a replaceable boundary so a maintained Gecko or another selected browser runtime can replace it later.

The first ISO is UEFI-only to avoid compiling or installing Limine's separate BIOS host utility. BIOS boot support can be added as a later milestone.

## Build

Run **Actions → Build KARUMI OS Demo ISO** on the `fresh-start` branch. Download the `karumi-os-demo-x86_64` artifact and boot the ISO in QEMU using an x86_64 machine with UEFI enabled.

The workflow downloads pinned prebuilt kernel and Limine binaries, assembles the initramfs, packages the ISO, and verifies the EFI boot catalog. It does not compile the Linux kernel or Limine.

See [docs/architecture.md](docs/architecture.md), [docs/building.md](docs/building.md), and [docs/roadmap.md](docs/roadmap.md).

## Repository layout

- `boot/limine/` — Limine configuration.
- `kernel/` — kernel integration notes.
- `system/` — early userspace and planned system services.
- `runtime/gecko/` — planned final Gecko integration boundary.
- `desktop/` — local HTML desktop preview, separate from the browser runtime.
- `scripts/` — reproducible rootfs and ISO build helpers.
- `docs/` — architecture, build, and milestone notes.
