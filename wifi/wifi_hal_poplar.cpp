/*
 * Copyright (C) 2024-2026 The LineageOS Project
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * MediaTek poplar (TB311FU): the libwifi-hal-mtk.so shipped with this device
 * exports init_wifi_vendor_hal_func_table as a 4-byte stub that branches into
 * unrelated code and returns -5, so the Android Wi-Fi HAL never gets a valid
 * function table ("Can not initialize the vendor function pointer table").
 * The real table filler is HalTool::InitFunctionTable, reached through its
 * mangled symbol name. Forward to it here so this wiring lives in the device
 * tree and survives repo sync.
 */

#include <cstddef>

#include "hardware_legacy/wifi_hal.h"

#include <dlfcn.h>

namespace {

const char* kMtkSymbols[] = {
    "_ZN7android11wifi_system7HalTool17InitFunctionTableEP11wifi_hal_fn",
};

wifi_error LoadVendorFunctionTable(const char* path, wifi_hal_fn* fn) {
  void* handle = dlopen(path, RTLD_NOW);
  if (handle == nullptr) return WIFI_ERROR_NOT_SUPPORTED;
  for (const char* sym : kMtkSymbols) {
    auto init = reinterpret_cast<wifi_error (*)(wifi_hal_fn*)>(
        dlsym(handle, sym));
    if (init == nullptr) continue;
    wifi_error r = init(fn);
    if (r == WIFI_SUCCESS) {
      // Keep the handle loaded: the filled table points into this library.
      return WIFI_SUCCESS;
    }
  }
  dlclose(handle);
  return WIFI_ERROR_NOT_SUPPORTED;
}

}  // namespace

wifi_error init_wifi_vendor_hal_func_table(wifi_hal_fn* fn) {
  if (fn == nullptr) return WIFI_ERROR_INVALID_ARGS;
  return LoadVendorFunctionTable("/vendor/lib64/libwifi-hal-mtk.so", fn);
}
