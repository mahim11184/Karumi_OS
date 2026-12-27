# Roadmap

## M0 — Bootable demo foundation
- [x] Establish the KARUMI architecture and repository layout.
- [x] Define Limine's Linux kernel + initramfs boot entry.
- [x] Add a minimal early userspace.
- [x] Add a replaceable temporary HTML runtime boundary.
- [x] Add a local desktop preview.
- [ ] Confirm UEFI boot in QEMU.
- [ ] Confirm the HTML desktop renders and accepts mouse/keyboard input in QEMU.

## M1 — First usable boot
- [ ] Add BIOS boot support after the UEFI demo works.
- [ ] Verify console, storage, USB keyboard, and network drivers.
- [ ] Add structured startup logging and reliable rescue mode.
- [ ] Add a minimal system service supervisor.

## M2 — KARUMI system layer
- [ ] Implement device discovery and HAL interfaces.
- [ ] Select IPC and service supervision.
- [ ] Add session, input, display, audio, power, and network services.

## M3 — Final web runtime
- [ ] Select and integrate a maintained Gecko or Blink runtime.
- [ ] Build and launch it on the target graphics stack.
- [ ] Implement a permission-checked system capability bridge.
- [ ] Remove the temporary NetSurf runtime after the replacement is validated.

## M4 — PC desktop
- [ ] Build the production desktop shell and real window/session management.
- [ ] Add real application lifecycle and system settings.
- [ ] Integrate web applications without making the browser itself the OS.

## M5 — Distribution
- [ ] Reproducible ISO build.
- [ ] QEMU test workflow and artifact publishing.
- [ ] Hardware compatibility documentation.
