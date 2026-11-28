### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

properties() { '
kernel.string=OnePlus Ace 3 Pro | PJX110_15.0.0.860(CN01)
do.devicecheck=0
do.modules=0
do.systemless=0
do.cleanup=1
do.cleanuponabort=1
supported.versions=15
'; }

BLOCK=/dev/block/by-name/boot
IS_SLOT_DEVICE=1
SLOT_SELECT=active
RAMDISK_COMPRESSION=auto
PATCH_VBMETA_FLAG=0
NO_VBMETA_PARTITION_PATCH=1

. ./firmware.sh
set --
for prop in /system/build.prop /system_root/system/build.prop /system_root/build.prop \
    /vendor/build.prop /product/build.prop /product/etc/build.prop \
    /odm/etc/build.prop /system_ext/etc/build.prop; do
    [ ! -s "$prop" ] || set -- "$@" "$prop"
done
if [ "$#" -eq 0 ] || ! ace3pro_supported_firmware "$@"; then
    echo "Cannot verify PJX110_15.0.0.860(CN01) from the installed system. Stop." >&2
    exit 1
fi
case "$(uname -r)" in
    6.1.118|6.1.118-*) ;;
    *) echo "Expected Linux 6.1.118. Stop." >&2; exit 1 ;;
esac
active_slot=$(getprop ro.boot.slot_suffix 2>/dev/null)
case "$active_slot" in
    _a|_b) ;;
    *) echo "Cannot verify the active A/B slot. Stop." >&2; exit 1 ;;
esac

. tools/ak3-core.sh
[ "$BLOCK" = "/dev/block/by-name/boot$active_slot" ] && [ -b "$BLOCK" ] ||
    abort "Unexpected boot target: $BLOCK"
split_boot
flash_boot
