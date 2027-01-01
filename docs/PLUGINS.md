# 固件插件清单

本文档说明 ZWRT 的 WiFi / NoWiFi 固件插件、内核模块与系统组件。

- 生成依据：`Config/*.txt`、`Scripts/Packages.sh`、`Scripts/Settings.sh`、`Scripts/Handles.sh`、`.github/workflows/WRT-CORE.yml`
- 配置变动后请同步更新本文档
- **权威清单**以 Release 说明中的「插件列表」为准（由 `WRT-CORE.yml` 从固件 manifest 自动提取）

## 一、插件是如何进固件的（三层机制）

| 层 | 位置 | 作用范围 |
|---|---|---|
| 1 | `Config/GENERAL-ZWRT.txt` | 通用插件，由 `WRT_GENERAL_FILE` 指定，追加到机型配置之后（`WRT-CORE.yml` 的 Custom Settings 步骤） |
| 2 | `Config/<机型>.txt` | 机型专属（设备列表、profile 选择） |
| 3 | `Scripts/Settings.sh` | 强制追加 `luci`、简体中文语言包、`luci-theme-vantage`、`luci-app-vantage`（网络仪表盘），并写入 conntrack 调优 |

> **关键点**：`Scripts/Packages.sh` 中的 `UPDATE_PACKAGE` 只是把第三方仓库克隆到 `./package`，
> **不等于编译进固件**。OpenWrt 只编译被 `CONFIG_PACKAGE_xxx=y` 选中的包及其依赖。
> 因此被克隆的插件默认**不进固件**，是否编译由对应 config 的 `CONFIG_PACKAGE_xxx=y` 决定，
> 也可在手动编译时通过 `PACKAGE` 参数启用。

配置合并规则（`WRT-CORE.yml`）：

- 所有配置 → `Config/<配置名>.txt` + `Config/<WRT_GENERAL_FILE>.txt`（该输入必填，无默认值）
  - `ZWRT-*` → `GENERAL-ZWRT`

## 二、ZWRT（ZTE ZX279133 / ZX279132）

来源：`Config/GENERAL-ZWRT.txt`，WiFi / NoWiFi 共用配置。

### 代理

| 插件 | 作用 |
|---|---|
| `luci-app-prism` | 源码树自带（`package/fxfall/luci-app-prism`），对接 mihomo-zte / sing-box-zte，支持 BTTL SEC 硬件加解密与 `kmod-npu-tun` 零拷贝直通。`honk` / `luci-app-honk` / `flowproxy` / `dae` 在配置中全部显式关闭 |

### 网络与内网穿透

| 插件 | 作用 |
|---|---|
| `luci-app-natmapt` | 内网穿透/端口映射，解决无公网 IP 下的全锥形 NAT（源码取自 zhoufla 的 muink 分支） |
| `luci-app-upnp` + `luci-i18n-upnp-zh-cn` + `miniupnpd-nftables` | UPnP IGD / PCP / NAT-PMP 自动端口映射（nftables 变体，来自官方 feeds） |
| `natmapt-notify-script-telegram` | natmapt 端口更新后的 Telegram 提醒脚本，装到 `/etc/natmap/notify/Telegram`，在 LuCI「natmap → Notify Scripts」中选择使用 |
| `luci-app-lumen` | 纯 C 轻量边缘网关（源自 fxfall/ZWRT）：DDNS（22 家服务商 + Callback）、RFC 8555 ACME v2 证书自动续期、OpenSSL SNI/HTTP/HTTPS/WebSocket 反向代理（IP/CIDR 黑白名单）、LAN IPv4 → 公网 IPv6 端口中继（epoll + splice 零拷贝 TCP 与有状态 UDP）、fw4 nftables DNAT/DNAT66（保持 flowtable 卸载） |
| `luci-app-zerotier` | ZeroTier 虚拟局域网（异地组网） |
| `luci-proto-wireguard` + `wireguard-tools` + `rpcd-mod-wireguard` | WireGuard 协议支持与命令行工具 |
| `luci-app-zte-pon` / `luci-app-zte-iptv` / `luci-app-zte-sqm` | ZTE 平台专属：PON 状态、IPTV、SQM 限速 |
| `luci-app-zte-ip6-mtu` | IPv6 Path MTU 探测与调优（ZWRT 上游自带） |
| `luci-app-zte-oc` | NPU / CCI / NPPT 运行时频率控制（支持 ZX279133 / ZX279132，默认不启用超频） |

