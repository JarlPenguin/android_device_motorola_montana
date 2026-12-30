#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixups,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

namespace_imports = [
    'device/motorola/montana',
    'hardware/motorola',
    'hardware/qcom-caf/msm8953',
    'hardware/qcom-caf/wlan',
    'vendor/qcom/opensource/commonsys/display',
    'vendor/qcom/opensource/dataservices',
    'vendor/qcom/opensource/display',
]

# The montana blobs may come straight from a stock dump or from a vendor
# repository already patched by the 18.1/19.1 extract-files.sh, which renamed
# libgui.so to libwui.so and added its own ppeiscore shim. Every fixup below
# accepts both.
blob_fixups: blob_fixups_user_type = {
    'vendor/bin/charge_only_mode': blob_fixup()
        .add_needed('libmemset_shim.so'),
    'vendor/bin/hw/android.hardware.biometrics.fingerprint@2.1-fpcservice': blob_fixup()
        .binary_regex_replace(b'/firmware/image', b'/vendor/f/image')
        .replace_needed('libhidlbase.so', 'libhidlbase-v32.so'),
    'vendor/etc/init/android.hardware.biometrics.fingerprint@2.1-service.rc': blob_fixup()
        .regex_replace('group system input', 'group system uhid input')
        .regex_replace('class late_start', 'class hal'),
    'vendor/lib/com.fingerprints.extension@1.0_vendor.so': blob_fixup()
        .remove_needed('android.hidl.base@1.0.so')
        .replace_needed('libhidlbase.so', 'libhidlbase-v32.so'),
    'vendor/lib/hw/camera.msm8937.so': blob_fixup()
        .fix_soname()
        .binary_regex_replace(b'service.bootanim.exit', b'service.bootanim.hold'),
    'vendor/lib/libactuator_dw9767_truly.so': blob_fixup()
        .fix_soname(),
    (
        'vendor/lib/libDepthBokehEffect.so',
        'vendor/lib/libDepthBokehEffect2.so',
        'vendor/lib/libchromaflash.so',
        'vendor/lib/libmmcamera_hdr_gb_lib.so',
        'vendor/lib/liboptizoom.so',
        'vendor/lib/libseemore.so',
        'vendor/lib/libtrueportrait.so',
        'vendor/lib/libubifocus.so',
    ): blob_fixup()
        .replace_needed('libstdc++.so', 'libstdc++_vendor.so'),
    (
        'vendor/lib/libllvd_smore.so',
        'vendor/lib/libmmcamera_cac3_lib.so',
    ): blob_fixup()
        .add_needed('liblog.so'),
    'vendor/lib/libmmcamera2_pproc_modules.so': blob_fixup()
        .binary_regex_replace(b'ro.product.manufacturer', b'ro.product.nopefacturer'),
    'vendor/lib/libmmcamera2_sensor_modules.so': blob_fixup()
        .binary_regex_replace(b'/system/etc/camera/', b'/vendor/etc/camera/')
        .binary_regex_replace(b'msm8953_mot_deen_camera.xml', b'msm8937_mot_camera_conf.xml'),
    'vendor/lib/libmmcamera_faceproc.so': blob_fixup()
        .clear_symbol_version('__aeabi_memcpy')
        .clear_symbol_version('__aeabi_memset')
        .clear_symbol_version('__gnu_Unwind_Find_exidx'),
    'vendor/lib/libmmcamera_ppeiscore.so': blob_fixup()
        .patchelf_version('0_9')
        .replace_needed('libgui.so', 'libgui_shim_vendor.so')
        .replace_needed('libwui.so', 'libgui_shim_vendor.so')
        .remove_needed('libppeiscore_shim.so')
        .add_needed('libmmcamera_ppeiscore_shim.so'),
    'vendor/lib/libmmcamera_vstab_module.so': blob_fixup()
        .replace_needed('libgui.so', 'libgui_shim_vendor.so')
        .replace_needed('libwui.so', 'libgui_shim_vendor.so')
        .remove_needed('libandroid.so'),
    'vendor/lib/libmot_gpu_mapper.so': blob_fixup()
        .replace_needed('libgui.so', 'libgui_shim_vendor.so')
        .replace_needed('libwui.so', 'libgui_shim_vendor.so')
        .add_needed('libgui_vendor.so'),
    (
        'vendor/lib64/hw/gatekeeper.msm8937.so',
        'vendor/lib64/hw/keystore.msm8937.so',
    ): blob_fixup()
        .fix_soname(),
}  # fmt: skip

module = ExtractUtilsModule(
    'montana',
    'motorola',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
)

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
