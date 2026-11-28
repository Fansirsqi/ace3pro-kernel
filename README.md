# OnePlus Ace 3 Pro 内核

[English](README.en.md) · [构建手册](BUILD.md) · [更新与回退](UPDATE.md) · [许可证与上游](LICENSE.md)

基于 OnePlus OSS 的 Linux 6.1.118，支持内置官方 KernelSU 或 BakaSU。默认构建官方 KernelSU `v3.3.1`，关闭 DroidSpace 和 SUSFS。DroidSpace 可独立启用，SUSFS 仅供 BakaSU 本地构建选用。

## 刷机范围

**仅限 OnePlus Ace 3 Pro（`PJX110`）国行原厂 ColorOS 15 `PJX110_15.0.0.860(CN01)`。** 不要刷入其他机型、地区版、固件版本或第三方 ROM。仅有 Android 15 或 Linux 6.1 相同不足以确认兼容。ZIP 无法从已安装系统读取并确认目标版本时会中止。

**测试仅在维护者本地环境进行。** 六个组合已有本地编译记录，逐组合的实机启动和功能验证尚无记录。刷机可能导致启动失败、数据丢失或设备损坏，使用者自行承担风险。在适用法律允许范围内，维护者不对由此产生的损失承担责任。

## 下载与构建

- 在本仓库的 **Releases** 选取对应组合，下载 `AK3_*.zip` 和 `SHA256SUMS.txt`。刷机前阅读[安装、更新与回退](UPDATE.md)。
- 官方 KernelSU 的 Release 附带同版本、保留上游签名的 Manager APK。BakaSU 的 Release 指明版本码 `35286` 和对应下载入口。取得上游资产再分发授权并配置原包地址后，CI 也会附带 BakaSU APK。每个 Release 的 `manager-info.txt` 记录精确文件名和 SHA-256。
- 在 **Actions → Build OnePlus Ace 3 Pro kernel → Run workflow** 选择 `kernel`、`droidspace` 和 `susfs`。每个成功的可公开分发组合生成一条独立 Release。SUSFS 构建输出留在自托管 runner。
