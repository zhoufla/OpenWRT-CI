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

# CMDC HX5-FM1Pro (vid=155) 尚未合入上游 ZWRT next，通过 CI 临时注入 DTS（已采用
# 738 xgpon-apd-gpios + zte,pri-i2c 懒使能）、机型定义与 PCIe/Wi-Fi 复位时序补丁；
# 上游合入后自动跳过。
ZTE_HX5_DIR="${GITHUB_WORKSPACE}/Patches/zte/hx5-fm1pro"
if [ -d "./target/linux/zte/files/arch/arm64/boot/dts/zte" ] && [ -d "./target/linux/zte/image/boards/community" ] && [ -d "$ZTE_HX5_DIR" ]; then
	if [ ! -f "./target/linux/zte/image/boards/community/cmdc_hx5-fm1pro.mk" ]; then
		cp -f "$ZTE_HX5_DIR/zx279132-cmdc-hx5-fm1pro.dts" ./target/linux/zte/files/arch/arm64/boot/dts/zte/
		cp -f "$ZTE_HX5_DIR/cmdc_hx5-fm1pro.mk" ./target/linux/zte/image/boards/community/
		# feeds install 已提前生成 targetinfo，而 scan.mk 不监听 boards/community/*.mk，清理缓存以让 defconfig 重新扫描新机型
		rm -f ./tmp/.targetinfo ./tmp/.config-target.in ./tmp/info/.targetinfo-*
		echo "zte cmdc_hx5-fm1pro board files injected!"
	else
		echo "zte cmdc_hx5-fm1pro already exists upstream; skipping board file injection."
	fi
	if [ -d "./target/linux/zte/patches-7.3" ] && [ ! -f "./target/linux/zte/patches-7.3/243-pci-hx5-wifi.patch" ]; then
		cp -f "$ZTE_HX5_DIR/243-pci-hx5-wifi.patch" ./target/linux/zte/patches-7.3/
		echo "zte 243-pci-hx5-wifi.patch injected!"
	fi
fi

# 仅针对 ZWRT-ZX279133-NOWIFI：裁剪 DTS 中纯 Wi-Fi 硬件资源
# （移除 32 MiB woe_ddr_reserved 保留内存，禁用 pcie0/pcie1/msi0/msi1/woe 并移除
# Wi-Fi 专用属性；保留 wlan/wlan_ext 只读分区与 compatible，避免打乱分区表及升级校验）。
if [[ "${WRT_CONFIG:-}" == "ZWRT-ZX279133-NOWIFI" ]]; then
	HX5_DTS="target/linux/zte/files/arch/arm64/boot/dts/zte/zx279132-cmdc-hx5-fm1pro.dts"
	if [ ! -f "$HX5_DTS" ]; then
		echo "ERROR: $HX5_DTS not found for $WRT_CONFIG" >&2
		exit 1
	fi
	python3 - "$HX5_DTS" <<'PY'
import re
import sys

path = sys.argv[1]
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
assert "woe_ddr_reserved:" not in text, "woe_ddr_reserved node still present!"
assert "<&woe_ddr_reserved>" not in text, "woe_ddr_reserved phandle reference still present!"
assert "buffer@93000000" not in text, "buffer@93000000 still present!"
assert "wifi-reset-gpios" not in text, "wifi-reset-gpios still present!"
assert "zte,wait-for-wifi" not in text, "zte,wait-for-wifi still present!"
assert 'label = "wlan";' in text, 'partition label = "wlan" missing!'
assert 'label = "wlan_ext";' in text, 'partition label = "wlan_ext" missing!'
assert '"cmdc,hx5-fm1pro"' in text, 'compatible "cmdc,hx5-fm1pro" missing!'
assert '"zte,g7615"' in text, 'compatible "zte,g7615" missing!'
for node in ("msi0", "pcie0", "msi1", "pcie1", "woe"):
    assert re.search(rf'&{node}\s*\{{\s*status\s*=\s*"disabled";\s*\}}', text), f"&{node} not disabled!"
assert text != orig, "DTS unchanged!"

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(text)
print(f"hx5-fm1pro-nowifi DTS patched: {path}")
PY
fi

# 固化 Prism (mihomo) 两项通用补丁：
# 1. 解耦顶层 ipv6 与 dns.ipv6（新增 option dns_ipv6，默认 '0'），关闭代理 DNS 的
#    AAAA 解析与 fake-ip-range6，同时保留 IPv6 出站节点能力；
# 2. 动态读取 dnsmasq 的 domain 及 dhcp `config domain` 条目（连同 +.lan/+.local/+.home.arpa），
#    加入 fake-ip-filter 并在 nameserver-policy 中转发回本机 127.0.0.1#DIRECT（dnsmasq），
#    避免 LAN :53 被劫持到 :1053 后无法解析路由器内网域名。
PRISM_CTL="./package/fxfall/luci-app-prism/root/usr/libexec/prism/prism-ctl"
PRISM_CFG="./package/fxfall/luci-app-prism/root/etc/config/prism"
if [ -f "$PRISM_CTL" ]; then
	python3 - "$PRISM_CTL" <<'PY'
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

if "CFG_DNS_V6" in text and "local_dns_keys" in text:
    print(f"prism-ctl already patched: {path}")
    sys.exit(0)

