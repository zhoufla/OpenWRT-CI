# OpenWRT-CI

基于 GitHub Actions 编译中兴 ZX279133 / ZX279132 系列 ZWRT 固件和博通 BCM68560 烽火 HG5382A3 固件。

| 平台 | 编译入口 | 触发方式 | 固件下载 |
|---|---|---|---|
| 博通 · 烽火 HG5382A3 | [BCM-HG5382A3](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/BCM-HG5382A3.yml) | Actions 手动运行或维护者评论 | [Releases](https://github.com/zhoufla/OpenWRT-CI/releases)（`BCM-HG5382A3-` 标签） |
| 中兴 · ZX279133 / ZX279132 | [ZWRT-ALL](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml) | 每周定时或手动 | [Releases](https://github.com/zhoufla/OpenWRT-CI/releases) |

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

### 编译与下载

1. 打开 [Actions → BCM-HG5382A3](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/BCM-HG5382A3.yml)，点击 **Run workflow**，选择 CI 分支 `main`。工作流固定从 [zhoufla/bcm685xx-immortalwrt 的 master 分支](https://github.com/zhoufla/bcm685xx-immortalwrt/tree/master) 拉取固件源码。
2. **需要固件时保持 `test` 未勾选**。勾选后只验证配置并输出 `HG5382A3.config` 和 `sources.txt`，不会生成镜像。
3. 完整构建成功后自动校验镜像，在 [Releases](https://github.com/zhoufla/OpenWRT-CI/releases) 发布 `BCM-HG5382A3-<源码短 SHA>-<Feed 短 SHA>-run<构建编号>`，同时保留 **Artifacts** ZIP。可填写 `publish_run_id` 补发此前成功的完整构建（不重编，`test` 保持不勾选）。仅配置检查不会发布 Release。

指定维护者也可以在开启的 [Issue #1](https://github.com/zhoufla/OpenWRT-CI/issues/1) 中新发一条评论，正文只写一条命令。已有博通任务排队或运行时，`/bcm-build` 会跳过重复构建。

| 评论命令 | 作用 |
|---|---|
| `/bcm-build` | 在 `main` 分支启动完整构建并发布 |
| `/bcm-publish <运行编号>` | 补发本仓库成功的完整博通构建，不重新编译 |
| `/bcm-check` | 仅检查工作流是否启用。需要校验固件配置时，请在 Actions 勾选 `test` |

| 完整构建产物 | 用途 |
|---|---|
| `*-fiberhome_hg5382a3-initramfs-recovery.itb` | 内存启动的恢复镜像 |
| `*-fiberhome_hg5382a3-squashfs-sysupgrade.itb` | 持久化系统升级镜像 |
| `sha256sums` | 解压后在同一目录运行 `sha256sum -c sha256sums` 校验两个镜像 |
| `*.manifest` | 查看实际打入固件的软件包和版本 |
| `HG5382A3.config`、`sources.txt` | 查看完整编译配置及固件源码、博通软件源、Nikki 和 Lumen 的提交记录 |

### 单线配置与插件

[机型基础配置](https://github.com/zhoufla/bcm685xx-immortalwrt/blob/master/configs/fiberhome-hg5382a3.config) 经 [HG5382A3 配置脚本](Scripts/BCM-HG5382A3.sh) 合并 [通用软件包选择](Config/GENERAL-ZWRT.txt)。工作流运行 `make defconfig` 后检查目标机型、必选包和排除项。配置检查不覆盖实机启动、光链路注册或代理转发。

| 功能 | HG5382A3 配置 |
|---|---|
| 光链路与转发 | Runner 硬件加速、PON 管理、宽带桥接、QoS |
| 设备监控 | 终端流量统计、芯片与光模块温度、博通 OC 调频、双线程 CoreMark |
| 网络与存储 | NATMapT、Lumen、WireGuard、ZeroTier、Mini DiskManager、USB 自动挂载 |
| 界面 | 简体中文、Vantage 主题和仪表盘、Bootstrap 备用主题 |
| 代理 | [Nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) 管理 [Concord v0.1.1+3](https://github.com/concord-net/concord/releases/tag/v0.1.1%2B3)，排除 Prism 和 Mihomo |
| 精简项 | 移除 MultiWAN、流量预测程序、通用 CPUFreq、IPTV 插件及播放列表、组播转单播和 IGMP 维持程序。保留基础组播能力 |

**故障记录**由 `bcm685xx-fault-logd` 写入 `/etc/bcm685xx/fault-history.jsonl`。上游默认限制为 256 KiB、100 条记录，每日最多写入 100 次。设置文件为 `/etc/config/bcm685xx_fault_log`。

**单独升级原版 Nikki 会覆盖 Concord 适配。** 构建时验证 Concord 官方 ARM64 musl 压缩包的 SHA256，安装独立核心与许可证，不含可选的 Tailscale 扩展库。[Nikki 适配脚本](.github/scripts/prepare-nikki-concord.sh) 修改依赖、配置检查、启动和版本查询。使用已有订阅时，请先用 Concord 校验配置，尤其是 Mihomo 专用参数。

## 中兴固件特性

- 跟进 ZWRT NNP，包含单体 `kmod-nnp` 硬件转发、BTTL SEC 及 PON 管理。
- 代理：Prism（源码内置，支持 mihomo-zte / sing-box-zte）。
- 网络：NATMapT、Lumen（DDNS、证书、反代和端口中继）、WireGuard、ZeroTier、IPTV、IPv6 Path MTU 探测（`luci-app-zte-ip6-mtu`）。
- 设备管理：ZTE SQM、ZTE OC（ZX279132 / ZX279133 均已有驱动支持，具体可用频率以机型及实机情况为准，默认不启用超频）、ZTE OPS 只读诊断（替代旧版 `luci-app-npu`）、ZTE Audit NPU 行为审计（`luci-app-zte-audit`）、CPU 调频、定时重启、CoreMark 首次启动跑分。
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
| Release 保留 | 中兴四组各保留最新 1 个 Release；博通独立保留最新 2 个 Release（每周清理） |

手动编译时，`PACKAGE` 可追加已有软件包的配置（多项使用 `\n` 分隔）；`TEST` 仅生成、发布配置文件，不编译固件。正常编译请保持 TEST 未勾选。

## 中兴固件下载与默认参数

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
| [BCM-HG5382A3.yml](.github/workflows/BCM-HG5382A3.yml) | 博通独立构建、Artifacts 上传及 Release 发布 |
| [BCM-TRIGGER.yml](.github/workflows/BCM-TRIGGER.yml) | 博通维护者评论触发入口 |
| [BCM-HG5382A3.sh](Scripts/BCM-HG5382A3.sh) | HG5382A3 配置合并和校验 |
| [Concord Makefile](.github/packages/concord/Makefile) | ARM64 musl 核心版本、校验值和安装规则 |
| `.github/workflows/ZWRT-ALL.yml` | 四组机型配置（ZX279133 / ZX279132 × WiFi / NoWiFi）的编译入口 |
| `.github/workflows/WRT-CORE.yml` | 中兴构建、缓存与发布流程 |
| `.github/workflows/ZWRT-TRIGGER.yml` | 维护者触发编译的入口 |
| `.github/scripts/` | 构建环境准备与报告收集 |
| `Config/GENERAL-ZWRT.txt` | 中兴通用配置，博通按需复用其中的软件包选择 |
| `Config/ZWRT-ZX279133-{WIFI,NOWIFI}.txt` | ZX279133 机型选择及无线差异配置 |
| `Config/ZWRT-ZX279132-{WIFI,NOWIFI}.txt` | ZX279132 机型选择及无线差异配置 |
| `Scripts/` | 插件拉取、构建设置及必要适配 |
| `CustomPackages/` | 本地补充软件包 |
| `docs/PLUGINS.md` | 插件与构建配置说明 |

## 致谢

感谢 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)、[crysister/bcm685xx-immortalwrt](https://github.com/crysister/bcm685xx-immortalwrt)、[博通软件源](https://github.com/crysister/bcm685xx-packages) 及各软件包上游项目。编译项目最初源自 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)，现独立维护。

本仓库按 [MIT License](LICENSE) 发布，保留原作者署名。中兴固件中的 NNP 预编译微码遵循[上游独立许可](https://github.com/fxfall/ZWRT/blob/master/package/firmware/zte/LICENSE.nnp-firmware)，仅供非商业免费分享，保留原始二进制及完整许可声明。
