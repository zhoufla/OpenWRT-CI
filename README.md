# OpenWRT-CI

基于 GitHub Actions 的 ZWRT 自用固件编译项目，面向 ZTE ZX279133 / ZX279132 10G PON 光猫，提供 WiFi 与 NoWiFi 两种固件配置。

[![ZWRT-ALL](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml/badge.svg)](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml) [下载固件](https://github.com/zhoufla/OpenWRT-CI/releases)

## 支持机型

| 机型 | SoC | 固件配置 | 设备标识 |
|---|---|---|---|
| STAR SG350H | ZX279133 | NoWiFi | `star_sg350h` |
| Skyworth SK-D840N | ZX279133 | NoWiFi | `skyworth_sk-d840n` |
| ZTE ZXHN F7005MV3 | ZX279133 | NoWiFi | `zte_f7005mv3` |
| Skyworth SK-D847N | ZX279133 | WiFi | `skyworth_sk-d847n` |
| CMDC HX5-FM1Pro（Syzygy） | ZX279132 | WiFi / NoWiFi | `cmdc_hx5-fm1pro` |
| ZTE ZXHN G7615 V1（Syzygy） | ZX279132 | WiFi / NoWiFi | `zte_g7615` |

G7615 指 ZX279132 四核平台的 V1（`zte_g7615`），不包括 G7615A、G7615AV5 或 G7615V2。持久化安装使用对应的 Syzygy 分区布局，详见[上游刷机与引导说明](https://github.com/fxfall/ZWRT/blob/next/docs/flashing/ttl-flash-g7615.md)。

NoWiFi 版移除无线及 Mesh 软件包，并对 HX5-FM1Pro 与 G7615 V1 的机型包配置显式剔除无线驱动、固件、WPA 及校准数据组件。

- HX5-FM1Pro：额外禁用 DTS 中的 PCIe、MSI、WOE，移除 32 MiB WOE 保留内存；保留原设备标识及分区布局。该机型 NoWiFi 固件文件名含 `nowifi`。
- G7615 V1：当前仅做软件包裁剪，尚未进行与 HX5-FM1Pro 相同的 DTS 硬件资源裁剪；固件按所属 Release 的 `WIFI` / `NOWIFI` 标签区分。

## 固件特性

- 跟进 ZWRT Next，包含 ZTE NPU 硬件转发、BTTL SEC 及 PON 管理。
- 代理：Prism（源码内置，支持 mihomo-zte / sing-box-zte）。
- 网络：NATMapT、Lumen（DDNS、证书、反代和端口中继）、WireGuard、ZeroTier、IPTV。
- 设备管理：ZTE SQM、ZTE OC（ZX279132 / ZX279133 均已有驱动支持，具体可用频率以机型及实机情况为准，默认不启用超频）、NPU 状态、CPU 调频、定时重启、CoreMark 首次启动跑分。
- 存储：Mini DiskManager、USB 自动挂载。
- 界面：Vantage 主题与网络仪表盘、简体中文、Bootstrap 备用主题。

完整插件及组件清单参见 [docs/PLUGINS.md](docs/PLUGINS.md)，每个实际固件的插件版本和配置以对应 Release 与 manifest 为准。

## 编译与发布

| 项目 | 说明 |
|---|---|
| 固件源码 | [zhoufla/ZWRT](https://github.com/zhoufla/ZWRT)，跟随 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) |
| 分支策略 | 平时使用与上游同步的 `next`；有独立未合入 PR 时使用 `ci-next`，编译时在 checkout 中并入 `next` |
| 定时构建 | 每周一北京时间 05:21（UTC 周日 21:21），Auto-Clean 完成后触发 ZWRT-ALL |
| 手动构建 | [Actions → ZWRT-ALL](https://github.com/zhoufla/OpenWRT-CI/actions/workflows/ZWRT-ALL.yml) → Run workflow，选择 `main` |
| 固件产物 | WiFi / NoWiFi 分别发布 Release，并附带 `.config`、manifest 和对应机型固件 |
| 缓存 | 构建缓存分代维护；每月 2 日北京时间 04:00 清理缓存 |
| Release 保留 | 仓库最近 3 个 Release |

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
| `.github/workflows/ZWRT-ALL.yml` | 两组机型配置的编译入口 |
| `.github/workflows/WRT-CORE.yml` | 通用构建、缓存与发布流程 |
| `.github/workflows/ZWRT-TRIGGER.yml` | 维护者触发编译的入口 |
| `.github/scripts/` | 构建环境准备与报告收集 |
| `Config/GENERAL-ZWRT.txt` | 两组固件共享的插件及系统配置 |
| `Config/ZWRT-ZX279133-{WIFI,NOWIFI}.txt` | 机型选择及无线差异配置 |
| `Scripts/` | 插件拉取、构建设置及必要适配 |
| `CustomPackages/` | 本地补充软件包 |
| `docs/PLUGINS.md` | 插件与构建配置说明 |

## 致谢

固件源码来自 [fxfall/ZWRT](https://github.com/fxfall/ZWRT) 及各软件包上游项目。编译项目最初源自 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)，现独立维护。

本仓库按 [MIT License](LICENSE) 发布，保留原作者署名。
