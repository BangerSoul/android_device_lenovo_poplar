# Wi-Fi bring-up status (20261204 fixed-partition alpha)

Wi-Fi is **not working**. This note records the failure chain, what has been disproven, the
in-place fixes that were attempted, and the exact evidence still needed. Earlier notes in this
file blamed HAL library packaging; that was wrong and is corrected below.

## Symptom

``svc wifi enable`` fails immediately:

```
E android.hardware.wifi-service: Can not initialize the vendor function pointer table
E WifiHAL : wifi_set_subsystem_restart_handler: invalid args: handle=0x0
E android.hardware.wifi-service: early initialization failed in: /vendor/lib64/libwifi-hal-wrapper.so error: -5
E android.hardware.wifi-service: Wifi HAL start failed
```

## Proven failure chain

1. **`-5` is a consequence, not the cause.** `libwifi-hal-wrapper.so` is a shim:
   `calloc(1,1088)` → `dlopen("libwifi-hal-mtk.so")` → `dlsym("init_wifi_vendor_hal_func_table")`
   → call → copy the 1088-byte table. It returns `-9` (alloc), `-1` (dlopen/dlsym) or the
   callee's value. `-5` is none of its own codes and none of its three error strings appear in
   logcat, so the value came from the MTK library.
2. **`libwifi-hal.so` ships a 4-byte `init_wifi_vendor_hal_func_table` stub** and is a hard
   `DT_NEEDED` of the service, so the first message (`Can not initialize the vendor function
   pointer table`) is the stub being called before any vendor table exists. The empty table is
   why early init then lands on a stub with `handle=0x0` and reports `-5`.
3. **The driver never creates `wlan0`.** `/sys/class/net` has only `lo`/`dummy0`/tunnels.
   `wlan_drv_gen4m_6768` probes and registers a wiphy (`/sys/class/ieee80211/phy0` exists,
   `probe of 18000000.wifi returned 0`, `initWlan::End`), but registers no netdev and never
   clears its ready flag: `mtk_cfg_suspend: (REQ WARN) driver is not ready`.
4. **`wifi_load_driver()` has never run.** `getprop wlan.driver.status` is empty; AOSP's
   `wifi_load_driver()` sets that property.
5. **`wlan_assistant` performs only its NVRAM push and stops**: `WIFI_open` →
   `WR-BUF:NVRAM` → `wlanNvramBufHandler: Set NVRAM state[1]` →
   `wlanNvramUpdateOnTestMode: (INIT WARN) device not ready return` → `WIFI_close`.
   `vendor.service.wifi_nvram` stays `Ready:0,0`.
6. So the driver waits for a WMT Wi-Fi function-on that only the HAL would issue, while the HAL
   refuses to populate its function table until a netdev exists. The cycle is closed.

## Disproven this round

- **"Our kernel tree built the driver."** False. `BoardConfig.mk` sets
  `BOARD_VENDOR_KERNEL_MODULES := $(wildcard vendor/lenovo/poplar/proprietary/vendor_dlkm/lib/modules/*.ko)`,
  and the on-device module is byte-identical to that prebuilt
  (`md5 ee0b66f4ec20777d25c91dabf8ec323b` for `wlan_drv_gen4m_6768.ko`). The driver binary **is**
  Stock 36.417's. Replacing or rebuilding it cannot be the fix.
- **Probe ordering / a one-shot boot race.** `rmmod wlan_drv_gen4m_6768` followed by
  `insmod /vendor/lib/modules/wlan_drv_gen4m_6768.ko` with WMT, STP and NVRAM fully up
  reproduces the identical trace: wiphy created, `initWlan::End`, no netdev, no func-on.
  `setprop ctl.restart wlan_assistant` likewise reproduces it exactly.
