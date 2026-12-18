#!/bin/bash -e

# Installs the kernels built by kernel/build-kernel.sh. Nothing is compiled here.
for f in kernel-morse.img kernel-morse_2712.img modules-v8.tgz modules-2712.tgz; do
	if [ ! -f "files/$f" ]; then
		echo "files/$f missing: run ./kernel/build-kernel.sh first" >&2
		exit 1
	fi
done

install -m 755 files/kernel-morse.img "${ROOTFS_DIR}/boot/firmware/kernel-morse.img"
install -m 755 files/kernel-morse_2712.img "${ROOTFS_DIR}/boot/firmware/kernel-morse_2712.img"

# Each tarball holds one <release>/ directory
mkdir -p "${ROOTFS_DIR}/usr/lib/modules"
tar -xzf files/modules-v8.tgz -C "${ROOTFS_DIR}/usr/lib/modules"
tar -xzf files/modules-2712.tgz -C "${ROOTFS_DIR}/usr/lib/modules"

# The driver is loaded by halow-morse.service (see stage2/11-halow-ifname)

# Per-board kernel selection; remove these lines to boot the stock kernel
cat >> "${ROOTFS_DIR}/boot/firmware/config.txt" <<'CFG'

[pi02]
kernel=kernel-morse.img
[pi3]
kernel=kernel-morse.img
[pi4]
kernel=kernel-morse.img
[pi5]
kernel=kernel-morse_2712.img
[all]
CFG
