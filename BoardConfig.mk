#
# Copyright (C) 2024-2026 The LineageOS Project
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/lenovo/poplar

# Architecture (ARMv8.2-A 64-bit, 2x Cortex-A75 @ 2.0GHz + 6x Cortex-A55 @ 1.8GHz)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a75

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-2a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic
TARGET_2ND_CPU_VARIANT_RUNTIME := cortex-a55

# Platform / Bootloader
TARGET_BOARD_PLATFORM := mt6768
TARGET_BOOTLOADER_BOARD_NAME := tb8786p1_64_k66
TARGET_NO_BOOTLOADER := true
BOARD_HAS_MTK_HARDWARE := true

# Display
TARGET_SCREEN_WIDTH := 1200
TARGET_SCREEN_HEIGHT := 1920
TARGET_USES_VULKAN := true

# Kernel (Linux 6.6 GKI 2.0, 4K Page Size, Boot Header v4)
TARGET_KERNEL_ARCH := arm64
TARGET_KERNEL_HEADER_ARCH := arm64
BOARD_KERNEL_IMAGE_NAME := Image.gz
BOARD_USES_GENERIC_KERNEL_IMAGE := true

# Build kernel from source if full kernel tree is present; otherwise fall back to prebuilt GKI kernel
ifneq ($(wildcard kernel/lenovo/poplar/Makefile),)
    TARGET_KERNEL_SOURCE := kernel/lenovo/poplar
    TARGET_KERNEL_CONFIG := tb311fu_defconfig
    TARGET_KERNEL_CLANG_COMPILE := true
else
    TARGET_NO_KERNEL := false
    TARGET_KERNEL_SOURCE := $(DEVICE_PATH)/no_kernel_src
    TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image.gz
endif