- **Library packaging, SELinux, NVRAM data, module load order** — as recorded previously
  (identical libraries, no Wi-Fi-domain `avc: denied`, `nvdata` mounted with a valid 2050-byte
  `WIFI` file whose MAC matches `ro.odm.lenovo.wifiaddr`, Stock's own `init.wlan_drv.rc`
  ordering intact).

## In-place fixes attempted (all fail, none harm)

A freestanding aarch64 probing tool was built with the tree's clang
(`--target=aarch64-linux-gnu -static -nostdlib -fuse-ld=lld`) and run as root on the device:

- `write("/dev/wmtWifi", "WR-BUF:wlan0" | ":ON" | ":OFF" | ":WIFI_ON" | ":POWER_ON" | ":1" |
  ":enable" | ":STP" | ":AP_START")` → every one returns `-ENOTSUPP` (524). Only `NVRAM` and
  `XONV` (the two templates `wlan_assistant` uses) are accepted. The driver's func-on branch
  (`mtk_wcn_wmt_func_on(3)` followed by a 300 ms × 10 `dev_get_by_name("wlan0")` retry) exists
  in `WIFI_write` but is reached by a token that no vendor userspace binary emits as a string.
- `ioctl("/dev/wmtWifi", cmd, 0)` across `0..7`, `0x5700-0x5703`, `0x4004570x`,
  `0x8004570x`, `0x6d570x` → only **cmd 2** is recognised (everything else `-ENOTTY`,
  cmd 2 gives `-EFAULT` for a NULL argument and returns 0 with a valid buffer, with no effect).
  It is not the power-on call.
- `/proc/net/wlan/` exists (created by `procInitFs`) but is empty — no control surface.

## What blocks the fix

The MTK Wi-Fi **power-on path is user-space driven**, and the concrete opcode/command that
triggers `mtk_wcn_wmt_func_ctrl(WIFI, on)` is not a printable string, so it cannot be recovered
from the stripped `wmt_chrdev_wifi.ko`/`libwifi-hal-mtk.so` by inspection alone. Everything
downstream of it (netdev registration, `u4ReadyFlag`, the HAL table, the framework) is
consistent and will work once the function is on.

## Evidence a human should gather next

1. On a **Stock 36.417** boot of the same model, before opening Wi-Fi: does
   `/sys/class/net/wlan0` exist? `getprop wlan.driver.status`? That answers whether Stock's
   netdev comes from boot-time bring-up or only after the HAL runs.
2. `dmesg | grep -E "wlan|WMT-CNF"` from that Stock boot, to capture the WMT function-on
   sequence (`mtk_wcn_wmt_func_ctrl ... type(2)`) and what issued it.
3. The MTK source for `wmt_chrdev_wifi.c` (`WIFI_write` command dispatch) and
   `libhardware_legacy`'s `wifi_load_driver` for this platform, to get the exact buffer the HAL
   writes to `/dev/wmtWifi`.

## Diagnostics

`dmesg` needs root; on LineageOS enable it with
`adb shell settings put global adb_root 1` then `adb root` (revert with
`settings delete global adb_root` + `adb unroot`).

```sh
ls /sys/class/net; ls /sys/class/ieee80211/
cat /proc/modules | grep -E 'wlan|wmt'
dmesg | grep -iE '\[wlan|MTK-WIFI|wmt|STP'
getprop | grep -iE 'wlan|connsys|nvram'
getprop wlan.driver.status
```

## Third pass: syscall-level tracing of `wlan_assistant` and the HAL

The mission asked for a "strace-equivalent on the HAL init". There is no `strace` on the
device, so this pass built one: a freestanding `LD_PRELOAD` shim (clang from the tree,
`--target=aarch64-linux-gnu -shared -nostdlib -fuse-ld=lld`, raw `svc` wrappers for
`openat`/`faccessat`/`newfstatat`) that logs every path-taking call to a file. Vendor
binaries live in the `(default)` linker namespace, so `/data/local/tmp` is not an allowed
preload path; the shim is bind-mounted over an unused vendor library
(`/vendor/lib64/libkeystore-engine-wifi-hidl.so`), preloaded from there, and the mount is
removed immediately afterwards. `timeout` (toybox, `/system/bin`) cannot be preloaded the
same way — it fails the namespace check — so the target is backgrounded and killed.

