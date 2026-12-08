#
# Copyright (C) 2024-2026 The LineageOS Project
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
#
# SPDX-License-Identifier: Apache-2.0
#

# Soong Namespace
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH) \
    hardware/mediatek

# Overlays
DEVICE_PACKAGE_OVERLAYS += \
    $(LOCAL_PATH)/overlay

# Screen & Tablet Characteristics (10.1" 1200x1920 WUXGA IPS LCD, ~224 ppi, 60Hz)
PRODUCT_AAPT_CONFIG := normal large xlarge
PRODUCT_AAPT_PREF_CONFIG := xhdpi
PRODUCT_CHARACTERISTICS := tablet

# API Shipping Level & Dynamic Partitions / Virtual A/B
PRODUCT_SHIPPING_API_LEVEL := 34
PRODUCT_USE_DYNAMIC_PARTITIONS := true
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/vabc_features.mk)
PRODUCT_VIRTUAL_AB_COW_VERSION := 2

# Inherit proprietary vendor blobs & makefiles
$(call inherit-product, vendor/lenovo/poplar/poplar-vendor.mk)

# Vendor Linker Config Fragments (expose liboemcrypto.so to Widevine vendor APEX)
PRODUCT_VENDOR_LINKER_CONFIG_FRAGMENTS += \
    $(LOCAL_PATH)/configs/linker.config.json

# Audio & Media Configuration
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
    $(LOCAL_PATH)/configs/media/media_codecs.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs.xml \
    $(LOCAL_PATH)/configs/media/media_codecs_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_c2.xml \
    $(LOCAL_PATH)/configs/media/media_codecs_performance.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_performance.xml \
    $(LOCAL_PATH)/configs/media/media_profiles_V1_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_profiles_V1_0.xml

# Rootdir Scripts & Fstab (Early First-Stage Mount + Vendor Init + Ueventd)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.mt8786 \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.mt6768 \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.mt8786 \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.mt6768 \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_RECOVERY)/root/first_stage_ramdisk/fstab.mt8786 \
    $(LOCAL_PATH)/rootdir/etc/fstab.mt8786:$(TARGET_COPY_OUT_RECOVERY)/root/first_stage_ramdisk/fstab.mt6768 \
    $(LOCAL_PATH)/rootdir/etc/init.poplar.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.poplar.rc \
    $(LOCAL_PATH)/rootdir/etc/init.poplar.drm.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/init.poplar.drm.rc \
    $(LOCAL_PATH)/rootdir/etc/init.target.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.target.rc \
    $(LOCAL_PATH)/rootdir/etc/ueventd.mt6768.rc:$(TARGET_COPY_OUT_VENDOR)/etc/ueventd.rc \
    $(LOCAL_PATH)/rootdir/etc/ueventd.mt6768.rc:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/etc/ueventd.rc

# Recovery Init Scripts (ConfigFS musb-hdrc USB, Backlight Floor & Watchdogd)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt8786.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt8786.rc \
    $(LOCAL_PATH)/recovery/root/init.recovery.mt6768.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt6768.rc

# Himax touchscreen firmware must be available before first-stage init mounts /vendor.
PRODUCT_COPY_FILES += \
    vendor/lenovo/poplar/proprietary/vendor/firmware/Hx83102e_firmware.bin:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/Hx83102e_firmware.bin \
    vendor/lenovo/poplar/proprietary/vendor/firmware/Hx83102e_firmware_COSTDOWN.bin:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/Hx83102e_firmware_COSTDOWN.bin \
    vendor/lenovo/poplar/proprietary/vendor/firmware/Hx83102e_mpfw.bin:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/Hx83102e_mpfw.bin \
    vendor/lenovo/poplar/proprietary/vendor/firmware/Hx83102e_mpfw_COSTDOWN.bin:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/Hx83102e_mpfw_COSTDOWN.bin \
    vendor/lenovo/poplar/proprietary/vendor/firmware/hx83102e_criteria.csv:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/hx83102e_criteria.csv \
    vendor/lenovo/poplar/proprietary/vendor/firmware/hx83102e_criteria_costdown.csv:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/firmware/hx83102e_criteria_costdown.csv

