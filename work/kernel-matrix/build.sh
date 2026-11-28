#!/usr/bin/env bash
set -euo pipefail

script=$(realpath "$0")
scripts=$(dirname "$script")
root=$(realpath -m "${ACE3PRO_KERNEL_ROOT:-$scripts/../..}")
source "$scripts/versions.sh"
kernel_choice=official
droidspace_choice=off
susfs_choice=off
mode=build

die() {
    printf '%s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
Usage: bash work/kernel-matrix/build.sh [options]
  --kernel official|bakasu|all  (default: official)
  --droidspace off|on|all       (default: off)
  --susfs off|on|all            (default: off; applies to BakaSU)
  --list                        Print the selected matrix as JSON
  --configure-only              Prepare sources and resolve Kconfig
  --help                        Show this help

Environment: ACE3PRO_KERNEL_ROOT, ACE3PRO_DIST_DIR, ACE3PRO_SOURCE_ARCHIVE, JOBS
EOF
}

while (($#)); do
    case "$1" in
        --kernel|--droidspace|--susfs)
            (($# >= 2)) || die "Missing value for $1"
            case "$1" in
                --kernel) kernel_choice=$2 ;;
                --droidspace) droidspace_choice=$2 ;;
                --susfs) susfs_choice=$2 ;;
            esac
            shift 2
            ;;
        --list) mode=list; shift ;;
        --configure-only) mode=config; shift ;;
        --help|-h) usage; exit ;;
        *) die "Unknown option: $1" ;;
    esac
done

case "$kernel_choice" in official|bakasu|all) ;; *) die "Invalid --kernel: $kernel_choice" ;; esac
case "$droidspace_choice" in off|on|all) ;; *) die "Invalid --droidspace: $droidspace_choice" ;; esac
case "$susfs_choice" in off|on|all) ;; *) die "Invalid --susfs: $susfs_choice" ;; esac
if [[ $kernel_choice == official && $susfs_choice != off ]]; then
    die "SUSFS is only available with BakaSU."
fi

name_variant() {
    local name=$1
    [[ $2 != on ]] || name+=-droidspace
    [[ $3 != on ]] || name+=-susfs
    printf '%s' "$name"
}

matrix=()
for kernel in official bakasu; do
    [[ $kernel_choice == all || $kernel_choice == "$kernel" ]] || continue
    for droidspace in off on; do
        [[ $droidspace_choice == all || $droidspace_choice == "$droidspace" ]] || continue
        for susfs in off on; do
            if [[ $kernel == official ]]; then
                [[ $susfs == off ]] || continue
            else
                [[ $susfs_choice == all || $susfs_choice == "$susfs" ]] || continue
            fi
            variant=$(name_variant "$kernel" "$droidspace" "$susfs")
            matrix+=("$kernel $droidspace $susfs $variant")
        done
    done
done

if [[ $mode == list ]]; then
    separator=
    printf '{"include":['
    for row in "${matrix[@]}"; do
        read -r kernel droidspace susfs variant <<< "$row"
        printf '%s{"kernel":"%s","droidspace":"%s","susfs":"%s","variant":"%s"}' \
            "$separator" "$kernel" "$droidspace" "$susfs" "$variant"
        separator=,
    done
    printf ']}\n'
    exit
fi

platform=$root/src/kernel_platform
base=$platform/common
legacy_bakasu=$platform/KernelSU
official=$platform/KernelSU-official
build_root=$root/work/kernel-matrix/builds
dist_root=$(realpath -m "${ACE3PRO_DIST_DIR:-$root/out/matrix}")
clang=$platform/prebuilts/clang/host/linux-x86/clang-r487747c/bin
tools=$platform/prebuilts/kernel-build-tools/linux-x86/bin
vendor=$root/work/kernel-matrix/upstream/oplus-vendor
[[ ! -e $root/src/.git ]] || vendor=$root/src
jobs=${JOBS:-$(nproc)}
[[ $jobs =~ ^[1-9][0-9]*$ ]] || die "JOBS must be a positive integer."
export PATH="$clang:$tools:$PATH"
export ARCH=arm64 SUBARCH=arm64 LLVM=1 LLVM_IAS=1 CROSS_COMPILE=aarch64-linux-gnu-
export PAHOLE="$tools/pahole"
export KBUILD_BUILD_USER=kernel KBUILD_BUILD_HOST=dsh KBUILD_BUILD_VERSION=1
export HOSTCFLAGS="-Wno-error -Wno-incompatible-pointer-types-discards-qualifiers"
export KBUILD_HOSTCFLAGS="$HOSTCFLAGS"
unset KSU_EXPECTED_SIZE KSU_EXPECTED_HASH KSU_PACKAGE_NAME KSU_IS_PR_BUILD

