#
# Copyright (C) 2024-2026 The LineageOS Project
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
#
# SPDX-License-Identifier: Apache-2.0
#
# LineageOS recovery / vendor_boot entrypoint (RECOVERY_VARIANT=aosp).

RECOVERY_VARIANT ?= aosp

$(call inherit-product, device/lenovo/poplar/poplar_recovery_base.mk)

PRODUCT_NAME := lineage_poplar
