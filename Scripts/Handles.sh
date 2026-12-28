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
		-e 's/ luci-theme-design / /g' -e 's/ luci-theme-design$//' "$THEME_MK"
done

# ZCAM 占用统计（DIAG_SUMMARY 中的 zcam=%u/%u）已由上游 ZWRT next 的 737 补丁自带，
# 原 998-net-zx279133-diag-summary-zcam.patch 与 737 重复会导致 hunk 冲突，故已移除。

# fullconenat-nft 内存泄漏已由上游 ZWRT next（7ee2d4e）在包侧通过周期 GC 修复，
# 原 952-net-conntrack-events-support-multiple-registrant.patch 已移除。

# Skyworth SK-D847N 已合入上游 ZWRT next（bd2bd9a3），DTS 与机型定义由上游维护，
# 原 Patches/zte/sk-d847n 临时注入补丁已移除。

# HX5-FM1Pro 板型及 Prism DNS 改动由 ZWRT Fork 的 ci-next 提供。

# 仅针对 ZWRT-ZX279133-NOWIFI：裁剪 DTS 中纯 Wi-Fi 硬件资源
# （移除 32 MiB woe_ddr_reserved 保留内存，禁用 pcie0/pcie1/msi0/msi1/woe 并移除
# Wi-Fi 专用属性；保留 wlan/wlan_ext 只读分区与 compatible，避免打乱分区表及升级校验）。
if [[ "${WRT_CONFIG:-}" == "ZWRT-ZX279133-NOWIFI" ]]; then
	python3 - <<'PY'
import os
import re
import sys

targets = [
    (
        "hx5-fm1pro-nowifi",
        "target/linux/zte/files/arch/arm64/boot/dts/zte/zx279132-cmdc-hx5-fm1pro.dts",
        ["cmdc,hx5-fm1pro", "zte,zx279132"],
    ),
    (
        "g7615-nowifi",
        "target/linux/zte/files/arch/arm64/boot/dts/zte/zx279132-zte-g7615.dts",
        ["zte,g7615", "zte,g7615-cu", "zte,g7615-ct", "zte,g7615-cmcc", "zte,hx5-fm1pro", "zte,zx279132"],
    ),
]

for label, path, expected_compat in targets:
    if not os.path.isfile(path):
        sys.exit(f"ERROR: {path} not found for {label}")
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()

    orig = text

    # 1. 移除仅含 woe_ddr_reserved: buffer@93000000 的 reserved-memory 块
    text, n_res = re.subn(
        r'\treserved-memory\s*\{[^{}]*woe_ddr_reserved:\s*buffer@93000000\s*\{[^{}]*\};\s*\};\n\n',
        '',
        text,
        count=1,
        flags=re.S,
    )
    if n_res != 1:
        sys.exit(f"ERROR: failed to strip woe_ddr_reserved block in {path} (matched {n_res})")

    # 2. 禁用 &msi0, &pcie0, &msi1, &pcie1（同时移除 pcie0/pcie1 上的 Wi-Fi 专用属性）
    for node in ("msi0", "pcie0", "msi1", "pcie1"):
        text, n = re.subn(
            rf'(&{node}\s*\{{\s*\n)[^{{}}]*(\tstatus\s*=\s*)"okay"(;\s*\n\}})',
            r'\1\2"disabled"\3',
            text,
            count=1,
        )
        if n != 1:
            sys.exit(f"ERROR: failed to disable &{node} in {path} (matched {n})")

    # 3. 禁用 &woe 并移除 memory-region = <&woe_ddr_reserved>;
    text, n_woe = re.subn(
        r'(&woe\s*\{\s*\n)(?:\tmemory-region\s*=\s*<&woe_ddr_reserved>;\s*\n)?(\tstatus\s*=\s*)"okay"(;\s*\n\})',
        r'\1\2"disabled"\3',
        text,
        count=1,
    )
    if n_woe != 1:
        sys.exit(f"ERROR: failed to disable &woe in {path} (matched {n_woe})")

    # 4. 严格校验结果（忽略顶部硬件说明注释中的文本）
    assert "woe_ddr_reserved:" not in text, f"{path}: woe_ddr_reserved node still present!"
    assert "<&woe_ddr_reserved>" not in text, f"{path}: woe_ddr_reserved phandle reference still present!"
    assert "buffer@93000000" not in text, f"{path}: buffer@93000000 still present!"
    assert "wifi-reset-gpios" not in text, f"{path}: wifi-reset-gpios still present!"
    assert "zte,wait-for-wifi" not in text, f"{path}: zte,wait-for-wifi still present!"
    assert 'label = "wlan";' in text, f'{path}: partition label = "wlan" missing!'
    assert 'label = "wlan_ext";' in text, f'{path}: partition label = "wlan_ext" missing!'
    # Validate the real root property (may span multiple lines), not legacy compatible names in comments.
    compatible = re.search(r'^\tcompatible\s*=\s*([^;]+);', text, re.M | re.S)
    assert compatible and re.findall(r'"([^"]+)"', compatible[1]) == expected_compat, (
        f"{path}: unexpected root compatible: {compatible[1] if compatible else None!r}"
    )
    assert re.search(r'^\tcompatible\s*=\s*([^;]+);', orig, re.M | re.S)[1] == compatible[1]
    for node in ("msi0", "pcie0", "msi1", "pcie1", "woe"):
        assert re.search(rf'&{node}\s*\{{\s*status\s*=\s*"disabled";\s*\}}', text), f"{path}: &{node} not disabled!"
    assert text != orig, f"{path}: DTS unchanged!"

    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(f"{label} DTS patched: {path}")
PY
fi
