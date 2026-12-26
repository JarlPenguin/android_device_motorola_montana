#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# Read-only. Compares the partition sizes of a connected Moto G5s with
# BoardConfig.mk. Needs root adb (custom recovery, or "adb root").

set -u
adb shell 'id -u' | tr -d '\r' | grep -qx 0 || { echo "adb is not root: boot into recovery or run 'adb root'"; exit 1; }

echo "device: $(adb shell getprop ro.product.device | tr -d '\r')   sku: $(adb shell getprop ro.boot.hardware.sku | tr -d '\r')"
rc=0
check() { # partition minimum-bytes
    size=$(adb shell "blockdev --getsize64 \$(readlink -f \$(ls -d /dev/block/bootdevice/by-name/$1 /dev/block/platform/soc/*/by-name/$1 /dev/block/by-name/$1 2>/dev/null | head -n1))" 2>/dev/null | tr -d '\r')
    if ! [[ "$size" =~ ^[0-9]+$ ]]; then echo "FAIL  $1: not found"; rc=1; return; fi
    if [ "$size" -ge "$2" ]; then echo "ok    $1: $size (needs $2)"; else echo "FAIL  $1: $size < $2"; rc=1; fi
}
check boot      16777216
check recovery  16879616
check system    3623878656
check oem       419430400
check cache     268435456
check metadata  8388608    # formatted as ext4 for /metadata
exit $rc
