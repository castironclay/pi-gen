#!/bin/bash -e

cd /tmp
rm -rf morse-firmware
git clone --depth 1 --branch mm8108-2.3.1 https://github.com/MorseMicro/morse-firmware.git
cd morse-firmware

# Stage the files flat in a temp dir. cp -a keeps the bcf_boardtype_*.bin
# symlinks as symlinks instead of copying the target under each name.
STAGE=/tmp/morse-fw
rm -rf "$STAGE"
mkdir -p "$STAGE"
find bcf/morsemicro firmware \( -type f -o -type l \) -name '*.bin' -exec cp -a -t "$STAGE" {} +

# Default BCF for cards that ask for bcf_default.bin
ln -s bcf_mf15457.bin "$STAGE/bcf_default.bin"

# Fail the build if any symlink would dangle
for f in "$STAGE"/*.bin; do
	[ -e "$f" ] || { echo "dangling: $f"; exit 1; }
done

install -d -m 755 /lib/firmware
cp -a -t /lib/firmware "$STAGE"/*.bin

cd /
rm -rf /tmp/morse-firmware "$STAGE"
