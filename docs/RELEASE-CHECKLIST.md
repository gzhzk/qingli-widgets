# 晴历 Qingli 0.2.0 发布验收清单与记录

本清单列出 `0.2.0` 的人工验收项目，并记录本次发布实际完成的范围。自动回归（27 项 Lua、15 项 Python/升级测试）和主分支 CI 已完成，但真实 Rainmeter 的安装器、DPI、天气联网和长期跨日行为不能由桩测试替代。

## 本次发布实际执行（2026-12-31）

- [x] 27 项离线 Lua 测试、15 项 Python/打包/安装升级测试通过；main 上 Linux/Windows CI 通过。
- [x] 本机便携 Rainmeter 4.5.28.3936（64 位）：先备份旧 `MontereyRefinedFinal` 1.6.0 与 `Rainmeter.ini`，再用候选 skin ZIP + `Install-Upgrade.ps1` 预览并安装到 `Skins\Qingli`；旧个人配置（Settings/Accent/Material/QWeather.local.json）原样迁移，旧皮肤停用未删除，卡片保留原坐标。用户确认显示和交互正常。
- [x] 官方 `.rmskin` 由官方 Skin Packager 4.5.28.3936 生成；核对 Merge skins、Do nothing、无 layout、无可写用户配置/缓存/日志、ZIP CRC 与官方尾部格式；`.rmskin` SHA-256 为 `3d73b84b9f8148ca81e5e9a0bcabe78b7ab57dd4f87ad67207be6ba65bbe85f9`，Release 资产 SHA-256 记录在 `SHA256SUMS.txt`。
- [x] `main` 推送、`v0.2.0` Tag 与 GitHub Release 上传。

本次没有执行下方未勾选的项目，特别是官方 `.rmskin` 的独立全新安装/升级、DPI 全矩阵、其他环境、长时间真实跨日联网和和风凭据独立复测。这些是后续验收建议，不表示本次发布逐项通过。

## 0. 验收准备

- [ ] 记录 Windows 版本、Rainmeter 版本（4.5.28.3936 或更新）、标准/便携安装、DPI、测试日期和验收人。
- [ ] 备份已有 `Qingli` 目录与该实例的 `Rainmeter.ini`、布局；不要把真实 QWeather Key、完整配置、IP 或城市级截图放进报告。
- [ ] 验证 `0.2.0` 候选包的 SHA-256；确认包内不含 `Settings.inc`、`Accent.inc`、`Material.inc`、`QWeather.local.json`、缓存、日志、`Rainmeter.ini`、`.bak`、`.tmp` 或 EXE/DLL。
- [ ] 按 `docs/PACKAGING.md` 用官方 Skin Packager 从干净源码副本生成 `.rmskin`。记录 Packager 版本、包内文件集和哈希。
- [ ] 通过 `tools/build.py` 生成 skin ZIP/source ZIP，核对 ZIP CRC 和清单，并按 Release 资产生成 `SHA256SUMS.txt`。

## A. 安装与升级

- [ ] A1. 全新安装 `.rmskin`：名称 `Qingli`、版本 `0.2.0`、皮肤目录 `Qingli`，不要求替换全局 layout、不要求额外插件。
- [ ] A2. 安装后加载 `Qingli/Start/Start.ini`：自动创建缺失的 `Settings.inc`、`Accent.inc`、`Material.inc`，显示日历与天气两张卡；不自动创建 `QWeather.local.json`。
- [ ] A3. 检查默认值：Open-Meteo、AutoIP、Scale 0.9、周一开始、经典红、柔透；`DirectRouteVerified=0` 未被自动改成 1。
- [ ] A4. 已有 `0.1.0-beta.2` 升级到 `0.2.0`：保留 Settings.inc、Accent.inc、Material.inc、QWeather.local.json 原始字节；保留其他皮肤和 Rainmeter 主配置；升级后不要重新加载 Start。
- [ ] A5. 升级后原两卡的位置、缩放、配色和材质仍正确；未加载的卡片不会被自动加载。
- [ ] A6. 用 ZIP 安装脚本先执行预览再 `-Apply`；重复执行应保持不变。若可行，在隔离副本中锁定一个靠后的目标文件，确认中途失败会回滚并恢复目标目录（自动测试已覆盖同样场景）。
- [ ] A7. 安装过程不会修改系统代理、VPN/DNS、字体、启动项、防火墙或其他皮肤。

## B. 天气、定位与缓存

