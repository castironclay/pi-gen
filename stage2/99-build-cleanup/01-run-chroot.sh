#!/bin/bash -e

# Remove build-only packages. Runtime libs (libnl-*-200, libusb-1.0-0)
# were installed explicitly in 05-build-tools, so autoremove keeps them.
apt-get purge -y \
	pkg-config libnl-3-dev libnl-genl-3-dev libnl-route-3-dev \
	libusb-dev libusb-1.0-0-dev fakeroot build-essential libncurses-dev \
	libssl-dev flex libelf-dev bison device-tree-compiler bc
apt-get autoremove -y --purge
apt-get clean