### Result: `wlan_assistant` is fully ruled out

Its complete path trace contains **no failed open/stat/access of its own inputs**:

```
access /dev/wmtWifi = 0
stat   /dev/wmtWifi = 0
access /mnt/vendor/nvdata/APCFG/APRDEB/WIFI = 0
stat   /mnt/vendor/nvdata/APCFG/APRDEB/WIFI = 0
```

The only `ENOENT`s in the log (`/sbin/recovery`, `/odm/etc/fstab.mt8786`,
`/metadata/gsi/dsu/booted`) are libc's own startup probes, not the app's. So the single
`No such file or directory` line it prints on a foreground run is benign, and
`vendor.service.wifi_nvram=Ready:0,0` is simply the state *before* the chip is powered —
not an NVRAM or file-access failure. This supersedes the earlier suspicion that
`wlan_assistant` aborts on a missing file.

Two paths its strings mention, `/data/vendor/nvramwifi` and `/data/vendor/macwifi`, do not
exist on this build (`init.connectivity.rc` creates only `/data/vendor/wifi` and
`/data/vendor/connsyslog/wifi`) and Stock very likely creates them. However, creating both
as `wifi:wifi 0770` with `u:object_r:wifi_data_file:s0` and restarting `wlan_assistant`
changed nothing at all — identical dmesg, still `Ready:0,0`, still no `wlan0`. Ruled out,
and left absent so the device is as it was found.

### Result: the HAL service cannot be traced standalone

`/vendor/bin/hw/android.hardware.wifi-service` under the same shim exits after opening
`/dev/binder` and `/proc/self/cmdline` and never reaches `libwifi-hal`; the "early
initialization failed … error: -5" line comes from the init-supervised instance, which
cannot carry a preload (init strips it and the service is not `debuggable`). Tracing the
`-5` at its source therefore needs either a userdebug `android.hardware.wifi-service`
override in the device tree or the MTK source — not another device-side probe.

### Net effect on the diagnosis

Unchanged and now tighter: the driver probes fine but never registers a netdev, the only
actor that would power it on is the HAL, and the HAL refuses to build its function table
until a netdev exists. `wlan_assistant` was the last plausible in-image suspect and is now
excluded by direct evidence.

## Fourth pass: the real cause is the AOSP `libwifi-hal.so` stub, proven by direct execution

This pass called the vendor entry points for real, inside vendor-namespace processes, using an
`LD_PRELOAD` shim that resolves `dlopen`/`dlsym` from the host process's libc.

### What actually returns the error

`HalTool::InitFunctionTable` lives in **`/vendor/lib64/libwifi-hal.so`** (the AOSP
`libwifi_hal` module we build, not a Stock blob — the vendor repo ships only
`libwifi-hal-mtk.so`). Its exported `init_wifi_vendor_hal_func_table` is a 4-byte thunk:

```
1183c <init_wifi_vendor_hal_func_table>:
   1183c:  b 0x1153c
   1153c:  mov w0, #-3          <- hardcoded stub
   11540:  ret
```

`InitFunctionTable` turns that non-zero return into `-EIO` (`-5`), which is the value in the
failure line. So **the `-5` is a consequence of the stub, not of anything the driver or the
NVRAM path did.**

### The vendor implementation is healthy

Called directly in a vendor-namespace process:

| call | result |
|---|---|
| `libwifi-hal-mtk.so` `init_wifi_vendor_hal_func_table(table)` | **0**, table filled |
| `libwifi-hal-wrapper.so` `init_wifi_vendor_hal_func_table(table)` | **0**, table filled |

