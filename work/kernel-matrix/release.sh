#!/usr/bin/env bash
set -euo pipefail

scripts=$(dirname "$(realpath "$0")")
source "$scripts/versions.sh"
kernel=${1:?Supply a root provider}
variant=${2:?Supply a variant}
tag=${3:?Supply a Release tag}
dist=$(realpath "${4:?Supply a release directory}")
: "${GITHUB_SHA:?Supply the build commit}"
: "${GH_REPO:?Supply the target repository}"
shopt -s nullglob

staging=$(mktemp -d)
trap 'rm -rf -- "$staging"' EXIT
notes=$staging/notes.md

cd "$dist"
archives=(AK3_*.zip)
[[ ${#archives[@]} == 1 && -f Image && -f kernel.config && -f build-info.txt &&
   -f kernel-source.tar.xz && -f busybox-source.tar ]]
sha256sum --strict -c SHA256SUMS.txt
grep -Fxq "variant=$variant" build-info.txt
grep -Fxq 'susfs=off' build-info.txt

case "$kernel" in
    official)
        provider_rev=$official_rev
        provider_code=$official_code
        manager=$official_apk
        manager_hash=$official_apk_hash
        manager_url="https://github.com/tiann/KernelSU/releases/download/$official_tag/$official_apk"
        manager_reference=$manager_url
        manager_source="https://github.com/tiann/KernelSU/tree/$official_rev"
        ;;
    bakasu)
        provider_rev=$bakasu_rev
        provider_code=$bakasu_code
        manager=$bakasu_apk
        manager_hash=$bakasu_apk_hash
        manager_url=${BAKASU_MANAGER_APK_URL:-}
        manager_reference="https://github.com/Baka-SU/BakaSU/actions/runs/$bakasu_run/artifacts/$bakasu_artifact"
        manager_source="https://github.com/Baka-SU/BakaSU/tree/$bakasu_rev"
        ;;
    *) exit 2 ;;
esac
grep -Fxq "provider=$provider_rev" build-info.txt
grep -Fxq "provider_version_code=$provider_code" build-info.txt

release_state=$(gh release view "$tag" --json isDraft --jq '.isDraft' 2>/dev/null || true)
case "$release_state" in
    false) exit 0 ;;
    true|'') ;;
    *) exit 1 ;;
esac

if [[ -n $manager_url ]]; then
    [[ $manager_url == https://* ]]
    curl --fail --silent --show-error --location --retry 3 \
        --proto '=https' --proto-redir '=https' --output "$staging/$manager" "$manager_url"
    (cd "$staging" && printf '%s  %s\n' "$manager_hash" "$manager" | sha256sum -c)
    manager_location="Attached / 已附带 \`$manager\`."
    manager_asset=("$staging/$manager")
else
    manager_location="[BakaSU Manager-release, build $bakasu_code / 上游指定管理器]($manager_reference). The Actions artifact requires a GitHub sign-in and is available until upstream expiration. / 下载需登录 GitHub，下载有效期由上游决定。"
    manager_asset=()
fi
printf 'name=%s\nversion_code=%s\nsha256=%s\nupstream=%s\nsource=%s\n' \
    "$manager" "$provider_code" "$manager_hash" "$manager_reference" "$manager_source" > "$staging/manager-info.txt"
assets=("${archives[0]}" Image kernel.config build-info.txt kernel-source.tar.xz busybox-source.tar
    "$staging/manager-info.txt" "${manager_asset[@]}")
sha256sum "${assets[@]}" | sed "s|  $staging/|  |" > "$staging/SHA256SUMS.txt"

cat > "$notes" <<EOF
**仅限 OnePlus Ace 3 Pro（PJX110）国行 ColorOS 15 \`PJX110_15.0.0.860(CN01)\`。**
**OnePlus Ace 3 Pro (PJX110) with China ColorOS 15 \`PJX110_15.0.0.860(CN01)\` only.**

刷机可能造成数据丢失或设备无法启动。测试范围限维护者本地环境，CI 仅构建和打包。刷机风险由使用者承担，在适用法律允许范围内，维护者不对损失承担责任。

Flashing can cause data loss or leave the device unbootable. Testing is limited to the maintainer's local environment. CI builds and packages the kernel. You assume the risk of flashing. The maintainers disclaim liability to the extent permitted by law.

- Build / 构建 — \`$variant\`, driver version / 驱动版本 \`$provider_code\`
- Manager / 管理器 — $manager_location
- Checksums / 校验 — \`SHA256SUMS.txt\` and / 与 \`manager-info.txt\`
- Kernel corresponding source / 内核对应源码 — \`kernel-source.tar.xz\`
- BusyBox corresponding source / BusyBox 对应源码 — \`busybox-source.tar\`
- [Manager source / 管理器源码]($manager_source)
- [Magiskboot source with pinned submodules / Magiskboot 源码及固定子模块](https://github.com/topjohnwu/Magisk/tree/$magisk_rev)
- [AnyKernel3 upstream / AnyKernel3 上游](https://github.com/osm0sis/AnyKernel3/tree/$anykernel_rev)
- [Build scripts, installer, licenses and update instructions / 构建脚本、安装器、协议和更新手册](https://github.com/$GH_REPO/tree/$GITHUB_SHA)
EOF

if [[ -z $release_state ]]; then
    gh release create "$tag" --target "$GITHUB_SHA" \
        --title "Ace 3 Pro · $variant · $tag" --notes-file "$notes" --draft --latest=false
fi
gh release upload "$tag" "${assets[@]}" "$staging/SHA256SUMS.txt" --clobber
gh release edit "$tag" --draft=false --latest=false --notes-file "$notes"
