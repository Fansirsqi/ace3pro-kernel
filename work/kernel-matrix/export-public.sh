#!/usr/bin/env bash
set -euo pipefail

root=$(realpath "$(dirname "$(realpath "$0")")/../..")
output=$(realpath -m "${1:-$root/out/ace3pro-public-source.tar.gz}")
mkdir -p "$(dirname "$output")"
staging=$(mktemp "$(dirname "$output")/.ace3pro-public.XXXXXXXX")
trap 'rm -f -- "$staging"' EXIT
tar -C "$root" -czf "$staging" \
    .gitignore .github/workflows/build-ace3pro-kernel.yml .github/workflows/build-variant.yml \
    README.md README.en.md BUILD.md BUILD.en.md UPDATE.md UPDATE.en.md LICENSE LICENSE.md \
    work/kernel-matrix/{GPL-3.0.txt,anykernel.sh,anykernel-write.patch,build.sh,droidspace.patch,export-public.sh,firmware.sh,package.sh,prepare.sh,release.sh,versions.sh}
chmod 644 "$staging"
mv -f "$staging" "$output"
printf '%s\n' "$output"