Both succeed with no `wlan0` present. So nothing about the driver, the NVRAM, or the netdev
gates the function table — only the stub does.

### The fix, demonstrated live

`init` honours `wrap.<service>` on userdebug, so the real service was started with a preload
that defines a forwarding `init_wifi_vendor_hal_func_table`:

```
setprop wrap.vendor.wifi_hal_legacy /data/local/tmp/wrap.sh   # sets LD_PRELOAD, execs the real binary
```

With that in place the service logged:

```
I android.hardware.wifi-service: Wifi Hal is booting up...
I android.hardware.wifi-service: Wifi HAL started
I WifiVendorHal: Vendor Hal started successfully
```

i.e. the HAL start succeeds as soon as that symbol reaches the vendor implementation.

### Two things this rules out

1. The vendor-HAL XML path cannot rescue it. With the stub still in place the service logs
   `Can not initialize the vendor function pointer table` **before**
   `processing vendor HALs descriptions in /vendor/etc/wifi/vendor_hals`, so
   `libwifi-hal-wrapper.so` (the primary in that XML) is loaded *after* the fatal call and
   never supplies the table.
2. Nothing in `libwifi-hal-mtk.so` depends on `libwifi-hal.so`, so this is not a `_stk`
   dependency or relink problem — it is a single weak stub shadowing a working vendor symbol.

### Consequence for the fix

The repair belongs in the ROM, not on the device: `libwifi-hal.so` must forward
`init_wifi_vendor_hal_func_table` to the vendor library instead of returning `-3`. Options, in
order of preference:

1. Ship a `libwifi-hal` replacement in the device tree that links `libdl` and forwards the
   symbol to `libwifi-hal-wrapper.so`/`libwifi-hal-mtk.so` (what the `wrap.` experiment proved
   works), installed with `overrides: ["libwifi-hal"]`.
2. Patch the installed `libwifi-hal.so`: redirect the thunk at `0x1183c` and replace the
   `mov w0,#-3; ret` body with a forwarder. The executable `PT_LOAD` ends at `0x11aa4` with
   the page file-backed to `0x20000`, so there is room to append code and extend `p_filesz`
   — but the library imports no `dlopen`, so the forwarder would also need a new import.

Until one of those ships, Wi-Fi cannot start regardless of driver state, which is consistent
with every earlier observation: no HAL start, no `wifi_load_driver`, no `wlan0`.

### Harness notes (reusable)

* Vendor binaries live in the `(default)` linker namespace, so `/data/local/tmp` is not a legal
  `LD_PRELOAD` path; bind-mount the shim over an unused vendor library, or run the service
  through `wrap.<service>`.
* `timeout` is toybox in `/system/bin` and fails the same namespace check — background and kill.
* The daemon drops to uid `wifi` and redirects its own stderr, so log to a world-writable path.
* Writing that log needs SELinux permissive; restore `Enforcing` afterwards.

## The defect, in source (fix applied)

`HalTool::InitFunctionTable()` in `frameworks/opt/net/wifi/libwifi_hal/hal_tool.cpp`:

```cpp
#ifndef WIFI_MULTIPLE_VENDOR_HALS
  ...
  if (init_wifi_vendor_hal_func_table(hal_fn) != WIFI_SUCCESS) {
    LOG(ERROR) << "Can not initialize the vendor function pointer table";
    return false;
  }
```

The log line we hit is that one, so this is the non-multi-vendor build. In that
configuration `libwifi_hal_vendor_impl_defaults` selects its implementation from the soong
string variable `board_wlan_device`; nothing in the tree sets it (`SOONG_CONFIG_wifi_*` does
not exist anywhere), so it takes:

```cpp
board_wlan_device: { ... conditions_default: { whole_static_libs: ["libwifi-hal-fallback"] } }
```

and `libwifi-hal-fallback` is `wifi_hal_fallback.cpp`:

