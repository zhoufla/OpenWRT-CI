#!/bin/bash
# SPDX-License-Identifier: MIT
# Run from the fork's build root after installing feeds and extra packages.
set -euo pipefail
base=configs/fiberhome-hg5382a3.config
common="$GITHUB_WORKSPACE/Config/GENERAL-ZWRT.txt"

# The fork also ships an IPTV playlist outside package management.
rm -f -- files/www/iptv.m3u8
iptv='luci-app-bcm685xx-iptv|luci-i18n-bcm685xx-iptv-.*|bcm685xx-iptv-.*|msd_lite|luci-app-msd_lite|igmpproxy|omcproxy|udpxy'

# Use BCM OC alone for frequency control. This profile has a single WAN.
excluded="$iptv|luci-(app|i18n)-(bcm685xx-multiwan|cpufreq)(-.*)?|bcm685xx-mwan-tcn|cpufreq"

# Keep the board's image settings and ethtool (required by BCM QoS).
# Apply shared package choices without duplicating Kconfig assignments.
{
    grep -vE "^(# )?CONFIG_PACKAGE_(dnsmasq(-full)?|luci-theme-argon|$excluded)(=| )" "$base"
    grep -E '^CONFIG_(PACKAGE_|COREMARK_|DEVEL=|CCACHE=)' "$common" |
        grep -vE '^CONFIG_PACKAGE_(luci-app-(zte-|cpufreq=|prism=)|ethtool-full=)|^CONFIG_COREMARK_NUMBER_OF_THREADS='
    cat <<'CONFIG'
CONFIG_COREMARK_NUMBER_OF_THREADS=2
CONFIG_KERNEL_XDP_SOCKETS=y
CONFIG_PACKAGE_dnsmasq=n
CONFIG_PACKAGE_luci-app-bcm685xx-iptv=n
CONFIG_PACKAGE_bcm685xx-iptv-msd=n
CONFIG_PACKAGE_bcm685xx-iptv-m2u-joiner=n
CONFIG_PACKAGE_luci-app-bcm685xx-multiwan=n
CONFIG_PACKAGE_bcm685xx-mwan-tcn=n
CONFIG_PACKAGE_luci-app-cpufreq=n
CONFIG_PACKAGE_cpufreq=n
CONFIG_PACKAGE_bcm685xx-fault-logd=y
CONFIG_PACKAGE_luci-app-nikki=y
CONFIG_PACKAGE_luci-i18n-nikki-zh-cn=y
CONFIG_PACKAGE_nikki=y
CONFIG_PACKAGE_concord=y
CONFIG
} | awk -F= '!seen[$1]++' > .config
cp .config hg5382a3.seed
make defconfig

# Kconfig silently drops unavailable packages. Fail before downloading sources.
missing=$(awk 'NR==FNR { enabled[$0]=1; next } /=y$/ && !($0 in enabled)' .config hg5382a3.seed)
if [[ -n "$missing" ]]; then
    printf 'Missing HG5382A3 options:\n%s\n' "$missing" >&2
    exit 1
fi
grep -Fxq 'CONFIG_TARGET_PROFILE="DEVICE_fiberhome_hg5382a3"' .config
if grep -E "^CONFIG_PACKAGE_($excluded)=[ym]$" .config ||
   grep -E '^CONFIG_PACKAGE_(luci-app-(zte-.*|prism|homeproxy)|mihomo.*|dnsmasq|luci-theme-argon)=y$' .config; then
    echo 'Unexpected HG5382A3 package' >&2
    exit 1
fi
