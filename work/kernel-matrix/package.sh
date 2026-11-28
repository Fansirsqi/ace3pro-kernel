#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname "$(realpath "$0")")
source "$scripts/versions.sh"
root=$(realpath -m "${ACE3PRO_KERNEL_ROOT:-$scripts/../..}")
image=$(realpath "${1:?Supply an Image}")
output=$(realpath -m "${2:?Supply a ZIP output path}")
label=${3:?Supply a build label}
zip_tool=${4:?Supply the soong_zip executable}
anykernel=$root/work/AnyKernel3-official
cache=$root/work/kernel-matrix/upstream
debian=https://deb.debian.org/debian/pool/main/b/busybox

ACE3PRO_KERNEL_ROOT="$root" bash "$scripts/prepare.sh" package
staging=$(mktemp -d)
trap 'rm -rf -- "$staging"' EXIT
package=$staging/package
mkdir -p "$package/tools"

download() {
    local url=$1 name=$2 digest=$3
    (
        flock 9
        if [[ ! -f $cache/$name ]] ||
            ! (cd "$cache" && printf '%s  %s\n' "$digest" "$name" | sha256sum -c --status); then
            curl --fail --silent --show-error --location --retry 3 --retry-all-errors \
                "$url" -o "$staging/$name"
            (cd "$staging" && printf '%s  %s\n' "$digest" "$name" | sha256sum -c)
            mv -f "$staging/$name" "$cache/$name"
        fi
    ) 9>"$cache/.$name.lock"
}

download "$debian/$busybox_deb" "$busybox_deb" "$busybox_deb_hash"
download "https://github.com/topjohnwu/Magisk/releases/download/$magisk_tag/app-debug.apk" \
    "Magisk-$magisk_tag.apk" "$magisk_apk_hash"
git -C "$anykernel" archive "$anykernel_rev" LICENSE META-INF tools/ak3-core.sh |
    tar -xf - -C "$package"
GIT_CEILING_DIRECTORIES="$staging" git -C "$package" apply "$scripts/anykernel-write.patch"

ar p "$cache/$busybox_deb" data.tar.xz | tar -xJf - -C "$staging"
install -m 755 "$staging/bin/busybox" "$package/tools/busybox"
cp "$staging/usr/share/doc/busybox-static/copyright" "$package/LICENSE-BusyBox"
cp "$scripts/../../LICENSE" "$package/COPYING-BusyBox"
unzip -p "$cache/Magisk-$magisk_tag.apk" lib/arm64-v8a/libmagiskboot.so > "$package/tools/magiskboot"
chmod 755 "$package/tools/magiskboot"
cp "$scripts/GPL-3.0.txt" "$package/COPYING-Magiskboot"
cp "$scripts/firmware.sh" "$package/"
sed "s/^kernel\.string=.*/kernel.string=$label | PJX110_15.0.0.860(CN01)/" \
    "$scripts/anykernel.sh" > "$package/anykernel.sh"
cp "$image" "$package/Image"
"$zip_tool" -o "$output" -C "$package" -D "$package"
unzip -tq "$output"

if [[ ${ACE3PRO_SOURCE_ARCHIVE:-0} == 1 ]]; then
    busybox_upstream=busybox_1.35.0.orig.tar.bz2
    busybox_debian=busybox_1.35.0-4+deb12u1.debian.tar.xz
    download "$debian/$busybox_upstream" "$busybox_upstream" \
        faeeb244c35a348a334f4a59e44626ee870fb07b6884d68c10ae8bc19f83a694
    download "$debian/$busybox_debian" "$busybox_debian" \
        1cacbe095ef4880ea7879933c8e3c5075d1527cd6fbcb626a9b41e5daefd1a46
    tar -C "$cache" -cf "$(dirname "$output")/busybox-source.tar" "$busybox_upstream" "$busybox_debian"
fi
