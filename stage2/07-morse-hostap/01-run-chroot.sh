#!/bin/bash -e

cd /tmp
rm -rf hostap
git clone https://github.com/MorseMicro/hostap.git
cd hostap
git checkout mm8108-2.3.1

# Same flags as the cross-build, minus the STAGING_DIR paths: building in
# the image's own chroot, libnl3/openssl headers and libs are in system paths.
export CFLAGS="-Wno-error=sign-compare -Wno-error=deprecated-declarations"
export BINDIR=/usr/sbin

for dir in hostapd wpa_supplicant; do
	make -C "$dir" clean || true
	cp "$dir/defconfig" "$dir/.config"
	if [ "$dir" = wpa_supplicant ]; then
		# Mesh support is commented out in the defconfig
		sed -i 's/^#CONFIG_MESH=y/CONFIG_MESH=y/' "$dir/.config"
		grep -q '^CONFIG_MESH=y' "$dir/.config"
	fi
	make -C "$dir" -j"$(nproc)"
	make -C "$dir" install
done

cd /
rm -rf /tmp/hostap