# Stage First-Stage & Recovery Kernel Modules (Stock 36.417 GKI 6.6.98 ABI + modules.{load,load.recovery,dep,alias,softdep})
PREBUILT_RAMDISK_MODULES_DIR := $(LOCAL_PATH)/prebuilt/modules
PRODUCT_COPY_FILES += \
    $(foreach mod,$(sort $(wildcard $(PREBUILT_RAMDISK_MODULES_DIR)/*.ko $(PREBUILT_RAMDISK_MODULES_DIR)/modules.*)),$(mod):$(TARGET_COPY_OUT_VENDOR_RAMDISK)/lib/modules/$(notdir $(mod))) \
    $(foreach mod,$(sort $(wildcard $(PREBUILT_RAMDISK_MODULES_DIR)/*.ko $(PREBUILT_RAMDISK_MODULES_DIR)/modules.*)),$(mod):$(TARGET_COPY_OUT_RECOVERY)/root/lib/modules/$(notdir $(mod)))

ifneq ($(wildcard vendor/lenovo/poplar/proprietary/vendor/bin/teei_daemon),)
PRODUCT_COPY_FILES += \
    vendor/lenovo/poplar/proprietary/vendor/bin/teei_daemon:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/bin/teei_daemon \
    vendor/lenovo/poplar/proprietary/vendor/bin/init_thh:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/bin/init_thh \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libteei_daemon_vfs.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libteei_daemon_vfs.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libimsg_log.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libimsg_log.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/vendor.microtrust.hardware.thh@2.0.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/vendor.microtrust.hardware.thh@2.0.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libcxx_stk.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libcxx_stk.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libbase_stk.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libbase_stk.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libcutils_stk.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libcutils_stk.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libutils_stk.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libutils_stk.so \
    vendor/lenovo/poplar/proprietary/vendor/lib64/libhidlbase_stk.so:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/lib64/libhidlbase_stk.so \
    $(foreach ta,$(wildcard vendor/lenovo/poplar/proprietary/vendor/thh/ta/*),$(ta):$(TARGET_COPY_OUT_RECOVERY)/root/vendor/thh/ta/$(notdir $(ta)))
endif

# Permissions (Hardware Features)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/permissions/tablet_core_hardware.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/tablet_core_hardware.xml \
    frameworks/native/data/etc/android.hardware.audio.output.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.audio.output.xml \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.camera.autofocus.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.location.gps.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.location.gps.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.software.midi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.midi.xml

# Hardware Abstraction Layers & System Packages
PRODUCT_PACKAGES += \
    tinymix \
    vndservicemanager \
    libdmabufheap.vendor \
    android.hardware.boot@1.2-impl.recovery \
    android.hardware.drm-service.clearkey \
    android.hardware.fastboot@1.1-impl-mock \
    fastbootd \
    libvulkan \
    android.hardware.health-service.example \
    android.hardware.health-service.example_recovery \
    android.hardware.vibrator-service.example \
    android.hardware.wifi-service \
    libwifi-hal-wrapper \
    PoplarWifiOverlay \
    hostapd \
    libwpa_client \
    wpa_supplicant \
    android.hardware.hardware_keystore.km41.xml \
    android.hardware.sensor.stepcounter.prebuilt.xml \
    android.hardware.sensor.stepdetector.prebuilt.xml \
    android.hardware.wifi.passpoint.prebuilt.xml \
    android.software.ipsec_tunnels.prebuilt.xml \
    android.software.opengles.deqp.level-2024-03-01.prebuilt.xml \
    android.software.verified_boot.prebuilt.xml \
    android.software.vulkan.deqp.level-2024-03-01.prebuilt.xml \
    aidl_audio_set_scenarios_bfbs \
    aidl_audio_set_scenarios_json \
    aidl_audio_set_configurations_bfbs \
    aidl_audio_set_configurations_json \
    update_engine \
    update_engine_sideload \
    update_verifier \
    otapreopt_script \
    cppreopts.sh

# Dalvik Heap Configuration (4 GB LPDDR4X)
$(call inherit-product, frameworks/native/build/tablet-10in-xhdpi-2048-dalvik-heap.mk)
