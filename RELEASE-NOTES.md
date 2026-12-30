# 晴历 Qingli 0.2.0 — 发布候选

本版本是 0.2.0 发布候选。代码、Lua 回归测试、Python 打包/升级测试和主分支 CI 已完成；真实 Rainmeter 实机验收通过前，不创建 `v0.2.0` Tag 或 GitHub Release，也不把候选 ZIP 当作正式发行包。

## 本版变化

- 新增离线 Lua 回归测试与 CI，覆盖缓存 TTL、跨日、手动刷新、定位重试、JSON、农历、存储与和风数据校验。
- 抽出 `WeatherCore.lua` 纯逻辑模块；修复重新定位时重复下发天气更新，以及 Open-Meteo 跨过城市午夜后仍把昨天标成“今天”。
- Open-Meteo 与和风都按缓存年龄调度：启动或刷新优先复用未过期缓存，缓存过期、跨日、手动刷新或位置变化才请求；失败约 900 秒后重试并保留旧数据。
- ZIP 安装升级脚本在应用中途失败时自动回滚已更新文件、清理本次备份与新建目录，并输出回滚结果。
- 更新 README、隐私、测试、安装升级和维护文档，补充 0.2.0 实机验收清单。

## 升级与保留

默认仍使用无需个人 Key 的 Open-Meteo。升级前备份个人配置和布局；不要把默认模板覆盖到已有的 `Settings.inc`、`Accent.inc`、`Material.inc` 或 `QWeather.local.json`。首次安装加载 `Qingli/Start/Start.ini`，已有卡片升级时不要重新加载 Start，避免重排位置。

## 发布状态

0.2.0 的 `.rmskin` 需在实机验收通过后，由官方 Rainmeter Skin Packager 从干净源码副本生成；本地 `tools/build.py` 只生成候选 skin ZIP、source ZIP 与 SHA-256 清单。当前公开版本仍是 `0.1.0-beta.2`。

真实电脑上的官方安装器全新安装/升级、DPI、两种天气来源、跨日与断网缓存仍需按 `docs/RELEASE-CHECKLIST.md` 验收。和风城市 v7 接口尚未迁移，项目暂名“晴历 / Qingli”的商标可用性尚未完成核验，全部许可证与上游署名保留。
