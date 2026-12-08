#
# Copyright (C) 2024-2026 The LineageOS Project
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)

# Unofficial build identifier (set before common LineageOS inherits)
TARGET_UNOFFICIAL_BUILD_ID := BangerSoul

# Inherit some common LineageOS stuff.
$(call inherit-product, vendor/lineage/config/common_full_tablet_wifionly.mk)

# Optional MindTheGapps 14 (arm64)
ifeq ($(WITH_GAPPS),true)
$(call inherit-product-if-exists, vendor/gapps/arm64/arm64-vendor.mk)
endif

# Inherit from poplar device configuration.
$(call inherit-product, device/lenovo/poplar/device.mk)

# Device identifier. This must come after all inclusions.
PRODUCT_NAME := lineage_poplar
PRODUCT_DEVICE := poplar
PRODUCT_BRAND := Lenovo
PRODUCT_MODEL := TB311FU
PRODUCT_MANUFACTURER := Lenovo

PRODUCT_GMS_CLIENTID_BASE := android-lenovo

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="TB311FU-user 16 BP2A.250605.031.A3 417 release-keys" \
    BuildFingerprint=Lenovo/TB311FU/TB311FU:16/BP2A.250605.031.A3/36.417.260709W:user/release-keys \
    DeviceName=TB311FU \
    DeviceProduct=TB311FU \
    SystemDevice=TB311FU \
    SystemName=TB311FU
