# 晴历 Qingli 0.2.0 — 正式版

发布日期：2026-12-31

本版本是 M1/M2 可靠性改造后的正式发布：新增离线 Lua 回归测试与 CI，修正天气更新时机和跨日显示，并让安装升级在失败时自动回滚。

## 本版变化

- 新增离线 Lua 回归测试与 CI，覆盖缓存 TTL、跨日、手动刷新、定位重试、JSON、农历、存储与和风数据校验。
- 抽出 `WeatherCore.lua` 纯逻辑模块；修复重新定位时重复下发天气更新，以及 Open-Meteo 跨过城市午夜后仍把昨天标成“今天”。
- Open-Meteo 与和风都按缓存年龄调度：启动或刷新优先复用未过期缓存，缓存过期、跨日、手动刷新或位置变化才请求；失败约 900 秒后重试并保留旧数据。
- ZIP 安装升级脚本在应用中途失败时自动回滚已更新文件、清理本次备份与新建目录，并输出回滚结果。
- 打包版本校验支持稳定版 `X.Y.Z` 与 `X.Y.Z-beta.N`；更新 README、隐私、测试、安装升级、维护与发布验收文档。

## 发布附件

附件包含官方 `.rmskin`、skin ZIP、source ZIP、`AGENT-INSTALL.md` 和 `SHA256SUMS.txt`。人工安装优先使用 `.rmskin`；Agent 或希望逐个文件检查的用户使用 skin ZIP 与包内安装脚本。安装前核对 SHA256。

默认仍使用无需个人 Key 的 Open-Meteo。可选和风凭据只保存在用户本地。升级前备份个人配置和布局，不要把默认模板覆盖到已有的 `Settings.inc`、`Accent.inc`、`Material.inc` 或 `QWeather.local.json`；已有卡片升级时不要重新加载 Start。

## 验证范围

- 27 项离线 Lua 测试、15 项 Python/打包/安装升级测试在本地通过；main 上的 CI（Ubuntu 与 Windows）通过。
- 在本机便携 Rainmeter 4.5.28.3936 上完成了从旧版 `MontereyRefinedFinal` 1.6.0 到 `Qingli` 0.2.0 的备份、安装迁移、旧配置原样保留和界面烟雾检查；用户确认显示和交互正常。
- `.rmskin` 由官方 Skin Packager 4.5.28.3936 生成，结构核对包含 Merge skins、Do nothing、无 layout、无可写用户配置或缓存。

本次没有完成所有真实环境组合：官方 `.rmskin` 的独立全新安装/升级、100%–175% DPI 全矩阵、其他语言/显示器环境和长时间真实跨日联网行为仍需后续验证。详见 [发布验收清单](docs/RELEASE-CHECKLIST.md) 与 [验证记录](VALIDATION.md)。和风城市 v7 接口尚未迁移；“晴历 / Qingli”的商标可用性尚未完成核验，全部许可证与上游署名保留。