> Telegram 提醒用法：LuCI「网络 → natmap → Notify Scripts」中勾选 EnNotify、选择 `Telegram`，
> 在 Tokens 里填 `TOKEN=<机器人token>` 与 `CHAT_ID=<会话ID>` 两条，Text content 填自定义文本
> （可用 natmap 变量，如 `${addr}:${port}`），Private API Domain 留空即用官方 `api.telegram.org`。

### 存储与管理

| 插件 | 作用 |
|---|---|
| `luci-app-mini-diskmanager` | 磁盘管理：分区、格式化、挂载（4IceG 上游原版，整仓克隆后由 OpenWrt 扫描到仓库子目录；不能用 `pkg` 模式，同名目录会被删） |
| `automount` + `ntfs3-mount` + `fuse3-utils` | USB 存储自动挂载、NTFS3 与 FUSE 支持 |
| `luci-app-autoreboot` / `luci-app-cpufreq` / `luci-app-uhttpd` / `luci-app-package-manager` | 定时重启、调频、uhttpd 参数、软件包管理 |
| `luci-app-vlmcsd` + `luci-i18n-vlmcsd-zh-cn` | KMS 激活服务（vlmcsd）的 LuCI 界面，来自 feeds |
| `luci-app-zte-ops` | ZWRT 上游自带只读诊断页（NNP 加速诊断、客户端流量台账与脱敏诊断包），替代已退役旧版 `luci-app-npu` |
| `luci-app-zte-audit` | ZX279133 / ZX279132 NPU 硬件卸载行为审计（ZWRT 上游自带） |

### 界面、跑分与明确的关闭项

| 项 | 内容 |
|---|---|
| 界面 | `luci-theme-vantage` + `luci-app-vantage` + `luci-i18n-vantage(-theme)-zh-cn`，保留 `luci-theme-bootstrap` 兜底；`design`、`aerowrt`、`argon` 关闭 |
| 跑分 | `coremark`（O3 + 四线程）+ `coremark-firstrun`（每次刷机/升级固件后首次启动跑一次，结果显示在首页「型号」后） |
| 关闭 | `luci-app-honk`/`honk`、`luci-app-flowproxy`、`dae`、`luci-app-attendedsysupgrade`、`luci-app-wol`、`luci-app-msd_lite`/`msd_lite`、`luci-app-samba4`/`kmod-fs-ksmbd` |
| 参数 | `CCACHE=y`、`DEVEL=y`、`TARGET_ROOTFS_INITRAMFS=y`、`TARGET_ROOTFS_INITRAMFS_SEPARATE=y`（同时产出 `squashfs-sysupgrade.bin` 与 `initramfs.itb`） |

### 内核模块

| 类别 | 包 |
|---|---|
| 透明代理 / 卸载 | `kmod-nf-tproxy`、`kmod-nft-tproxy`、`kmod-nf-socket`、`kmod-nft-socket`、`kmod-nfnetlink-queue`、`kmod-nft-queue`、`kmod-nft-fullcone` |
| 诊断 | `kmod-inet-diag`、`kmod-netlink-diag`、`kmod-xdp-sockets-diag` |
| 队列与调度 | `kmod-sched-core`、`kmod-sched-cake`、`kmod-sched-bpf`、`kmod-tcp-bbr` |
| 虚拟接口 | `kmod-dummy`、`kmod-veth`、`kmod-macvlan`、`kmod-udptunnel4`、`kmod-udptunnel6` |
| 加密 | `kmod-crypto-chacha20poly1305` |
| USB / 文件系统 | `kmod-usb3`、`kmod-usb-xhci-hcd`、`kmod-usb-storage-extras`、`kmod-usb-ledtrig-usbport`、`kmod-fs-exfat`/`ext4`/`ntfs3`/`vfat`、`kmod-fuse` |

### 系统组件

`default-settings(-chn)`、`bash`、`conntrack`、`coreutils-base64/nohup/stat/timeout`、`curl`、`wget-ssl`、`dnsmasq-full`、`e2fsprogs`、`ethtool-full`、`fdisk`、`lsblk`、`parted`、`mount-utils`、`ip-full`、`ip-bridge`、`iperf3`、`iputils-arping`、`tcpdump`、`stuntman-client`（natmapt STUN）、`sqlite3-cli`、`unzip`、`v2ray-geoip`/`v2ray-geosite`、`yq`、`shellsync`、`luci-compat`、`luci-lib-uqr`、`luci-lua-runtime`、`ucode-mod-lua`/`math`

