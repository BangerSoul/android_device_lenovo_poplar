/*
 * Copyright (C) 2024-2026 The LineageOS Project
 * Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * MediaTek poplar (TB311FU): forward init_wifi_vendor_hal_func_table to
 * Stock /vendor/lib64/libwifi-hal-mtk.so inside the device tree (survives
 * repo sync).
 *
 * Binary layout note (Stock 36.417 BP2A libwifi-hal-mtk.so vs LineageOS 21):
 *   - Slots 0..106 (wifi_initialize .. wifi_multi_sta_set_use_case) match 1:1.
 *   - Slots 107..124 are not populated by libwifi-hal-mtk.so.
 *   - Starting at Stock slot 125 (wifi_get_usable_channels), Stock Android 16
 *     inserted one extra pointer field ahead of wifi_get_usable_channels,
 *     shifting populated slots 125..143 by +1 slot (+8 bytes) relative to
 *     LineageOS 21's wifi_hal_fn.
 */

#include <cstddef>
#include <cstdint>
#include <cstring>

#include <dlfcn.h>
#include <log/log.h>

#include "hardware_legacy/wifi_hal.h"

namespace {

constexpr const char* kMtkHalPath = "/vendor/lib64/libwifi-hal-mtk.so";
constexpr size_t kDirectSlotCount = 107;  // slots 0..106 inclusive
constexpr size_t kRawTableSlots = 192;    // >= Stock BP2A wifi_hal_fn size

static_assert(sizeof(void*) == sizeof(uintptr_t), "Unexpected pointer size");
static_assert(sizeof(wifi_hal_fn) >= kDirectSlotCount * sizeof(void*),
              "wifi_hal_fn smaller than expected direct prefix");
static_assert(offsetof(wifi_hal_fn, wifi_multi_sta_set_use_case) ==
                  106 * sizeof(void*),
              "wifi_multi_sta_set_use_case offset drifted from slot 106");
static_assert(offsetof(wifi_hal_fn, wifi_get_usable_channels) ==
                  124 * sizeof(void*),
              "wifi_get_usable_channels offset drifted from slot 124");
static_assert(offsetof(wifi_hal_fn, wifi_set_scan_mode) ==
                  142 * sizeof(void*),
              "wifi_set_scan_mode offset drifted from slot 142");

using InitFuncTableFn = wifi_error (*)(wifi_hal_fn*);

// Cross-DSO call into Stock prebuilt libwifi-hal-mtk.so: disable CFI-icall
// check around the dlsym invocation in case the Android 16 DSO's TypeID hash
// differs from LineageOS 21's wifi_hal_fn definition.
__attribute__((no_sanitize("cfi")))
wifi_error CallVendorInit(InitFuncTableFn init_fn, wifi_hal_fn* table) {
  return init_fn(table);
}

template <typename FnPtr>
void CopySlotIfNonNull(FnPtr* dst, const void* raw_slot) {
  if (raw_slot != nullptr) {
    std::memcpy(dst, &raw_slot, sizeof(*dst));
  }
}

wifi_error LoadVendorFunctionTable(const char* path, wifi_hal_fn* fn) {
  void* handle = dlopen(path, RTLD_NOW | RTLD_LOCAL);
  if (handle == nullptr) {
    ALOGE("Failed to dlopen %s: %s", path, dlerror());
    return WIFI_ERROR_NOT_SUPPORTED;
  }

  auto init = reinterpret_cast<InitFuncTableFn>(
      dlsym(handle, "init_wifi_vendor_hal_func_table"));
  if (init == nullptr) {
    ALOGE("Failed to dlsym init_wifi_vendor_hal_func_table in %s: %s",
          path, dlerror());
    dlclose(handle);
    return WIFI_ERROR_NOT_SUPPORTED;
  }

  void* raw[kRawTableSlots] = {};
  wifi_error r = CallVendorInit(init, reinterpret_cast<wifi_hal_fn*>(raw));
  if (r != WIFI_SUCCESS) {
    ALOGE("%s init_wifi_vendor_hal_func_table returned %d", path, r);
    dlclose(handle);
    return r;
  }

  // Copy direct 1:1 prefix slots while preserving AOSP pre-installed stubs
  // for entries left unpopulated by libwifi-hal-mtk.so.
  auto* dst_slots = reinterpret_cast<void**>(fn);
  for (size_t i = 0; i < kDirectSlotCount; ++i) {
    if (raw[i] != nullptr) {
      dst_slots[i] = raw[i];
    }
  }

  // Remap Stock Android 16 tail entries (+1 slot shift relative to LOS 21).
  CopySlotIfNonNull(&fn->wifi_get_usable_channels, raw[125]);
  CopySlotIfNonNull(&fn->wifi_trigger_subsystem_restart, raw[126]);
  CopySlotIfNonNull(&fn->wifi_get_supported_radio_combinations_matrix, raw[128]);
  CopySlotIfNonNull(&fn->wifi_get_chip_capabilities, raw[134]);
  CopySlotIfNonNull(&fn->wifi_get_supported_iface_concurrency_matrix, raw[135]);
  CopySlotIfNonNull(&fn->wifi_enable_sta_channel_for_peer_network, raw[136]);
  CopySlotIfNonNull(&fn->wifi_set_scan_mode, raw[143]);

  // Keep handle loaded: populated function pointers point into this library.
  return WIFI_SUCCESS;
}

}  // namespace

wifi_error init_wifi_vendor_hal_func_table(wifi_hal_fn* fn) {
  if (fn == nullptr) return WIFI_ERROR_INVALID_ARGS;
  return LoadVendorFunctionTable(kMtkHalPath, fn);
}
