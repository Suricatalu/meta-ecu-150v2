# boot.scr for Canonical's Ubuntu 24.04 Server image on ECU-150v2.
# Goes to partition 1 (system-boot) of the Ubuntu image. U-Boot patch 0003
# (ecu150v2_ubuntu_boot) loads it from the boot device, sets mmcdev to the
# U-Boot mmc number of that device and opteeoverlay to "yes", then runs it.
# Same steps as boot_classic in Canonical's U-Boot for the i.MX 8M Plus EVK,
# and the same addresses except kernel_addr_r.

# Stop the MSP430 watchdog countdown that starts after a SoC reset: drive WDI
# (GPIO4_IO20) low, then high. board_late_init() in patch 0003 does it too;
# doing it here as well keeps this script usable with a U-Boot that does not.
gpio clear GPIO4_20
sleep 1
gpio set GPIO4_20

# booti unpacks the gzip vmlinuz in kernel_comp_addr_r (80 MiB, up to
# 0x55000000 where the Linux M7 reserved area starts) into kernel_addr_r.
#
# kernel_addr_r differs from boot_classic, which uses 0x40400000. OP-TEE
# leaves its DT overlay at 0x43200000. The unpacked 6.8.0-1025-imx kernel
# (47.4 MiB) would overwrite it, and U-Boot then skips the overlay without
# an error. From 0x44000000 the kernel has 64 MiB up to fdt_addr_r.
setenv kernel_addr_r      0x44000000
setenv fdt_addr_r         0x48000000
setenv ramdisk_addr_r     0x48800000
setenv kernel_comp_addr_r 0x50000000
setenv kernel_comp_size   0x5000000
setenv bootargs "console=ttymxc1,115200 root=LABEL=writable rootwait rw"
load mmc ${mmcdev}:2 ${kernel_addr_r} /boot/vmlinuz
load mmc ${mmcdev}:2 ${ramdisk_addr_r} /boot/initrd.img
setenv rd_size ${filesize}
load mmc ${mmcdev}:2 ${fdt_addr_r} /boot/imx8mp-ecu150v2.dtb

# Apply the OP-TEE DT overlay at booti: it disables the CAAM job ring that
# OP-TEE uses (jr@3000). ecu150v2_ubuntu_boot already sets this; set it again
# so a manual "source" at the U-Boot prompt behaves the same.
setenv opteeoverlay yes
booti ${kernel_addr_r} ${ramdisk_addr_r}:${rd_size} ${fdt_addr_r}