# Patch A1: read dns_ipv6 option
old = '\tconfig_get CFG_IPV6 config ipv6 "1"\n'
new = '\tconfig_get CFG_IPV6 config ipv6 "1"\n\tconfig_get CFG_DNS_V6 config dns_ipv6 "0"\n'
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl A1 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

# Patch A2: compute bool_dns_v6
old = '\t[ "$CFG_IPV6" = "1" ] && bool_v6="true"\n'
new = '\t[ "$CFG_IPV6" = "1" ] && bool_v6="true"\n\tlocal bool_dns_v6="false"\n\t[ "$CFG_DNS_V6" = "1" ] && bool_dns_v6="true"\n'
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl A2 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

# Patch A3: dns.ipv6 uses bool_dns_v6
old = 'dns:\n  enable: true\n  ipv6: ${bool_v6}\n'
new = 'dns:\n  enable: true\n  ipv6: ${bool_dns_v6}\n'
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl A3 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

# Patch A4: fake-ip-range6 gated by CFG_DNS_V6
old = '\tif [ "$CFG_IPV6" = "1" ]; then\n\t\tprintf \'  fake-ip-range6: %s\\n\' "${CFG_FAKE6:-fc00::/18}" >> "$out"\n\tfi\n'
new = '\tif [ "$CFG_IPV6" = "1" ] && [ "$CFG_DNS_V6" = "1" ]; then\n\t\tprintf \'  fake-ip-range6: %s\\n\' "${CFG_FAKE6:-fc00::/18}" >> "$out"\n\tfi\n'
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl A4 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

# Patch B1: collect local dhcp domains before fake-ip-filter
collector = """\tlocal local_dns_keys="+.lan,+.local,+.home.arpa"
\tlocal dhcp_dom_list="" d_val=""
\td_val="$(uci -q get dhcp.@dnsmasq[0].domain 2>/dev/null || true)"
\tcase "$d_val" in
\t\t""|"lan"|"local"|"home.arpa") ;;
\t\t*)
\t\t\tlocal_dns_keys="${local_dns_keys},+.${d_val#.}"
\t\t\tdhcp_dom_list="${dhcp_dom_list} +.${d_val#.}"
\t\t\t;;
\tesac
\tfor d_val in $(uci -q show dhcp 2>/dev/null | awk -F= '
\t\t$2 == "domain" { dom[$1] = 1; next }
\t\t{
\t\t\tsec = $1; sub(/\\.[^.]+$/, "", sec)
\t\t\tif ((sec in dom) && $1 ~ /\\.name$/) {
\t\t\t\tv = $2; gsub(/^'\\''|'\\''$/, "", v)
\t\t\t\tif (v != "") print v
\t\t\t}
\t\t}
\t' | sort -u); do
\t\tcase ",$local_dns_keys," in
\t\t\t*",$d_val,"*) ;;
\t\t\t*)
\t\t\t\tlocal_dns_keys="${local_dns_keys},${d_val}"
\t\t\t\tdhcp_dom_list="${dhcp_dom_list} ${d_val}"
\t\t\t\t;;
\t\tesac
\tdone

\tprintf '  fake-ip-filter:\\n' >> "$out"
"""
old = "\tprintf '  fake-ip-filter:\\n' >> \"$out\"\n"
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl B1 matched {text.count(old)} times in {path}")
text = text.replace(old, collector, 1)

# Patch B2: append collected dhcp domains to fake-ip-filter
old = '\tconfig_list_foreach config fakeip_filter append_yaml_list_item "$out"\n'
new = (
    '\tconfig_list_foreach config fakeip_filter append_yaml_list_item "$out"\n'
    '\tfor d_val in $dhcp_dom_list; do\n'
    '\t\tprintf \'    - "%s"\\n\' "$d_val" >> "$out"\n'
    '\tdone\n'
)
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl B2 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

# Patch B3: emit nameserver-policy entry forwarding local domains to dnsmasq
old = "\tprintf '  nameserver-policy:\\n' >> \"$out\"\n"
new = (
    "\tprintf '  nameserver-policy:\\n' >> \"$out\"\n"
    '\tprintf \'    "%s":\\n      - "127.0.0.1#DIRECT"\\n\' "$local_dns_keys" >> "$out"\n'
)
if text.count(old) != 1:
    sys.exit(f"ERROR: prism-ctl B3 matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(text)
print(f"prism-ctl patched (dns_ipv6 + local dhcp domains): {path}")
PY
	sh -n "$PRISM_CTL"
fi

if [ -f "$PRISM_CFG" ]; then
	python3 - "$PRISM_CFG" <<'PY'
import sys

path = sys.argv[1]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

if "option dns_ipv6" in text:
    print(f"prism config already has dns_ipv6: {path}")
    sys.exit(0)

old = "\toption ipv6 '1'\n"
new = "\toption ipv6 '1'\n\toption dns_ipv6 '0'\n"
if text.count(old) != 1:
    sys.exit(f"ERROR: prism config matched {text.count(old)} times in {path}")
text = text.replace(old, new, 1)

with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(text)
print(f"prism default config patched (dns_ipv6 '0'): {path}")
PY
fi
