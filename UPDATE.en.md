# Installation, updates, and rollback

[简体中文](UPDATE.md) · [Home](README.en.md) · [Build guide](BUILD.en.md)

## Before flashing

**Use only OnePlus Ace 3 Pro `PJX110` with stock China ColorOS 15 `PJX110_15.0.0.860(CN01)`.** Check the model and full firmware version under Settings → About device. Ensure the bootloader is unlocked, any OTA has completed, and the active slot boots normally. The official OTA metadata identifies device `OP5D06L1` and incremental build `U.325ccad-12c7aa9-12c7aa8`. Confirm the information before flashing.

Back up personal data and obtain the stock `boot.img` for the same firmware and active slot. Verify that ADB and fastboot can reach the device. Record the active slot from Android.

```bash
adb shell getprop ro.product.model
adb shell getprop ro.build.fingerprint
adb shell getprop ro.boot.slot_suffix
```

**Flashing can cause boot failure, data loss, or device damage.** Testing is limited to the maintainer's local environment. You assume the risks. The maintainers disclaim liability for resulting losses to the extent permitted by applicable law.

## Install or update the kernel

1. Download the chosen `AK3_*.zip`, the Manager APK or `manager-info.txt`, and `SHA256SUMS.txt` from the same Release. On Linux, run `sha256sum --check --ignore-missing SHA256SUMS.txt` and confirm the ZIP and any downloaded APK report `OK`. For a separately downloaded BakaSU APK, match its SHA-256 to `manager-info.txt`.
2. Flash the ZIP in a recovery compatible with this firmware that can read installed system properties. The installer checks the target firmware, Linux 6.1.118, and the active A/B slot before replacing the kernel in that slot's `boot` partition. Stop if a check aborts.
3. Reboot, run `adb shell uname -r`, and install the Manager designated by the Release. The current version codes are `32680` for official KernelSU and `35286` for BakaSU. Confirm the Manager recognizes the kernel and then check selected features such as DroidSpace.
4. Before updating or switching root providers on the same firmware, record your current variant and disable modules that might interfere with boot. When switching providers, restore the stock `boot.img` for the active slot first, then install and review your root grants and modules. After an OTA, verify the new full firmware version and use a build that explicitly targets it.

## Roll back

If the device fails to boot, use fastboot to check the current slot. Restore the stock `boot.img` for the same firmware to the slot recorded before flashing. For example, if you recorded `_a` and fastboot returns `a`, use the commands below. For slot `b`, use `boot_b`.

```bash
fastboot getvar current-slot
fastboot flash boot_a /path/to/stock/boot.img
fastboot reboot
```

## Update upstream versions

1. Edit [versions.sh](work/kernel-matrix/versions.sh) to pin upstream commits and version codes. When updating the toolchain, set `ACE3PRO_KERNEL_ROOT` to a fresh cache path. For a new OnePlus firmware, verify the official source commit and OTA metadata, then update [firmware.sh](work/kernel-matrix/firmware.sh), the installer, Release notes, and compatibility statements in both languages.
2. Update the APK filename and SHA-256 from the upstream build. Use `apksigner verify --print-certs` to compare the signing certificate against the driver and `aapt2 dump badging` to verify the version code. For BakaSU, verify the upstream Actions artifact and asset rights. After obtaining redistribution permission, set `BAKASU_MANAGER_APK_URL` to an authorized HTTPS direct URL for the original signed APK. Without this variable, the Release gives the matching upstream artifact location, version, and hash. Upstream Actions artifacts expire and require GitHub sign-in.
3. Verify `--list`, `--configure-only`, the full build, and corresponding source bundles. After DroidSpace changes, compare vendor export CRCs and verify boot, Manager recognition, and features on the target firmware. After installer changes, check in recovery that the target firmware passes and other builds abort.
4. Trigger Actions manually. Check each Release for the ZIP, matching Manager details, source, and checksums. Record actual device results for each variant tested.