- [ ] B1. Open-Meteo + AutoIP 首次可用：显示定位城市、当前温度/天气、五日预报；来源标注和点击链接正确；数据时间提示可见。
- [ ] B2. 有效缓存复用：成功获取后立即刷新/重载天气皮肤，缓存文件获取时间不更新，Rainmeter 日志不出现新的 “Weather requested” 请求。若缓存超过 15 分钟后刷新，应自动发起新请求。
- [ ] B3. 手动刷新：点击天气文字/温度/大图标或右键“立即刷新天气”，应绕过新鲜缓存发起请求；10 秒内连续点击按既有节流处理。
- [ ] B4. 请求失败：断网后刷新，界面保留上次有效数据并显示可重试状态；恢复网络后等待自动重试（约 900 秒）或点击重试可恢复。
- [ ] B5. 手动位置：先设置 Manual 城市与坐标再加载天气，确认不请求 `ipwho.is`，天气请求使用所选坐标；错误城市/越界坐标有配置错误提示。
- [ ] B6. 和风可选路径（有凭据才做；没有就标“未验证”）：Key 只在本地配置读取，不出现在命令行、日志或输出；当前天气约 15 分钟、每日预报约 1 小时续期；新鲜缓存不会在启动时启动两组 PowerShell 请求；失败不自动切换提供方。
- [ ] B7. 城市当地午夜：在隔离环境将时钟/时区设到目标城市 23:55 左右，保持已有缓存并跨过 00:00。刷新后首行不应继续把昨天标为“今天”；应尽早发起新日期预报请求，成功后五日预报从当地今天开始。
- [ ] B8. 缓存损坏/缺失：删除或损坏缓存文件后重载，界面不应崩溃，能重新请求；旧位置缓存不得把默认广州示例当成真实位置。

## C. 日期、日历与交互

- [ ] C1. 月历固定六行、42 格；翻月、返回本月、跨月淡显、当天圆圈高亮、当天农历正确；翻月时右侧仍显示当天农历。
- [ ] C2. 周一开始/周日开始切换、缩放改变后刷新，布局保持可读；默认缩放 0.9。
- [ ] C3. 五种配色预设、自定义色相面板、滚轮微调、恢复红色均工作；面板关闭后不扩大窗口边界。
- [ ] C4. 柔透/清晰材质切换后两张卡都刷新；重启 Rainmeter 后配色、材质、缩放、位置保留。
- [ ] C5. 天气刷新/缓存状态不会破坏日历或材质设置；切换材质后的天气请求数量符合“新鲜缓存不重发”的预期。

## D. 显示与兼容性

- [ ] D1. 在 100%、125%、150%、175% DPI 下检查文字不重叠、卡片不裁切、来源标注可读、箭头/状态可点击。
- [ ] D2. 在标准安装和便携安装各检查一次皮肤路径与 0.2.0 版本信息（至少覆盖一个标准和一个便携实例）。
- [ ] D3. 亮色与深色壁纸下检查文字对比度；记录是否需要改用“清晰”材质或调整壁纸。
- [ ] D4. 多显示器/任务栏在左、右、上或自动隐藏时，Start 的初始定位仍在工作区内；卡片可分别拖动。
- [ ] D5. 若测试 32 位 Rainmeter 或有旧字体/无 Segoe UI 的环境，记录结果和限制；无测试环境时标“未验证”。

## E. 发布前静态与隐私核对

- [ ] E1. `python3 tools/build.py --output <目录>` 成功；Manifest 每个哈希可核对；`SHA256SUMS.txt` 与两个 ZIP 一致。
- [ ] E2. 读取构建包文本（按原 UTF-16/UTF-8 编码）检查无真实 Key、私人路径、IP、个人坐标、邮件地址；`FILES.sha256` 与 `Qingli/MANIFEST.json` 来自干净源码。
- [ ] E3. 确认网络端点只包含文档列出的 ipwho.is、Open-Meteo、用户配置的 QWeather 主机；没有静默代理/遥测/自动更新行为。
- [ ] E4. 确认更新后的 README、AGENT-INSTALL、RELEASE-NOTES、VALIDATION、SOURCE-NOTES 与实际 `0.2.0` 包一致，不含已过期的 Beta 下载链接。

## F. 发布结论与后续验收

- [x] 在自动测试全部通过、本机便携实例完成安装迁移且用户确认界面和交互正常后，决定发布 0.2.0；其余未执行项作为已知范围保留。
- [x] 本次发布步骤：官方 Skin Packager 生成 `.rmskin`，核对结构；重建 ZIP 与 `SHA256SUMS.txt`；更新 `README`/安装文档/验证记录；提交并推送 `main`；创建 `v0.2.0` Tag 与 GitHub Release 并上传 `.rmskin`、skin ZIP、source ZIP、`AGENT-INSTALL.md`、`SHA256SUMS.txt`。
- [ ] 后续优先验收：A1–A7（尤其官方安装器全新安装/升级）、B1–B8（尤其默认 Open-Meteo 与城市午夜）、C1–C5、D1–D5、E1–E4。
- [ ] 发现的任何问题记录到新版本 CHANGELOG/VALIDATION，不在本清单中倒填“通过”。

和风凭据相关项在无凭据环境必须明确标记“未验证”；默认 Open-Meteo 路径应作为后续独立环境验收的首要项。
