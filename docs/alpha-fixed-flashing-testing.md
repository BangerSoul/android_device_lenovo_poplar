# Poplar LineageOS 21.0: fixed partition bundle

This bundle updates `boot`, `init_boot`, `vendor_boot`, `vendor`, `vendor_dlkm`, `system_dlkm`, `vbmeta_vendor`, and `vbmeta` for full Stock 36.417 hardware HALs & GKI 6.6.x DLKM modules while retaining the LineageOS 21 recovery setup. It was built for Lenovo TB311FU (`poplar` / `tb8786p1_64_k66`). For standalone Alpha/CI bundles, pair it with `system`, `system_ext`, `product`, `odm_dlkm`, and `vbmeta_system` from the base release named in `BUILD_INFO.txt`; consolidated Beta releases ship all partitions in one download.

## Download and verify

Download every `.img` file, `SHA256SUMS.txt`, and this guide from the same release. On Linux/macOS run:

```sh
sha256sum -c SHA256SUMS.txt
```

On Windows PowerShell, compare each image with the corresponding hash in `SHA256SUMS.txt`:

```powershell
Get-FileHash .\vendor.img -Algorithm SHA256
```

Keep a copy of the stock firmware and user data. Do not use these images on other Lenovo/MediaTek models. The bootloader must already be unlocked.

## Flash from fastboot

Use a recent Android Platform Tools package. Start in bootloader fastboot (hold **Volume Down** while connecting USB if needed), then confirm the device is detected and identify its product/slot:

```sh
fastboot devices
fastboot getvar product
fastboot getvar current-slot
```

The product should identify the Poplar platform. Flash the physical boot and AVB partitions in bootloader fastboot:

```sh
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash vbmeta_vendor vbmeta_vendor.img
fastboot flash vbmeta vbmeta.img
```

Switch to fastbootd for the dynamic `vendor`, `vendor_dlkm`, and `system_dlkm` partitions, flash them, format userdata/metadata when switching Keymaster/TEE HALs (`fastboot -w`), then return to bootloader fastboot:

```sh
fastboot reboot fastboot
fastboot getvar is-userspace
fastboot flash vendor vendor.img
fastboot flash vendor_dlkm vendor_dlkm.img
fastboot flash system_dlkm system_dlkm.img
fastboot reboot bootloader
```

If switching from software KeyMint to Stock Beanpod Keymaster@4.1, erase `md_udc` and format userdata (`fastboot -w`):

```sh
fastboot erase md_udc
fastboot -w
```

If your device reports an A/B slot, the unsuffixed fastboot commands target the active slot. Do not append `_a` or `_b` unless `fastboot getvar current-slot` and the device's partition layout explicitly require it. Do not flash `vbmeta_system`, `system`, `system_ext`, `product`, or `odm_dlkm` from another release.

Boot Android:

```sh
fastboot reboot
```

The first start can take several minutes. Allow up to 10 minutes before treating the boot as failed.

## Test normal boot and recovery

After Android starts, enable USB debugging if needed and confirm the init sequence completed:

```sh
adb devices
adb shell getprop sys.boot_completed
adb shell getprop vendor.all.modules.ready
adb shell getprop ro.lineage.version
```

Expected values are `1` for `sys.boot_completed` and `vendor.all.modules.ready`, plus a LineageOS 21 version string. Keep the tablet running for at least 10 minutes, then check touch, Wi-Fi, charging, and a normal reboot.

Check recovery separately:

```sh
adb reboot recovery
```

Confirm recovery stays open, touch responds across the screen, orientation is correct, hardware buttons work, and `adb sideload` reaches the recovery progress screen. A partition bundle is not sideloadable; use a matching full ROM OTA ZIP for an actual sideload installation.

If Android loops again, return to recovery/fastboot and collect pstore before reflashing:

```sh
adb shell ls -l /sys/fs/pstore
adb pull /sys/fs/pstore ./pstore
```

## Recovery from a boot loop

Hold **Power** for about 15 seconds to force the tablet off. Hold **Volume Down** and connect USB to enter bootloader fastboot. If fastboot does not appear, try **Volume Up + Volume Down** while connecting USB; if that enters MediaTek BROM, use a known-good TB311FU stock package with SP Flash Tool or MTKClient. Do not flash firmware for a different model or board.
