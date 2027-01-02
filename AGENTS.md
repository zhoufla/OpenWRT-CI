# 项目规则

## 修改代码前先同步远端

- 动手修改任何文件前，先 `git fetch origin` 并确认本地与 `origin/main` 一致；落后则 `git pull --rebase`，有冲突先解决再改。
- 提交推送前再次 fetch 确认远端没有新提交；推送被拒（fetch first）时先 rebase 整合远端变更再推，禁止 `--force`。
- 本仓库每周一有定时构建（北京时间 5:21，UTC 周日 21:21），任何推送都会影响下一轮编译，推送前确认改动意图明确、提交信息写清原因。

## 编译前同步源码

- 每次编译前先更新代码；如果编译所用的源码仓库是上游 fork，先同步上游再编译，避免用陈旧快照。

## 环境备注

- 本机 `/etc/ssh` 配置属主异常（`nobody:nogroup`，因根分区只读镜像打包时 uid 映射丢失；根分区 ro，`chown` 无法修复，勿尝试），直接 push/fetch 会报 `Bad owner or permissions on /etc/ssh/ssh_config.d/20-systemd-ssh-proxy.conf`；统一使用 `GIT_SSH_COMMAND='ssh -F ~/.ssh/config' git fetch/push ...` 绕过系统级 ssh 配置。

## 项目决策（勿随上游漂移）

- **本仓库是独立项目，不是 `VIKINGYFY/OpenWRT-CI` 的 fork，也不再同步上游。** 不要添加 `upstream` 远程、不要整仓 merge 或 cherry-pick 上游提交；需要借鉴某个改动时手抄并按本项目的 WiFi / NoWiFi 配置重新验证。
- 博通 BCM-HG5382A3 独立手动构建，使用 zhoufla/bcm685xx-immortalwrt 的 master 和 Nikki + Concord，上传 Actions Artifacts，并独立校验、发布 Release（配置检查不发布）。中兴仅编译 ZWRT-ALL（ZTE ZX279133 / ZX279132 独立双 Subtarget），固件源码为 `zhoufla/ZWRT`（上游 `fxfall/ZWRT`）。默认使用 `master` 分支，跟随上游同名分支。已归档的平台不要在 main 上恢复；历史 IPQ/PONWRT 等平台保存在 `archive/ipq-ponwrt` 分支。
- WiFi / NoWiFi 机型配置共用 `Config/GENERAL-ZWRT.txt`，由 `WRT_GENERAL_FILE` 指定（必填）。默认代理使用源码树自带的 `luci-app-prism`；未选用的代理包继续显式关闭。
- **插件来源只用官方 feeds 或项目上游原版**：`Scripts/Packages.sh` 禁止再引入个人聚合仓库（如 `VIKINGYFY/packages`），不要保留「克隆备用」条目。仅保留 vantage、mini-diskmanager、lumen、natmapt/stuntman 所需仓库；磁盘管理使用 4IceG 原版 `luci-app-mini-diskmanager`（整仓克隆，不能用 `pkg` 模式）。`luci-app-upnp`、`luci-app-wol`、`luci-app-vlmcsd`、`miniupnpd`、`sing-box` 使用官方 feeds（仅在所需配置中启用）。临时插件使用 `PACKAGE` 输入追加，不要为此改脚本。
- 默认主题使用 vantage：`luci-theme-vantage` + `luci-app-vantage`（网络仪表盘）；`Settings.sh` 的主题配套应用行保留（`luci-app-vantage-config` 不存在，defconfig 自动忽略），ZWRT 保留 `luci-theme-bootstrap` 兜底。
- Release 页「源码/分支/提交」必须展示实际 clone 编译的源码（WRT-CORE 从真实 clone 取值，勿改回硬编码）。
- `Auto-Clean` 仅清理已发布的匹配平台标签：ZWRT 四组各保留最新 1 个，BCM-HG5382A3 独立保留最新 2 个；不清理其他标签及 BCM 工作流记录；`Cache-Clean` 为每月 1 日（UTC 20:00）清理缓存，不要改回每周，否则每次周构建都会是冷编译。
- `CustomPackages/` 仅保留 `coremark-firstrun`（随配置启用）、`luci-app-wireguard-watchdog`（随配置启用）与 `luci-app-3proxy`（依赖 feeds 的 `3proxy`，保留目录备用）；旧版 `luci-app-npu`（依赖已退役的 `zte-fnoffload` debugfs）已清理，由上游 `luci-app-zte-ops` 替代。
- `LICENSE` 里的上游署名（VIKINGYFY）是 MIT 要求，保留；新增文件按需写 `Copyright (C) 2026 zhoufla`。

## 隐私（公开仓库）

- 本仓库是 public：文档、配置、脚本与提交信息里禁止写入真实公网 IPv4/IPv6、自建 DDNS 域名、家庭/办公内网地址、账号密码、密钥与订阅地址；示例一律用文档保留地址段 `203.0.113.0/24`、`2001:db8::/32` 与 `example.com`。
- 本机私有信息写 `Config/PRIVATE.txt`（已在 `.gitignore` 忽略），不要提交；提交前用 `grep` 自查本次改动，历史用 `git log -p --all | grep -E '<真实值>'` 复核。
