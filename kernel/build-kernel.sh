#!/bin/bash -e
# Builds the Morse Micro kernels (Pi 4 / Zero 2 W / Pi 3, and Pi 5) in an
# arm64 Debian container and drops the artifacts where pi-gen picks them up.
# Run this on your own, only when the kernel or driver version changes.
#
#   ./kernel/build-kernel.sh            # build
#   docker volume rm morse-kernel-build # free the cached source/build tree

cd "$(dirname "$0")"
OUT="$(cd .. && pwd)/stage2/10-morse-kernel/files"
mkdir -p "$OUT"

# Apple Silicon / arm64 Linux: build natively. x86_64: run an x86_64 container
# and cross-compile (build-in-container.sh detects this), because emulating an
# arm64 container on x86_64 would be many times slower.
case "$(uname -m)" in
	arm64|aarch64) PLATFORM=linux/arm64 ;;
	*) PLATFORM=linux/amd64 ;;
esac

docker run --rm --platform "$PLATFORM" \
	-v morse-kernel-build:/build \
	-v "$OUT":/out \
	-v "$(pwd)/build-in-container.sh":/build-in-container.sh:ro \
	debian:trixie bash /build-in-container.sh

ls -lh "$OUT"
