#!/bin/bash
# (run as "bash script", so the shebang flags do not apply)
set -euo pipefail

KERNEL_REPO=https://github.com/MorseMicro/rpi-linux.git
# Head of mm/rpi-6.12.21/mm8108-2.3.x (pinned so builds are repeatable)
KERNEL_COMMIT=73652014a6a247f1997b529249202740927ac795
DRIVER_REPO=https://github.com/MorseMicro/morse_driver.git
DRIVER_TAG=mm8108-2.3.1

# On an arm64 container the native compiler is used. Otherwise cross-compile.
if [ "$(uname -m)" = aarch64 ]; then
	CROSS=""
	CROSS_PKG=""
else
	CROSS="aarch64-linux-gnu-"
	CROSS_PKG="gcc-aarch64-linux-gnu"
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends $CROSS_PKG \
	build-essential bc bison flex libssl-dev libelf-dev libncurses-dev \
	git ca-certificates kmod cpio rsync python3 xz-utils ccache

SRC=/build/src
rm -rf /build/out-* # leftovers from earlier out-of-tree builds
# Compiler cache in the volume: rebuilds after a driver change are much faster
export CCACHE_DIR=/build/ccache
mkdir -p /build

# Shallow fetch of exactly the pinned commit (kept in the cache volume)
if [ "$(git -C "$SRC" rev-parse HEAD 2>/dev/null)" != "$KERNEL_COMMIT" ]; then
	rm -rf "$SRC"
	mkdir -p "$SRC"
	git -C "$SRC" init -q
	git -C "$SRC" fetch --depth 1 "$KERNEL_REPO" "$KERNEL_COMMIT"
	git -C "$SRC" checkout -q FETCH_HEAD
fi
# Drop edits from a previous run
git -C "$SRC" reset -q --hard
git -C "$SRC" clean -fdxq

# Driver goes in as drivers/net/wireless/morsemicro
rm -rf /tmp/morse_driver
# The driver needs its mmrc-submodule (rate control) checked out too
git clone -q --depth 1 --branch "$DRIVER_TAG" --recurse-submodules --shallow-submodules \
	"$DRIVER_REPO" /tmp/morse_driver
test -f /tmp/morse_driver/mmrc-submodule/src/core/mmrc.h
find /tmp/morse_driver -name .git -prune -exec rm -rf {} +
cp -R /tmp/morse_driver "$SRC/drivers/net/wireless/morsemicro"

W="$SRC/drivers/net/wireless"
sed -i '/microchip\/Kconfig/a source "drivers/net/wireless/morsemicro/Kconfig"' "$W/Kconfig"
sed -i '/CONFIG_WLAN_VENDOR_MICROCHIP/a obj-$(CONFIG_WLAN_VENDOR_MORSE) += morsemicro/' "$W/Makefile"
grep -q morsemicro "$W/Kconfig"
grep -q morsemicro "$W/Makefile"

# Keep the release string clean (no git "+" suffix from the edited tree)
touch "$SRC/.scmversion"

build_one() {
	local name=$1 defconfig=$2 image=$3
	# In-tree build: the driver Makefile adds -I$(srctree)/$(src)/mmrc, which
	# breaks (doubled path) when building out of tree with O=.
	local MODS=/build/mods-$name
	local M=(make -C "$SRC" ARCH=arm64 CROSS_COMPILE="$CROSS" CC="ccache ${CROSS}gcc" HOSTCC="ccache gcc")

	rm -rf "$MODS"
	"${M[@]}" mrproper
	touch "$SRC/.scmversion"
	"${M[@]}" "$defconfig"

	"$SRC/scripts/config" --file "$SRC/.config" \
		--module WLAN_VENDOR_MORSE \
		--enable MORSE_USB \
		--set-val MORSE_SDIO_ALIGNMENT 2 \
		--enable MORSE_USER_ACCESS \
		--enable MORSE_VENDOR_COMMAND \
		--set-str MORSE_COUNTRY US \
		--set-val MORSE_DEBUG_MASK 8 \
		--set-val MORSE_SDIO_RESET_TIME 400 \
		--set-val MORSE_POWERSAVE_MODE 0 \
		--enable MORSE_WATCHDOG_RESET_DEFAULT_DISABLED \
		--enable ANDROID \
		--set-str LOCALVERSION "-morse-$name"
	"${M[@]}" olddefconfig

	grep -q '^CONFIG_WLAN_VENDOR_MORSE=m' "$SRC/.config"
	grep -q '^CONFIG_MORSE_USB=y' "$SRC/.config"

	"${M[@]}" -j"$(nproc)" Image modules
	"${M[@]}" INSTALL_MOD_PATH="$MODS" INSTALL_MOD_STRIP=1 modules_install

	local rel
	rel=$("${M[@]}" -s kernelrelease)
	echo "Built kernel release: $rel"
	rm -f "$MODS/lib/modules/$rel/build" "$MODS/lib/modules/$rel/source"
	test -n "$(find "$MODS/lib/modules/$rel" -name 'morse.ko*')"

	tar -C "$MODS/lib/modules" -czf "/out/modules-$name.tgz" "$rel"
	cp "$SRC/arch/arm64/boot/Image" "/out/$image"
	"${M[@]}" mrproper
}

# Zero 2 W, Pi 3, Pi 4 (4k pages)
build_one v8 bcm2711_defconfig kernel-morse.img
# Pi 5 (16k pages)
build_one 2712 bcm2712_defconfig kernel-morse_2712.img
