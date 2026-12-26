#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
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
