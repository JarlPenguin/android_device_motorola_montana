#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: 2026 zanfss0
# SPDX-License-Identifier: GPL-3.0-only
#
# Builds vendor/motorola/montana for this tree. Run from device/motorola/montana
# inside a synced LineageOS 22.2 source.
#
# The blobs are proprietary (Motorola/Qualcomm/FPC), so they are not part of this
# repository: they are collected from the two public vendor repositories below,
# pinned to the commits this tree was checked against, and then patched by
# extract-files.py.

set -euo pipefail
cd "$(dirname "$0")/.."

MONTANA_REPO=${MONTANA_REPO:-https://github.com/mthlma/proprietary_vendor_motorola}
MONTANA_REV=ffadfde1a3340b116de9026e84f81ba9c5a609f5
COMMON_REPO=${COMMON_REPO:-https://github.com/Sanders-Revived/vendor_motorola_sanders}
COMMON_REV=934b85913c606ca77fc280ccc7263c391a95ae1a

# Stock Wi-Fi calibration. Both sources have the same file, which is always
# checked against WIFI_NV_SHA1. The second one, a dump of the stock RETBR firmware
# (OPPS28.65-37-7-11), limits downloads, so it is only used if the first one fails.
WIFI_NV=vendor/etc/wifi/WCNSS_qcom_wlan_nv_Brazil.bin
WIFI_NV_SHA1=aeb3810b0e795cc57ffb94737760ba755fa37068
WIFI_NV_URLS=(
    "https://raw.githubusercontent.com/AsdMonio/rr-android_vendor_motorola_montana/55106a3a11fbf37156c1cae6d25903956932f98c/proprietary/etc/firmware/wlan/prima/${WIFI_NV##*/}"
    "https://dumps.tadiphone.dev/dumps/motorola/montana/plain/system/$WIFI_NV?id=8de80c98355aab22cca10904bde356e67854baa5"
)

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

fetch() { # repo rev dir [paths...]
    local repo=$1 rev=$2 dir=$3; shift 3
    git init -q "$dir"
    git -C "$dir" remote add origin "$repo"
    git -C "$dir" fetch -q --depth 1 --filter=blob:none origin "$rev"
    git -C "$dir" checkout -q FETCH_HEAD -- "$@"
}

echo "Fetching common blobs..."
fetch "$COMMON_REPO" "$COMMON_REV" "$WORK/common" proprietary
echo "Fetching montana blobs..."
fetch "$MONTANA_REPO" "$MONTANA_REV" "$WORK/montana" montana msm8937-common

echo "Fetching the stock Wi-Fi calibration..."
nv=$WORK/montana/montana/proprietary/$WIFI_NV
mkdir -p "$(dirname "$nv")"
nv_ok=
for url in "${WIFI_NV_URLS[@]}"; do
    if curl -fsS --retry 3 --retry-all-errors --connect-timeout 20 --max-time 60 -o "$nv" "$url" &&
            echo "$WIFI_NV_SHA1  $nv" | sha1sum --quiet -c -; then
        nv_ok=1
        break
    fi
    echo "could not get the Wi-Fi calibration from $url" >&2
done
[ -n "$nv_ok" ] || exit 1

mkdir "$WORK/dump"
cp -a "$WORK/common/proprietary/." "$WORK/dump/"

# Everything between "## montana" and "## common" comes from the montana side
sed -n '/^## montana/,/^## common/p' proprietary-files.txt | grep -v '^#' | grep -v '^$' |
while IFS= read -r line; do
    file=${line#-}; file=${file%%[;|:]*}
    for d in montana msm8937-common; do
        if [ -f "$WORK/montana/$d/proprietary/$file" ]; then
            mkdir -p "$WORK/dump/$(dirname "$file")"
            cp -af "$WORK/montana/$d/proprietary/$file" "$WORK/dump/$file"
            continue 2
        fi
    done
    echo "missing blob: $file" >&2
    exit 1
done

./extract-files.py "$WORK/dump"
echo "Done: vendor/motorola/montana"
