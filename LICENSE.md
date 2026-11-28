# 许可证与上游 / Licenses and upstreams

本项目的原创构建脚本与文档采用 GPL-2.0-only。上游代码、补丁和二进制各自保留其许可和版权声明。  
Original build scripts and documentation in this project use GPL-2.0-only. Upstream code, patches, and binaries retain their respective license and copyright notices. [GNU GPL v2](LICENSE)

| 组件 / Component | 许可和对应源码 / License and corresponding source |
| --- | --- |
| OnePlus OSS Linux 6.1.118 | GPL-2.0-only，含 Linux syscall 例外和各文件标识 / GPL-2.0-only with the Linux syscall exception and file-specific notices. [内核源码 / Kernel](https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8650/tree/a5d0fb2e21abd2349e173227d5a959c9c3ef7531) · [OPLUS 厂商文件 / Vendor locking files](https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_sm8650/tree/a52dcb41118d75897eaf9348c22d4fb478b03272) |
| KernelSU | 驱动 GPL-2.0，管理器项目 GPL-3.0 / GPL-2.0 driver and GPL-3.0 Manager project. [源码 / Source](https://github.com/tiann/KernelSU/tree/0c0fdb960178fa12d80d6cbcfdcb6ad8be6a865d) |
| BakaSU | 驱动 GPL-2.0，管理器代码 GPL-3.0，指定图形资产另有条款 / GPL-2.0 driver, GPL-3.0 Manager code, separate terms for designated artwork. [源码 / Source](https://github.com/Baka-SU/BakaSU/tree/cac1e79355ef451539f5c5ba9dc2bda1c64069de) · [资产条款 / Asset terms](https://github.com/Baka-SU/BakaSU/blob/cac1e79355ef451539f5c5ba9dc2bda1c64069de/ASSETS_LICENSE.md) |
| SUSFS | 固定上游 checkout 提供 GPL-3.0，所用内核是 GPL-2.0-only。本项目仅保留已有集成的本地构建入口 / The pinned checkout carries GPL-3.0 and this kernel is GPL-2.0-only. This project retains a local build entry point for an existing integration. [上游协议 / Upstream license](https://gitlab.com/simonpunk/susfs4ksu/-/blob/24743360ea08d98f6ad72b856851abed8de5854f/LICENSE) |
| AnyKernel3 | 保留脚本和二进制的上游 LICENSE / The package carries upstream script and binary notices. [源码和协议 / Source and license](https://github.com/osm0sis/AnyKernel3/tree/020dfeccf9d7e962a48400fc94d3e451df92eead) |
| Magiskboot | GPL-3.0-or-later，取自 Magisk `v31.0` 官方 APK / GPL-3.0-or-later, extracted from the official Magisk `v31.0` APK. [源码及固定子模块 / Source and pinned submodules](https://github.com/topjohnwu/Magisk/tree/96221b69fae9910b1c0c75c2f92a4ebb2c2dc698) |
| BusyBox | GPL-2.0，使用 Debian Bookworm 的 AArch64 静态包 / GPL-2.0, using Debian Bookworm's AArch64 static package. [Debian 对应源码 / Debian source](https://sources.debian.org/src/busybox/1%3A1.35.0-4%2Bdeb12u1/) |

公开 Release 提供内核源码树、驱动源码和构建配置的 `kernel-source.tar.xz`，以及 Debian BusyBox 源码和补丁的 `busybox-source.tar`。发布标签指向对应的构建脚本、安装脚本和版本清单。管理器与 Magiskboot 对应的固定上游源码入口在每条 Release 中列出。BakaSU APK 包含受单独资产条款约束的图标，附包功能以获得相应再分发授权为前提。

Public Releases include `kernel-source.tar.xz` with the kernel tree, driver source, and build configuration, plus `busybox-source.tar` with Debian BusyBox source and patches. The Release tag points to the matching build script, installer, and revision list. Each Release points to the pinned upstream source for the Manager and Magiskboot. The BakaSU APK contains an icon covered by separate asset terms. Attaching the APK requires permission to redistribute it.