# Include stock MT6768 DTB in vendor_boot when prebuilt DTB is present (prevents dtb size: 0)
ifneq ($(wildcard $(DEVICE_PATH)/prebuilt/dtb/*.dtb),)
    BOARD_INCLUDE_DTB_IN_BOOTIMG := true
    BOARD_PREBUILT_DTBIMAGE_DIR := $(DEVICE_PATH)/prebuilt/dtb
    BOARD_MKBOOTIMG_ARGS += --dtb_offset 0x01F00000
endif

ifneq ($(wildcard $(DEVICE_PATH)/prebuilt/dtbo.img),)
    BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/prebuilt/dtbo.img
endif

BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x07C08000
BOARD_TAGS_OFFSET := 0x0BC08000
BOARD_BOOT_HEADER_VERSION := 4
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2
BOARD_BOOTCONFIG += androidboot.hardware=mt8786
# Keep normal userdebug boot permissive until Stock 36.417 vendor/system SELinux policy audit is completed.
BOARD_BOOTCONFIG += androidboot.selinux=permissive
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_TAGS_OFFSET)
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)
BOARD_RAMDISK_USE_LZ4 := true
BOARD_CUSTOM_BOOTIMG_MK := $(DEVICE_PATH)/bootimg.mk
BOARD_COPY_BOOT_IMAGE_TO_TARGET_FILES := true

# Partition Sizes (Verified 54-Partition GPT Layout)
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_DTBOIMG_PARTITION_SIZE := 8388608

# Virtual A/B & Dynamic Partitions (11.00 GiB super, 14 logical EROFS partitions)
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    init_boot \
    vendor_boot \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor \
    system \
    system_ext \
    vendor \
    product \
    vendor_dlkm \
    system_dlkm \
    odm_dlkm

ifneq ($(wildcard $(DEVICE_PATH)/prebuilt/dtbo.img),)
    AB_OTA_PARTITIONS += dtbo
endif

BOARD_USES_METADATA_PARTITION := true
BOARD_SUPER_PARTITION_SIZE := 11811160064
BOARD_SUPER_PARTITION_GROUPS := main
BOARD_MAIN_SIZE := 11809062912
BOARD_MAIN_PARTITION_LIST := \
    system \
    system_ext \
    vendor \
    product \
    vendor_dlkm \
    system_dlkm \
    odm_dlkm

# Filesystems (EROFS read-only system images, F2FS userdata)
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs

# Prebuilt GKI 6.6 / MT6768 Kernel Modules (vendor_dlkm & system_dlkm)
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true
BOARD_VENDOR_KERNEL_MODULES := $(sort $(wildcard vendor/lenovo/poplar/proprietary/vendor_dlkm/lib/modules/*.ko))
ifneq ($(wildcard vendor/lenovo/poplar/proprietary/vendor_dlkm/lib/modules/modules.load),)
    BOARD_VENDOR_KERNEL_MODULES_LOAD := $(shell cat vendor/lenovo/poplar/proprietary/vendor_dlkm/lib/modules/modules.load)
endif
BOARD_SYSTEM_KERNEL_MODULES := $(sort $(wildcard vendor/lenovo/poplar/proprietary/system_dlkm/lib/modules/*.ko))
ifneq ($(wildcard vendor/lenovo/poplar/proprietary/system_dlkm/lib/modules/modules.load),)
    BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(shell cat vendor/lenovo/poplar/proprietary/system_dlkm/lib/modules/modules.load)
endif
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_EROFS_PCLUSTER_SIZE := 262144
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USERIMAGES_USE_EXT4 := true

TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_ODM_DLKM := odm_dlkm
BOARD_ROOT_EXTRA_FOLDERS += lenovocust

# Recovery (Boot v4 Embedded Vendor Ramdisk Recovery - No Physical Recovery Partition)
BOARD_USES_RECOVERY_AS_BOOT := false
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
TARGET_NO_RECOVERY := true
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true
BOARD_MOVE_GSI_AVB_KEYS_TO_VENDOR_BOOT := true
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := BGRA_8888
TARGET_RECOVERY_DEFAULT_ROTATION := ROTATION_NONE
TARGET_RECOVERY_UI_MARGIN_HEIGHT := 24
TARGET_RECOVERY_UI_PROGRESS_BAR_BASELINE := 259
BOARD_HAS_LARGE_FILESYSTEM := true

# Android Verified Boot (AVB 2.0) & VBMeta Chaining
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_BOOT_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 1

BOARD_AVB_VBMETA_SYSTEM := system system_ext
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

BOARD_AVB_VBMETA_VENDOR := vendor
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 3

# Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# HIDL / VINTF Manifest
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/configs/vintf/manifest.xml
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += $(DEVICE_PATH)/configs/vintf/framework_compatibility_matrix.xml

# Vendor security patch level reported in /vendor/build.prop.
# Left unset, main.mk emits an empty ro.vendor.build.security_patch, which
# Keymaster's GetOsPatchlevel() rejects. Stock ZUI 17.5.36.417 ships 2025-09-05.
VENDOR_SECURITY_PATCH := 2025-09-05

# Sepolicy
include device/mediatek/sepolicy_vndr/SEPolicy.mk
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# Wi-Fi (MediaTek MT6631/MT6635 connac1x)
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY := true
WIFI_HIDL_FEATURE_DUAL_INTERFACE := true
WIFI_MULTIPLE_VENDOR_HALS := true

# Build Broken Rules
# Android 16 (BP2A) vendor prebuilt ELFs link unextracted vendor/BP2A shared libs
BUILD_BROKEN_PREBUILT_ELF_FILES := true
# Vendor kernel modules (.ko) in vendor_dlkm/lib/modules/ are copied via PRODUCT_COPY_FILES
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# Inherit proprietary vendor BoardConfig
include vendor/lenovo/poplar/BoardConfigVendor.mk

# Wi-Fi HAL: use device-owned libwifi-hal-poplar via the MediaTek slot
BOARD_WLAN_DEVICE := MediaTek
