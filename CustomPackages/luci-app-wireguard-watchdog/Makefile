# SPDX-License-Identifier: MIT
#
# Copyright (C) 2026 zhoufla

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-wireguard-watchdog
PKG_VERSION:=1.0.0
PKG_RELEASE:=4
PKG_LICENSE:=MIT
PKG_MAINTAINER:=zhoufla

PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)-$(PKG_VERSION)

include $(INCLUDE_DIR)/package.mk

define Package/luci-app-wireguard-watchdog
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Enhanced WireGuard Watchdog (NATMap IP4P/SRV/TXT/HTTPS & DDNS)
  DEPENDS:=+luci-base +rpcd +wireguard-tools +jsonfilter
  PKGARCH:=all
endef

define Package/luci-app-wireguard-watchdog/description
  Lightweight zero-daemon WireGuard endpoint watchdog for OpenWrt.
  Periodically (via cron) and on interface hotplug events, re-resolves
  selected WireGuard peers using the configured method (standard DDNS,
  IP4P AAAA, SRV, TXT, or HTTPS/SVCB) via external DNS servers (bypassing
  local filter_aaaa) and updates peer endpoints with wg set.
endef

define Package/luci-app-wireguard-watchdog/conffiles
/etc/config/wg_watchdog
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/luci-app-wireguard-watchdog/install
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) ./root/usr/sbin/wg-watchdog $(1)/usr/sbin/wg-watchdog

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./root/etc/config/wg_watchdog $(1)/etc/config/wg_watchdog

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./root/etc/init.d/wg-watchdog $(1)/etc/init.d/wg-watchdog

	$(INSTALL_DIR) $(1)/etc/hotplug.d/iface
	$(INSTALL_DATA) ./root/etc/hotplug.d/iface/99-wg-watchdog $(1)/etc/hotplug.d/iface/99-wg-watchdog

	$(INSTALL_DIR) $(1)/usr/share/ucitrack
	$(INSTALL_DATA) ./root/usr/share/ucitrack/luci-app-wireguard-watchdog.json $(1)/usr/share/ucitrack/luci-app-wireguard-watchdog.json

	$(INSTALL_DIR) $(1)/usr/share/luci/menu.d
	$(INSTALL_DATA) ./root/usr/share/luci/menu.d/luci-app-wireguard-watchdog.json $(1)/usr/share/luci/menu.d/luci-app-wireguard-watchdog.json

	$(INSTALL_DIR) $(1)/usr/share/rpcd/acl.d
	$(INSTALL_DATA) ./root/usr/share/rpcd/acl.d/luci-app-wireguard-watchdog.json $(1)/usr/share/rpcd/acl.d/luci-app-wireguard-watchdog.json

	$(INSTALL_DIR) $(1)/www/luci-static/resources/view
	$(INSTALL_DATA) ./htdocs/luci-static/resources/view/wireguard-watchdog.js $(1)/www/luci-static/resources/view/wireguard-watchdog.js
endef

define Package/luci-app-wireguard-watchdog/postinst
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] || {
	rm -f /tmp/luci-indexcache.*
	rm -rf /tmp/luci-modulecache/
	/etc/init.d/rpcd reload >/dev/null 2>&1 || /etc/init.d/rpcd restart >/dev/null 2>&1 || true
	/etc/init.d/wg-watchdog enable >/dev/null 2>&1 || true
	/etc/init.d/wg-watchdog restart >/dev/null 2>&1 || /etc/init.d/wg-watchdog start >/dev/null 2>&1 || true
}
exit 0
endef

define Package/luci-app-wireguard-watchdog/prerm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0
if [ "$${PKG_UPGRADE}" != "1" ]; then
	/etc/init.d/wg-watchdog stop >/dev/null 2>&1 || true
	/etc/init.d/wg-watchdog disable >/dev/null 2>&1 || true
fi
exit 0
endef

define Package/luci-app-wireguard-watchdog/postrm
#!/bin/sh
[ -n "$${IPKG_INSTROOT}" ] && exit 0
rm -f /var/run/wg-watchdog.state
rm -f /tmp/luci-indexcache.*
rm -rf /tmp/luci-modulecache/
exit 0
endef

$(eval $(call BuildPackage,luci-app-wireguard-watchdog))
