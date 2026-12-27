# Architecture

## Design principle

KARUMI is a PC-first OS project. It uses a separation of responsibilities inspired by Boot to Gecko, while keeping the OS architecture and services under KARUMI's control.

- Linux owns the kernel, drivers, memory management, scheduling, and core device interfaces.
- KARUMI's system layer will own hardware-facing services and privileged OS APIs.
- A replaceable browser runtime renders HTML applications.
- The desktop shell owns the PC user experience and is separate from the browser engine.

This is **not** a Debian, Arch, Fedora, or original Gonk port.

## Current demo boot path

UEFI → Limine → prebuilt Linux kernel + initramfs → KARUMI `/init` → UEFI framebuffer/input setup → temporary NetSurf framebuffer runtime → local HTML desktop.

The current demo uses NetSurf only as a small temporary renderer. Its limited web-platform support is acceptable for a simple local HTML/CSS preview, not for the final application platform.

## Intended long-term boot path

UEFI → Limine → maintained Linux kernel → KARUMI PID 1 and service supervisor → hardware abstraction and system services → desktop session → selected final browser runtime (Gecko is the current plan; Blink remains an option under evaluation).

Limine is the planned bootloader. GRUB is not part of the design. BIOS boot support is deferred until after the first UEFI demo works.

## Process and privilege boundaries

The kernel and privileged system services must not be replaced by JavaScript running inside a browser runtime. The runtime may request capabilities through a deliberately narrow bridge; services validate permissions and perform privileged operations.

## Replaceable runtime boundary

The desktop content lives in `desktop/` and is loaded from a local file URL. The temporary NetSurf frontend is launched by the demo init script. It is not embedded into privileged services. Replacing NetSurf with Gecko or another maintained runtime should change the runtime launcher and packaging, not the OS service model.

## Platform scope

The first platform is x86_64 PC hardware. Mobile support is a future possibility, not a requirement for the initial architecture. The first graphics path uses the UEFI framebuffer and direct framebuffer rendering rather than a full desktop compositor.

## Open architecture decisions

- service supervisor and IPC;
- graphics stack and compositor;
- final Gecko embedding strategy versus Blink;
- native system capability bridge and permission model;
- persistent storage and package management.
