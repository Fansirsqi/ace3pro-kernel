# 安装、更新与回退

[English](UPDATE.en.md) · [首页](README.md) · [构建手册](BUILD.md)

## 刷入前

**只允许 OnePlus Ace 3 Pro `PJX110`、原厂国行 ColorOS 15 `PJX110_15.0.0.860(CN01)`。** 在「设置 → 关于本机」核对型号和完整版本，确认引导加载程序已解锁、OTA 已完成且当前槽能正常启动。官方 OTA 元数据的内部设备名为 `OP5D06L1`，增量版本为 `U.325ccad-12c7aa9-12c7aa8`。确认这些信息后再刷入。

备份个人数据，并准备同一固件、当前槽的原厂 `boot.img`。先确认电脑能通过 ADB 和 fastboot 访问设备。在 Android 中记录当前启动槽。

```bash
adb shell getprop ro.product.model
adb shell getprop ro.build.fingerprint
adb shell getprop ro.boot.slot_suffix
```

**刷机可能导致启动失败、数据丢失或设备损坏。** 测试范围限维护者本地环境。风险由使用者承担。维护者在适用法律允许范围内不对产生的损失承担责任。

## 安装或更新内核

1. 在同一 Release 下载所选组合的 `AK3_*.zip`、Manager APK 或 `manager-info.txt`，以及 `SHA256SUMS.txt`。在 Linux 可运行 `sha256sum --check --ignore-missing SHA256SUMS.txt`，确认 ZIP 和已下载的 APK 均显示 `OK`。通过下载入口单独取得的 BakaSU APK 与 `manager-info.txt` 内的 SHA-256 核对。
2. 使用与此固件匹配、可读取已安装系统属性的 recovery 刷入 ZIP。安装器会确认目标固件、Linux 6.1.118 和活动 A/B 槽，随后替换该槽 `boot` 中的内核。若检查中止，停止刷写。
3. 重启后运行 `adb shell uname -r`，并安装该 Release 指定的 Manager。官方 KernelSU 使用 `32680`，当前 BakaSU 使用 `35286`。确认管理器识别内核后，再检查 DroidSpace 等已选特性。
4. 在相同固件上更新或切换 root 实现前，记录当前组合并停用可能干扰启动的模块。切换 root 实现时先恢复当前槽原厂 `boot.img`，再按上述步骤安装并重新检查 root 授权和模块。升级系统后重新核对完整固件号，再选取明确针对新固件的构建。

## 回退

遇到启动失败，用 fastboot 查询当前槽。在与刷入前记录一致的槽恢复同一版本的原厂 `boot.img`。例如，记录为 `_a` 且 fastboot 返回 `a` 时，执行下列命令。槽 `b` 对应 `boot_b`。

```bash
fastboot getvar current-slot
fastboot flash boot_a /path/to/stock/boot.img
fastboot reboot
```

## 维护者更新上游版本

1. 编辑 [versions.sh](work/kernel-matrix/versions.sh) 固定上游提交和版本码。更新工具链时，将 `ACE3PRO_KERNEL_ROOT` 指向新缓存目录。若更换 OnePlus 固件，核对官方源码提交和 OTA 元数据，同步更新 [firmware.sh](work/kernel-matrix/firmware.sh)、安装脚本、发布说明和中英兼容性声明。
2. 用上游发布的 APK 更新文件名和 SHA-256，并用 `apksigner verify --print-certs` 对照驱动内置证书，用 `aapt2 dump badging` 核对版本码。BakaSU 还需核实约定的上游 GitHub Actions 产物和资产授权。取得再分发许可后，将仓库变量 `BAKASU_MANAGER_APK_URL` 设为已获授权的原签名 APK 的 HTTPS 直链。未配置时，Release 提供对应上游产物入口、版本和哈希。上游 Actions 产物有到期日且需要登录。
3. 验证 `--list`、`--configure-only`、所选组合的完整编译和源码归档。更新 DroidSpace 补丁后，比对厂商导出符号 CRC，并在目标固件验证设备可启动、管理器识别内核及功能正常。更新安装器后，在 recovery 核对目标固件可通过，其他版本会中止。
4. 在 Actions 手动构建。核对每个 Release 的 ZIP、配套管理器信息、源码和 SHA-256，并记录对应组合的实际实机测试结果。
