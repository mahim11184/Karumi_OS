# KARUMI OS

A PC-first operating-system project inspired by the application-first ideas of Boot to Gecko. KARUMI is its own project; it is not a Debian, Arch, Fedora, or other Linux distribution derivative.

**Target:** x86_64 PCs first  
**Bootloader:** Limine  
**Kernel:** prebuilt Debian Linux kernel for this temporary demo  
**Temporary HTML runtime:** NetSurf framebuffer  
**Final application runtime:** Gecko is planned; Blink remains an alternative under evaluation

## Current milestone: bootable desktop demo

The `fresh-start` branch builds a **BIOS + UEFI hybrid ISO** that aims to:

1. Boot through Limine on legacy BIOS or UEFI systems.
2. Start a prebuilt x86_64 Linux kernel without compiling it in GitHub Actions.
3. Start a small Debian-based initramfs userspace.
4. Initialize the framebuffer and launch NetSurf's framebuffer frontend.
5. Render the local KARUMI HTML desktop preview.

The desktop preview has a Start menu, File Manager, Settings, and About window. The original `desktop/index.html` is also copied visibly to `/desktop/index.html` on the ISO, so it can be inspected or extracted with an archive tool. The runtime copy remains inside the initramfs at `/usr/share/karumi/desktop/index.html`.

NetSurf is a temporary renderer only. Its limited web-platform support is not the final KARUMI app platform. The runtime is kept behind a replaceable boundary so a maintained Gecko or another selected browser runtime can replace it later.

## Build

Run **Actions → Build KARUMI OS Demo ISO** on the `fresh-start` branch. Download the `karumi-os-demo-x86_64` artifact and boot it in QEMU with either BIOS or UEFI firmware.

The workflow downloads pinned prebuilt kernel and Limine boot binaries, assembles the initramfs, packages the hybrid ISO, installs Limine's BIOS stages, and verifies the BIOS/UEFI boot catalog and visible HTML file. It does not compile the Linux kernel or Limine bootloader; it builds only Limine's small host-side BIOS installation utility from the release source.

See [docs/architecture.md](docs/architecture.md), [docs/building.md](docs/building.md), and [docs/roadmap.md](docs/roadmap.md).

## Repository layout

- `boot/limine/` — Limine configuration.
- `kernel/` — kernel integration notes.
- `system/` — early userspace and planned system services.
- `runtime/gecko/` — planned final Gecko integration boundary.
- `desktop/` — local HTML desktop preview, also included visibly in the ISO.
- `scripts/` — reproducible rootfs and ISO build helpers.
- `docs/` — architecture, build, and milestone notes.
