# 安装与升级

> 0.2.0 目前是发布候选：尚未生成官方 `.rmskin`，也未创建 GitHub Release。以下流程适用于当前公开发布版本；0.2.0 安装包需真实 Rainmeter 验收通过后，由官方 Skin Packager 生成。

本版 .rmskin 使用官方 Skin Packager，Merge skins 开启，安装后 Do nothing，不附 layout。三个可写 inc 文件和 Key 不在包内，首次加载 Start 时仅创建缺失配置。已有文件与旧备份优先保留；初始化失败时不激活天气和日历。

首次安装加载Start；升级不加载Start，避免主动重排位置。本包不写主Rainmeter.ini，位置由原Rainmeter实例保存。切勿先删除旧Qingli目录，也不要将整个运行目录压缩为分发包。

人工安装先从 [Release 页面](https://github.com/gzhzk/qingli-widgets/releases) 下载当前公开版本的 .rmskin 与 SHA256SUMS.txt，核对 SHA256，再使用官方 Rainmeter 安装器。安装器可能重启 Rainmeter，先保存布局和备份个人设置。0.2.0 的 `.rmskin` 只有在实机验收通过并创建 Release 后才会提供。

Agent 安装或不希望退出整个 Rainmeter 时，使用 skin ZIP 与包内的 Install-Upgrade.ps1，按[仓库根目录的 Agent 安装说明](https://github.com/gzhzk/qingli-widgets/blob/main/AGENT-INSTALL.md)先校验和预览，再应用。该脚本只写所选 Skins/Qingli，不控制 Rainmeter 进程；升级仅刷新原已加载的晴历卡片。若复制中途失败，会自动恢复已替换文件、移除本次新增内容并报告回滚结果。
