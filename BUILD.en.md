# Build guide

[简体中文](BUILD.md) · [Home](README.en.md) · [Update guide](UPDATE.en.md)

## Options

| `kernel` | `droidspace` | `susfs` | Output |
| --- | --- | --- | --- |
| `official` | `off` / `on` | `off` | Official KernelSU `v3.3.1`, version code `32680` |
| `bakasu` | `off` / `on` | `off` | BakaSU `v4.2.0-rc3`, version code `35286` |
| `bakasu` | `off` / `on` | `on` | BakaSU + SUSFS `v2.3.0`, local output |

Each option accepts `all`. Selecting `all` for all three produces six variants. With `kernel=all`, the SUSFS selection applies only to BakaSU. With `kernel=official`, `susfs=on` and `susfs=all` fail validation. Defaults are `official / off / off`.

## Local builds

Use Linux x86-64. Allow at least 100 GB for multiple variants and set `JOBS` to suit available RAM. Install these dependencies on Ubuntu 24.04.

```bash
sudo apt-get update
sudo apt-get install -y build-essential bc bison flex libelf-dev libssl-dev \
  libncurses-dev perl python3 rsync git curl unzip cpio xz-utils util-linux pkg-config binutils

bash work/kernel-matrix/build.sh
bash work/kernel-matrix/build.sh --kernel bakasu --droidspace on
bash work/kernel-matrix/build.sh --list --kernel all --droidspace all --susfs all
JOBS=8 bash work/kernel-matrix/build.sh --configure-only --kernel all --droidspace all
```

The first build fetches pinned source and toolchains from OnePlus OSS, CodeLinaro, and the selected root provider. Official KernelSU lives in `src/kernel_platform/KernelSU-official/` and BakaSU in `src/kernel_platform/KernelSU/`. Builds use pinned commits and per-variant directories under `work/kernel-matrix/builds/`. DroidSpace uses the checked-in `task_struct` ABI patch and settings in the build script. The kernel retains `CONFIG_MODVERSIONS=y`.

The default output is `out/matrix/<variant>/`. Set `ACE3PRO_KERNEL_ROOT` to put sources and build caches on a dedicated writable disk, or `ACE3PRO_DIST_DIR` to change the output path. Set `ACE3PRO_SOURCE_ARCHIVE=1` to generate corresponding source bundles for `susfs=off`. `Image` is the raw kernel. Use `AK3_*.zip` for flashing.

To rebuild a Release, check out its Git tag and choose options using `variant`, `droidspace`, and `susfs` from `build-info.txt`. The `kernel-source.tar.xz` archive contains the kernel tree, driver source, and configuration used in that build. The build script retrieves the pinned driver's Git history to compute the version code expected by the Manager.

### Existing SUSFS workspace

`--kernel bakasu --susfs on` uses an existing local SUSFS integration. Point the build at a workspace containing the applied OnePlus and BakaSU compatibility changes and the pinned SUSFS checkout in `work/susfs4ksu/`. See [versions.sh](work/kernel-matrix/versions.sh) for the revisions and [licensing](LICENSE.md) for public distribution scope.

```bash
ACE3PRO_KERNEL_ROOT=/path/to/existing-workspace \
  bash work/kernel-matrix/build.sh --kernel bakasu --susfs on --droidspace on
```

## GitHub Actions

Label a Linux x64 self-hosted runner that supports Node 24 Actions `ace3pro-kernel` and install the dependencies above. Optionally set `ACE3PRO_KERNEL_ROOT` to a dedicated persistent cache path. For SUSFS builds, set `ACE3PRO_SUSFS_ROOT` to the existing integration workspace. SUSFS builds write to its `out/ci/<tag>/<variant>/` directory.

Run **Actions → Build OnePlus Ace 3 Pro kernel → Run workflow**. The four `susfs=off` variants build independently. A GitHub-hosted job verifies each successful build, uploads all assets to a draft Release, and publishes it. The tag includes the run ID, attempt number, and variant. The Release job uses `contents: write` and the compile job uses `contents: read`. See the [update guide](UPDATE.en.md) for BakaSU Manager APK distribution.
