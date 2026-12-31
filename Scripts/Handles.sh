#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

FEEDS_PATH="./feeds"
PACKAGE_PATH="./package"

#修补命令统一入口：FIX <名称> <守卫目录> <命令...>
#守卫目录不存在时直接跳过，保证在 bash -e 下不中断
FIX() {
	local NAME=$1
	local GUARD=$2
	shift 2

	[ -d "$GUARD" ] || [ -f "$GUARD" ] || return 0

	echo " "
	if "$@"; then
		echo "$NAME has been fixed!"
	else
		echo "$NAME fix failed; continuing!"
	fi
}

#关闭GnuTLS的TPM2自动探测，避免引入未声明的TSS2依赖（上游 66760ee）
GNUTLS_FILE="$FEEDS_PATH/packages/libs/gnutls/Makefile"
FIX "gnutls" "$GNUTLS_FILE" sed -i '/package.mk/a CONFIGURE_ARGS += --without-tpm2' "$GNUTLS_FILE"

#修复vantage表单说明宽度限制（anothaDev/luci-theme-vantage#51）
FIX "theme-vantage" "$PACKAGE_PATH/luci-theme-vantage" sed -i \
	-e '/^\.cbi-map-descr {/,/^}/ { /max-width: 76ch;/d; }' \
	-e 's/^\(\.cbi-section-descr { \)max-width: 80ch; /\1/' \
	-e '/^\.cbi-value-description {/,/^}/ { /max-width: 70ch;/d; }' \
	"$PACKAGE_PATH/luci-theme-vantage/luci-theme-vantage/htdocs/luci-static/vantage/vantage.css"

#修改vantage进度条标签字体（anothaDev/luci-theme-vantage#52）
FIX "theme-vantage" "$PACKAGE_PATH/luci-theme-vantage" sed -i \
	-e '/^\/\* progress bars: thin track/,$ { /^\.cbi-progressbar::before {/,/^}/ { s/^[[:space:]]*font: 500 var(--fs-micro)\/1\.2 var(--mono);/\tfont: inherit; line-height: normal;/; } }' \
	"$PACKAGE_PATH/luci-theme-vantage/luci-theme-vantage/htdocs/luci-static/vantage/vantage.css"

#修改natmapt菜单位置
FIX "natmapt" "$PACKAGE_PATH/luci-app-natmapt" sed -i "s/network/services/g" \
	"$PACKAGE_PATH/luci-app-natmapt/root/usr/share/luci/menu.d/luci-app-natmap.json"

# 移除上游默认包列表里的 design 主题：CI 默认主题统一为 vantage（Bootstrap 仅作兜底）。
# 上游 target/linux/zte/image/{pon-onus,routers}.mk 把 luci-theme-design 写进了
# ZTE_ONU_COMMON_PACKAGES / 路由默认包，即使 GENERAL-ZWRT.txt 设 =n 也会被 DEVICE_PACKAGES 拉进 rootfs。
for THEME_MK in target/linux/zte/image/pon-onus.mk target/linux/zte/image/routers.mk; do
	FIX "theme-design" "$THEME_MK" sed -i \
		-e '/^[[:space:]]*luci-theme-design[[:space:]]*\\$/d' \
		-e 's/[[:space:]]\+luci-theme-design\b//g' "$THEME_MK"
done

# ZWRT 内核 BTTL SEC 已原生注册 /dev/crypto（上游 openssl/Config.in 仅排除了 TARGET_zte_zx279133，
# 漏掉了拆出的 TARGET_zte_zx279132），改为排除整个 TARGET_zte，避免多编冗余 kmod-cryptodev 触发 -EEXIST 告警。
OPENSSL_CFG="$PACKAGE_PATH/libs/openssl/Config.in"
FIX "openssl-devcrypto-kmod" "$OPENSSL_CFG" sed -i 's/!TARGET_zte_zx279133/!TARGET_zte/g' "$OPENSSL_CFG"

# ZCAM 占用统计（DIAG_SUMMARY 中的 zcam=%u/%u）已由上游 ZWRT next 的 737 补丁自带，
# 原 998-net-zx279133-diag-summary-zcam.patch 与 737 重复会导致 hunk 冲突，故已移除。

# fullconenat-nft 内存泄漏已由上游 ZWRT next（7ee2d4e）在包侧通过周期 GC 修复，
# 原 952-net-conntrack-events-support-multiple-registrant.patch 已移除。

# Skyworth SK-D847N 已合入上游 ZWRT next（bd2bd9a3），DTS 与机型定义由上游维护，
# 原 Patches/zte/sk-d847n 临时注入补丁已移除。

# HX5-FM1Pro 板型及 Prism DNS 改动由 ZWRT 上游维护。

# NoWiFi 变体（cmdc_hx5-fm1pro-nowifi / zte_g7615-nowifi）已由上游 ZWRT master 分支原生提供，
# 原针对 ZWRT-ZX279133-NOWIFI 的 DTS 正则裁剪逻辑已移除。
