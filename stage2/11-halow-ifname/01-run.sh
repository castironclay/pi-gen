#!/bin/bash -e

# The HaLow interface must be wlan1 and the onboard Wi-Fi wlan0.
#
# The Morse driver names its interface wlan%d. If it loads before the onboard
# Wi-Fi it takes wlan0 and udev cannot rename it to wlan1 ("File exists").
# So: stop the driver from autoloading, and load it from a service that waits
# for the onboard Wi-Fi first. The udev rule stays as a safety net.
install -D -m 644 files/70-halow-ifname.rules "${ROOTFS_DIR}/etc/udev/rules.d/70-halow-ifname.rules"
install -D -m 644 files/morse-blacklist.conf "${ROOTFS_DIR}/etc/modprobe.d/morse-blacklist.conf"
install -D -m 644 files/morse-options.conf "${ROOTFS_DIR}/etc/modprobe.d/morse-options.conf"
install -D -m 755 files/halow-load "${ROOTFS_DIR}/usr/local/sbin/halow-load"
install -D -m 644 files/halow-morse.service "${ROOTFS_DIR}/etc/systemd/system/halow-morse.service"

on_chroot <<- EOF
	systemctl enable halow-morse.service
EOF
