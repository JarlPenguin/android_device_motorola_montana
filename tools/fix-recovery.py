#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Swap the kernel of the montana recovery.img found in a ROM zip.

Usage: fix-recovery.py ROM.zip|recovery.img Image.gz recovery-fixed.img
Ramdisk, dt.img, addresses and cmdline are kept. The input is not modified.
"""
import hashlib
import struct
import sys
import zipfile

PARTITION = 16879616


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    src, kernel_path, out = sys.argv[1:]
    if zipfile.is_zipfile(src):
        with zipfile.ZipFile(src) as z:
            meta = z.read("META-INF/com/android/metadata").decode()
            if "pre-device=montana" not in meta:
                sys.exit("ERROR: this zip is not for montana")
            img = z.read("recovery.img")
    else:
        img = open(src, "rb").read()
    kernel = open(kernel_path, "rb").read()
    if img[:8] != b"ANDROID!" or kernel[:2] != b"\x1f\x8b":
        sys.exit("ERROR: unexpected recovery.img or kernel format")

    f = list(struct.unpack_from("<9I", img, 8))
    ksize, _, rsize, _, ssize, _, _, page, dtsize = f
    if page != 2048 or not dtsize:
        sys.exit("ERROR: unexpected header")

    def pad(n):
        return -(-n // page) * page

    parts, pos = [], page
    for size in (ksize, rsize, ssize, dtsize):
        parts.append(img[pos:pos + size])
        if len(parts[-1]) != size:
            sys.exit("ERROR: truncated recovery.img")
        pos += pad(size)
    if parts[3][:4] != b"QCDT":
        sys.exit("ERROR: dt.img not found")
    parts[0] = kernel

    sha = hashlib.sha1()
    for p in parts:
        sha.update(p + struct.pack("<I", len(p)))
    header = bytearray(img[:page])
    struct.pack_into("<I", header, 8, len(kernel))
    header[576:608] = sha.digest().ljust(32, b"\0")

    new = bytes(header) + b"".join(p.ljust(pad(len(p)), b"\0") for p in parts)
    if len(new) > PARTITION:
        sys.exit(f"ERROR: {len(new)} bytes, the partition has {PARTITION}")
    open(out, "wb").write(new)
    print(f"OK: {out}, {len(new)} bytes, {PARTITION - len(new)} free")


main()
