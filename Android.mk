#
# Copyright (C) 2024-2026 The LineageOS Project
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
#
# SPDX-License-Identifier: Apache-2.0
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),poplar)
include $(call all-subdir-makefiles,$(LOCAL_PATH))
endif
