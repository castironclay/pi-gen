#!/bin/bash -e

if [ "${ENABLE_CLOUD_INIT}" != "1" ]; then
	log "Skipping cloud-init stage"
	exit 0
fi

# some preseeding without any runtime effect if not modified
# install meta-data file for NoCloud data-source to work
install -v -m 755 files/meta-data "${ROOTFS_DIR}/boot/firmware/meta-data"
install -v -m 755 files/user-data "${ROOTFS_DIR}/boot/firmware/user-data"
install -v -m 755 files/network-config "${ROOTFS_DIR}/boot/firmware/network-config" 

# cloud.cfg lists a module (netplan_nm_patch) that the installed cloud-init
# does not ship; it only produces a "Could not find module" warning each boot.
sed -i '/^  - netplan_nm_patch$/d' "${ROOTFS_DIR}/etc/cloud/cloud.cfg"
! grep -q netplan_nm_patch "${ROOTFS_DIR}/etc/cloud/cloud.cfg"
