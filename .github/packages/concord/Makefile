# SPDX-License-Identifier: MIT
include $(TOPDIR)/rules.mk

PKG_NAME:=concord
PKG_VERSION:=0.1.1.3
PKG_RELEASE:=1
PKG_LICENSE:=GPL-3.0-or-later
PKG_SOURCE:=concord-v$(PKG_VERSION)-aarch64-unknown-linux-musl.tar.gz
PKG_SOURCE_URL:=https://github.com/concord-net/concord/releases/download/v0.1.1%2B3/
PKG_HASH:=b719544edbfd738bdb9582b32f2dc68800036606dc4ff15b57f9fc19280966a7

include $(INCLUDE_DIR)/package.mk

define Package/concord
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Concord proxy core (official ARM64 musl binary)
  URL:=https://github.com/concord-net/concord
  DEPENDS:=@aarch64 @USE_MUSL +libstdcpp +libgcc +ca-bundle +ip-full +kmod-tun +kmod-inet-diag
endef

define Build/Prepare
	$(INSTALL_DIR) $(PKG_BUILD_DIR)
	tar -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)
endef

define Build/Configure
endef

define Build/Compile
endef

define Package/concord/install
	$(INSTALL_DIR) $(1)/usr/bin $(1)/usr/share/licenses/concord
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/concord $(1)/usr/bin/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/LICENSE $(PKG_BUILD_DIR)/THIRD_PARTY_NOTICES.md $(1)/usr/share/licenses/concord/
endef

$(eval $(call BuildPackage,concord))