if [[ $mode == build ]]; then
    command -v bc >/dev/null || die "Install bc or put it on PATH."
fi

mkdir -p "$build_root"

require_config() {
    grep -qxF -- "$2" "$1" || die "Kconfig dropped $2 ($1)"
}

build_variant() (
    local kernel=$1 droidspace=$2 susfs=$3 variant=$4
    local variant_dir=$build_root/$variant
    local suffix provider provider_rev version version_code feature_suffix=
    local -a feature_config=()
    mkdir -p "$variant_dir"
    exec 9>"$variant_dir/.lock"
    flock 9

    ACE3PRO_KERNEL_ROOT="$root" bash "$scripts/prepare.sh" "$kernel"
    [[ -x $clang/clang && -x $tools/pahole ]] || die "Missing kernel toolchain under $platform/prebuilts."
    [[ $mode != build || -x $tools/soong_zip ]] || die "Missing soong_zip under $tools."

    if [[ $kernel == official ]]; then
        provider=$official
        provider_rev=$official_rev
        version=KernelSU-$official_tag
        version_code=$official_code
        suffix=KernelSU
    else
        provider=$legacy_bakasu
        provider_rev=$bakasu_rev
        version=BakaSU-$bakasu_code
        version_code=$bakasu_code
        suffix=BakaSU
        feature_config+=(-e TRACEPOINTS)
        if [[ $susfs == on ]]; then
            feature_config+=(-d KSU_TRACEPOINT_HOOK -e KSU_SUSFS -d KSU_SUSFS_PRIORITY_UID_FILTER)
            feature_suffix+=-SUSFS
        else
            feature_config+=(-e KSU_TRACEPOINT_HOOK -d KSU_SUSFS)
        fi
    fi
    git -C "$provider" cat-file -e "$provider_rev^{commit}" || die "Missing root provider revision $provider_rev."
    [[ $(git -C "$provider" rev-parse --is-shallow-repository) == false ]] ||
        die "A full checkout of $provider is required for the driver version code."

    local staging
    local -a vendor_files=(locking_main.h oplus_locking.c sa_common_struct.h)
    staging=$(mktemp -d "$variant_dir/.prepare.XXXXXXXX")
    trap 'rm -rf -- "$staging"' EXIT
    git -C "$vendor" show "$vendor_rev:vendor/oplus/kernel/synchronize/oplus_locking.h" > "$staging/locking_main.h"
    git -C "$vendor" show "$vendor_rev:vendor/oplus/kernel/synchronize/oplus_locking.c" > "$staging/oplus_locking.c"
    git -C "$vendor" show "$vendor_rev:vendor/oplus/kernel/cpu/sched/sched_assist/sa_common_struct.h" > "$staging/sa_common_struct.h"
    if [[ $droidspace == on ]]; then
        feature_suffix+=-DroidSpace
        cp "$scripts/droidspace.patch" "$staging/"
        for option in SYSVIPC POSIX_MQUEUE IPC_NS USER_NS PID_NS NETFILTER_XT_SET \
            NETFILTER_XT_TARGET_LOG NETFILTER_XT_MATCH_ADDRTYPE NETFILTER_XT_MATCH_RECENT \
            IP_SET IP_SET_HASH_IP IP_SET_HASH_NET IP6_NF_NAT IP6_NF_TARGET_MASQUERADE \
            DEVTMPFS MACVLAN TMPFS_POSIX_ACL TMPFS_XATTR; do
            feature_config+=(-e "$option")
        done
    fi
    if [[ $susfs == on ]]; then
        [[ ${ACE3PRO_SOURCE_ARCHIVE:-0} != 1 ]] || die "The public source bundle excludes the local SUSFS integration."
        [[ -f $base/fs/susfs.c && -f $base/include/linux/susfs.h ]] ||
            die "SUSFS requires the existing local integration. See BUILD.md."
        git -C "$base" diff --binary "$oneplus_rev" -- drivers/input/input.c fs/Makefile fs/exec.c \
            fs/namei.c fs/namespace.c fs/notify/fdinfo.c fs/open.c fs/proc/base.c fs/proc/bootconfig.c \
            fs/proc/fd.c fs/proc/task_mmu.c fs/proc_namespace.c fs/read_write.c fs/readdir.c \
            fs/stat.c fs/statfs.c fs/super.c kernel/kallsyms.c kernel/reboot.c kernel/sys.c mm/memory.c security/selinux/avc.c \
            > "$staging/susfs.patch"
        git -C "$legacy_bakasu" diff --binary "$bakasu_rev" -- kernel/manager/throne_tracker.c \
            kernel/selinux/sepolicy.c kernel/supercall/dispatch.c kernel/tools/susfs_compat.mk \
            > "$staging/bakasu-compat.patch"
        for overlay in susfs.patch bakasu-compat.patch; do
            [[ -s $staging/$overlay ]] || die "Missing legacy $overlay."
        done
        local file
        for file in fs/susfs.c include/linux/susfs.h include/linux/susfs_def.h; do
            git -C "$root/work/susfs4ksu" show "$susfs_rev:kernel_patches/$file" > "$staging/${file##*/}"
            cmp -s "$staging/${file##*/}" "$base/$file" || die "Local $file differs from the pinned SUSFS file."
        done
    fi

    local fingerprint generation common obj config
    fingerprint=$(
        cd "$staging"
        {
            printf '%s\n' "$oneplus_rev" "$vendor_rev" "$provider_rev" "$clang_rev" "$tools_rev"
            sha256sum < "$script"
            sha256sum "${vendor_files[@]}"
            if [[ $droidspace == on ]]; then sha256sum droidspace.patch; fi
            if [[ $susfs == on ]]; then
                sha256sum susfs.patch bakasu-compat.patch susfs.c susfs.h susfs_def.h
            fi
        } | sha256sum | cut -c1-16
    )
    generation=$variant_dir/$fingerprint
    common=$generation/common
    obj=$generation/obj
    config=$obj/.config

    if [[ ! -d $generation ]]; then
        local source=$staging/source
        mkdir -p "$source/common"
        git -C "$base" archive "$oneplus_rev" | tar -xf - -C "$source/common"
        git clone --quiet --shared --no-checkout "$provider" "$source/KernelSU"
        git -C "$source/KernelSU" checkout --quiet --detach "$provider_rev"
        ln -s ../../KernelSU/kernel "$source/common/drivers/kernelsu"
        printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> "$source/common/drivers/Makefile"
        sed -i '/^endmenu$/i source "drivers/kernelsu/Kconfig"' "$source/common/drivers/Kconfig"

        local vendor_driver driver vendor_file
        for vendor_file in "${vendor_files[@]}"; do
            driver=$source/common/kernel/locking/$vendor_file
            unlink "$driver"
            cp "$staging/$vendor_file" "$driver"
        done
        for vendor_driver in oplus_resctrl storage; do
            driver=$source/common/drivers/soc/oplus/$vendor_driver
            unlink "$driver"
            mkdir "$driver"
            : > "$driver/Makefile"
        done
        printf 'config OPLUS_RESCTRL\n\ttristate "OPLUS Resource Control"\n' \
            > "$source/common/drivers/soc/oplus/oplus_resctrl/Kconfig"
        printf 'config OPLUS_STORAGE\n\ttristate "OPLUS Storage"\n' \
            > "$source/common/drivers/soc/oplus/storage/Kconfig"
        sed -i \
            -e 's/^#ifndef OPENSSL_IS_BORINGSSL$/#if !defined(OPENSSL_IS_BORINGSSL) \&\& !defined(OPENSSL_NO_ENGINE)/' \
            -e 's/^#ifdef OPENSSL_IS_BORINGSSL$/#if defined(OPENSSL_IS_BORINGSSL) || defined(OPENSSL_NO_ENGINE)/' \
            -e 's/BoringSSL does not support extracting from PKCS#11/This OpenSSL build does not support extracting from PKCS#11/' \
            "$source/common/certs/extract-cert.c"

        if [[ $droidspace == on ]]; then
            GIT_CEILING_DIRECTORIES="$source" git -C "$source/common" apply "$staging/droidspace.patch"
        fi
        if [[ $susfs == on ]]; then
            GIT_CEILING_DIRECTORIES="$source" git -C "$source/common" apply "$staging/susfs.patch"
            git -C "$source/KernelSU" apply "$staging/bakasu-compat.patch"
            cp "$staging/susfs.c" "$source/common/fs/"
            cp "$staging/susfs.h" "$staging/susfs_def.h" "$source/common/include/linux/"
        fi
        mv -T "$source" "$generation"
    fi

    local -a kbuild=(make -C "$common" O="$obj" LOCALVERSION=)
    mkdir -p "$obj"
    printf '\n=== %s ===\n' "$variant"
    "${kbuild[@]}" gki_defconfig
    "$common/scripts/config" --file "$config" -e KSU -d LTO_NONE -d LTO_CLANG_FULL -e LTO_CLANG_THIN \
        -d LOCALVERSION_AUTO --set-str LOCALVERSION "-android14-$suffix$feature_suffix" "${feature_config[@]}"
    "${kbuild[@]}" olddefconfig

    local option index
    require_config "$config" CONFIG_KSU=y
    require_config "$config" CONFIG_MODVERSIONS=y
    require_config "$config" CONFIG_LTO_CLANG_THIN=y
    for ((index=0; index<${#feature_config[@]}; index+=2)); do
        option=${feature_config[index+1]}
        if [[ ${feature_config[index]} == -e ]]; then
            require_config "$config" "CONFIG_$option=y"
        fi
    done
    if [[ $susfs == off ]]; then
        [[ ! -e $common/fs/susfs.c ]] || die "Unexpected SUSFS source in $variant."
        ! grep -q '^CONFIG_KSU_SUSFS.*=y$' "$config" || die "Unexpected SUSFS config in $variant."
    fi
    if [[ $droidspace == off ]]; then
        ! grep -qE '^CONFIG_(SYSVIPC|IPC_NS|USER_NS|PID_NS)=y$' "$config" ||
            die "Unexpected DroidSpace config in $variant."
    else
        require_config "$config" CONFIG_ANDROID_KABI_RESERVE=y
    fi
    printf 'Kconfig: %s\n' "$config"
    [[ $mode == build ]] || exit 0

    local flags="-fdebug-prefix-map=$common=. -fmacro-prefix-map=$common=. -ffile-prefix-map=$common=."
    local linker=$generation/ld-wrapper
    printf '#!/usr/bin/env bash\nexec ld.lld "$@" --thinlto-jobs=%s\n' "$jobs" > "$linker"
    chmod +x "$linker"
    "${kbuild[@]}" -j"$jobs" LD="$linker" HOSTLD="$linker" \
        KCFLAGS="$flags -no-canonical-prefixes -fdiagnostics-color=never -Qunused-arguments -Wno-unused-command-line-argument -D__ANDROID_COMMON_KERNEL__ -Wno-error -pipe -O2" \
        KCPPFLAGS="$flags -DCONFIG_OPTIMIZE_INLINING" Image 2>&1 | tee "$obj/build.log"

    if [[ $kernel == official ]]; then
        grep -Fxq -- "-- KernelSU version: $version_code" "$obj/build.log" ||
            die "Unexpected KernelSU version code."
    else
        grep -Fxq -- "-- BakaSU version code: $version_code" "$obj/build.log" ||
            die "Unexpected BakaSU version code."
    fi

    local release=$staging/release
    local archive="AK3_OnePlus_Ace_3_Pro_A15_6.1.118_${version}${feature_suffix}.zip"
    mkdir -p "$release" "$dist_root/$variant"
    cp "$obj/arch/arm64/boot/Image" "$release/Image"
    ACE3PRO_KERNEL_ROOT="$root" bash "$scripts/package.sh" \
        "$release/Image" "$release/$archive" "$version ($variant)" "$tools/soong_zip"
    cp "$config" "$release/kernel.config"
    cp "$obj/build.log" "$release/build.log"
    printf 'firmware=PJX110_15.0.0.860(CN01)\noneplus=%s\nvendor=%s\nprovider=%s\nprovider_version_code=%s\nvariant=%s\ndroidspace=%s\nsusfs=%s\nclang=%s\nbuild_tools=%s\nanykernel=%s\nsource_fingerprint=%s\n' \
        "$oneplus_rev" "$vendor_rev" "$provider_rev" "$version_code" "$variant" "$droidspace" "$susfs" \
        "$clang_rev" "$tools_rev" "$anykernel_rev" "$fingerprint" > "$release/build-info.txt"
    if [[ ${ACE3PRO_SOURCE_ARCHIVE:-0} == 1 ]]; then
        tar -C "$generation" -cf - common KernelSU/{kernel,uapi} \
            -C "$release" kernel.config build-info.txt |
            xz -T"$jobs" -3 > "$release/kernel-source.tar.xz"
    fi
    (
        cd "$release"
        shopt -s nullglob
        sha256sum Image "$archive" kernel.config build-info.txt *.tar.xz *.tar > SHA256SUMS.txt
    )
    cp "$release/"* "$dist_root/$variant/"
    printf 'Artifacts: %s\n' "$dist_root/$variant"
)

failed=0
for row in "${matrix[@]}"; do
    read -r kernel droidspace susfs variant <<< "$row"
    set +e
    (set -e; build_variant "$kernel" "$droidspace" "$susfs" "$variant")
    result=$?
    set -e
    if ((result != 0)); then
        printf 'Failed: %s (exit %s)\n' "$variant" "$result" >&2
        failed=1
    fi
done
exit "$failed"
