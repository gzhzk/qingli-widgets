# 验证状态

## 0.2.0 正式版验证（2026-12-31）

- 自动回归：27 项离线 Lua 测试本机使用 Lua 5.3 兼容运行时通过（测试源码按 Lua 5.1 兼容写法；CI 使用 Lua 5.1 并已通过）；15 项 Python 打包与 Windows ZIP 升级测试通过，其中用 NTFS 写拒绝注入 ZIP 复制中途失败，确认已更新文件回滚且备份目录被清理。
- CI：M1/M2 提交与 0.2.0 发布候选提交在 main 上的 Linux、Windows 两个 job 均已通过；正式发布提交由同一工作流再次验证。
- 本机便携实例：2026-12-30 至 2026-12-31 在 Rainmeter 4.5.28.3936（64 位，程序签名有效）上，先备份旧 `MontereyRefinedFinal` 1.6.0 和 `Rainmeter.ini`，再用 0.2.0 候选 skin ZIP 与 `Install-Upgrade.ps1` 经预览后安装到 `Skins\Qingli`。旧 `Settings.inc`、`Accent.inc`、`Material.inc`、`QWeather.local.json` 原样迁移；旧皮肤停用但未删除，原坐标 (932,38)/(1187,40) 保留。用户确认显示和交互正常，新的 Qingli 天气缓存已写入。
- 官方打包：`Qingli-v0.2.0.rmskin` 由官方 Rainmeter Skin Packager 4.5.28.3936 生成。包内 40 个皮肤文件与当前源码逐字节一致，结构核对包含 Merge skins、Do nothing、无 layout、无可写用户配置/缓存/日志、ZIP CRC 和官方 RMSKIN 尾部格式；`.rmskin` SHA-256 为 `3d73b84b9f8148ca81e5e9a0bcabe78b7ab57dd4f87ad67207be6ba65bbe85f9`。最终 ZIP 与 `.rmskin` 哈希见 Release 的 `SHA256SUMS.txt`。

未全面验证的范围：官方 `.rmskin` 的独立全新安装/升级、100%–175% DPI 全矩阵、其他语言/显示器环境、长时间真实跨日联网行为，以及和风有效/无效凭据的独立实机复测。这些项目在 `docs/RELEASE-CHECKLIST.md` 中保留为后续验收参考，不能由上述自动测试或本机烟雾检查替代。

自动测试仍为合成/桩测试，不等同于所有真实环境实装验收；可复查证据和限制以本条记录及 Release 附件为准。

0.1.0-beta.2 为预发布 Beta。最小首次初始化用 Lua 5.1 检查：首次创建三份配置、重复加载不写已有配置、自定义 Scale 与假 Key 原样保留、原备份恢复、不可读文件拒绝覆盖、模板缺失时停止，共 7 项通过；10 个 Lua 文件可编译。测试只在合成临时目录，不启动 Rainmeter。

官方.rmskin由独立副本的Skin Packager生成；包内不得含可写用户配置、Key、缓存或日志，安装设置须为Merge skins和Do nothing。源码、图标、许可证及最终包哈希另行核对。

安装脚本的合成目录检查覆盖：预览无写入、全新安装仅写 Qingli、升级保留 Key/设置/配色/材质/位置配置及其他皮肤、备份旧代码、重复执行不变，以及损坏载荷、路径逃逸、额外凭据文件和错误目标等拒绝场景。

发布附件按最终文件核对 ZIP CRC、官方 rmskin 格式、包内文件集、个人配置排除、原许可证和 SHA256；文本按现有编码解码后检查密钥及个人路径，预览图检查无文本/EXIF 元数据。城市级截图由用户提供并同意公开。

真实 Rainmeter 的官方安装器全新安装/升级、位置显示及 DPI/网络尚未全面实装验证，不据文件测试承诺所有环境兼容。本次发布准备没有安装、加载或修改正在运行的组件。
