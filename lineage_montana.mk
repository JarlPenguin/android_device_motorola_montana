#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit some common Lineage stuff.
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Inherit from montana device
$(call inherit-product, $(LOCAL_PATH)/device.mk)

PRODUCT_BRAND := motorola
PRODUCT_DEVICE := montana
PRODUCT_MANUFACTURER := motorola
PRODUCT_MODEL := Moto G (5S)
PRODUCT_NAME := lineage_montana

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="montana_retail-user 8.1.0 OPPS28.65-37-7-12 073f74 release-keys" \
    BuildFingerprint=motorola/montana_retail/montana:8.1.0/OPPS28.65-37-7-12/073f74:user/release-keys \
    DeviceProduct=montana_retail