```cpp
wifi_error init_wifi_vendor_hal_func_table(wifi_hal_fn *fn) {
  return WIFI_ERROR_NOT_SUPPORTED;      // == -3, the stub in the binary
}
```

`WIFI_ERROR_NOT_SUPPORTED` is `-3` (confirmed in `hardware_legacy/wifi_hal.h:233`), which is
exactly the constant the shipped `libwifi-hal.so` returns; `InitFunctionTable` converts it to
`-EIO`, the `-5` in the failure line. `WIFI_MULTIPLE_VENDOR_HALS := true` is set in
`BoardConfig.mk` but only as a make variable — it is never exported to soong, so it has no
effect. There is also no `libwifi-hal-mediatek` module in the tree, so setting
`board_wlan_device := MediaTek` would not work even if it were wired up.

### Applied

`frameworks/opt/net/wifi/libwifi_hal/wifi_hal_fallback.cpp` now forwards the call instead of
failing: it `dlopen`s `/vendor/lib64/libwifi-hal-wrapper.so`, falls back to
`/vendor/lib64/libwifi-hal-mtk.so`, resolves `init_wifi_vendor_hal_func_table` and returns the
vendor result, keeping the handle loaded because the table points into that library. `libdl`
was added to that static library's `shared_libs` in the same directory's `Android.bp`.

This is the same logic that was proven on the device: a preloaded shim with exactly this
behaviour produced `Wifi HAL started` / `Vendor Hal started successfully` instead of the
`-5`. The change syntax-checks with the tree's clang
(`clang++ -fsyntax-only -std=c++17`) but has **not been built into a ROM or re-flashed**, so
the end-to-end result is unverified.

### Fix location decision

**Primary fix:** `frameworks/opt/net/wifi/libwifi_hal/wifi_hal_fallback.cpp`.
**Local fallback:** `device/lenovo/poplar/patches/0001-libwifi-hal-forward-vendor-function-table.patch`.

The fix stays in `frameworks/` because:

- The root cause is that `WIFI_MULTIPLE_VENDOR_HALS` is set in make (`BoardConfig.mk`) but is never exported to Soong, so the non-multi-vendor path is hit and `libwifi-hal-fallback` returns `WIFI_ERROR_NOT_SUPPORTED` (`-3`), later converted to `-5`.
- `frameworks/` is the upstreamable, `repo sync`-surviving location for the functional forwarder.
- The device-tree patch is kept as a **local override** only: useful when a given tree cannot touch `frameworks/`, or as a documented diff for the next Stock rebase.

Both are present in this tree. Re-apply the patch after `repo sync` if needed:

```sh
git -C frameworks/opt/net/wifi apply device/lenovo/poplar/patches/0001-libwifi-hal-forward-vendor-function-table.patch
```

### Sepolicy changes (policy-level only)

Three sepolicy additions were made alongside the Wi-Fi fix:

1. `system/sepolicy/vendor/hal_audio_default.te` — `sysfs_batteryinfo` and `persist_data_file`.
2. `system/sepolicy/private/recovery.te` — `vold_metadata_file` for recovery.
3. `system/sepolicy/vendor/hal_keymaster_default.te` — `hal_client_domain(recovery, hal_keymaster)`.

Recovery is **not** treated as fixed yet. See `docs/sepolicy-review.md`.

### Alpha coupling

The fixed-partition bundle is guarded by `alpha_coupling_check.sh` and documented in
`docs/alpha-coupling.md`. The CI workflow already uses `--include_descriptors_from_image` for AVB
descriptor coupling; the fingerprint guard is the complementary vendor/system identity coupling.

### Superseded

Everything before this section that blamed the driver, the NVRAM push, `wlan_assistant`, the
`/data/vendor/nvramwifi` directories, WMT function-on ordering, or the `_stk` ELF repairs is
downstream noise: with the stub in place none of it can run, and none of it was ever reached.
