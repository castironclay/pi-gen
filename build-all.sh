#!/bin/bash
# Builds the kernels only if their outputs are missing, then builds the image.
# Set REBUILD_KERNEL=1 to force a kernel rebuild (e.g. after changing versions).
# Any arguments are passed on to build-docker.sh.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

FILES_DIR=stage2/10-morse-kernel/files
missing=0
for f in kernel-morse.img kernel-morse_2712.img modules-v8.tgz modules-2712.tgz; do
	[ -f "${FILES_DIR}/${f}" ] || missing=1
done

if [ "${REBUILD_KERNEL:-0}" = "1" ] || [ "${missing}" = "1" ]; then
	./kernel/build-kernel.sh
else
	echo "Kernel files present in ${FILES_DIR}, skipping kernel build (REBUILD_KERNEL=1 to force)"
fi

# A stale container would reuse the old rootfs, so remove it first
docker rm -v pigen_work 2>/dev/null || true

PRESERVE_CONTAINER=1 ./build-docker.sh "$@"
