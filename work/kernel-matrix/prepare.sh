#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname "$(realpath "$0")")
source "$scripts/versions.sh"
root=$(realpath -m "${ACE3PRO_KERNEL_ROOT:-$scripts/../..}")
platform=$root/src/kernel_platform
upstream=$root/work/kernel-matrix/upstream
provider=${1:?Specify official, bakasu or package}
case "$provider" in official|bakasu|package) ;; *) exit 2 ;; esac

mkdir -p "$upstream"
exec 9>"$upstream/.prepare.lock"
flock 9

fetch_source() (
    local destination=$1 url=$2 revision=$3 history=$4
    local -a fetch_args=(--quiet)
    [[ $history != shallow ]] || fetch_args+=(--depth 1)
    if [[ -e $destination/.git ]]; then
        if ! git -C "$destination" cat-file -e "$revision^{commit}" 2>/dev/null; then
            git -C "$destination" fetch "${fetch_args[@]}" "$url" "$revision"
        fi
        return
    fi
    mkdir -p "$(dirname "$destination")"
    local checkout
    checkout=$(mktemp -d "$(dirname "$destination")/.checkout.XXXXXXXX")
    trap 'rm -rf -- "$checkout"' EXIT
    if [[ $history == full ]]; then
        git clone --quiet --no-checkout "$url" "$checkout"
        if ! git -C "$checkout" cat-file -e "$revision^{commit}" 2>/dev/null; then
            git -C "$checkout" fetch --quiet origin "$revision"
        fi
    else
        git -C "$checkout" init --quiet
        git -C "$checkout" remote add origin "$url"
        git -C "$checkout" fetch "${fetch_args[@]}" origin "$revision"
    fi
    git -C "$checkout" checkout --quiet --detach "$revision"
    mv -T "$checkout" "$destination"
)

if [[ $provider == package ]]; then
    fetch_source "$root/work/AnyKernel3-official" https://github.com/osm0sis/AnyKernel3 "$anykernel_rev" shallow
    exit
fi

fetch_source "$platform/common" https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8650 "$oneplus_rev" shallow
vendor=$upstream/oplus-vendor
[[ ! -e $root/src/.git ]] || vendor=$root/src
fetch_source "$vendor" https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8650 "$vendor_rev" shallow
fetch_source "$platform/prebuilts/clang/host/linux-x86" \
    https://git.codelinaro.org/clo/la/kernelplatform/prebuilts-master/clang/host/linux-x86 "$clang_rev" shallow
fetch_source "$platform/prebuilts/kernel-build-tools" \
    https://git.codelinaro.org/clo/la/kernel/prebuilts/build-tools "$tools_rev" shallow
if [[ $(git -C "$platform/prebuilts/clang/host/linux-x86" rev-parse HEAD) != "$clang_rev" ||
      $(git -C "$platform/prebuilts/kernel-build-tools" rev-parse HEAD) != "$tools_rev" ]]; then
    printf 'Toolchain revision changed. Set ACE3PRO_KERNEL_ROOT to a fresh cache path.\n' >&2
    exit 1
fi
if [[ $provider == official ]]; then
    fetch_source "$platform/KernelSU-official" https://github.com/tiann/KernelSU.git "$official_rev" full
else
    fetch_source "$platform/KernelSU" https://github.com/Baka-SU/BakaSU.git "$bakasu_rev" full
fi
