SHELL := /usr/bin/env bash

.PHONY: help check kernel initramfs iso clean

help:
	@printf '%s\\n' 'Targets:' '  check      Validate shell scripts' '  kernel     Build the optional custom x86_64 kernel' '  initramfs  Build the original BusyBox rescue initramfs' '  iso        Package prepared kernel + initramfs with Limine' '  clean      Remove generated output'

check:
	@bash -n scripts/build-kernel.sh
	@bash -n scripts/build-demo-rootfs.sh
	@bash -n scripts/make-initramfs.sh
	@bash -n scripts/make-iso.sh
	@sh -n system/initramfs/init
	@sh -n system/initramfs/etc/init.d/rcS
	@echo "Source checks passed."

kernel: check
	@bash ./scripts/build-kernel.sh

initramfs: check
	@BUSYBOX="$(BUSYBOX)" bash ./scripts/make-initramfs.sh

iso: check
	@bash ./scripts/make-iso.sh

clean:
	rm -rf out build