## 三、Packages.sh 的克隆范围

`Scripts/Packages.sh` 只保留 ZWRT 需要的上游条目，**克隆只是放入 `./package`，是否编译由对应 config 的 `CONFIG_PACKAGE_xxx=y` 决定**，没有任何「克隆备用」的条目：

| 条目 | 仓库 | 提供的包 |
|---|---|---|
| vantage | `anothaDev/luci-theme-vantage` | `luci-theme-vantage`、`luci-app-vantage` + i18n |
| luci-app-mini-diskmanager | `4IceG/luci-app-mini-diskmanager` | `luci-app-mini-diskmanager` |
| luci-app-lumen | `fxfall/ZWRT`（`pkg` 模式） | `luci-app-lumen`（源码树自带时跳过） |
| natmapt / stuntman / luci-app-natmapt | `zhoufla/openwrt-natmapt`、`muink/openwrt-stuntman`、`zhoufla/luci-app-natmapt` | `natmapt`、`natmapt-notify-script-telegram`、`stuntman-client`、`luci-app-natmapt` |

临时需要的其他插件使用下一节的 `PACKAGE` 参数启用；包须已存在于源码树或 feeds。

`CustomPackages/` 另外保留了一个**不默认编译**的本地包：`luci-app-3proxy`（3proxy 的 LuCI 界面，`DEPENDS:=+luci-base +rpcd +3proxy`，`3proxy` / `stunnel` 都在 feeds 里）。默认不选它，需要 HTTP 代理 / SOCKS5 over TLS 入站时，用 `PACKAGE` 输入 `CONFIG_PACKAGE_luci-app-3proxy=y` 和 `CONFIG_PACKAGE_3proxy=y` 即可，不必改脚本。

> 不使用个人聚合仓库；磁盘管理使用 4IceG 原版 `luci-app-mini-diskmanager`，其余官方 feeds 中已有的包直接使用 feeds 版本。

## 四、如何临时增减插件

手动触发工作流（`workflow_dispatch`）时，在 **PACKAGE** 输入框填写
（多个用 `\n` 分隔，`Settings.sh` 会追加进 `.config`；包必须已在源码树或 feeds 中）：

```
CONFIG_PACKAGE_luci-app-sqm=y
CONFIG_PACKAGE_luci-app-ddns=y
```

或新建 `Config/PRIVATE.txt`（`Settings.sh` 自动合并，当前不存在），
用于本地长期私有配置，不必写入平台通用配置。

## 五、当前会运行的编译任务

`Auto-Clean` 每周一北京时间 5:21（UTC 周日 21:21）运行，清理旧 Release 后，
通过 `workflow_run` 触发 `ZWRT-ALL`，并行编译四组配置：

| 工作流 | 平台配置 | 源码 |
|---|---|---|
| ZWRT-ALL | ZWRT-ZX279133-WIFI / ZWRT-ZX279133-NOWIFI / ZWRT-ZX279132-WIFI / ZWRT-ZX279132-NOWIFI | `zhoufla/ZWRT` 的 `master`（跟随上游 `fxfall/ZWRT` 的 `master`） |

`Auto-Clean` 按 ZWRT 四组各保留最新一个 Release、BCM-HG5382A3 独立保留最新两个 Release，并删除相应旧 Tag；其他 Release 和 BCM 工作流记录不受影响。博通独立构建成功后同时上传 Artifacts 与发布 Release。

`Cache-Clean` 每月 1 日 UTC 20:00（北京时间 2 日 4 点）清理全部构建缓存，频率低于周构建，
使周编译能复用上次的 ccache；配合 `WRT-CORE` 的 `cache-rollover` 分代清理控制缓存体积。

`ZWRT-ALL` 提供 `TEST` 输入：仅生成并发布 `.config`，不编译固件。

所有配置共用默认参数：

| 参数 | 值 |
|---|---|
| 登录地址 | `192.168.1.1` |
| 主机名 | `ZWRT` |
| 主题 | vantage |
| 编译产物 | `squashfs-sysupgrade.bin` + `initramfs.itb` |
