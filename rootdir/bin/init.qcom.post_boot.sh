#!/vendor/bin/sh

# Copyright (c) 2012-2013, 2016-2019, The Linux Foundation. All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#     * Redistributions of source code must retain the above copyright
#       notice, this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of The Linux Foundation nor
#       the names of its contributors may be used to endorse or promote
#       products derived from this software without specific prior written
#       permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NON-INFRINGEMENT ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT OWNER OR
# CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
# EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
# PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
# OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
# WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR
# OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF
# ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#

function 8937_sched_dcvs_eas()
{
    # perf cluster (cpu0-3)
    echo 1 > /sys/devices/system/cpu/cpu0/online
    echo "schedutil" > /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
    echo 0 > /sys/devices/system/cpu/cpu0/cpufreq/schedutil/up_rate_limit_us
    echo 0 > /sys/devices/system/cpu/cpu0/cpufreq/schedutil/down_rate_limit_us
    echo 1094400 > /sys/devices/system/cpu/cpu0/cpufreq/schedutil/hispeed_freq
    echo 85 > /sys/devices/system/cpu/cpu0/cpufreq/schedutil/hispeed_load

    # power cluster (cpu4-7)
    echo 1 > /sys/devices/system/cpu/cpu4/online
    echo "schedutil" > /sys/devices/system/cpu/cpu4/cpufreq/scaling_governor
    echo 0 > /sys/devices/system/cpu/cpu4/cpufreq/schedutil/up_rate_limit_us
    echo 0 > /sys/devices/system/cpu/cpu4/cpufreq/schedutil/down_rate_limit_us
    echo 768000 > /sys/devices/system/cpu/cpu4/cpufreq/schedutil/hispeed_freq
    echo 85 > /sys/devices/system/cpu/cpu4/cpufreq/schedutil/hispeed_load

    echo 960000 > /sys/devices/system/cpu/cpu0/cpufreq/scaling_min_freq
    echo 768000 > /sys/devices/system/cpu/cpu4/cpufreq/scaling_min_freq
}

function configure_read_ahead_kb_values() {
    MemTotalStr=`cat /proc/meminfo | grep MemTotal`
    MemTotal=${MemTotalStr:16:8}

    dmpts=$(ls /sys/block/*/queue/read_ahead_kb | grep -e dm -e mmc)

    # Set 128 for <= 3GB &
    # set 512 for >= 4GB targets.
    if [ $MemTotal -le 3145728 ]; then
        echo 128 > /sys/block/mmcblk0/bdi/read_ahead_kb
        echo 128 > /sys/block/mmcblk0rpmb/bdi/read_ahead_kb
        for dm in $dmpts; do
            echo 128 > $dm
        done
    else
        echo 512 > /sys/block/mmcblk0/bdi/read_ahead_kb
        echo 512 > /sys/block/mmcblk0rpmb/bdi/read_ahead_kb
        for dm in $dmpts; do
            echo 512 > $dm
        done
    fi
}

target=`getprop ro.board.platform`

case "$target" in
    "msm8937")
        echo 0 > /proc/sys/kernel/sched_boost

        for devfreq_gov in /sys/class/devfreq/*qcom,mincpubw*/governor
        do
            echo "cpufreq" > $devfreq_gov
        done

        for cpubw in /sys/class/devfreq/*qcom,cpubw*
        do
            echo "bw_hwmon" > $cpubw/governor
            echo 20 > $cpubw/bw_hwmon/io_percent
            echo 30 > $cpubw/bw_hwmon/guard_band_mbps
        done

        for gpu_bimc_io_percent in /sys/class/devfreq/*qcom,gpubw*/bw_hwmon/io_percent
        do
            echo 40 > $gpu_bimc_io_percent
        done

        # Keep thermal core_control away while the governors are being set up
        echo 0 > /sys/module/msm_thermal/core_control/enabled

        8937_sched_dcvs_eas

        # Disable L2-GDHS low power modes
        echo N > /sys/module/lpm_levels/system/pwr/pwr-l2-gdhs/idle_enabled
        echo N > /sys/module/lpm_levels/system/pwr/pwr-l2-gdhs/suspend_enabled
        echo N > /sys/module/lpm_levels/system/perf/perf-l2-gdhs/idle_enabled
        echo N > /sys/module/lpm_levels/system/perf/perf-l2-gdhs/suspend_enabled

        # Bring up all cores
        for cpu in 1 2 3 4 5 6 7
        do
            echo 1 > /sys/devices/system/cpu/cpu$cpu/online
        done

        # Enable low power modes
        echo 0 > /sys/module/lpm_levels/parameters/sleep_disabled

        # big.LITTLE migration thresholds
        echo 93 > /proc/sys/kernel/sched_upmigrate
        echo 83 > /proc/sys/kernel/sched_downmigrate

        echo 1 > /sys/module/msm_thermal/core_control/enabled
        echo 1 > /sys/module/lpm_levels/lpm_workarounds/dynamic_clock_gating

        configure_read_ahead_kb_values
        ;;
esac

setprop vendor.post_boot.parsed 1
