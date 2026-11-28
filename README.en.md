# OnePlus Ace 3 Pro kernel

[简体中文](README.md) · [Build guide](BUILD.en.md) · [Updates and rollback](UPDATE.en.md) · [Licenses and upstreams](LICENSE.md)

This project builds a OnePlus OSS Linux 6.1.118 kernel with either official KernelSU or BakaSU built in. The default is official KernelSU `v3.3.1` with DroidSpace and SUSFS disabled. DroidSpace can be enabled independently. The BakaSU SUSFS variants are available for local builds.

## Flashing compatibility

**OnePlus Ace 3 Pro (`PJX110`) running stock China ColorOS 15 `PJX110_15.0.0.860(CN01)` only.** Do not flash on another model, regional variant, firmware build, or custom ROM. A matching Android or Linux version alone is insufficient. The ZIP aborts when it cannot verify the target firmware from the installed system.

**Testing is limited to the maintainer's local environment.** All six variants have local build records. Per-variant device boot and feature testing have yet to be recorded. Flashing may cause boot failure, data loss, or device damage. You assume the risks of flashing. To the extent permitted by applicable law, the maintainers disclaim liability for resulting losses.

## Downloads and builds

- Pick a variant on this repository's **Releases** page and download `AK3_*.zip` and `SHA256SUMS.txt`. Read [installation, updates, and rollback](UPDATE.en.md) before flashing.
- Official KernelSU releases attach the matching upstream-signed Manager APK. BakaSU releases identify build `35286` and its download location. Once asset redistribution is authorized and the original APK URL is configured, CI also attaches the BakaSU APK. Each Release includes the exact filename and SHA-256 in `manager-info.txt`.
- Open **Actions → Build OnePlus Ace 3 Pro kernel → Run workflow** and select `kernel`, `droidspace`, and `susfs`. Each successful variant eligible for public distribution gets a separate Release. SUSFS build output stays on the self-hosted runner.
