# 构建手册

[English](BUILD.en.md) · [首页](README.md) · [更新手册](UPDATE.md)

## 选项

| `kernel` | `droidspace` | `susfs` | 输出 |
| --- | --- | --- | --- |
| `official` | `off` / `on` | `off` | 官方 KernelSU `v3.3.1`，版本码 `32680` |
| `bakasu` | `off` / `on` | `off` | BakaSU `v4.2.0-rc3`，版本码 `35286` |
| `bakasu` | `off` / `on` | `on` | BakaSU + SUSFS `v2.3.0`，本地输出 |

各选项可填 `all`，全选展开为六种组合。`kernel=all` 时 `susfs` 选择仅作用于 BakaSU。指定 `kernel=official` 时，`susfs=on` 或 `all` 会报错。三个选项的默认值为 `official / off / off`。

## 本地构建

使用 Linux x86-64，建议为多组合预留至少 100 GB 空间，并按可用内存设定 `JOBS`。Ubuntu 24.04 可安装这些依赖。

```bash
sudo apt-get update
sudo apt-get install -y build-essential bc bison flex libelf-dev libssl-dev \
  libncurses-dev perl python3 rsync git curl unzip cpio xz-utils util-linux pkg-config binutils

bash work/kernel-matrix/build.sh
bash work/kernel-matrix/build.sh --kernel bakasu --droidspace on
bash work/kernel-matrix/build.sh --list --kernel all --droidspace all --susfs all
JOBS=8 bash work/kernel-matrix/build.sh --configure-only --kernel all --droidspace all
```

首次构建从 OnePlus OSS、CodeLinaro 和所选 root 项目获取固定源码和工具链。官方驱动目录为 `src/kernel_platform/KernelSU-official/`，BakaSU 为 `src/kernel_platform/KernelSU/`。构建使用固定提交和独立目录 `work/kernel-matrix/builds/<组合>/`。DroidSpace 使用仓库内的 `task_struct` ABI 补丁和构建脚本中的配置；内核保留 `CONFIG_MODVERSIONS=y`。

默认输出 `out/matrix/<组合>/`。`ACE3PRO_KERNEL_ROOT` 可把源码缓存与编译目录放到专用可写磁盘，`ACE3PRO_DIST_DIR` 可覆盖输出位置。`ACE3PRO_SOURCE_ARCHIVE=1` 同时生成对应源码包，适用于 `susfs=off`。`Image` 是裸内核，刷入使用 `AK3_*.zip`。

重建某次 Release 时，检出该 Release 的 Git 标签，按 `build-info.txt` 中的 `variant`、`droidspace` 和 `susfs` 选择构建参数。`kernel-source.tar.xz` 包含这次构建实际使用的内核、驱动源码和配置。构建脚本从固定上游提交取回驱动 Git 历史，以生成与管理器匹配的版本码。

### 已有 SUSFS 工作区

`--kernel bakasu --susfs on` 使用已集成 SUSFS 的本地工作区。指向包含已应用的 OnePlus 和 BakaSU 兼容改动及固定 SUSFS checkout `work/susfs4ksu/` 的目录。相关提交见 [versions.sh](work/kernel-matrix/versions.sh)。公开源码包和 Releases 的支持范围见 [许可证说明](LICENSE.md)。

```bash
ACE3PRO_KERNEL_ROOT=/path/to/existing-workspace \
  bash work/kernel-matrix/build.sh --kernel bakasu --susfs on --droidspace on
```

## GitHub Actions

给支持 Node 24 Actions 的 Linux x64 自托管 runner 添加 `ace3pro-kernel` 标签并安装上述依赖。可配置仓库变量 `ACE3PRO_KERNEL_ROOT` 为专用持久缓存路径。需运行 SUSFS 时，配置 `ACE3PRO_SUSFS_ROOT` 指向已有集成工作区，产物保存在其 `out/ci/<tag>/<组合>/` 下。

从 **Actions → Build OnePlus Ace 3 Pro kernel → Run workflow** 手动触发。四个 `susfs=off` 组合由独立任务构建，成功后在 GitHub 托管 runner 校验产物、上传草稿 Release 的全部资产，再发布。标签含运行编号、尝试编号和组合。发布任务用 `contents: write`，编译任务用 `contents: read`。BakaSU Manager APK 的授权配置见[更新手册](UPDATE.md)。
