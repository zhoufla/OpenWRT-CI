# OpenWRT-CI

基于 GitHub Actions 编译中兴 ZX279133 / ZX279132 系列 ZWRT 固件和博通 BCM68560 烽火 HG5382A3 固件。

[![ZWRT-ALL](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml/badge.svg)](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml) [下载固件](https://github.com/zhoufla/OpenWRT-CI/releases)

## 支持机型

| 机型 | SoC | 固件配置 | 设备标识 |
|---|---|---|---|
| 烽火 HG5382A3 | BCM68560 | ImmortalWrt | `fiberhome_hg5382a3` |
| STAR SG350H | ZX279133 | NoWiFi | `star_sg350h` |
| Skyworth SK-D840N | ZX279133 | NoWiFi | `skyworth_sk-d840n` |
| ZTE ZXHN F7005MV3 | ZX279133 | NoWiFi | `zte_f7005mv3` |
| Skyworth SK-D847N | ZX279133 | WiFi | `skyworth_sk-d847n` |
| CMDC HX5-FM1Pro（Syzygy） | ZX279132 | WiFi / NoWiFi | `cmdc_hx5-fm1pro` |
| ZTE ZXHN G7615 V1（Syzygy） | ZX279132 | WiFi / NoWiFi | `zte_g7615` |

G7615 指 ZX279132 四核平台的 V1（`zte_g7615`），不包括 G7615A、G7615AV5 或 G7615V2。持久化安装使用对应的 Syzygy 分区布局，详见[上游刷机与引导说明](https://github.com/fxfall/ZWRT/blob/master/docs/flashing/ttl-flash-g7615.md)。

NoWiFi 版移除无线及 Mesh 软件包；HX5-FM1Pro 与 G7615 V1 直接选用上游 `master` 分支原生提供的 `cmdc_hx5-fm1pro-nowifi` 与 `zte_g7615-nowifi` 变体（独立无无线 DTS 及无 Wi-Fi 的 `DEVICE_PACKAGES`，保留原设备标识及分区布局，固件文件名自带 `nowifi`）。

## 博通 HG5382A3

在 Actions 中手动运行 `BCM-HG5382A3`。默认编译 recovery 和 sysupgrade 两个 ITB，连同 SHA256、manifest、配置和源码提交记录上传到本次运行的 Artifacts。勾选 `test` 只生成配置和源码记录。博通不参与中兴定时任务及 Release 清理。

- 使用 [zhoufla/bcm685xx-immortalwrt 的 master](https://github.com/zhoufla/bcm685xx-immortalwrt/tree/master) 和 `configs/fiberhome-hg5382a3.config`。博通 feed 沿用源码设置，保留 Runner、PON、宽带桥接、QoS 和 OC，使用其依赖的 ethtool，CoreMark 采用双线程。
- 排除 IPTV 插件、组播转单播服务、IGMP 维持程序和源码附带的播放列表。保留基础组播。单线配置去掉 MultiWAN 及其流量预测程序，CPU 调频只保留博通 OC。
- 启用 `bcm685xx-fault-logd` 记录光链路和硬件异常。默认日志为 `/etc/bcm685xx/fault-history.jsonl`，上限 256 KiB、100 条记录，每日最多写入 100 次。
- 复用 `Config/GENERAL-ZWRT.txt` 中的通用插件和主题。排除 Prism 和中兴专用包，由 [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) 管理 [Concord v0.1.1+3](https://github.com/concord-net/concord/releases/tag/v0.1.1%2B3)。构建时校验官方 ARM64 musl 压缩包的 SHA256，仅安装独立核心和许可证，不含可选的 Tailscale 扩展库。
- 适配脚本修改 Nikki 的依赖、配置检查、启动和版本查询。Mihomo 专用参数和订阅兼容性以 Concord 实际校验结果为准。单独升级原版 Nikki 会覆盖这些适配。

## 中兴固件特性

- 跟进 ZWRT NNP，包含单体 `kmod-nnp` 硬件转发、BTTL SEC 及 PON 管理。
- 代理：Prism（源码内置，支持 mihomo-zte / sing-box-zte）。
- 网络：NATMapT、Lumen（DDNS、证书、反代和端口中继）、WireGuard、ZeroTier、IPTV。
- 设备管理：ZTE SQM、ZTE OC（ZX279132 / ZX279133 均已有驱动支持，具体可用频率以机型及实机情况为准，默认不启用超频）、ZTE OPS 只读诊断（替代旧版 `luci-app-npu`）、CPU 调频、定时重启、CoreMark 首次启动跑分。
- 存储：Mini DiskManager、USB 自动挂载。
- 界面：Vantage 主题与网络仪表盘、简体中文、Bootstrap 备用主题。

完整插件及组件清单参见 [docs/PLUGINS.md](docs/PLUGINS.md)，每个实际固件的插件版本和配置以对应 Release 与 manifest 为准。

## 中兴编译与发布

| 项目 | 说明 |
|---|---|
| 固件源码 | [zhoufla/ZWRT](https://github.com/zhoufla/ZWRT)，跟随 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) |
| 分支策略 | 默认使用基于上游 `fxfall/ZWRT` `master` 的 `prism-nameserver-policy` 分支 |
| 定时构建 | 每周一北京时间 05:21（UTC 周日 21:21），Auto-Clean 完成后触发 ZWRT-ALL |
| 手动构建 | [Actions → ZWRT-ALL](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml) → Run workflow，选择 `main` |
| 固件产物 | 按 `ZX279133-{WIFI,NOWIFI}` 与 `ZX279132-{WIFI,NOWIFI}` 四组分别发布 Release，并附带 `.config`、manifest 和对应机型固件 |
| 缓存 | 构建缓存分代维护；每月 2 日北京时间 04:00 清理缓存 |
| Release 保留 | 仓库最近 4 个 Release |

手动编译时，`PACKAGE` 可追加已有软件包的配置（多项使用 `\n` 分隔）；`TEST` 仅生成、发布配置文件，不编译固件。正常编译请保持 TEST 未勾选。

## 固件下载与默认参数

在 [Releases](https://github.com/zhoufla/OpenWRT-CI/releases) 中选择相应机型与 WiFi / NoWiFi 版本（以 Release 标签与资产文件名为准），核对设备标识、分区布局与实际源码提交后再使用。通常提供 `squashfs-sysupgrade.bin` 与 `initramfs.itb`；请遵循对应机型的安装说明，切勿跨机型或跨分区布局刷写。

| 参数 | 默认值 |
|---|---|
| 登录地址 | `192.168.1.1` |
| 主机名 | `ZWRT` |
| 主题 | Vantage |
| 管理员密码 | 无（首次登录请自行设置） |

## 项目结构

| 路径 | 用途 |
|---|---|
| `.github/workflows/ZWRT-ALL.yml` | 四组机型配置（ZX279133 / ZX279132 × WiFi / NoWiFi）的编译入口 |
| `.github/workflows/WRT-CORE.yml` | 通用构建、缓存与发布流程 |
| `.github/workflows/ZWRT-TRIGGER.yml` | 维护者触发编译的入口 |
| `.github/scripts/` | 构建环境准备与报告收集 |
| `Config/GENERAL-ZWRT.txt` | 各组固件共享的插件及系统配置 |
| `Config/ZWRT-ZX279133-{WIFI,NOWIFI}.txt` | ZX279133 机型选择及无线差异配置 |
| `Config/ZWRT-ZX279132-{WIFI,NOWIFI}.txt` | ZX279132 机型选择及无线差异配置 |
| `Scripts/` | 插件拉取、构建设置及必要适配 |
| `CustomPackages/` | 本地补充软件包 |
| `docs/PLUGINS.md` | 插件与构建配置说明 |

## 致谢

固件源码来自 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) 及各软件包上游项目。编译项目最初源自 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)，现独立维护。

本仓库按 [MIT License](LICENSE) 发布，保留原作者署名。固件中的 NNP 预编译微码遵循[上游独立许可](https://github.com/fxfall/ZWRT/blob/master/package/firmware/zte/LICENSE.nnp-firmware)，仅供非商业免费分享，保留原始二进制及完整许可声明。
