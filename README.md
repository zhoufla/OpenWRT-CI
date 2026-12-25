# OpenWRT-CI

自用云编译项目，每周一北京时间 5:21 自动编译并发布 Release。**当前只编译 ZWRT 平台**：

- **ZTE ZX279133 / ZX279132**（[ZWRT-ALL](.github/workflows/ZWRT-ALL.yml)）：[zhoufla/ZWRT](https://github.com/zhoufla/ZWRT) `next`（有独立未合入 PR 时使用 `ci-next`，上游 [fxfall/ZWRT](https://github.com/fxfall/ZWRT)）（ZWRT Next v3.0 测试分支，未来取代 `master`；Linux 7.3，四分区 ZFP 微码 + NPU flowtable + BTTL SEC 硬件加速 + 内核 BTF）

项目最初从 [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI) 起步（MIT，署名保留在 `LICENSE`），现已独立维护：**与上游不再保持 fork 关系，也不再同步上游**，工作流与脚本按本项目的需要自行裁剪。

## 已归档的平台

IPQ60XX/IPQ807X（`QCA-ALL`、`LIBWRT-ALL`）、Airoha AN7581/AN7583（`PONWRT-ALL`）以及早已停编的 IPQ53XX/IPQ95XX/MediaTek/Rockchip/X86，全部冻结在 **`archive/ipq-ponwrt`** 分支，不再编译、不再接收改动。

该分支保留了这些平台的完整工作流、`Config/*.txt`、`DTS/`、`Files/`（qualcommax PCDN）、`CustomPackages/luci-app-3proxy`、`Scripts/Patch.sh`，以及 `WRT-CORE.yml` 中被移除的 `WRT_EXTRA_CONFIG` / `Custom Files` 分支。恢复方法见分支内 `ARCHIVE.md`。

RTL9617C（友华 PT1570-R10 4GE）已停止自动及手动 CI 编译，移除了 `RTL9617C-ALL.yml` 编译入口；原配置、脚本、补丁和[维护说明](docs/RTL9617C.md)保留供历史参考。旧 Release 不因本次变更主动删除，仍遵循既有 Release 清理策略。

# 机型说明

| 工作流 | 平台 | 机型 | 产物 |
|---|---|---|---|
| ZWRT-ALL | ZTE ZX279133 | STAR SG350H（`star_sg350h`，10G PON 光猫） | `squashfs-sysupgrade.bin` + `initramfs.itb` |
| ZWRT-ALL | ZTE ZX279133 | Skyworth SK-D840N（`skyworth_sk-d840n`，10G PON 光猫） | `squashfs-sysupgrade.bin` + `initramfs.itb` |
| ZWRT-ALL | ZTE ZX279133 | Skyworth SK-D847N（`skyworth_sk-d847n`，10G PON 光猫 + Wi-Fi 6） | `squashfs-sysupgrade.bin` + `initramfs.itb` |
| ZWRT-ALL | ZTE ZX279133 | ZTE ZXHN F7005MV3（`zte_f7005mv3`，10G PON 光猫） | `squashfs-sysupgrade.bin` + `initramfs.itb` |
| ZWRT-ALL | ZTE ZX279132 | CMDC HX5-FM1Pro（`cmdc_hx5-fm1pro`，10G PON 光猫 + Wi-Fi 6） | `squashfs-sysupgrade.bin` + `initramfs.itb` |
| ZWRT-ALL | ZTE ZX279132 | CMDC HX5-FM1Pro (No-WiFi)（`ZWRT-ZX279133-NOWIFI`，无无线/Mesh 精简版，并禁用 DTS 中 PCIe/WOE 释放 32 MiB 内存，产物体现 `nowifi` 后缀） | `squashfs-sysupgrade.bin` + `initramfs.itb` |

ZWRT 配置按「机型配置 + 平台通用配置」拆分维护，通用文件由 `WRT_GENERAL_FILE` 指定：

| 平台 | 机型配置 | 通用配置 | 额外追加 |
|---|---|---|---|
| ZWRT | `Config/ZWRT-ZX279133-WIFI.txt` / `Config/ZWRT-ZX279133-NOWIFI.txt` | `Config/GENERAL-ZWRT.txt` | — |

# 插件说明

固件内的核心插件（完整清单及内核组件见 [docs/PLUGINS.md](docs/PLUGINS.md)）：

| 分类 | 插件 |
|---|---|
| 代理 | `luci-app-prism`（源码树自带，对接 mihomo-zte / sing-box-zte，BTTL SEC 硬件加解密） |
| 内网穿透 | `luci-app-natmapt`（zhoufla fork）+ `natmapt-notify-script-telegram`（端口变更 Telegram 通知）+ `stuntman-client` |
| 网络 | `luci-app-lumen`（DDNS/证书/反代/端口中继）、`luci-app-zerotier`、`luci-proto-wireguard` |
| 存储 / 共享 | `luci-app-mini-diskmanager`（4IceG 上游原版）+ `automount` |
| 设备维护 | `luci-app-autoreboot`、`luci-app-cpufreq`（ZWRT）、`luci-app-uhttpd`、`luci-app-vlmcsd`（KMS 激活）、`luci-app-npu`（ZWRT，状态 → NPU 加速） |
| 界面 | `luci-theme-vantage` + `luci-app-vantage`（网络仪表盘）、简体中文语言包 |
| 跑分 | `coremark` + `coremark-firstrun`（首次启动跑一次，结果进首页「型号」） |

- 所有插件都来自源码树自带或官方 feeds（`immortalwrt/luci`、`immortalwrt/packages`、各自的平台 feed）。`Scripts/Packages.sh` 保留所需插件与历史 RTL9617C 条目（克隆到 `./package`，实际是否编译由配置决定），不再保留「克隆备用」的聚合仓库；临时加插件用工作流的 `PACKAGE` 参数。
- 明确不编译：`samba4`（含 `kmod-fs-ksmbd`）、`attendedsysupgrade`（`Settings.sh` 还会从 feeds 的 luci collections 里删掉该项）、`homeproxy` / `sing-box`、`luci-app-msd_lite`。

# 目录说明

| 目录 | 内容 |
|---|---|
| `.github/workflows` | CI 工作流（`WRT-CORE` 为公用编译核心；ZWRT 工作流提供 `TEST` 配置校验） |
| `Scripts` | 插件拉取、设置、修补脚本 |
| `Patches` | 保留的历史 `rtl9617c/` 补丁（不再参与 CI 编译） |
| `CustomPackages` | 源码树缺失时自动补入的本地软件包：`luci-app-npu`、`coremark-firstrun`、`luci-app-3proxy`（备用，未选中） |
| `Config` | ZWRT .config 配置及历史 RTL9617C 配置 |
| `docs` | 插件清单、RTL9617C 维护说明 |
| `tests` | 历史 RTL9617C 固件产物校验（`verify.sh` + `test.uc`） |

# 默认参数

| 参数 | ZWRT-ALL |
|---|---|
| 登录地址 | `192.168.1.1` |
| 主机名 | `ZWRT` |
| 主题 | vantage |
| 管理员密码 | 无（首次登录自行设置） |

