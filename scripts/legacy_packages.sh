#!/bin/bash
# Ported from ones20250/Openwrt-AX6600 Scripts/Packages.sh for the legacy e947ea56 build.
set +e
cd "${1:?source dir required}/package" || exit 1
export WRT_PROFILE="${WRT_PROFILE:-PLUS}"

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=$4
	local PKG_LIST=("$PKG_NAME" $5)  # 第5个参数为自定义名称列表
	local REPO_NAME=${PKG_REPO#*/}

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS
		FOUND_DIRS=$(find ../feeds/luci/ ../feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				rm -rf "$DIR"
				echo "Delete directory: $DIR"
			done <<< "$FOUND_DIRS"
		else
			echo "Not found directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch "$PKG_BRANCH" "https://github.com/$PKG_REPO.git"

	local PKG_COMMIT
	PKG_COMMIT=$(git -C "$REPO_NAME" rev-parse --short HEAD 2>/dev/null || echo unknown)
	if [ -n "$GITHUB_WORKSPACE" ]; then
		echo "$PKG_NAME $PKG_REPO $PKG_BRANCH $PKG_COMMIT" >> "$GITHUB_WORKSPACE/package-versions.txt"
	fi

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		find "./$REPO_NAME"/*/ -maxdepth 3 -type d -iname "*$PKG_NAME*" -prune -exec cp -rf {} ./ \;
		rm -rf "./$REPO_NAME/"
	elif [[ "$PKG_SPECIAL" == "name" ]]; then
		mv -f "$REPO_NAME" "$PKG_NAME"
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg/name，可选，pkg为从大杂烩中单独提取包名插件；name为重命名为包名"
#UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"
#UPDATE_PACKAGE "aurora" "ones20250/luci-theme-aurora" "master"
#UPDATE_PACKAGE "aurora-config" "ones20250/luci-app-aurora-config" "master"
#UPDATE_PACKAGE "kucat" "sirpdboy/luci-theme-kucat" "master"
#UPDATE_PACKAGE "kucat-config" "sirpdboy/luci-app-kucat-config" "master"

#UPDATE_PACKAGE "homeproxy" "ones20250/homeproxy" "master"
#UPDATE_PACKAGE "momo" "nikkinikki-org/OpenWrt-momo" "main"
#UPDATE_PACKAGE "nikki" "nikkinikki-org/OpenWrt-nikki" "main"
if [[ "${WRT_PROFILE^^}" == "PLUS" ]]; then
	# LuCI 入口随 "pkg" 通配一并提取；PassWall 一代/二代已按需求移除，只保留 OpenClash。
	UPDATE_PACKAGE "openclash" "vernesong/OpenClash" "master" "pkg"

	# Docker：不做版本锁定，Engine/CLI 与 LuCI 管理端（dockerman）均跟随
	# immortalwrt/packages 与 luci feed 的默认值（当前为 29.x 生态）。

	# 分区扩容与网络唤醒：源码仅 PLUS 版拉取，PURE 纯净版不集成
	UPDATE_PACKAGE "partexp" "sirpdboy/luci-app-partexp" "main"
	UPDATE_PACKAGE "viking" "ones20250/packages" "main" "" "luci-app-timewol luci-app-wolplus luci-app-wolultra"
fi

# 自用定制：DNS / 流量监控 / 磁盘工具（行为管理 oaf/appfilter 已按需求移除）
UPDATE_PACKAGE "mosdns" "sbwml/luci-app-mosdns" "v5" "" "v2dat"
UPDATE_PACKAGE "bandix" "timsaya/luci-app-bandix" "main" "pkg"
UPDATE_PACKAGE "mini-diskmanager" "4IceG/luci-app-mini-diskmanager" "main" "pkg"
UPDATE_PACKAGE "netspeedtest" "sirpdboy/netspeedtest" "main" "" "homebox speedtest"

#UPDATE_PACKAGE "luci-app-tailscale" "asvow/luci-app-tailscale" "main"

#UPDATE_PACKAGE "ddns-go" "sirpdboy/luci-app-ddns-go" "main"
#UPDATE_PACKAGE "diskman" "lisaac/luci-app-diskman" "master"
#UPDATE_PACKAGE "easytier" "EasyTier/luci-app-easytier" "main"
#UPDATE_PACKAGE "gecoosac" "laipeng668/luci-app-gecoosac" "main"
#UPDATE_PACKAGE "netspeedtest" "sirpdboy/netspeedtest" "main" "" "homebox speedtest"
#UPDATE_PACKAGE "openlist2" "sbwml/luci-app-openlist2" "main"
#UPDATE_PACKAGE "partexp" "sirpdboy/luci-app-partexp" "main"
#UPDATE_PACKAGE "qbittorrent" "sbwml/luci-app-qbittorrent" "master" "" "qt6base qt6tools rblibtorrent"
#UPDATE_PACKAGE "qmodem" "FUjr/QModem" "main"
#UPDATE_PACKAGE "quickfile" "sbwml/luci-app-quickfile" "main"
#局域网唤醒
#UPDATE_PACKAGE "viking" "ones20250/packages" "main" "" "luci-app-timewol luci-app-wolplus luci-app-wolultra"
#UPDATE_PACKAGE "vnt" "lmq8267/luci-app-vnt" "main"
# 雅典娜 LED 点阵屏：换成 unraveloop 的天气增强版（天气/农历/日出日落/MQTT/零负载休眠）。
# 注意：main 分支 Makefile 已改为 2.5.0，但 2.5.0 的 Release 二进制尚未发布，
# 直接拉 main 会因下载不到 aarch64 预编译包而编译失败，故锁定 v2.4.0 tag（二进制齐全）。
# "pkg" 模式会从仓库根目录提取 athena-led 与 luci-app-athena-led 两个子包，
# 并自动删除 feeds 中同名的内置包，避免双重定义。
UPDATE_PACKAGE "athena-led" "unraveloop/JDC-AX6600-Athena-LED-Controller" "v2.4.0" "pkg"
# 根治：删除 upstream 内置的旧版 athena-led（package/emortal/luci-app-athena-led）。
# 该旧包 include luci.mk 且带 po/zh_Hans，会自动派生 luci-i18n-athena-led-zh-cn
# 符号并默认选中，但从不产出对应 ipk，导致镜像打包阶段 apk add 报
# "no such package" 编译失败。天气版（内嵌 .lmo 翻译）是唯一来源，中文不受影响。
rm -rf ./emortal/luci-app-athena-led
echo "Removed built-in emortal/luci-app-athena-led (i18n conflict source)"

# 根治（第二道）：luci-i18n-athena-led-zh-cn 符号由 Kconfig default/select 强制选中，
# 用 =n 或 defconfig 后 sed 都会在 make 阶段被重算回 =y（已实证两次），关不掉就让
# 它真实产出：补一个空的 zh-cn 语言包壳。真正中文翻译已由天气版 luci-app-athena-led
# 内嵌，此壳只满足 apk add 依赖，内容为空，不影响界面中文。
mkdir -p ./luci-i18n-athena-led-zh-cn
cat > ./luci-i18n-athena-led-zh-cn/Makefile <<'I18NEOF'
include $(TOPDIR)/rules.mk

PKG_NAME:=luci-i18n-athena-led-zh-cn
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define Package/$(PKG_NAME)
  SECTION:=luci
  CATEGORY:=LuCI
  SUBMENU:=3. Applications
  TITLE:=Chinese translations for luci-app-athena-led (stub)
  DEPENDS:=+luci-app-athena-led
  PKGARCH:=all
endef

define Package/$(PKG_NAME)/description
Empty zh-cn translation stub for luci-app-athena-led.
Actual Chinese strings are embedded in the main package.
endef

define Build/Compile
endef

define Package/$(PKG_NAME)/install
	$(INSTALL_DIR) $(1)/usr/lib/lua/luci/i18n
endef

$(eval $(call BuildPackage,$(PKG_NAME)))
I18NEOF
echo "Created stub package luci-i18n-athena-led-zh-cn"

#更新软件包版本
UPDATE_VERSION() {
	local PKG_NAME=$1
	local PKG_MARK=${2:-false}
	local PKG_FILES=$(find ./ ../feeds/packages/ -maxdepth 3 -type f -wholename "*/$PKG_NAME/Makefile")

	if [ -z "$PKG_FILES" ]; then
		echo "$PKG_NAME not found!"
		return
	fi

	echo -e "\n$PKG_NAME version update has started!"

	for PKG_FILE in $PKG_FILES; do
		local PKG_REPO=$(grep -Po "PKG_SOURCE_URL:=https://.*github.com/\K[^/]+/[^/]+(?=.*)" $PKG_FILE)
		local PKG_TAG=$(curl -sL "https://api.github.com/repos/$PKG_REPO/releases" | jq -r "map(select(.prerelease == $PKG_MARK)) | first | .tag_name")

		local OLD_VER=$(grep -Po "PKG_VERSION:=\K.*" "$PKG_FILE")
		local OLD_URL=$(grep -Po "PKG_SOURCE_URL:=\K.*" "$PKG_FILE")
		local OLD_FILE=$(grep -Po "PKG_SOURCE:=\K.*" "$PKG_FILE")
		local OLD_HASH=$(grep -Po "PKG_HASH:=\K.*" "$PKG_FILE")

		local PKG_URL=$([[ "$OLD_URL" == *"releases"* ]] && echo "${OLD_URL%/}/$OLD_FILE" || echo "${OLD_URL%/}")

		local NEW_VER=$(echo $PKG_TAG | sed -E 's/[^0-9]+/\./g; s/^\.|\.$//g')
		local NEW_URL=$(echo $PKG_URL | sed "s/\$(PKG_VERSION)/$NEW_VER/g; s/\$(PKG_NAME)/$PKG_NAME/g")
		local NEW_HASH=$(curl -sL "$NEW_URL" | sha256sum | cut -d ' ' -f 1)

		echo "old version: $OLD_VER $OLD_HASH"
		echo "new version: $NEW_VER $NEW_HASH"

		if [[ "$NEW_VER" =~ ^[0-9].* ]] && dpkg --compare-versions "$OLD_VER" lt "$NEW_VER"; then
			sed -i "s/PKG_VERSION:=.*/PKG_VERSION:=$NEW_VER/g" "$PKG_FILE"
			sed -i "s/PKG_HASH:=.*/PKG_HASH:=$NEW_HASH/g" "$PKG_FILE"
			echo "$PKG_FILE version has been updated!"
		else
			echo "$PKG_FILE version is already the latest!"
		fi
	done
}

#UPDATE_VERSION "软件包名" "测试版，true，可选，默认为否"
#UPDATE_VERSION "sing-box"
