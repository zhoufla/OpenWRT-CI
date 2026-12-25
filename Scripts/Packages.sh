#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=$4
	local PKG_LIST=("$PKG_NAME" $5)  # 第5个参数为自定义名称列表
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				rm -rf "$DIR"
				echo "Delete directory: $DIR"
			done <<< "$FOUND_DIRS"
		else
			echo "Not fonud directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch $PKG_BRANCH "https://github.com/$PKG_REPO.git" $REPO_PATH

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		find $REPO_PATH/*/ -maxdepth 3 -type d -iname "*$PKG_NAME*" -prune -exec cp -rf {} ./package \;
		rm -rf $REPO_PATH
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg，可选，从大杂烩中单独提取包名插件"
# 只拉取 ZWRT 固件实际需要的上游软件包，不保留备用聚合仓库。
# 临时需要某个插件时用工作流的 PACKAGE 输入框追加 feeds 里已有的包名，不要为此恢复这些仓库。
UPDATE_PACKAGE "vantage" "anothaDev/luci-theme-vantage" "main"

#磁盘管理：使用 4IceG 上游原版（luci-app-mini-diskmanager）
#上游仓库根目录下才是包目录（luci-app-mini-diskmanager/luci-app-mini-diskmanager/Makefile），
#直接整仓克隆即可被 package 扫描发现，不要用 pkg 模式（同名目录会被删掉）
UPDATE_PACKAGE "luci-app-mini-diskmanager" "4IceG/luci-app-mini-diskmanager" "main"

# luci-app-lumen：替代 ddns-go 的纯 C DDNS/证书/代理网关。
# ZWRT 源码树自带（package/fxfall/luci-app-lumen），此时跳过拉取避免重复包定义
if [ ! -d ./package/luci-app-lumen ] && [ ! -d ./package/fxfall/luci-app-lumen ]; then
UPDATE_PACKAGE "luci-app-lumen" "fxfall/ZWRT" "master" "pkg"
else
echo "luci-app-lumen: provided by source tree, skipped"
fi

# 内网穿透：natmapt + Telegram 通知脚本（同一 Makefile 内定义）+ stuntman-client（STUN）
UPDATE_PACKAGE "natmapt" "zhoufla/openwrt-natmapt" "master"
UPDATE_PACKAGE "stuntman" "muink/openwrt-stuntman" "master"
UPDATE_PACKAGE "luci-app-natmapt" "zhoufla/luci-app-natmapt" "master"

#引入私有扩展脚本
if [ -f "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh" ]; then
	source "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh"
fi
