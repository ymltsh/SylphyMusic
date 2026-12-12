# 实施与验证记录

## 2026-12-10 OpenList 完整源码同步到云端

按用户要求提交 OpenList 工作区完整应用源码、文档和构建脚本，并合入 main 的 71b9ef0 多模型路由及通用修正。保留 OpenList 独立包名、服务进程、租约、网盘入口、1.0.87-openlist.67+100 源码版本及对应更新清单；保留现有 OpenList Android 预览工作流，不触发正式发布。

本次仅整理及推送源码，不在本机重新编译或运行 analyze / 测试。签名私钥、密码、测试凭据、本地构建产物及忽略目录不进入提交。GitHub 的现有 push 工作流按原配置运行，云端编译结果需以 Actions 实际记录为准。

OpenList 分支此前的专属历史记录保留于 [同步前提交](https://github.com/ymltsh/SylphyMusic/blob/772e7e690f232807f7ccca9202b396052a86a82e/docs/PROGRESS.md)。

## 插件仓库分享与投稿

新增原始插件包分享/保存、安装前风险提示和官方群聊投稿入口；修复前一提交的语义版本比较语法错误（上一轮 Build 三端失败）。新提交云编译待确认；未运行实机验收。

## 插件商店 v1

新增 GitHub Raw 商店入口、搜索分类、手动更新、持久仓库订阅与只读缓存；复用安装授权并绑定来源。生产公钥尚未配置，官方索引默认直连；云编译待确认，未运行测试或设备验收。详见 [插件商店](PLUGIN_MARKETPLACE.md)。

## 播放界面常驻资源优化

- 试听时用同一播放队列对比最大化窗口滚动歌词、连续切歌后停留、隐藏窗口继续播放，以及关闭播放页后返回首页。分别查看 Flutter DevTools 的 Dart 堆和外部内存，以及系统工具中的进程常驻内存和 GPU 显存；区分切歌的短时峰值、预热后的缓存平台期、持续不回落的增长。
- 封面取色和背景预模糊分别串行、同图合并，已过期的排队任务不再启动。读取原图时避免先在 Dart 堆存一份完整编码字节；取色采样后先释放 Flutter 图像和编解码器，再交给工作 isolate。
- 预模糊缓存按生成的 PNG 字节计量，最多 512 KiB；这不是纹理或 GPU 总内存上限。淡入淡出阶段最多显示当前和上一张背景，取消不再命中播放器背景的 1000px 封面预加载。
- 缓存任务页面隐藏或被覆盖时停止查库，返回立即刷新；来信等待动画进入后台时停掉界面计时器。真实任务和播放继续运行。本轮不调整全局 ImageCache、MPV 缓冲或播放时钟。

## 曲库同步、歌词编码与查询性能

- Subsonic 专辑按实际返回数量推进偏移，四路获取专辑详情并保序。飞牛曲库保留 200 条分页，只预取下一页。两者仍通过原有暂存表、重复身份约束及原子提交保护原曲库。
- 音乐源 JSON 严格按 UTF-8 解码；中间同步进度通知合并，开始、提交、完成、失败与取消仍立即通知。
- 本地、手动导入和 WebDAV 的原始歌词支持严格 UTF-8、带 BOM 的 UTF-16，以及有汉字证据的 GBK/传统 GB18030。映射数据用 CPython 3.12 标准 codec 生成，可用 `tool/generate_gb18030_lyrics.py` 复现；许可证随应用发布。飞牛 API 已经返回 Unicode 时，不猜测或改写其原始字符编码。
- SQLite v28 仅新增歌曲排序、艺术家和专辑查询索引，不重建已有数据表。保留实时 COUNT，避免总数缓存失效导致的展示错误。
- 合成曲库验收覆盖 100,000 首暂存、取消、失败、重复身份、旧库保留和 v27 → v28。Linux 测试环境 42 项通过；15 项依赖 libmpv 的旧歌词缓存用例跳过。索引查询性能在合成数据上测量，不代表所有设备。

## 2026-12-08 听歌报告更新发布

按用户“推送更新”授权，普通版 1.0.87+100 与 OpenList 1.0.87-openlist.67+100 已发布。更新说明面向用户，包含听歌报告、图片保存分享、复用笔友称呼、歌曲搜索历史及界面文案调整。普通版提供三 ABI Android APK、Windows 安装程序和便携 ZIP、对应应用源码及摘要，共 7 个附件；OpenList 提供 ARM64 APK、对应应用及 OpenList 后端 / 前端源码和摘要，共 3 个附件。OpenList 原生库与上一版相同，复用对应上游源码并替换本次应用源码。

正式构建与签名校验完成，两版附件大小 / SHA-256、Release 状态、标题和正文核对通过；普通版保持 GitHub Latest，OpenList 为独立预发布。普通版清单的原始 / 加速入口，以及 OpenList 两分支三个清单文件的原始 / 加速入口，均完整核对通过。仅提交推送清单：main/version.json 为 751cdc4，feature/version.json 与 version-openlist.json 为 be92d39，main/version-openlist.json 为 82da635。源码保留在工作区并作为 Release 源码附件交付。

普通版产物 `build/releases/1.0.87-100/`，日志 `build/release100-publish.log`；OpenList 产物 `build/releases/1.0.87-openlist.67-100/`，日志 `build/openlist-release100-build.log` 和 `build/openlist-release100-publish.log`。未运行 analyze、测试、应用或设备检查，未使用测试凭据；功能与设备效果由用户验收。发布前文件备份在各自 `.private/release100-before-20261208/`。

## 2026-12-08 听歌报告分享文案

按用户补充，导出 PNG 改为本人向朋友分享的第一人称表达，不再沿用页面对用户说“你”的文案。标题使用“称呼的年度 / 月度听歌报告”（日、周为听歌日报 / 周报），概览为“这一年 / 这个月 / 这一周 / 这一天，我听过 X 首歌曲”，时长前加“音乐陪伴了我”，次数显示“累计播放 X 次”，趋势为“我的听歌足迹 · 分钟”，排行为“我最常听的歌曲 / 歌手”。日期单独展示，仍复用笔友资料中的称呼，未填写时保留高亮空线，长标题按测量结果换行。保留本轮此前完成的入口“点击查看”描述。原文件备份各自 `.private/listening-report-share-copy-before-20261208/`。

两版 `dart format`、`tool/build_review.ps1` 完成，Android 三 ABI Release、Windows Release 编译及内部打包成功，产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-share-copy-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查，实际分享图片显示由用户验收。保留既有修改、版本号及 OpenList 专属集成，未提交、推送或发布。

## 2026-12-08 听歌报告入口描述

按用户要求，两版「我的 → 音乐管理 → 听歌报告」入口新增“点击查看”描述。保留既有修改及各自专属代码，原文件备份各自 `.private/listening-report-entry-copy-before-20261208/`。

两版 `dart format`、`tool/build_review.ps1` 完成，Android 三 ABI、Windows Release 编译打包成功，产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-entry-copy-build.log`。未运行 analyze、测试、应用或设备检查，未使用测试凭据，未提交、推送或发布。

## 2026-12-08 听歌报告称呼与周期文案

两版同步让报告页面和导出 PNG 使用音乐笔友「你的资料」中已有的 preferredName 称呼，不新增个人资料配置。概览统一为“称呼，你今年 / 本月 / 本周 / 今天听过 X 首歌曲”，历史年份、月份、日期使用对应具体时期，历史周使用“这一周”。未填写称呼时显示高亮空线，页面可点击进入原有「关于我的音乐笔友」设置，返回后重读资料；PNG 保留高亮空线。导出姓名随报告快照读取，不导出个人简介。移除日期栏右侧“今天”按钮，保留前后周期和刷新。长称呼按可用宽度换行，PNG 按测量后的内容高度生成。原文件备份各自 `.private/listening-report-name-before-20261208/`。

两版 `dart format`、`tool/build_review.ps1` 完成，Android 三 ABI Release、Windows Release 编译及内部打包成功；产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-name-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查，实际文字布局和设置跳转由用户验收。保留既有修改、版本号及 OpenList 专属集成，未提交、推送或发布。

## 2026-12-08 听歌报告文案精简

按用户明确的产品文案原则，两版同步删除报告页面及导出图片中的长期报告起始日期、旧数据可能不完整等开发说明；移除设置里的推荐统计门槛、进度采样实现说明，统一保留在听歌报告文档。清除确认精简为删除范围、不可撤销及已导出图片保留，记录开关、状态、保存位置等影响用户操作的信息保留。删除不再展示的 coverageNote 模型字段及其查询，图片底部按实际内容收缩。更新 README 与架构文档，并将用户的 UI 文案原则写入两版 AGENTS.md。原文件备份各自 `.private/listening-report-copy-before-20261208/`。

两版 `dart format`、`tool/build_review.ps1` 完成，Android 三 ABI Release、Windows Release 编译和内部打包成功；产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-copy-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查；实际显示效果由用户验收。保留既有修改、版本号和 OpenList 专属集成，未提交、推送或发布。

## 2026-12-08 听歌报告入口与 Android 导出修正

普通版与 OpenList 版同步将听歌报告移入「我的 → 音乐管理」卡片，与缓存及黑名单同组。修正 Android 报告图片导出失败：Dart 生成 `SylphyMusic-report-...png`，但原生 `LetterImageStore` 的文件名白名单只允许 `SylphyMusic-letter-...png`，在写入前返回 `invalid_image`。白名单现限定支持 letter / report 两种 PNG 前缀，继续使用既有相册保存与分享流程。更新使用文档，保留各自版本及专属代码；原文件备份在各自 `.private/listening-report-export-fix-before-20261208/`。

两版 `dart format`、`tool/build_review.ps1` 完成，Android 三 ABI Release、Windows Release 编译与内部打包成功。产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-export-fix-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查；Android 实际导出效果由用户安装新版验收。未提交、推送或发布。

## 2026-12-08 听歌报告与图片分享

普通版与 OpenList 版同步新增「我的 → 听歌报告」：支持日 / 周 / 月 / 年、周期切换、刷新、听过歌曲数、有效播放次数、累计时长、时长趋势、歌曲前十名和歌手前五名，可播放排行中的可用歌曲。图片独立 Canvas 排版，支持 1080 / 1440 px、跟随应用 / 浅色 / 深色，保存后可调用系统分享。音乐信与报告共用抽出的 `ImageExport` 保存和分享流程。

SQLite v25 → v26 新增长期每日每曲、每日各小时汇总及独立会话差额检查点，同事务写入并避免重复累计。迁移只导入尚存收听明细，页面与图片标明旧历史可能不完整；无数据清空迁移。收听记录与个性化推荐分别控制，并保留旧关闭采集选择。采样按本地小时、午夜分摊时长，倍速按实际时间估算，普通回退跳转不新建收听会话。清除推荐统计保留报告及当前会话基线；清除报告需确认且保留推荐统计、最近播放与已导出图片。来源删除与退出排空沿用现有生命周期。保留既有修改、各自版本号及 OpenList 专属集成，原文件备份在各自 `.private/listening-report-before-20261208/`。

两版最终源码已完成 `dart format` 和 `tool/build_review.ps1`，Android 三 ABI Release、Windows Release 编译与内部打包成功；产物各自 `build/internal-review/`，日志 `build/test_logs/listening-report-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查；数据库实际升级、统计行为和分享效果由用户验收。未提交、推送或发布。实现说明见 [听歌报告](LISTENING_REPORT.md)。

## 2026-12-08 歌曲搜索历史

普通版与 OpenList 版同步新增本机搜索历史。搜索框为空时显示最近 20 条关键词，去除首尾空白、忽略大小写去重，最近使用的置顶；支持点击重搜、单条删除和清空全部历史。提交搜索、使用结果、点击清空输入或离开页面时保存最终关键词，避免记录每次防抖输入的中间文本。复用 SQLite settings 持久化，无 schema 迁移，不加入设备间手动配置迁移；写入串行执行，退出关闭数据库前等待写入结束。保留两个工作区已有修改、各自版本和 OpenList 专属集成，原文件备份在各自 `.private/search-history-before-20261208/`。

两版已完成 dart format 和 `tool/build_review.ps1`，Android 三 ABI Release、Windows Release 编译及内部打包成功，产物在各自 `build/internal-review/`，日志 `build/test_logs/search-history-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查；功能与设备效果由用户验收。未提交、推送或发布。

## 2026-12-08 我的页面四个入口去除描述

按用户要求，两版同步删除「最近播放、我的收藏、全部音乐、本地下载」四张快捷卡片下方的描述文字，移除描述参数，保留图标、标题和点击行为。按同轮用户补充，保留原有描述行间距并以空白文字行垫高，恢复普通 / 紧凑卡片原高度及字体缩放逻辑；空白行不进入读屏语义。移除只用于播放记录数量说明的导入。保留既有工作区修改，原文件备份在各自 `.private/personal-shortcuts-before-20261208/`。

两版 dart format、tool/build_review.ps1 已完成，Android 三 ABI 与 Windows Release 均编译及内部打包成功；产物分别在各自 `build/internal-review/`，日志 `build/test_logs/personal-spacing-icon-align-build.log`。未运行 analyze、测试、应用或设备检查，未使用测试凭据，未提交、推送或发布。

## 2026-12-08 应用图标页进一步精简

按用户要求，两版同步移除「N 款图标 · 点击预览」及内置角色卡复制 / 模型发送说明和对应留白。顶部当前图标区域保留左侧图标，右侧靠右显示「图标名称 + 选中勾」，移除桌面当前使用标题及正在使用标识；保留读屏语义。选择预览与实际桌面图标切换仍各自按原状态显示。原文件备份在各自 `.private/launcher-icon-copy-before-20261208/`。

两版 dart format、tool/build_review.ps1 已完成，Android 三 ABI 与 Windows Release 均编译打包成功；产物分别位于各自 `build/internal-review/`，日志 `build/test_logs/personal-spacing-icon-align-build.log`。未运行 analyze、测试、应用或设备检查，未使用测试凭据，未提交、推送或发布。

## 2026-12-08 界面辅助文案精简

按用户要求，结合实际控件精简普通版与 OpenList 版的界面辅助文案。两版共用的 20 个 UI 文件中删除 17 处重复说明、完成 84 项文本替换（包含按钮及条件分支文案）；OpenList 专属连接 / 设置另精简 5 项。应用图标按钮改为「设为桌面图标」，移除底部重复解释及留白；设置页删除重复标题的副标题，缩短音乐源、角色记忆、首次引导及迁移排障说明。保留隐私发送范围、模型费用、协议与账号限制、数据保留范围、配对核对及网络权限等操作所需信息。保留两工作区既有修改与 OpenList 专属集成，原文件备份在各自 `.private/ui-copy-before-20261208/`。

两工作区均完成 dart format 与 tool/build_review.ps1：Android 三 ABI Release、Windows Release 编译及内部打包成功，普通版产物 `build/internal-review/`，OpenList 产物 `../sylphy_music_feature/build/internal-review/`，两版日志均为各自 `build/test_logs/ui-copy-cleanup-build.log`。未使用测试凭据，未运行 analyze、测试、应用或设备检查；编译成功不代表界面或设备验收通过。未提交、推送或发布。

## 2026-11-18 日记优先记忆发布 1.0.71+84 核对完成

前轮用户要求应用 v24 并推送更新已完成：普通版 1.0.71+84 和 OpenList 1.0.71-openlist.52+84 均已发布。普通版三 ABI Android / Windows 与特别版 arm64 编译、正式签名和源码附件核对完成，7 / 3 个远端附件的大小 / SHA-256、发布状态 / 标题 / 正文、普通版 Latest 与两分支全部原始 / 加速更新清单核对通过。特别版上轮清单核对中收到新任务，本轮通过原入口 --finish-verification 完成远端读取，publish-state 为 complete，未重复发布。产物 build/releases/1.0.71-84/ 与 OpenList 工作区 build/releases/1.0.71-openlist.52-84/，日志 build/release84-publish.log、OpenList 工作区 build/openlist-release84-build.log、openlist-release84-prepare.log、openlist-release84-publish.log、openlist-release84-finish.log。发布说明已提示一次性历史重置；未启动应用、调用真实模型或迁移用户数据库，仅提交推送版本清单。

## 2026-11-18 日记生命周期发布 1.0.70+83 核对完成

前轮已按用户要求同步应用 v23 日记生命周期并发布普通版 1.0.70+83 与 OpenList 1.0.70-openlist.51+83。普通版 Android 三 ABI / Windows 编译、安装程序 / 便携包 / 源码打包及特别版 arm64 编译和源码打包均完成，正式签名一致；两版 7 / 3 个附件的大小、摘要、发布状态、标题 / 正文及全部原始 / 加速更新清单核对通过。特别版上轮在清单核对中收到新任务，本轮用原发布脚本 --finish-verification 完成读取核对，publish-state 为 complete，未重复发布。产物 build/releases/1.0.70-83/ 和 OpenList 工作区 build/releases/1.0.70-openlist.51-83/；日志 build/release83-publish.log、OpenList 工作区 build/openlist-release83-build.log、openlist-release83-prepare.log、openlist-release83-publish.log、openlist-release83-finish.log。仅提交推送版本清单，未运行测试或应用，未迁移用户数据库。

## 2026-11-18 RP Journal 与统一上下文发布 1.0.69+82

前轮用户“应用，推送更新”已完成：普通版 1.0.69+82 和 OpenList 1.0.69-openlist.50+82 均已发布，包含日记 v22 与统一上下文增量。普通版 7 个、特别版 3 个附件的大小 / SHA-256、发布标题 / 正文 / 状态及原始 / 加速清单均核对通过。特别版上一轮在清单传播核对时收到新任务，已通过现有发布入口的 --finish-verification 完成只读远端核对，publish-state 更新为 complete，未重复发布。构建产物与日志分别位于 build/releases/1.0.69-82/、build/release82-publish.log 和 OpenList 工作区 build/releases/1.0.69-openlist.50-82/、build/openlist-release82-build.log、openlist-release82-prepare.log、openlist-release82-publish.log、openlist-release82-finish.log。未运行测试或实际应用，未迁移用户数据库。

## 2026-11-18 RP Journal v22 同步到 OpenList

按用户“open list 和 main 保持同步”要求，将本轮 RP Journal v22 与编译修正同步到 OpenList，保留特别版专属服务与已有工作区改动。相关 14 个源码文件中 13 个与 main 完全一致，应用控制器差异仅为 OpenList 专属集成。OpenList arm64 Android Release 编译成功，产物位于 ../sylphy_music_feature/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk，日志 build/test_logs/rp-journal-v22-sync-build.log（位于 OpenList 工作区）。根目录 AGENTS.md 记录今后通用功能与修正默认同步两工作区的用户约定，保留各自版本 / 清单，发布仍按用户授权。本轮未运行 analyze、测试或应用，未迁移实际数据库，未提交、推送或发布。

## 2026-11-18 应用 RP Journal v22 补丁

按用户“应用”要求，将 SylphyMusic-RP-Journal-v22-patch.zip 应用于普通版 main 工作区。补丁原清理锚点未包含已应用的 v21 独立 RP 聊天保护，适配安装器后全部 10 个既有文件及 5 个新文件校验通过；原文件备份 .private/rp-journal-v22-before-20261118-024422/。新增原始对话证据队列、角色日记与五项连续记忆、按批量 / 跨会话 / 跨日 / 手动触发的 LLM 整理及管理页；聊天与来信接入日记上下文，清理来源撤回派生记忆，清理音乐来信继续保留独立 RP 聊天。修正补丁新增清理代码的同作用域 rows 重名编译错误，同步 README、架构和文档索引。

SQLite v21→v22 为增量建表，不清空已有 v21 聊天、记忆、角色卡、推荐或音乐数据；更早数据库仍会经过已有 v21 清理迁移。本次未启动应用、打开或迁移实际用户数据库，也未调用 LLM；使用日记整理时会将部分保存对话发送到用户配置的模型服务，可能产生额外费用。

dart format 已执行，修正后 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包，产物 build/internal-review/，成功日志 build/test_logs/rp-journal-v22-build-fixed.log，首次编译失败日志 build/test_logs/rp-journal-v22-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；OpenList 本轮未修改。编译成功不代表迁移、日记整理或功能验收通过，实际功能由用户验证。

## 2026-11-18 RP Core v21 与封面布局更新发布 1.0.68+81

按用户“同步到 openlist，推送更新”要求，RP Core v21 已同步到 OpenList 工作区并保留专属服务与已有修改。普通版 1.0.68+81（三 ABI Android、Windows 安装程序 / 便携包与对应源码）和 OpenList 1.0.68-openlist.49+81（arm64 APK 与对应应用 / 后端 / 前端源码）均已发布。包括角色独立聊天、状态 / 世界书 / 结构化记忆 / 话题冷却，封面 v4 三样式、半屏向下渐隐默认值、顶部状态栏沉浸、透明播放键与歌词页颜色跟随、圆形唱片悬浮按钮。发布说明已明确提示旧推荐 / 来信 / 聊天 / 记忆 / 留言 / 推荐统计清空，以及旧播放布局需重新布置。

普通版 7 个、特别版 3 个远端附件大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest 和两分支全部原始 / 加速清单核对通过。正式 APK 签名与既有证书一致，源码附件包含 RP 新文件；OpenList 源码保留后端与前端来源。仅提交推送版本清单：main/version.json 为 194da1a，feature 两清单为 980bade，main/version-openlist.json 为 d1b125c，源码修改继续保留在工作区。

普通版产物 build/releases/1.0.68-81/，日志 build/release81-publish.log；特别版产物 build/releases/1.0.68-openlist.49-81/，日志 build/openlist-release81-build.log、openlist-release81-prepare.log、openlist-release81-publish.log。未使用测试凭据，未运行 analyze、测试、应用启动或设备检查，未打开或迁移实际用户数据库，功能与迁移由用户验收。

## 2026-11-18 应用 RP Core v21 补丁

按用户“应用”要求，将 SylphyMusic-RP-Core-v21-patch.zip 应用于普通版 main 工作区，保留已有封面与播放器修改。安装器全部源码锚点检查通过，15 个源码 / 文档路径已应用；原文件备份位于 .private/rp-v21-before-20261118-015454/。新增按角色隔离的 RP 状态、结构化记忆、世界书、前台轻量事件和话题生命周期；聊天 / 来信接入统一上下文，原记忆管理入口改为 RP 管理页并提供独立聊天。同步架构、文档索引和 README。OpenList 工作区本轮未修改。

数据库升至 v21：首次成功升级时清空旧推荐快照、来信、反馈、聊天、记忆、留言与推荐统计，并创建 RP 表；音乐源、曲库、歌单、收藏、缓存、角色卡、配置及最近播放身份保留。此次未启动应用、未打开或迁移实际用户数据库；代码备份不能恢复数据库，安装后首次启动前需另备份实际 SQLite 及 WAL / SHM 文件。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包，产物 build/internal-review/，日志 build/test_logs/rp-core-v21-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；编译成功不代表迁移或功能验证通过，实际功能由用户验收。

## 2026-11-18 歌词页播放键跟随播放布局颜色

按用户要求，完整歌词页读取当前播放布局中第一个可见播放控制组件的颜色并传入共用 PlayerControls，支持主题、预设色及透明，与已有圆角继承共用同一组件选择逻辑。布局保存或切换时沿用已有 playerLayouts 监听刷新；没有可见播放控制组件时使用主题默认颜色。同步布局说明。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包，产物更新至 build/internal-review/，日志 build/test_logs/lyrics-play-button-color-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际显示由用户验收。

## 2026-11-18 迷你播放器悬浮按钮固定圆形唱片

根据用户反馈，主界面折叠播放器与子页面 RoutePlayerFab 均显式使用 PlayerCoverStyle.vinyl 并启用旋转，不再落入圆角封面的默认值，也不依赖播放页布局样式或旋转设置。播放时旋转、暂停时保持角度；横条和歌词页缩略图保持原有圆角显示。同步外观与布局说明。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包，产物更新至 build/internal-review/，日志 build/test_logs/mini-player-fab-vinyl-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际显示由用户验收。

## 2026-11-18 播放键增加透明颜色

根据用户编辑器截图标注，在「播放控制」颜色列表增加「透明」选项，以现有 color 属性保存透明色，无需更改布局版本。播放 / 暂停键移除填充背景，图标使用主题 onSurface 前景色，保留按钮大小、点击区域和交互反馈；编辑预览与实际播放共用实现，其他组件颜色选项保持原样。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 及内部打包，产物更新至 build/internal-review/，日志 build/test_logs/transparent-play-button-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际显示由用户验收。

## 2026-11-18 修正状态栏沉浸与封面默认尺寸

根据用户截图反馈，播放画布取消顶部 SafeArea 避让，使封面可绘制到透明状态栏下；关闭状态栏系统对比度遮罩，保留侧边和底部安全区，编辑器同步实际画布尺寸。切换沉浸封面样式时，横竖画布均默认顶部对齐、宽度 100%、高度 50%、向下渐隐；组件构造与缺省 JSON 渐隐方向也统一为向下。已有保存布局不覆盖，可在编辑器调整或切换样式后使用新默认值。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包，产物更新至 build/internal-review/，日志 build/test_logs/cover-style-v4-status-bar-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际状态栏和封面显示由用户验收。

## 2026-11-18 应用封面组件 v4 升级补丁

按用户“应用”要求，将 SylphyMusic_Cover_Styles_v4_Upgrade.zip 应用于基线匹配的 main 工作区。封面元素独立保存圆角 / 黑胶 / 沉浸样式、黑胶旋转及渐隐参数；沉浸样式首次切换铺满横竖画布，之后可自由移动和缩放。迷你播放器与歌词页使用圆角缩略图，移除全局唱片开关。布局 JSON 升至 v4，设置改用 player_layouts_v2 / 容器版本 3，旧布局保留但不读取，用户需重新布置。补齐补丁遗漏的设备迁移白名单和容器版本校验，并同步使用说明。OpenList 特性工作区未修改。

dart format 已执行，tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包，产物位于 build/internal-review/，日志为 build/test_logs/cover-style-v4-build.log。沿用补丁附带的测试源码调整，未运行 analyze、测试、应用启动或设备检查；未使用测试凭据，未提交、推送或发布。编译成功不代表功能或设备验收通过，封面视觉与布局交互由用户验证。

## 2026-11-16 普通悬浮横条修正发布 1.0.67+80

按用户“推送”要求，普通版 1.0.67+80（三 ABI Android、Windows 安装程序 / 便携包与对应源码）和 OpenList 1.0.67-openlist.48+80（arm64 APK 与对应应用 / 后端 / 前端源码）均已发布。修正普通横条在横屏 / 宽屏仍显示 PC 固定底栏的问题，悬浮 PC 样式保留圆角 / 投影 / 磨砂，导航与播放器摆放分别判断，并调整底部安全区与部分页面留白。普通版 7 个、特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest 及两分支全部原始 / 加速清单核对通过，特别版状态 complete；Android 正式签名保持一致。

仅提交推送清单：main/version.json 为 98bb6bd，feature 两清单为 8ba717e，main/version-openlist.json 为 1e2db11。实际源码随发布附件提供，保留工作区源码改动。普通版产物 build/releases/1.0.67-80/、日志 build/release80-publish.log；特别版产物 build/releases/1.0.67-openlist.48-80/，日志 build/openlist-release80-build.log、openlist-release80-prepare.log、openlist-release80-publish.log。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查，实际悬浮播放器显示由用户验收。

## 2026-11-16 修正普通横条在横屏仍显示 PC 底栏

用户反馈两种选择都显示 PC 横条。定位到 AppShell 仍按宽屏 / Android 横屏强制创建 docked PlayerBar，绕过普通悬浮样式。将侧边导航与播放器停靠条件分离：普通横条在横屏 / 桌面宽屏也使用悬浮圆角播放器，不再同时创建 PC 固定底栏；自动与 PC 的停靠行为保留。悬浮播放器补充底部 SafeArea，并按实际停靠状态更新文件夹和个人页底部留白。同步两工作区、设置提示及横屏说明。

dart format 已执行，普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包（build/internal-review/），OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/normal-floating-bar-layout-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际切换效果由用户安装新本地包验收。

## 2026-11-16 横条样式限定为悬浮圆角迷你播放器

按用户澄清，横条样式仅影响浮在底部导航栏上方的圆角矩形迷你播放器；固定底部 PC 播放栏始终沿用其原有布局，不再受手动选择影响。普通 / PC 悬浮样式共用圆角、投影和磨砂包装，保留原设置值和自动适配选项。同步两个工作区的 PlayerBar、设置提示及横屏说明，保留其他改动。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/floating-mini-player-style-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际悬浮样式由用户验收。

## 2026-11-16 横屏导航与横条样式发布 1.0.66+79

按用户“推送更新”要求，普通版 1.0.66+79（三 ABI Android、Windows 安装程序 / 便携包与对应源码）及 OpenList 1.0.66-openlist.47+79（arm64 APK 与对应应用 / 后端 / 前端源码）均已发布。包含 Android 横屏侧边导航、固定搜索 / 设置入口、低高度导航滚动，以及迷你播放器自动 / PC 横条 / 普通横条选择和持久化。普通版 7 个、特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始 / 加速清单核对通过，特别版发布状态 complete；Android 正式签名保持一致。

仅提交推送清单：main/version.json 为 95e2057，feature 两清单为 0157415，main/version-openlist.json 为 5c826be。实际源码随发布附件提供，保留工作区源码改动。普通版产物 build/releases/1.0.66-79/、日志 build/release79-publish.log；特别版产物 build/releases/1.0.66-openlist.47-79/，日志 build/openlist-release79-build.log、openlist-release79-prepare.log、openlist-release79-publish.log。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查，横屏与横条切换交互由用户验收。

## 2026-11-16 迷你播放器横条样式手动选择

播放器外观 → 迷你播放器新增“横条样式”：自动 / PC 横条 / 普通横条。默认自动保留原屏幕适配行为，手动选择优先于方向和宽度判断；通过 Appearance 保存 ui_mini_player_bar_style，重启恢复，非法旧值回退自动。主界面和子页面共用 PlayerBar 选择逻辑，PC 样式继续使用既有窄屏紧凑布局；普通横条在底部停靠时补充 SafeArea。设置不改变横条 / 悬浮按钮的默认显示方式。加入手动设备迁移白名单及枚举校验，同步两工作区和横屏说明文档，保留已有改动。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/mini-player-bar-style-build.log。未新增或运行测试，未运行 analyze、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际布局切换与设备交互由用户验收。

## 2026-11-16 应用 Android 横屏界面优化补丁

按用户提供的 SylphyMusic_Android_横屏界面优化补丁.zip 应用到普通版与 OpenList 工作区，git apply --check 均通过，保留既有改动。Android 横屏主界面隐藏全局 AppBar 和标题，保留系统状态栏并通过 SafeArea 避开顶部 / 左右切口；宽度不足 750 dp 仍使用侧边导航，主要入口在高度不足时可滚动，搜索与设置固定在侧栏底部。Android 竖屏与桌面保留原导航结构，新增 LandscapeNavigationRail 与补丁附带测试，同步横屏说明文档。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/android-landscape-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；横屏布局、低高度导航滚动和系统切口效果由用户验收。

## 2026-11-16 歌词交互与静止指针发布 1.0.65+78

歌词页播放 / 暂停按钮读取当前播放页布局中可见播放控制的圆角，并监听布局设置更新；完整时间轴歌词支持长按复制当前句（含同时间翻译），纯文本歌词支持按行长按复制，空白间奏不复制。剪贴板完成后给出提示，不记录歌词内容。两个工作区均将投影和指针移至固定外层，只旋转黑胶底盘、纹路和封面，不改变控制器、速度或用户设置；同步调整既有媒体组件测试和播放页文档。

本轮推送更新先完成普通版 1.0.64+77（清单 f351fef）；用户随后补充静止指针与歌词交互需求后，停止尚未上传的普通版 78 构建，纳入改动重新编译。最终普通版 1.0.65+78（三 ABI Android、Windows 安装程序 / 便携包与对应源码）和 OpenList 1.0.65-openlist.46+78（arm64 APK 与应用 / 后端 / 前端源码）均已发布。普通版 7 个、特别版 3 个附件的大小 / SHA-256、发布标题 / 正文 / 状态、普通版 Latest 和两分支全部原始 / 加速清单核对通过，特别版状态 complete，Android 正式签名一致。

仅提交推送清单：普通版 version.json 为 394b4c4，特别版两清单为 8ee6a4d，main/version-openlist.json 为 3733cc7。当前源码改动保留工作区，实际构建源码随发布附件提供。普通版产物 build/releases/1.0.65-78/、日志 build/release78-publish.log；特别版产物 build/releases/1.0.65-openlist.46-78/，日志 build/openlist-release78-build.log、openlist-release78-prepare.log、openlist-release78-publish.log。dart format 已执行，无测试凭据，未运行 analyze、测试、应用启动或设备检查，交互由用户验收。

## 2026-11-16 应用 Android SAF 本地文件夹补丁

按用户提供的 SylphyMusic_Android_SAF.zip 应用到普通版和 OpenList 工作区，七个目标文件的锚点 / 新文件检查通过；备份放在各自 .private/saf-backup/，共享压缩包未修改。Android 通过 ACTION_OPEN_DOCUMENT_TREE 持久授权、递归枚举文件夹，将音频及同名 LRC 复制到应用私有 saf/<sourceId>/，大小和修改时间未变时复用副本。保留原始文件夹层级与显示文件名，单文件导入隔离到 file:/// 来源；零首或扫描失败不提交新索引，移除来源清理托管副本并按剩余引用释放授权。保留此前设备环境诊断、普通文件夹操作阶段 / OS 错误码日志和唱片改动，同步补丁附带测试、说明及文档索引。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/android-saf-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；SAF 授权、SD / USB、扫描复用、LRC 和播放交互由用户验收。私有副本会额外占用空间，旧 file:// 文件夹来源不自动迁移。

## 2026-11-16 应用诊断环境与本地扫描日志补丁

按用户提供的 apply_sylphymusic_diagnostics_fix(1).py 应用到普通版与 OpenList 工作区，五个目标文件的源码锚点检查通过。增加启用 / 启动时的诊断环境快照与导出时独立标记的当前环境，Android Application 注册系统诊断通道，记录应用版本、设备 / 系统构建、SDK、媒体读取权限及 SAF 授权数量；本地文件夹选择 / 扫描增加阶段、存在性、歌曲数量与脱敏 OS 错误码。同步脚本附带测试和诊断文档，保留既有唱片改动。修正脚本生成的 Dart 反斜杠字符串转义错误，未修改共享补丁原件。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/diagnostics-fix-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；实际诊断导出与文件夹扫描交互由用户验收。

## 2026-11-16 黑胶唱片与旋转默认开启

按用户后续要求，Appearance 的黑胶唱片样式与旋转初始值、无持久化设置时的默认值均改为开启；保留用户已保存的 false 设置。同步调整现有外观默认值测试和播放页布局文档。dart format 已执行，tool/build_review.ps1 成功完成三 ABI Android Release、Windows Release 和内部打包，产物位于 build/internal-review/，日志为 build/test_logs/disc-defaults-build.log。未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布。

## 2026-11-16 唱片旋转遵循应用内设置

主分支移除 RotatingCover 对系统 disableAnimations 的限制，AnimationController 使用 AnimationBehavior.preserve，保持 20 秒旋转周期。唱片旋转默认关闭不变；用户开启后由应用内设置控制。PlayerCover 将同一个旋转组件移到整个唱片 Stack 外层，底盘、两层纹路、封面和装饰标记同步旋转，保留歌曲身份 Key、暂停 / 继续、TickerMode 和编辑预览静止行为，无歌曲时不旋转。

按本轮要求调整旋转测试，覆盖系统禁用动画时的周期、用户关闭、暂停续转与页面隐藏续转；媒体组件测试补充整个唱片共享变换及切歌重置。同步更新播放页布局文档，dart format 已执行。tool/build_review.ps1 成功完成三 ABI Android Release、Windows Release 和内部打包，产物位于 build/internal-review/，日志为 build/test_logs/disc-rotation-build.log。本轮未运行 analyze、测试、应用启动或设备检查，未使用测试凭据，未提交、推送或发布；车机动画设置与实际旋转效果由用户验收。

## 2026-11-15 音乐笔友首次引导发布 1.0.63+76

用户明确要求“推送更新”后，普通版 1.0.63+76（三 ABI Android、Windows 安装程序 / 便携包及对应源码）与 OpenList 1.0.63-openlist.45+76（arm64 APK 及对应应用 / 后端 / 前端源码）已发布。新增“念念不忘，必有回响（LLM 增强）”首次引导专页、音乐书信欢迎文案及迁移后的配置确认，保留稍后配置和已有引导完成状态。普通版 7 个与特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始 / 加速清单核对通过，特别版发布状态 complete；Android 正式签名保持一致。

本轮仅提交推送清单：main/version.json 为 d4b3227，feature/version.json 与 version-openlist.json 为 d5499c1，main/version-openlist.json 为 ac35de3。实际源码随发布附件提供。普通版产物 build/releases/1.0.63-76/，日志 build/release76-publish.log；特别版产物 build/releases/1.0.63-openlist.45-76/，日志 build/openlist-release76-build.log、openlist-release76-prepare.log、openlist-release76-publish.log。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查，未请求真实模型；首次引导与迁移的实际交互由用户验收。

## 2026-11-15 首次引导：念念不忘，必有回响（LLM 增强）

按用户最新 README 的音乐与书信定位，欢迎页改用“念念不忘，必有回响”及音乐笔友简介；首次引导从四步扩为五步：欢迎 → 设备迁移 → 音乐来源 → 音乐笔友 / LLM 增强 → 其他 API。专页介绍角色来信、聊天与留言，复用 LlmRecommendationSettings 提供增强开关、模型连接入口（地址 / 模型 / 安全存储密钥 / 手动测试）、参与方式、等待预算、角色卡和记忆设置。说明发送范围与服务费用，保留“稍后配置，继续”；页面展示与跳过不主动请求模型，也不隐式改变开关。保存期间禁止步骤导航，沿用来源后台操作与导航分离行为。

迁移全部配置或仅音乐源后均进入音乐笔友步骤确认，其他 API 编辑框刷新为迁入值，避免初始默认值覆盖迁入配置；前后导航、页码及进度更新为五步。已完成引导标记不变，不强制已有安装重新引导。普通版与 OpenList 同步代码，保留 README 既有改动，并更新快速开始、界面及迁移文档。

dart format 已执行。普通版 tool/build_review.ps1 成功完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志为 build/test_logs/penpal-onboarding-build.log。无测试凭据，未运行 analyze、测试、应用启动、设备检查或真实模型调用，未提交、推送或发布；实际首次引导、迁移及配置交互由用户验收。

## 2026-11-15 同版本覆盖：点赞 / 导出顺序、强调色与字号

按用户明确要求覆盖上个版本：普通版保持 1.0.62+75，OpenList 保持 1.0.62-openlist.44+75。每日精选操作顺序调整为“播放 → 点赞 → 导出 → 更多”；点赞和导出图标使用主题 primary 强调色，尺寸采用 labelLarge 字号并跟随系统文字缩放。描边按钮保留可点击区域，导出忙碌图标同步缩放；来信存档原有导出按钮不变。

普通版三 ABI Android、Windows 安装程序 / 便携包与对应源码，以及 OpenList arm64 APK 与对应应用 / 后端 / 前端源码重新构建并覆盖原 Release。先上传带临时名称的新附件并核对大小 / SHA-256，再替换原固定文件名；新附件确认后删除旧远端附件。OpenList 源码上传曾遇 TLS EOF，检查远端确认 APK 已上传、源码未落地后仅续传缺失附件，最终成功。两版共 10 个附件、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始 / 加速清单核对通过。正式签名保持一致。

仅清单提交推送：main 为 3c3776b，feature 为 bbbde5b。更新说明注明同版本安装需手动下载覆盖，版本号 / 构建号与下载地址保持不变。新产物为普通版 build/releases/1.0.62-75-refresh-20261115/ 与特别版 build/releases/1.0.62-openlist.44-75-refresh-20261115/；原本地发布目录保留旧附件。普通版日志 build/release75-refresh-build.log、release75-refresh-publish.log、openlist-release75-refresh-publish.log、openlist-release75-refresh-resume.log、release75-refresh-manifests.log；特别版日志 build/openlist-release75-refresh-build.log、openlist-release75-refresh-prepare.log。无测试凭据，未运行 analyze、测试、应用启动或设备检查；交互由用户验收。

## 2026-11-15 笔友留言与紧凑操作按钮发布 1.0.62+75

用户明确要求“推送更新”后，普通版 1.0.62+75（三 ABI Android、Windows 安装程序 / 便携包及对应源码）与 OpenList 1.0.62-openlist.44+75（arm64 APK 及对应应用 / 后端 / 前端源码）已发布。包含 V20 留言、点赞留言、已撤回留言直接删除，以及每日精选导出图标和“播放”按钮文案调整。普通版 7 个与特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始及加速清单均核对通过，特别版发布状态 complete；Android 正式签名保持原证书。

仅提交推送清单：main/version.json 为 2a1a206，feature/version.json 与 version-openlist.json 为 5d246f8，main/version-openlist.json 为 650ed81。源码改动继续保留工作区，实际源码随附件交付。普通版产物 build/releases/1.0.62-75/，日志 build/release75-publish.log；特别版产物 build/releases/1.0.62-openlist.44-75/，日志 build/openlist-release75-build.log、build/openlist-release75-prepare.log、build/openlist-release75-publish.log。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查，未向真实 LLM 发送数据；迁移及实际交互由用户验收。

## 2026-11-15 每日精选操作按钮精简

每日精选详情导出按钮改为描边图标按钮，保留“导出”提示与忙碌进度图标；“播放全部”标签改为“播放”，继续播放当前精选完整队列。来信存档导出按钮保持原样。两工作区同步，dart format 已执行。

普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。日志均为 build/test_logs/daily-mix-compact-buttons-build.log。无测试凭据，未运行 analyze、测试、启动或设备检查，未提交、推送或发布，实际界面由用户验收。

## 2026-11-15 已撤回留言直接删除

留言历史中已撤回条目右侧新增删除按钮，点击直接删除该条记录；存储层按 card_id、id 和 status=withdrawn 限制删除范围。操作期间禁用重复点击，失败显示提示；刷新历史保留编辑框未保存草稿。同步普通版与 OpenList，不更改数据库结构。

dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 与内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。日志均为 build/test_logs/penpal-withdrawn-delete-build.log。无测试凭据，未运行 analyze、测试、启动或设备检查，未提交、推送或发布；实际交互由用户验收。

## 2026-11-15 每日精选点赞留言按钮

按用户截图，在每日精选详情“播放全部”和更多菜单之间新增描边点赞图标按钮。点击后保存包含来信日期、标题的赞赏文本到当前角色的 V20 留言箱；无待回留言时新建，有待回留言时在同一事务中追加并递增 revision，保留原文及关联，不覆盖用户手写内容。对仍待回或已回复的相同赞赏文本去重，撤回后可再次提交；合并超过 500 字时提示先编辑，不截断内容。提交期间禁用重复操作，保存结果以提示反馈，仍可从留言页编辑 / 撤回。点赞只写本机，随下次新每日来信尝试回复，不立即调用模型，不新增数据库表或版本。

已同步普通版与 OpenList，dart format 已执行。普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 及内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/penpal-like-build.log。本轮无测试凭据，未运行 analyze、测试、应用启动、设备检查或真实模型请求；未提交、推送或发布。按钮实际显示与留言 / 回复效果由用户验收。

## 2026-11-15 笔友留言 V20 补丁应用

按用户当前“应用”请求，将 SylphyMusic-penpal-mailbox-v20-patch.zip 应用于普通版与 OpenList。原始安装器的字节摘要检查被 Windows CRLF 换行阻断；统一换行后，普通版 8 个修改文件全部符合补丁 Git blob 基线，OpenList 仅控制器保留原有适配差异。逐项唯一锚点合并 8 个源文件并加入 4 个新文件，原文件字节备份在各工作区 .private/penpal-mailbox-v20/before/，保留全部既有修改。两工作区已 dart format，更新文档索引和架构说明。

新增按角色隔离的非即时留言，可编辑 / 撤回、查看最近历史与关联回信；提交只写本地，生成新每日精选时才尝试回复。数据库 v19→v20 前向迁移新增 penpal_outbox，回信存档与回复状态事务提交，revision 条件防止生成期间编辑 / 撤回后误确认。既有即时聊天、角色卡与彩蛋 JSON 未修改。详见 PENPAL_MAILBOX_V20.md。

普通版 tool/build_review.ps1 完成三 ABI Android Release、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/penpal-mailbox-v20-build.log。本轮未使用测试凭据，未请求真实 LLM、未启动应用或访问用户数据库，未运行 analyze、测试或设备检查；未提交、推送或发布。数据库迁移、模型回复及界面操作由用户验收，编译成功不代表功能验证通过。

## 2026-11-14 Media3 后台播放整合版发布 1.0.61+74

用户明确要求“推送版本更新”后，普通版 1.0.61+74（三 ABI Android、Windows 安装程序 / 便携包及对应应用源码）与 OpenList 1.0.61-openlist.43+74（arm64 APK 及含对应后端 / 前端的源码）已发布。包含本轮连续焦点、独立 WakeLock、有界同曲停滞重开及原生诊断备份改动；更新文案描述改进，不宣称实机后台停播已彻底修复。普通版 7 个与特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始及加速清单核对通过，特别版发布状态 complete。Android 继续使用既有正式签名。

仅提交推送版本清单：main/version.json 为 0fa3063，feature 的 version.json / version-openlist.json 为 37c7164，main/version-openlist.json 为 b78e4c0。源码改动保留在工作区，对应源码随 Release 附件提供。普通版产物 build/releases/1.0.61-74/，日志 build/release74-publish.log；特别版产物 build/releases/1.0.61-openlist.43-74/，日志 build/openlist-release74-build.log、build/openlist-release74-prepare.log 与 build/openlist-release74-publish.log。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查；实际后台 / 锁屏播放效果由用户验收。

## 2026-11-14 Media3 后台 / 锁屏整合补丁应用

按用户当前“应用补丁”请求，将 SylphyMusic-Media3-Integrated-Background-Patch-20261114.zip 合入普通版与 OpenList 工作区。原始 git apply --check 未通过：播放器片段的上下文重叠，媒体服务片段仅提供了不完整的 onFocusPending 行；逐段精确匹配合并，保留现有前台焦点回调及 OpenListRuntime 绑定和其他既有修改，未重置工作区。原文件备份在各工作区 .private/media3-integrated-20261114/before/。

实现跨曲目复用 AudioFocus、独立焦点请求代次、独立线程续期有超时的 WakeLock、满足实际进度等前提后最多一次同曲停滞重开，以及用户开启诊断后的原生轮转日志备份与导出 / 清理。补丁附带的测试文件和验收资料已保留，仅作为可选资料；附件中的测试、远程操作等步骤不视为本次执行授权。详细说明见 ANDROID_LOCKSCREEN_PLAYBACK_PATCH_2026-11-14.md。

两工作区 diagnostic_logs.dart 已 dart format。普通版 tool/build_review.ps1 成功完成三 ABI Android Release、Windows Release 与内部打包，产物 build/internal-review/；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/。两工作区日志均为 build/test_logs/media3-integrated-background-build.log。本轮未使用测试凭据，未运行 analyze、测试、应用启动或设备检查，未提交、推送或发布。编译成功不代表后台 / 锁屏稳定性已通过实机验证，实际效果由用户验收。

## 2026-11-13 文件夹灰色异常区域修复

截图中的大块灰色与 Flutter Release ErrorWidget 一致。代码发现 folderTitle 对 Emby / 本地等普通目录名也调用 Uri.decodeComponent；Dart SDK 对原始中文等非 ASCII 字符及错误百分号抛出 ArgumentError，旧逻辑只捕获 FormatException，导致列表条目构建失败。变高的错误占位也使列表尾部看似有巨大留白，先前 padding / Material 调整未解决该原因。

SQL 文件夹结果增加仅用于显示的 WebDAV 编码标志，普通来源保留目录原名，仅 WebDAV 路径解码；WebDAV 无效百分号或 UTF-8 分别捕获 ArgumentError / FormatException 并保留原名。分组身份与数据库结构不变，继续只显示最后一级目录。两工作区同步修改，按约定仅编译 / 打包 / 发布，不运行测试、analyze、应用启动或设备检查，实际页面由用户验收。

## 2026-11-13 启动通道遗漏修复

普通版 1.0.51+64（三 ABI Android、Windows 安装包 / 便携包）与 OpenList 1.0.51-openlist.34+64（arm64）均编译、签名核对、发布成功。十个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest，以及两分支原始与加速清单核对通过；清单提交 main 4e0e92c / 79b432f、feature 38a5cb4，源码继续保留工作区并随 Release 归档交付。产物已复制到 `\\GENAS\share\sylphy_music_release\1.0.51-64`，特别版在 OpenList 子目录，十个文件摘要一致。本轮无测试凭据，未运行 analyze、测试、应用启动或设备检查，编译成功不代表实机启动验收通过。

日志：普通版 build/test_logs/startup-64-prepare.log、startup-64-publish.log；特别版 startup-openlist-64-build.log、startup-openlist-64-publish.log；共享复制记录为普通版 release-64-share-copy.json。

用户反馈启动 MissingPluginException(declick)。根因是 Flutter 初始化已发送 declick / audioDiagnostics，而 FlutterMediaControllerBridge 的显式命令列表漏转发这两个 action；Media3 服务与 mpv Player 端已有实现。两工作区均补齐原有 sylphy.control 转发，不吞掉异常，不改变播放器架构。逐项阅读 Dart 命令与通道分发，未发现其他遗漏。此前独立原生探针仅覆盖 JNI 音频链，未覆盖 Flutter 通道，不能证明应用启动正常。本轮按约定仅编译与发布，应用启动和功能由用户验收。

## 2026-11-13 原生 De-click、新 mpv 与音频诊断

普通版 1.0.50+63 与 OpenList 1.0.50-openlist.33+63 已完成正式编译与发布。普通版三 ABI APK、Windows 安装程序 / 便携 ZIP / 对应应用源码，特别版 arm64 APK / 完整对应源码，以及各自摘要共十个附件的远端大小与 SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支原始 / 加速清单均核对通过。新原生 mpv 在三个 ABI 的 APK 内与固定上游字节摘要一致，许可证资源存在，JNI 反射访问的字段名经 Release DEX 核对保留；原正式签名保持不变。只提交推送清单：main c346d4d / a55f0e7，feature f4354c6；源码改动保留工作区，精确源码随 Release 附件交付。

产物已复制到 `\\GENAS\share\sylphy_music_release\1.0.50-63`，特别版位于 OpenList 子目录，十个文件长度与摘要一致。最终日志为普通版 `build/test_logs/declick-63-delivery-prepare.log` / `declick-63-kept-android.log` / `declick-63-publish.log`，特别版 `build/test_logs/declick-openlist-63-kept-android.log` / `declick-openlist-63-publish.log`；共享复制记录为普通版 `build/test_logs/release-63-share-copy.json`。未做实体设备实听，实际啪声及页面交互仍由用户确认。

经用户明确要求，Android 更换为固定上游 mpv-android 2026-09-17 原生运行库（v0.41.0-1049-g0b7ed670f），逐 ABI 校验 APK SHA-256 后只提取原生依赖，保留单一 Media3 Session / mpv context；FFmpeg 公开 VM 注册替代旧扩展接口。新增默认关闭的 De-click 实验开关，afade 按 PCM 样本计算半余弦包络（正常速度淡出 12ms / 淡入 20ms），不使用定时音量阶梯，不修改 audio-buffer / audio-stream-silence。等待旧 PCM 队列最多一秒，避免升级直接改变拖动手感；原有 300ms 切歌间隔与本轮文件夹留白修复保留。

原生 Seek、Playback Restart、Audio Reconfig、AO 格式 / 采样率 / 通道数与包络阶段纳入既有可关闭的诊断日志。仅解析滤镜数值时钟，原始 FFmpeg 文本不离开 JNI；MPV 将 FFmpeg INFO 映射为 verbose，客户端与模块按 v 接收。Audio Reconfig 不单独证明 AudioTrack 对象重建。运行库来源、对应代码、版权与 GPL/LGPL 文本纳入源码附件及 Android 许可证页。

本轮用户明确要求 A/B，因此执行合成音频专项检查：主机 FFmpeg 完成 12 组 PCM 包络检查（6 种输入，0 / 200ms 起点），增益误差检查通过。现有 API35 x86_64 模拟器用独立无凭据原生探针验证与正式 APK 完全相同的 JNI 桥，覆盖 WAV 44.1k mono / 48k stereo、FLAC 96k stereo、MP3、AAC、Opus 的关闭 / 开启共 12 组初始播放、准确 Seek、Restart 与实际进度检查，6 次开启态淡出均确认完成。开启态 Seek 调用等待 545–905ms，说明滤镜之前排队的 PCM 会引入延迟，故默认关闭。测试仅使用合成文件、独立测试包及不保存更改的模拟器，测试包已卸载、模拟器已退出；不读取用户音源或真实凭据。未进行实体设备扬声器 / 耳机实听 A/B，不能据此确认啪声根因或实际消除效果；未运行全库 analyze 或无关回归测试。

证据：build/test_logs/declick-pcm-63.json、declick-native-probe-63.log、declick-native-probe-build.log。编译 / 发布结果见本节开头。

## 2026-11-13 文件夹底部留白修复

用户确认底部问题为留白过大。文件夹主页不再无条件保留 96dp：播放器收起、没有当前歌曲或桌面停靠布局时仅保留 12dp；手机迷你播放器展开时继续预留 96dp，避免遮挡最后一项。文件夹详情使用 Scaffold.bottomNavigationBar 停靠播放器，内容只保留 12dp，不重复预留浮层空间。仅改变文件夹视图，通过可选 bottomPadding 参数传递页面实际遮挡空间，其余分类保持现状。同步 OpenList 并按既有授权发布；不运行 analyze、测试、应用启动或设备检查，实际留白由用户确认。

## 2026-11-13 音乐库分类显示设置与文件夹列表修正

普通版 1.0.49+62 与 OpenList 1.0.49-openlist.32+62 编译并发布成功。普通版三 ABI APK、Windows 安装程序 / 便携 ZIP 和特别版 arm64 APK / 对应源码归档等九个附件的远端大小与 SHA-256 核对通过；Release 标题 / 正文 / 状态、普通版 Latest，以及两分支原始 / 加速清单均核对通过。正式签名保持原证书，OpenList JNI 未更换。仅提交推送清单：main 79978a7 / 0d20b78、feature 66d9fa1，源码改动保留工作区。

产物复制到 `\\GENAS\share\sylphy_music_release\1.0.49-62`，特别版位于 OpenList 子目录，九个文件长度与摘要一致。日志：普通版 `build/test_logs/release-1.0.49-build.log`，特别版 `build/test_logs/release-openlist-62-build.log` / `release-openlist-62-publish.log`；复制记录为普通版 `build/test_logs/release-62-share-copy.json`。未使用测试凭据。

新增设置 → 音乐库分类，四项默认启用、至少保留一项，配置持久化；隐藏当前分类后回退首个可见分类并清理多选，首页快捷入口 / 来源入口也遵守可见配置。文件夹行删除完整路径，仅保留名称、来源与歌曲数；内部来源 + 完整目录分组键不变。分组列表不再强制歌曲行高，各条目使用独立且裁剪的 Material，限制点击背景的绘制范围，避免截图中的整行灰色残留。共享修改同步 OpenList，保留该分支原有入口和其他差异。

本轮按仓库约定仅编译与发布，不运行 analyze、测试、应用启动或设备检查；设置切换和异常间隔的实际显示由用户验收。

## 2026-11-13 文件夹分类与切歌间隔

普通版 1.0.48+61 的 Android 三 ABI、Windows 安装程序及便携 ZIP 编译发布成功；OpenList 1.0.48-openlist.31+61 的 arm64 APK 与对应源码归档发布成功。九个附件的远端大小与 SHA-256、Release 标题 / 正文 / 状态、正式版 Latest、普通版及 OpenList 在两分支的原始 / 加速清单均核对通过。Android 继续使用原正式签名，未重建或替换 OpenList JNI。仅提交推送版本清单：main 6bf0614 / c6cca2e，feature b2e26c9；源码改动保留工作区，OpenList 对应源码附于其 Release。

发布产物复制到 `\\GENAS\share\sylphy_music_release\1.0.48-61`，特别版位于 OpenList 子目录；九个文件长度与摘要一致。日志：普通版 `build/test_logs/release-1.0.48-build.log`，特别版 `build/test_logs/release-openlist-61-build.log` / `release-openlist-61-publish.log`，共享复制记录为普通版 `build/test_logs/release-61-share-copy.json`。未使用测试凭据，未新增或运行 analyze、测试、应用启动、设备检查或真实来源请求。通知、拖动手感、切歌啪声及来源兼容性仍由用户实机确认。

音乐库新增与歌曲、专辑、艺术家并列的文件夹分类，按来源与完整父目录分组；SQLite 递归路径拆分、计数、过滤和分页，不在启动时读取全库元数据。支持本地、WebDAV / 内置 OpenList、服务端提供的 Path / MediaSources.Path；未提供路径的歌曲按来源归入“未提供目录”。分组详情及批量操作沿用精确 TrackRef。专辑 CoverFlow 入口移到上方排序按钮旁。

切歌先停止旧输出，待停止完成后保留 300ms 间隔再打开下一首；Android 使用 Handler 和加载代次撤销过期切歌，非 Android 在串行原生命令中等待并重新核对加载代次。暂停 / 停止 / 新导航不会被过期任务恢复。此改动是缓解啪声的尝试，实际声音由用户设备确认。

共享媒体通知、控制权限、进度确认及上述改动同步到 OpenList 工作区，保留包名、服务、独立更新渠道和播放租约。不运行 analyze、测试、应用启动或设备检查。

## 2026-11-13 进入 App 唤醒媒体通知与进度拖动回跳修复

按用户反馈，界面首次连接及 Activity 再次可见时，经现有 MediaController 发送 wake 命令，恢复已有曲目的标准媒体通知。暂停队列使用元数据 READY 显示卡片，不自动播放、申请焦点或打开音频；活动播放状态保留，空队列不造媒体条目。通知刷新继续由唯一 Media3 服务管理。

Seek 不再在提交命令时返回成功：经同一 Session 等待原生 SEEK / PLAYBACK_RESTART 事件及目标附近有效位置，确认快照更新后才结束 UI 等待，从而让既有滑块拖动值维持到真正跳转，避免旧进度先回写。收紧原 1.5 秒位置容差，新增八秒有界等待与过期 / 切曲 / 停止 / 销毁清理。JNI 保留原库，新增 restart 事件观察。

Android 三 ABI Release、Windows Release 与内部打包成功，日志 build/test_logs/media3-wake-seek-review.log。独立命名的 Android APK 位于 build/internal-review/media3-wake-seek-fix/，附 SHA256SUMS.txt；Windows ZIP 仍在 build/internal-review/。未使用测试凭据，未新增或运行 analyze、测试、应用启动、设备检查或真实来源请求，通知恢复与拖动手感由用户实机确认。保留工作区其他修改，未改版本号、提交、推送或发布。

## 2026-11-13 修复 Media3 通知与播放页控制回归

用户反馈媒体通知消失、播放页进度不可拖动、切歌及其他播放控制异常，实际设备交互未通过，上一轮编译不能代表功能可用。核对固定版本官方源码，确认旧 Callback.onConnect 默认返回带特殊标记的空命令占位；上一版复制其中的空权限，导致应用及内部通知 Controller 没有标准播放、Seek、时间线读取、切歌、音量 / 速率等权限，而自定义队列命令仍能执行。改用 onConnectAsync 和按 Controller 初始化的 AcceptedResultBuilder，保留标准权限并仅为本应用补充私有命令；下发标准操作前显式检查可用性。

同时修复队列修订在 Dart 真正接受前被提前确认、快速缓冲切歌漏掉新意图焦点申请、prepare / play 重复打开、Seek 旧位置回写，以及首次恢复设置被原生默认响应覆盖的问题。保留单一 Media3 会话 / 原生 mpv，没有回退到双播放器。详细原因和边界更新于 MEDIA3_NOTIFICATION_IMPLEMENTATION.md。

Android 三 ABI Release、Windows Release 及内部打包成功，日志 build/test_logs/media3-control-fix-review.log。新包独立命名放在 build/internal-review/media3-control-fix/，附 SHA256SUMS.txt。未新增或运行 analyze、测试、应用启动、设备检查或真实来源请求，修复后的实际通知和播放页交互仍由用户确认。仅修改主工作区，未修改版本号、提交、推送或发布。

## 2026-11-13 Android 媒体通知 / Media3 原生服务重构

依据用户提供的 MPV-Media3 Architecture Foundation 指南，在主工作区完成单一 MediaLibraryService / MediaLibrarySession / SimpleBasePlayer 与原生 libmpv JNI 桥；原生接管队列、焦点、EOF、循环、Seek、速度 / 音量、实际进度与缓冲 / 错误，Flutter 经 MediaController 连接同一会话。移除 Android Manifest 中旧 audio_service Service / Receiver，Activity 改用 FlutterActivity，业务引擎及同步 / 缓存 / 桌面歌词通道迁出音频插件。保留非 Android media_kit 路径和现有缓存数据库 / READY 校验，新增原生文件租约及原生 Range 读取，封面复用 content FileProvider。保留完整缓存预热；原生播放与自动完整缓存是独立上游请求，可能增加流量。

在线授权 / 地址解析仍依赖应用级 Flutter 业务引擎，未交付全来源原生持久授权与系统杀进程 playback resumption，因此没有注册新 MediaButtonReceiver；完整 Android Auto 曲库也不在本轮完成范围。新服务复用现有 mpv 0.35 / FFmpeg 二进制，不宣称更换 Media3 已解决 OEM 无声。实施与当前边界见 MEDIA3_NOTIFICATION_IMPLEMENTATION.md，附件设计保留为蓝图。OpenList 工作区未修改；保留开始时已有的 PROGRESS 修改。

普通入口 Android 三 ABI Release、Windows Release 及内部打包成功。最终 APK 与 Windows ZIP 位于 build/internal-review/；APK 包内容确认各 ABI 同时包含自有 libsylphy_mpv.so 与既有 libmpv.so。日志为 build/test_logs/media3-notification-review.log、media3-notification-final-android.log、media3-notification-package.log，打包脚本完成已跟踪源码及应用内容扫描。本轮未使用测试凭据，未新增或运行 analyze、测试、应用启动、设备检查或真实来源请求；通知、HyperOS、焦点、后台恢复、实际声音与来源兼容性由用户验收。未改版本号、提交、推送或发布。

## 2026-11-12 推荐设置归类、来信菜单与 1.0.47 发布

LLM 开关、推荐参与方式、等待预算和 System / User 提示词迁入推荐设置，由独立 LlmRecommendationSettings 组件承接；API 设置仅保留 LLM 接口、模型、密钥和连接测试。沿用原持久化键及配置代次，现有配置不变。提示入口同步更新。当前来信和历史来信删除独立聊天按钮，仅在更多菜单显示；历史列表卡片右侧及打开后的信卡片右侧增加更多。

普通版 1.0.47+60 与 OpenList 1.0.47-openlist.30+60 完成正式编译及发布，同时交付连续聊天、旧回复迁移、主动观点个性化及通知条自动收起改进。普通版三 ABI APK / Windows 安装程序与便携 ZIP、特别版 arm64 APK / 对应源码等九个附件的远端大小和 SHA-256 核对一致，正式签名核对通过，OpenList JNI 保持上一版。Release 状态、标题、正文及两版本原始 / 加速清单核对通过，普通版保持 Latest。仅提交推送清单：main 675f716 / 9c41cfc，feature 1b2222a；其余工作区改动保留。

交付文件复制到 `\\GENAS\share\sylphy_music_release\1.0.47-60`，特别版位于 OpenList 子目录，逐文件长度与摘要一致。日志为普通版 `build/test_logs/release-1.0.47-build.log`，特别版 `build/test_logs/release-openlist-60-build.log` / `release-openlist-60-publish.log`；复制记录为普通版 `build/test_logs/release-60-share-copy.json`。未运行 analyze、测试、应用启动、真实模型请求或设备验收，实际交互与模型表现由用户确认。

## 2026-11-12 回一句升级连续聊天与通知条收起优化

原“回一句”升级为连续聊天，每日精选和历史来信的原入口 / 更多菜单打开同一信件会话；保留当前人格与模型，可带着信件讨论，也可取消关联闲聊。SQLite v15→v16 增量增加聊天表、复合索引并迁入旧主动回复。会话按人格摘要和信件键隔离，历史按 SQL 游标分页，成功时事务保存一问一答及用户原话；用户可选择是否记住，原话作为后续选曲及写信的明确偏好，模型回答不当作用户事实。尊重全局记忆 / 回忆开关，支持停止、手动重试、编辑后重发、清空对话和关联观点，全部记忆 / 来信清理同步处理聊天；请求及退出生命周期已接入，聊天内容不写诊断日志。

同时修复带撤销操作的提示条常驻：根据本机 Flutter 源码确认带 action 默认 persist，显式设置 persist=false，保留 8 秒时长，增加关闭按钮，重复操作替换旧提示。

普通版与 OpenList 同步，保留原有改动。Dart 已格式化，普通版 Android 三 ABI / Windows Release 与内部打包、OpenList Android arm64 Release 均成功；构建日志为各工作区 `build/test_logs/penpal-chat-build.log`。七个交付文件已复制到 `\\GENAS\share\sylphy_music_release`，逐文件长度及 SHA-256 一致，附 `SHA256SUMS-penpal-chat.txt`；复制记录见普通版 `build/test_logs/penpal-chat-share-copy.json`。本轮未使用测试凭据，未运行 analyze、测试、应用启动、真实模型请求或设备迁移验证。实际对话、迁移与设备交互由用户验收；未改版本号、提交、推送或发布。

## 2026-11-12 发布音乐笔友记忆与加载体验更新 1.0.46

普通版 1.0.46+59 与 OpenList 1.0.46-openlist.29+59 已完成正式构建及发布。本次公开更新说明包含音乐笔友记忆管理、主动回信、每日主信 / 后续短笺、推荐加载收信动画，以及首页播放入口尺寸和操作对齐。

普通版 Android 三 ABI、Windows 安装程序与便携包；OpenList arm64 APK、对应应用 / OpenList 源码及摘要共九个附件的远端大小与 SHA-256 全部一致，四份 Android 包正式签名一致，OpenList JNI 与上一版一致。两版本 Release 标题、正文、状态及更新清单原始 / 加速入口核对通过，普通版保持 Latest。仅提交推送清单：main c7f4f33 / b4b5e63，feature 319380a；其余本地改动保留。

交付文件复制到 `\\GENAS\share\sylphy_music_release\1.0.46-59`（特别版在 OpenList 子目录），逐文件长度与 SHA-256 一致。普通版产物 `build/releases/1.0.46-59/`，特别版 `build/releases/1.0.46-openlist.29-59/`。日志：普通版 `build/test_logs/release-1.0.46-build.log`，特别版 `build/test_logs/release-openlist-59-build.log` / `release-openlist-59-publish.log`；复制记录为普通版 `build/test_logs/release-59-share-copy.json`。未运行 analyze、测试、应用启动、真实模型请求或设备验收，实际功能与设备体验由用户确认。

## 2026-11-12 推荐加载收信动画

首页及每日精选共用新的 `RecommendationDeliveryBuilder`，以纸条邀约、翻找唱片、落笔写信、封装、乘风送达和拆信呈现加载。服务提供实际阶段通知，LLM 选曲 / 写信切换由真实请求边界触发；长等待保留轻柔动效与提示，不使用虚假百分比。生成完成后 UI 约 940ms 的送达 / 拆信过渡不阻塞服务，已有来信快速读取不强制播放整段动画；错误 / 空曲库直接显示原提示。换一批立即展示加载过程，过期 Future 不替换当前展示。Canvas 无新增资产或依赖，适配深浅色、减少动画、后台及路由不可见暂停；状态通过辅助功能播报。

普通版与 OpenList 同步，原文件备份 `.private/recommendation-delivery-before/`，Dart 已格式化。普通版 Android 三 ABI / Windows Release 及内部打包成功，OpenList Android arm64 Release 成功；内部包位于各工作区 `build/internal-review/`。七个交付文件已复制到 `\\GENAS\share\sylphy_music_release`，逐文件长度和 SHA-256 一致，附 `SHA256SUMS-letter-loading.txt`；复制记录见普通版 `build/test_logs/letter-loading-share-copy.json`。本轮未使用测试凭据，未运行 analyze、测试、应用启动或设备验收，动画节奏和视觉效果由用户确认。未修改版本号、提交、推送或发布。

## 2026-11-12 应用音乐笔友记忆 V15 补丁

按用户“应用”要求，将 `SylphyMusic-penpal-memory-v15-patch.zip` 应用到目标 main 工作区。14 个文件的补丁锚点与新增文件冲突预检通过；原文件备份在 `.private/penpal-memory-v15-before-20261112-180711/`。新增笔友人格、反思、来信及主动回复记忆和管理页面；写信阶段使用有界记忆上下文，每日首信与后续短笺区分，SQLite v14→v15 增量建表；清理来信同步清理关联记忆及回复。补充架构与文档索引，12 个 Dart 文件已格式化。

`tool/build_review.ps1` 成功：Android 三 ABI Release、Windows Release 编译完成，内部 APK / Windows ZIP 位于 `build/internal-review/`，打包脚本完成已跟踪文件及应用内容扫描。本轮未使用测试凭据，未运行 analyze、测试、应用启动、真实 LLM 或设备迁移验证；功能由用户验收。随后按用户追加要求同步到 OpenList 分支，保留其原有改动，OpenList Android arm64 Release 编译成功并独立命名打包。普通版三个 APK、Windows ZIP、说明 / 原摘要及 OpenList APK 共七个文件复制到 `\\GENAS\share\sylphy_music_release`，逐文件长度与 SHA-256 一致，并生成、复制 `SHA256SUMS-penpal-v15.txt`；复制记录为 `build/test_logs/penpal-v15-share-copy.json`。未提交、推送或发布。

## 2026-11-12 每日精选播放按钮尺寸与对齐

参考用户示意图，首页每日精选播放按钮圆形视觉尺寸由约 50 缩至 36，图标由 30 缩至 22，并保留 padded 点击区域。将“查看推荐”及箭头从左侧正文移至卡片底部，与右侧播放按钮共用一行并垂直居中；左右间隔和换行适配保留。推荐信内部导出 / 播放全部 / 更多及手势动效不变。两个工作区同步，备份 .private/daily-play-alignment-before/，Dart 已格式化。

普通版 Android 三 ABI / Windows 内部打包成功，OpenList Android arm64 Release 编译成功；各工作区日志 build/test_logs/daily-play-alignment-build.log。七个交付文件复制到 \\GENAS\share\sylphy_music_release，逐文件大小与 SHA-256 一致；摘要 SHA256SUMS-daily-play-alignment.txt，普通版复制记录 build/test_logs/daily-play-alignment-share-copy.json。未运行 analyze、测试、应用启动或设备验收，实际视觉效果由用户确认。本轮未更新版本号、提交、推送或发布。

## 2026-11-12 发布每日精选动效与卡片操作更新 1.0.45

按用户“推送更新”授权，普通版 1.0.45+58 与 OpenList 1.0.45-openlist.28+58 已完成正式构建发布。本轮包含首页 / 推荐信封面叠卡手势动效、首页卡片右下角播放入口、推荐信卡片内导出 / 播放全部 / 更多操作、精选菜单精简和默认悬浮迷你播放器。

普通版提供 Android 三 ABI、Windows 安装程序及便携 ZIP；OpenList 提供 arm64 APK、实际应用与对应 OpenList 源码及摘要。正式签名、Release 状态 / 标题 / 正文 / 附件大小及 SHA-256、普通与特别版原始 / 加速更新清单均核对通过，普通版保持 Latest。仅提交推送清单：main da934b2 / f6e3071，feature ff19c9c；保留其余工作区改动。

九个发布文件已复制到 \\GENAS\share\sylphy_music_release\1.0.45-58（特别版位于 OpenList 子目录），逐文件大小和 SHA-256 一致；普通版复制记录 build/test_logs/release-58-share-copy.json。构建 / 发布日志为普通版 build/test_logs/release-1.0.45-build.log、特别版 build/test_logs/release-openlist-58-build.log / release-openlist-58-publish.log。未运行 analyze、测试、应用启动或设备验收；手势、排版与播放交互由用户验收。

## 2026-11-12 推荐信卡片内操作与首页播放入口

根据用户反馈，将导出、播放全部和更多移回推荐信卡片尾部。操作区占满卡片内部可用宽度，“更多”保持靠右且仍只保留换一批 / 保存为本地歌单；窄屏导出与播放全部允许换行。首页每日精选播放按钮独立放到卡片右下角，避免与查看推荐文字挤在一起，保留封面跟随手势动效及每日精选悬浮播放器。

普通版与 OpenList 同步，修改前备份 .private/letter-card-actions-before/。Dart 已格式化，普通版 Android 三 ABI / Windows 内部打包和 OpenList Android arm64 Release 均完成；日志 build/test_logs/letter-card-actions-build.log。未启动应用、运行 analyze / 测试或设备验收，显示效果交由用户确认。用户随后授权推送更新，正式交付结果另记。

## 2026-11-12 每日精选动效与悬浮迷你播放器

每日精选共用封面叠卡增加轻微浮动、旋转和透视效果，首页与推荐信详情均可随触摸位置 / 鼠标移动产生位移，松手或移出后回正。使用被动指针监听保留点击与页面滚动；尊重系统减少动画、TickerMode 和应用前后台状态，封面组件不随每个动画帧重建。

每日精选尾部的“更多”固定到右侧，与下方歌曲菜单使用相同水平内边距对齐，只保留“换一批”和“保存为本地歌单”。导出和播放全部保留在左侧操作组，窄屏允许换行。迷你播放器未保存偏好时默认悬浮按钮，保留用户已明确保存的设置；每日精选页独立默认收起为悬浮播放器，可展开与收起，歌曲列表预留底部空间。

普通版与 OpenList 同步，修改前备份 .private/daily-motion-mini-before/，Dart 已格式化。普通版 Android 三 ABI / Windows Release 与内部打包成功，OpenList Android arm64 Release 编译成功；日志为各工作区 build/test_logs/daily-motion-mini-build.log。七个交付文件复制到 \\GENAS\share\sylphy_music_release，大小和 SHA-256 逐文件一致；摘要 SHA256SUMS-daily-motion-mini.txt，复制记录为普通版 build/test_logs/daily-motion-mini-share-copy.json。未运行测试、analyze、应用启动或设备验收，交互与视觉效果由用户验收。本轮未改版本号、提交、推送或发布。

## 2026-11-12 每日分时推荐与 LLM 可靠性 V14 发布

按用户“应用，推送更新”授权，审阅 SylphyMusic-daily-slots-llm-reliability-v14-patch.zip 后，两个版本均通过十一处文件锚点检查并应用。默认每日三个本地民用时段，推荐设置支持 1 / 2 / 3 / 4 / 6 次；启动及回到前台检查、同一时段复用，不后台定时唤醒或补发。手动换一批等待在途任务再生成独立轮次，不更改已建立播放队列。SQLite v13→v14 前向新增时段及实际 LLM 成功字段，根据旧信件 origin 恢复成功状态。

LLM 改为选曲 / 写信两阶段，后阶段仅接收选中的候选；等待预算可设 60 / 90 / 120 秒，默认 90。补充阶段连接 / 整体响应读取共用截止时间、跨阶段配置变更拒收，以及写信缺少有效理由 / 正文的失败诊断。完整成功才持久化星光状态，失败保留本地推荐。保留 System / User 自定义、启动刷新一言、统一导出配置及尾部播放 / 更多布局。原文件备份 .private/recommendation-llm-time-slots-v14-before/20261112-095135/，Dart 已格式化，补充 docs/DAILY_SLOTS_LLM_V14.md 与索引。

普通版 1.0.44+57 完成 Android 三 ABI / Windows 安装程序及便携 ZIP 正式构建发布，OpenList 1.0.44-openlist.27+57 完成 arm64 正式包、对应源码和摘要发布。正式签名、Release 状态 / 标题 / 正文 / 全部附件大小及 SHA-256、普通及特别版原始 / 加速更新清单均核对通过，普通版保持 Latest。只提交推送清单：main db663ad / e4bdbf8，feature 67f9f20。

九个发布文件已复制到 \\GENAS\share\sylphy_music_release\1.0.44-57（OpenList 独立子目录），文件大小及 SHA-256 均核对一致。日志：普通版 build/test_logs/release-1.0.44-build.log，特别版 release-openlist-57-build.log / release-openlist-57-publish.log；复制记录为普通版 build/test_logs/release-57-share-copy.json。未运行 analyze、测试、应用启动、真实 LLM 请求或设备迁移验收；实际时段边界、模型兼容性及设备效果由用户验收。

## 2026-11-12 导出统一入口与音乐信尾部操作

按用户要求将“导出设置 / 导出图片 / 分享图片”合并为单个“导出”按钮。每次点击读取上次偏好并打开配置弹窗，用户确认封面、推荐理由、主题和清晰度后保存到相册 / Pictures/SylphyMusic；取消不导出。弹窗可选“保存后分享”，默认关闭。配置确认和导出期间防止重复点击，捕获本轮信件内容，保存成功后才打开系统分享。

每日精选原顶部“播放全部”和“精选操作”菜单移到信件尾部，与导出按钮同一可换行操作组；保留菜单功能和曲目点击索引。“你的音乐 · 首数 · 日期”从卡片顶部移到正文与推荐理由之后。PNG 中数量及日期也移到品牌署名尾部，保留项目名和 Logo。历史信件复用相同单按钮导出流程。

普通版与 OpenList 同步，修改前备份 .private/letter-footer-actions-before/，Dart 已格式化。普通版 Android 三 ABI / Windows Release 与内部打包成功，OpenList Android arm64 Release 编译成功；日志 build/test_logs/letter-footer-actions-build.log。包已复制到 \\GENAS\share\sylphy_music_release，逐文件大小和 SHA-256 一致，摘要 SHA256SUMS-letter-footer-actions.txt；复制记录为普通版 build/test_logs/letter-footer-actions-share-copy.json。未运行测试、analyze、应用启动或设备验收；交互与图片效果由用户确认。本轮未改版本号、提交、推送或发布。

## 2026-11-12 发布每日一言与个人页更新 1.0.43

按用户“推更新”授权，普通版 1.0.43+56 与 OpenList 1.0.43-openlist.26+56 完成正式构建、签名核对、附件上传和发布。更新说明包含每日一言每次启动刷新一次、网络失败保留缓存，以及个人页分组 / 卡片 / 宽屏与字号适配。普通版提供 Android 三 ABI、Windows 安装版和便携 ZIP；OpenList 提供 arm64 APK、对应源码和摘要，JNI 与上一版一致。

两个 Release 状态、标题、正文、全部附件大小与 SHA-256、普通与特别版原始 / 加速清单均核对通过，普通版保持 Latest。仅提交推送清单：main c1422c4 / 5442e2f，feature 7c31cad，保留源码与本地文档改动。

九个发布文件已复制到 \\GENAS\share\sylphy_music_release\1.0.43-56，OpenList 放独立子目录，大小及 SHA-256 核对一致。产物位于普通版 build/releases/1.0.43-56/、OpenList build/releases/1.0.43-openlist.26-56/。构建 / 发布日志为普通版 build/test_logs/release-1.0.43-build.log 和特别版 release-openlist-56-build.log / release-openlist-56-publish.log；复制记录为普通版 build/test_logs/release-56-share-copy.json。未运行 analyze、测试、启动冒烟或设备验收。

## 2026-11-12 每次启动刷新每日一言与个人页排版优化

每日一言从按日成功缓存改为每个 ApiSettings 会话只尝试一次：启动先展示已缓存文本，再异步请求；同日重新启动也刷新，失败仍保留缓存且本次会话不反复重试。移除前台恢复时的检查调用，切页不触发网络请求；主动修改 API 地址仍可立即刷新并拒绝旧端点在途结果。

“我的”页面增加 1040dp 内容限宽和宽屏居中，保留音乐空间卡片；“我的音乐”四张统一样式卡片按可用宽度分两列 / 四列，增加图标底色、功能说明与箭头，按系统字号适配高度；“音乐管理”将缓存与存储、歌曲黑名单合并为带说明的工具卡片。手机保留播放器避让，桌面缩减底部留白。所有既有跳转保留。

普通版与 OpenList 同步，修改前备份 .private/startup-quote-personal-before/，Dart 已格式化。普通版 Android 三 ABI / Windows Release 与内部打包成功，OpenList Android arm64 Release 编译成功；各工作区日志 build/test_logs/startup-quote-personal-build.log。包已复制到 \\GENAS\share\sylphy_music_release，逐文件大小与 SHA-256 一致，生成 SHA256SUMS-startup-quote-personal.txt；复制记录为普通版 build/test_logs/startup-quote-personal-share-copy.json。未运行测试、analyze、应用启动或真实每日一言请求；页面与网络行为交用户验收。本轮未修改版本号、提交、推送或发布。

## 2026-11-12 来信布局导出 V13、个人页入口合并与 1.0.42 发布

按用户授权应用 SylphyMusic-letter-layout-export-v13-patch.zip，两个版本均通过全部锚点检查后写入。新增可选 LLM 信件标题、SQLite v12→v13 前向迁移，快照及私人存档保存标题、四张真实封面引用及歌曲数；旧信件正文保留。详情日期和数量纳入卡片，导出操作位于全文及推荐理由之后；导出支持封面叠卡、理由、跟随应用 / 浅色 / 深色主题以及 1080 / 1440 宽度，选项保存在 settings。应用与导出共用封面几何布局，继续保留图片底部日期 / 项目名 / Logo、Pictures 保存与系统分享。修复补丁 topMetaY 的 Dart const 编译错误，图像资源保留到绘制结束。

首页四个快捷卡片“最近播放、我的收藏、全部音乐、本地下载”整体移动至“我的”页面的音乐空间卡片下方，并合并移除原个人页重复列表入口。保留历史、收藏、曲库与下载的既有跳转功能；首页移除空置回调与卡片辅助代码。原补丁文件备份于 .private/letter-ui-before-20261112-023111/，导航文件备份于 .private/letter-v13-navigation-before/。保留 System / User 自定义及诊断日志，未新增或运行测试、analyze、应用启动或设备 / 实际数据库迁移验收。

Dart 已格式化。普通版 1.0.42+55 完成 Android 三 ABI、Windows 安装程序与便携 ZIP 正式构建和发布；OpenList 1.0.42-openlist.25+55 完成 arm64 正式包、对应源码及摘要发布。签名、全部发布附件大小与 SHA-256、标题 / 正文 / 状态，以及普通和特别版原始 / 加速清单均核对通过；普通版保持 Latest。只提交推送清单：main c9df2e8 / 5e84b37，feature 3faf1ce。

发布文件已复制到 \\GENAS\share\sylphy_music_release\1.0.42-55，特别版放 OpenList 子目录，九个文件长度与 SHA-256 核对一致。日志为普通版 build/test_logs/release-1.0.42-build.log、特别版 release-openlist-55-build.log / release-openlist-55-publish.log；复制记录为普通版 build/test_logs/release-55-share-copy.json。功能效果、PNG 布局和数据库升级由用户验收。

## 2026-11-12 今日音乐信图片分享与 1.0.41 发布

今日音乐信与历史存档新增“导出图片”“分享图片”，通过独立 Canvas / TextPainter 排版完整正文生成 PNG，底部显示信件日期、风灵音乐 · Sylphy Music 和现有 assets/icon.png Logo；不依赖可见滚动区域截图。默认保存到 Pictures/SylphyMusic：Windows 通过 SHGetKnownFolderPath 获取实际图片目录，Android 10+ 通过 MediaStore pending 写入 / 完成，旧 Android 按需申请仅 maxSdk 28 的写存储权限后保存并扫描相册。使用独立时间戳文件名，保存失败清理未完成文件，分享先保留本地图片再交由系统面板选择目标。Dart 已格式化，两版本同步；修改前文件在 .private/letter-image-before/。

按用户授权，普通版 1.0.41+54 完成 Android 三 ABI、Windows 安装程序 / 便携 ZIP 正式构建与发布；OpenList 1.0.41-openlist.24+54 完成 arm64 正式包、对应源码和摘要发布。Android 正式签名核对通过，OpenList JNI 保持上一版。两个 Release 状态 / 标题 / 正文 / 全部附件大小与 SHA-256、普通及 OpenList 的原始与加速清单均核对通过。仅提交推送版本清单：main c754114 / afb7202，feature c2160fe；普通版保持 Latest。

安装包已复制到 \\GENAS\share\sylphy_music_release\1.0.41-54，OpenList 文件位于其 OpenList 子目录，九个文件长度和 SHA-256 均核对一致。产物分别位于 build/releases/1.0.41-54/ 与 build/releases/1.0.41-openlist.24-54/。普通版日志 build/test_logs/release-1.0.41-build.log，OpenList 日志 release-openlist-54-build.log / release-openlist-54-publish.log，复制记录为普通版 build/test_logs/release-54-share-copy.json。未运行 analyze、测试、应用启动或设备验收；实际 PNG 排版、Pictures 保存、旧 Android 权限和系统分享由用户验收。

## 2026-11-12 应用音乐笔友与私人来信存档 V12

审阅 SylphyMusic-penpal-recommendations-v12-patch.zip 的脚本、文档和代码，两个版本均通过九处现有文件与两项新文件检查后应用。新增音乐笔友默认人设、160–320 字目标 / 最多 480 字的分段推荐信、可选缓存每日一言和实际匹配热度信号；关闭或失败时使用真实曲库名称生成本地信件。每日精选和诊断设置新增“每日推荐文案”入口，支持分页阅读、全文与逐曲理由、本地 / LLM 来源以及确认后单独清空。

SQLite v11→v12 前向迁移新增独立 recommendation_letters，旧非空导语归档；新信与推荐快照同事务保存，缓存阅读不新增，统计清理与快照淘汰保留信件。补充根据保留信件分配轮次，避免统计清空后重复轮次导致唯一约束冲突；本地曲名截断防止超长元数据扩张信件，分页与清空互斥、首次加载失败可重试。

本地适配保留用户上一轮明确要求的 System / User 双段“自定义 Prompt”，不采用补丁移除 System 编辑入口的行为。默认更新为音乐笔友；固定真实性、候选 ID、JSON 和字数约束继续由应用追加。诊断日志不包含信件、曲名、用户提示词或原始响应。修改前备份 .private/penpal-recommendations-before/，Dart 已格式化，架构 / LLM / 文档索引同步更新。

普通版 Android 三 ABI / Windows Release 与内部打包成功，OpenList Android arm64 Release 编译成功；日志均为 build/test_logs/penpal-recommendations-v12-build.log。普通版三个 APK、Windows ZIP、说明 / 摘要与独立命名的 OpenList APK 已复制到 \\GENAS\share\sylphy_music_release，长度和 SHA-256 核对通过，生成 SHA256SUMS-penpal-v12.txt；本地复制记录为普通版 build/test_logs/penpal-v12-share-copy.json。未运行测试、analyze、应用启动、真实 LLM 请求或实际数据库升级验证，设备效果交用户验收；未修改版本号、提交、推送或发布。

## 2026-11-12 自定义 Prompt 扩展 System 与共享目录交付

按用户要求将入口改为“自定义 Prompt”，支持分别编辑 System 推荐角色 / 选曲策略 / 文案风格与 User 个人偏好，每段最多 2000 字，支持留空或按钮恢复默认、输入校验提示。保留旧 User 偏好，新增 api_llm_system_prompt 使用默认内容；两段提示词及配置版本在同一事务保存，一次通知刷新。System 请求追加固定候选 ID、禁止编造和 JSON 输出约束；原解析、诊断脱敏与播放队列行为保留。普通版与 OpenList 同步，文档更新，修改前备份 .private/custom-prompts-before/。

Dart 已格式化，普通版 Android 三 ABI / Windows Release 与内部打包成功；OpenList Android arm64 Release 编译成功。构建日志 build/test_logs/custom-prompts-build.log。已按授权将普通版三个 APK、Windows ZIP、说明 / 原摘要以及独立命名的 OpenList arm64 APK 复制到 \\GENAS\share\sylphy_music_release，逐文件比对长度及 SHA-256，并生成 SHA256SUMS-custom-prompts.txt；复制记录位于普通版 build/test_logs/custom-prompts-share-copy.json。

未运行 analyze、测试、应用启动、设备验收或真实 LLM 请求；未修改版本号、提交、Git 推送或发布。

## 2026-11-12 应用每日精选封面叠卡与用户提示词补丁

审阅 SylphyMusic-recommendation-cards-user-prompt-patch.zip 的说明、安装脚本和组件后，普通版与 OpenList 均通过七处路径的锚点兼容检查并应用。首页每日精选与详情复用 RecommendationShowcase，展示最多四张真实曲目封面、精选导语及详情前三条推荐依据；详情头部纳入滚动列表，保持曲目点击索引。API 设置 → LLM 推荐新增自定义 User Prompt，支持最多 2000 字、恢复默认，保存于既有 settings 表并更新配置版本。固定系统约束、候选 JSON 和解析规则保留，提示词不进入诊断日志。保留既有 LLM 测试弹窗、推荐诊断及最近播放上限修正。

修改前文件由补丁保存于各工作区 .private/recommendation-showcase-before/。Dart 已格式化，补充文档索引与 LLM 说明。普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/recommendation-showcase-prompt-build.log。未运行测试、analyze、应用启动、设备验收或实际 LLM 请求，视觉与交互由用户确认；未修改版本号、提交、推送或发布。

## 2026-11-12 推荐与 LLM 响应诊断日志

按用户要求，将普通版与 OpenList 的推荐服务及 LLM 客户端接入现有 DiagnosticLogs，沿用默认关闭的开关、字段白名单、异步轮转及导出入口。新增推荐生成 / 缓存命中 / 空候选 / 本地选择 / LLM 应用 / 本地回退 / 完成 / 失败事件；LLM 记录请求序号与类型、模式、候选数、HTTP 状态、耗时、响应字节数、模型输出字符数、有效结果与推荐词数、非法 / 重复候选 ID 数、白名单结束原因及可用 Token 用量。失败记录固定阶段和原因码，可区分 HTTP 错误、超时、网络错误、结构 / JSON / 候选 ID 异常与配置变更。

只保存结构化摘要，服务地址、模型名、密钥、曲库元数据、原始响应、模型正文、异常文字和堆栈均不进入导出日志；详细响应仍在测试弹窗查看。保留原推荐回退及播放行为，诊断和 LLM 文档同步更新。修改前备份在各工作区 .private/recommendation-logging-before/。

Dart 已格式化，普通版 Android 三 ABI / Windows Release 与内部打包成功（build/internal-review/）；OpenList Android arm64 Release 编译成功（build/app/outputs/flutter-apk/app-arm64-v8a-release.apk）。各工作区构建日志 build/test_logs/recommendation-logging-build.log。未执行测试、analyze、设备检查或真实 LLM 请求，日志与功能由用户验收；未修改版本号、提交、推送或发布。

## 2026-11-11 LLM 测试详情弹窗与历史说明修正

普通版和 OpenList 的 LLM 连接测试改为立即打开结果弹窗，展示等待状态、成功 / 失败、HTTP 状态、耗时、具体异常阶段及信息、模型内容和服务响应正文（可选择复制）。读取非 200 正文帮助定位鉴权 / 限流 / 服务错误，区分响应结构、JSON 和候选 ID 错误。响应仍限制 128 KiB，已配置密钥及常见凭据字段脱敏；详情仅保留内存，不写入日志或快照。关闭弹窗后请求完成前仍禁止重复点击。自动推荐失败仍保留本地回退。

排查用户反馈的“最近 50 首”：保存、初始化和列表读取已经支持 1000 首，残留的是侧栏说明。现文案改为“最多保留最近听过的 1000 首歌曲”，并统一通过 ListeningHistory.maxEntries 控制保存、读取与说明。旧版丢弃的历史无法补回，后续不同歌曲继续累积至上限。

两工作区修改前文件保存在 .private/llm-test-dialog-before/。Dart 已格式化，普通版 Android 三 ABI / Windows Release 与内部打包成功（build/internal-review/）；OpenList Android arm64 Release 编译成功（build/app/outputs/flutter-apk/app-arm64-v8a-release.apk）。最终日志均为 build/test_logs/llm-dialog-history-build.log。未运行测试、analyze、应用启动或真实 LLM 请求；功能与设备效果由用户验收。本轮未修改版本号、提交、推送或发布。

## 2026-11-11 发布 1.0.40 与 OpenList .23

按用户“推送版本更新”授权，发布普通版 1.0.40+53（Android 三 ABI、Windows 安装版 / 便携版、摘要）与 OpenList 1.0.40-openlist.23+53（Android arm64、对应源码、摘要）。更新说明覆盖每日精选 / 专辑推荐、推荐设置、可选 LLM 增强、API 设置功能卡片和添加到歌单面板。两个版本重新构建并核对正式 Android 签名，OpenList JNI 与上一版一致。

两个 Release 的状态、标题、正文、全部附件大小与 SHA-256 均通过发布流程核对；main/version.json、两分支 version-openlist.json 及 feature/android-openlist-lite/version.json 的原始与加速入口均核对通过。普通版保持 Latest，OpenList 作为独立特别版。仅提交并推送清单：main a609ed6、7ad8aaa；feature 6960135。源码、版本号及本地进度改动保留在工作区，未额外提交。

产物：普通版 build/releases/1.0.40-53/；OpenList build/releases/1.0.40-openlist.23-53/。日志：普通版 build/test_logs/release-1.0.40-build.log；OpenList build/test_logs/release-openlist-53-build.log 和 release-openlist-53-publish.log。未运行 analyze、功能测试或设备验收。

## 2026-11-11 应用添加到歌单面板 V1

审阅 SylphyMusic-playlist-picker-V1-patch.zip 的安装脚本和源码后，普通版与 OpenList 均通过四处锚点兼容检查并应用；修改前备份保存于各工作区 .private/playlist-picker-v1-before/。新增共享 playlist_picker_sheet.dart，单曲和批量添加使用约 84% 高度的圆角底部面板，宽屏内容限宽 640dp，展示歌曲上下文、来源与同步状态；支持面板内新建本地歌单并添加、我的本地收藏快捷入口以及懒加载歌单列表。保留候选云歌单来源与只读限制、普通歌单重复项和原有同步路径，本地收藏新增项去重。Dart 已格式化，保留既有推荐及 API 设置卡片改动。

普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/playlist-picker-v1-build.log。未运行测试、analyze、应用启动或真实云歌单写入验证，页面与交互由用户验收；未修改版本号，未提交、推送或发布。

## 2026-11-11 API 设置按功能划分卡片

普通版与 OpenList 的 API 设置拆为“每日一言”“GitHub 加速”“在线歌词”“LLM 推荐”四个功能卡片，复用设置页分组标题、圆角卡片与组内分隔线。保留原有配置字段、开关、编辑、连接测试和确认逻辑。Dart 已格式化。

普通版 Android 三 ABI / Windows Release 编译及内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/api-settings-cards-build.log。未运行测试、analyze 或设备验收，页面效果由用户确认；未修改版本号、提交、推送或发布。

## 2026-11-11 应用 LLM 推荐增强 V1

按用户“应用”要求，审阅 SylphyMusic-LLM-recommendation-v1-patch.zip 安装脚本、客户端与迁移后，普通版和 OpenList 均通过 12 项预检查并直接应用。保留外观与个性化中的推荐设置入口、当前推荐系统、播放恢复及 OpenList 租约。已有文件备份在各自 .private/llm-recommendation-v1-before/。

新增默认关闭的 LlmRecommendationClient，在设置 → API 设置配置兼容 Chat Completions 端点、模型、辅助 / 主导模式和安全存储密钥，开启前提示候选元数据发送与可能的 API 费用。请求仅提供有界音乐元数据与有限统计，响应只按合法整数索引重排 / 选择，推荐词及导语以普通文本展示，不修改 TrackRef、音频、来源或已建立队列。限定 HTTPS / 本机 HTTP，拒绝嵌入凭据与重定向；密钥保存在 AuthVault，不写入数据库或推荐快照。失败保留本地推荐，配置版本参与每日快照缓存。

SQLite v10→v11 为快照新增 introduction 与 llm_tag，旧版本通过前向迁移保留数据。首页 / 每日精选显示导语与单条推荐词，推荐专辑详情可显示完整推荐理由。退出补充关闭在途 HTTP 客户端，由 RecommendationService.shutdown 等待任务结束后再关闭数据库。Dart 已格式化，架构、索引和 LLM 说明同步更新。

普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/llm-recommendation-v1-build.log。

未配置密钥、开启 LLM 或发起任何 LLM 接口请求；未新增或运行测试，未执行 analyze、应用启动、实际数据库迁移或设备验收；未修改版本号或更新清单，未提交、推送或发布。模型兼容性、实际迁移、推荐和页面效果仍由用户确认。

## 2026-11-11 推荐设置移入个性化分组

按用户要求，将普通版与 OpenList 的“推荐设置”入口从“音乐与存储”移至“外观与个性化”分组首项，设置功能保留。推荐文档同步新路径，Dart 已格式化。普通版 Android 三 ABI / Windows Release 与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/recommendation-settings-group-build.log。未运行测试、analyze 或设备验证，未修改版本号，未提交、推送或发布。

## 2026-11-11 设置页增加推荐设置入口

按用户要求，普通版与 OpenList 的“设置 → 音乐与存储”新增“推荐设置”入口，进入独立 RecommendationSettingsPage。提供带当前状态的个性化推荐、在线热度开关和清除推荐统计；读取在线热度失败可重试，操作期间禁用重复操作并显示进度。清除前确认操作后果，更改后重新生成每日精选与专辑推荐并 reload 刷新首页。每日精选原有菜单快捷操作保留，复用既有服务与数据库设置，不改变数据库结构。

已有设置、推荐说明及进度记录备份在各自 .private/recommendation-settings-before/。Dart 文件已格式化，推荐文档同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/recommendation-settings-build.log。

未新增或运行测试，未执行 analyze、启动或设备验收；未修改版本号或清单，未提交、推送或发布。设置操作与页面交互交由用户确认。

## 2026-11-11 应用推荐系统 V1 覆盖包

按用户“应用”要求，审阅 SylphyMusic-recommendation-v1-overlay.zip 的安装脚本和新增代码后，普通版与 OpenList 均通过 8 个修改文件 / 9 个新文件预检查并应用。保留此前播放恢复、诊断、歌词与 OpenList 播放租约等已有修改。已有文件备份在各自 .private/recommendation-v1-before/。

首页接入 24 首每日精选与最多 8 张独立来源作用域专辑推荐，提供详情、换一批、播放、保存本地歌单、隐藏歌曲及偏好开关。推荐使用 SQL 有界候选、来源与曲目身份，不跨来源替换音频或自动写云歌单；公开热榜只获取固定公共 ListenBrainz / Apple 榜单，不发送曲库或行为记录。最近播放由 50 个去重身份扩至 1000 个，并分批批量查询。SQLite v9→v10 新增收听会话、累计统计、快照、条目、反馈及索引，保留既有数据；会话明细保留 90 天，累计统计长期保存，移除来源清理相关数据。

集成时补齐个性化关闭后的统计监听退出清理；关闭统计时立即阻止新增观察，并在启动期间等待旧会话清理，避免数据库关闭后遗留工作。新增服务纳入 disposeAsync，先停止监听并等待统计和推荐任务再关闭数据库。Dart 完成格式化，架构 / 索引及推荐说明同步更新。

普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/recommendation-v1-build.log。

未新增或运行测试，未执行 analyze、启动、ADB、真实数据库迁移或设备验收，未实际请求公开热榜；未修改版本号或更新清单，未提交、推送或发布。推荐质量、迁移与页面交互效果仍由用户确认，编译成功不等于功能验证通过。

## 2026-11-11 应用快速 AO 恢复 V4 并发布 1.0.39+52 / 1.0.39-openlist.22+52

按用户“应用，推送更新”要求，将 SylphyMusic-Android-Cached-Early-AO-Recovery-V4.zip 内补丁直接应用到 main 与 feature/android-openlist-lite，两工作区检查通过。保留已有 V2 诊断、EOF 防护、V3 单曲循环基准、歌词翻译与 OpenList 播放租约；未重复前置补丁。已有文件备份在各自 .private/android-cached-early-ao-v4-before/，Dart 完成格式化，附带策略测试纳入但未执行，说明与架构 / 索引同步更新。

Android 复用已打开本地 / 完整缓存输出、此前暂停时，2 秒 / 3 秒双样本均满足播放中、非缓冲、非忙碌、未确认进度、位置差不超过 250ms 及进度停滞门限，且各代次仍有效、无并行恢复、本意图尚未 AO 重载，才提前进入既有有界恢复执行器。迟到样本不构成独立证据，日志开关不控制恢复策略；首次打开与代理流不走快速恢复，12 秒验证与一次同曲重开兜底保留。无 PCM 发声保证。

本次发布同时包含自 1.0.38 以来尚未发布的歌词行内译文、V2 诊断、EOF 错误竞争防护及 V3 回绕基准修正，标题、正文及清单均为面向用户的说明。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 与摘要六个附件发布成功并保持 Latest；OpenList Android arm64 独立预发布，附当前应用、OpenList 后端 / 前端源码与许可证及摘要三个附件。四份 APK 正式签名通过且证书一致，OpenList JNI 与上一版相同。

普通版 release.py 与特别版发布入口均输出 Release succeeded、退出码 0；Release 状态 / 标题 / 正文、全部附件大小 / SHA-256、四份更新清单原始 / 加速入口均匹配，特别版状态 complete。仅提交推送本轮清单：main/version.json 为 14fac69，main/version-openlist.json 为 51b381a；feature/android-openlist-lite/version.json 与 version-openlist.json 为 a44cbe8。源码、版本配置与其他已有修改未另行提交推送。

普通版产物 build/releases/1.0.39-52/，日志 build/test_logs/release-1.0.39.log；特别版产物 build/releases/1.0.39-openlist.22-52/，日志 build/test_logs/openlist-release-52-prepare.log 和 openlist-release-52-publish.log。未运行 analyze、测试、ADB、应用启动或设备矩阵验证；编译与发布成功不等于实际发声恢复已验证。

发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.39%2B52 及 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.39-openlist.22%2B52 。

## 2026-11-11 按文档应用单曲循环 / 后台稳定性 V3

按用户“按照文档应用补丁”要求处理 SylphyMusic-RepeatOne-Background-Stability-V3-Bundle.zip。main 与 feature/android-openlist-lite 已具备 V2 诊断和 EOF 竞争修复，因此遵循 README 只应用 03，未重复应用 01 / 02。恢复超时日志一处因现有 Dart 格式化上下文无法直接匹配，按补丁字段适配，其余代码直接应用；保留 OpenList 播放租约、缓存优先、歌词与其他已有修改。已有文件备份在各自 .private/repeatone-background-stability-v3-before/。

内部单曲循环 seek(0) 前重置旧曲尾看门狗基准，取消过期恢复检查；首个新位置到来前最多 5 秒过滤大于 4 秒的旧曲尾样本，记录新循环位置和原生命令成功 / 过期 / 失败状态。循环命令核对加载、播放意图与循环代次。Android 且开启诊断时增加 2 秒 / 3 秒纯采样，记录位置、位移、事件数、缓冲、焦点及来源，未确认时异步采集原生状态；不执行恢复，不缩短既有 12 秒检查阈值。暂停、跳转、加载、完成与关闭清理相应早期采样任务。原有 EOF 错误延迟继续保留。

Dart 文件已格式化，包内应用说明与分析纳入 docs/REPEATONE_BACKGROUND_STABILITY_V3.md 和对应 ANALYSIS 文档，架构与索引同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/repeatone-background-stability-v3-build.log。

未新增或运行测试，未执行 analyze、ADB、启动或设备矩阵验证，未独立复核附件引用的日志；未修改版本号或更新清单，未提交、推送或发布。单曲循环与后台恢复效果仍由用户在设备确认，诊断进度不等于 PCM 发声证据。

## 2026-11-11 应用单曲循环 EOF 错误竞争补丁

按用户“应用补丁”要求，将 SylphyMusic-Repeat-One-EOF-Error-Race-Fix.zip 内补丁直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 均通过。保留播放稳定性诊断 V2、缓存优先恢复、歌词行内翻译、OpenList 播放租约及其他已有修改。涉及的已有播放代码、架构、索引及进度文件备份在各自 .private/repeat-one-eof-error-race-before/。

播放请求有效且进度距已知曲尾约 2.5 秒内收到播放器错误时，暂缓 750 毫秒；同一加载代次收到有效完成事件则取消待处理错误并交给正常曲终流程，未收到完成且各代次仍有效则进入原有错误处理。暂停、跳转、新加载、关闭取消待处理回调；失败恢复在数据库查询与重试延迟后核对循环代次，避免旧重连任务在循环开始后重开曲尾。增加 end_error_deferred / ignored / superseded 诊断事件，不修改缓存、代理、Android 前台、AO 或通知策略。

Dart 文件已格式化，附带说明已纳入 docs/REPEAT_ONE_EOF_ERROR_RACE.md，架构与索引同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/repeat-one-eof-error-race-build.log。

未新增或运行测试，未执行 analyze、ADB、启动或设备验收，未独立复核附件引用的诊断日志；未修改版本号或更新清单，未提交、推送或发布。单曲循环曲尾实际效果交由用户确认。

## 2026-11-11 应用播放稳定性诊断 V2 补丁

按用户“应用补丁”要求，将 SylphyMusic-Playback-Stability-Diagnostics-V2.zip 内补丁直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 均通过。保留缓存优先恢复、歌词行内翻译、播放生命周期与 OpenList 租约等已有改动。涉及的已有文件和编译适配文件备份在各自 .private/playback-stability-diagnostics-v2-before/。

DiagnosticLogs 新增实例内递增序号与单调运行时间，白名单扩展播放意图 / 加载 / 导航 / 焦点代次、来源类别、实际恢复延迟及原生服务状态；轮转上限调整为 4×1 MiB。Android 快照通道注册到长期 FlutterEngine，并在原生服务冷启动时提供回退，按用户诊断开关异步尽力记录 FGS、WakeLock、电源、系统音乐活动与媒体会话锚点；Dart 最多等待 2 秒，失败只记类型，不改变恢复策略或阈值。原生 logcat 增加传输序号和状态变化日志，不包含媒体元数据。附带说明、索引与手动 ADB 双快照工具已纳入，原始采集默认放 .private/，本轮未执行。

首次 Android 编译因应用直接调用 AudioService 快照方法、无法解析 MediaBrowserServiceCompat 父类失败；两工作区 app 模块补充 androidx.media:media:1.7.0 显式依赖，与现有插件版本一致后重新编译成功。初次失败摘要记录于普通版 build/test_logs/playback-stability-diagnostics-v2-initial-failure-summary.log。Dart 文件已格式化，架构和本地应用说明同步更新。

普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/playback-stability-diagnostics-v2-build.log。getRunningServices 弃用警告未阻断构建。

未新增或运行测试，未运行 analyze、ADB、应用启动或设备验证；未修改版本号或更新清单，未提交、推送或发布。服务快照与媒体进度不等于 AudioTrack PCM 输出或实际发声证据，诊断效果由用户在设备确认。

## 2026-11-10 应用歌词行内翻译解析补丁

按用户“应用补丁”要求，将 sylphymusic-inline-translation.patch 直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 均通过，保留其他已有修改。涉及的已有歌词解析、两个测试文件和进度记录备份在各自 .private/inline-translation-before/。

LRC 解析识别 U+2009 / U+200A / U+202F 窄空格分隔：仅当分隔符附近的前后字母分别属于拉丁与中日韩字符范围时，将原文与已有译文拆成换行文本，沿用现有歌词译文字体样式，时间戳保持不变。普通空格、同文字范围的窄空格与示例混合语言作曲信息保留原状。不增加在线翻译请求。

附带解析与 Widget 测试已纳入并完成 Dart 格式化，未运行。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/inline-translation-build.log。

未运行 analyze、测试、ADB、启动或设备验证；未修改版本号或更新清单，未提交、推送或发布。实际歌词显示效果交由用户确认。

## 2026-11-10 发布 1.0.38+51 / 1.0.38-openlist.21+51

按用户“推送版本更新”要求发布两通道，包含缓存优先恢复：此前通过代理播放的远程歌曲在暂停期间完成完整缓存后，再次播放优先切换到缓存文件并保留当前位置；已在播放的会话不主动切换，暂停、导航与焦点变化使过期查询失效。发布标题、正文和清单说明均面向用户。

普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 及摘要六个附件发布成功并保持 Latest；OpenList Android arm64 独立预发布，附当前应用、OpenList 后端 / 前端源码与许可证及摘要三个附件。四份 APK 正式签名通过且证书一致，OpenList JNI 与上一版本一致。普通版 release.py 和特别版发布入口均输出 Release succeeded，退出码 0；Release 状态、标题、正文、全部附件大小 / SHA-256 及四份清单的原始 / 加速入口均匹配，特别版发布状态为 complete。

仅提交推送本轮更新清单：main/version.json 为 e55518b，main/version-openlist.json 为 c329faa；feature/android-openlist-lite/version.json 与 version-openlist.json 为 08887f6。源码、版本配置与其他已有修改保留本地，本轮未另行提交推送。

普通版产物 build/releases/1.0.38-51/，日志 build/test_logs/release-1.0.38.log；特别版产物 build/releases/1.0.38-openlist.21-51/，日志 build/test_logs/openlist-release-51-prepare.log 与 openlist-release-51-publish.log。未运行 analyze、测试、启动、ADB 或设备验收；发布成功不代表缓存切换和进度保持效果已通过设备验证。

发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.38%2B51 及 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.38-openlist.21%2B51 。

## 2026-11-10 应用缓存优先恢复补丁

按用户“应用补丁”要求，将 SylphyMusic-Cache-First-Resume(1).patch 直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 均通过。保留现有播放生命周期、焦点、AO / FGS v4、媒体会话及 OpenList 播放租约和其他已有修改。涉及的已有播放代码、架构和进度记录备份在各自 .private/cache-first-resume-before/。

暂停后的播放请求发现此前通过代理打开的远程歌曲已有完整缓存时，重新打开优先选择缓存文件；_loadCurrent 新增可选 resumePositionMs，在代理转缓存时传入实时位置，避免快速暂停 / 播放与异步保存竞争造成回退。正在请求播放的会话不主动切换。缓存查询失败继续既有恢复流程，查询后重新核对播放意图、导航、曲目与焦点代次；实际加载仍在缓存租约内重新查找完整文件，残片不视为可用缓存。

Dart 文件完成格式化，架构说明同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/cache-first-resume-build.log。

未新增或运行测试，未执行 analyze、ADB、启动或设备验证；未修改版本号或更新清单，未提交、推送或发布。缓存切换与位置保持效果仍由用户在设备确认。

## 2026-11-10 发布 1.0.37+50 / 1.0.37-openlist.20+50

按用户“推送版本更新”要求发布两通道，包含播放焦点重构、媒体会话状态投影、统一同曲恢复及 Android 14 AO / FGS v4：长暂停本地 / 缓存重开、实验性输出重载与实际进度复核、临时焦点保持、通知暂停 / 缓冲 / 失败状态、封面 URI 共享及前台观测延迟复核。发布标题、正文与清单说明面向用户，不宣称设备恢复效果已验证。

普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 及摘要六个附件发布成功并保持 Latest；OpenList Android arm64 独立预发布，附当前应用、OpenList 后端 / 前端源码与许可证及摘要三个附件。四份 APK 正式签名校验通过且证书一致，OpenList JNI 与上一版本一致。普通版 release.py 与特别版发布入口均输出 Release succeeded，退出码 0；Release 状态、标题、正文与全部附件大小 / SHA-256 匹配，正式及 OpenList 清单的原始 / 加速入口匹配，特别版发布状态为 complete。

仅提交推送本轮更新清单：main/version.json 为 fcccf71，main/version-openlist.json 为 6550d3e；feature/android-openlist-lite/version.json 与 version-openlist.json 为 f9f4fe7。本轮源码、版本配置与其他已有修改保留本地，不另行提交推送。

普通版产物 build/releases/1.0.37-50/，日志 build/test_logs/release-1.0.37.log；特别版产物 build/releases/1.0.37-openlist.20-50/，日志 build/test_logs/openlist-release-50-prepare.log 与 openlist-release-50-publish.log。未运行 analyze、测试、启动、ADB 或设备验收；编译与发布成功不代表设备后台恢复效果通过功能验证。

发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.37%2B50 及 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.37-openlist.20%2B50 。

## 2026-11-10 应用 Android 14 恢复 AO / FGS v4 补丁

按用户“应用”要求，将 SylphyMusic-Android14-Resume-AO-FGS-v4.patch 直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 均通过。保留前几轮播放生命周期整合、媒体会话投影、封面共享、焦点策略与 OpenList 播放租约及其他已有修改。涉及的已有文件备份在各自 .private/android14-resume-ao-fgs-v4-before/。

Android 初始化与原生播放器重建设置并回读 options/gapless-audio=no，其他平台保留 weak；Android 本地来源暂停达到 15 分钟或时钟回拨时显式恢复同曲重开，重开后的实际进度检查从完整缓存扩展至全部非代理媒体。前台服务请求后 350 毫秒初查若为非前台，延迟 1 秒再查一次，连续两次负面结果才撤销逻辑保留并释放唤醒锁；未知结果保持未知，旧代次检查失效，不持续轮询。

Dart 文件已格式化，架构及整合说明同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/android14-resume-ao-fgs-v4-build.log。getRunningServices 弃用警告未阻断构建。

未新增或运行测试，未执行 analyze、ADB、启动或设备验证；未修改版本号或更新清单，未提交、推送或发布。音频输出设置生效、长暂停恢复与前台复核效果仍由用户在设备确认。

## 2026-11-10 应用播放生命周期整合补丁

按用户“应用”要求，将 SylphyMusic-Integrated-Playback-Lifecycle-Bundle.zip 合并到 main 与 feature/android-openlist-lite。保留上一轮已应用的 MediaSessionProjection，剔除重复导入、配置、状态发布与已有文件部分后，两工作区增量补丁检查和应用成功；保留 OpenList 播放租约及其他已有修改。涉及的已有文件备份在各自 .private/integrated-playback-lifecycle-before/。

12 秒恢复检查与 45 秒看门狗统一进入有界输出恢复执行器：Android 本地 / 完整缓存先尝试一次实验性 ao-reload，再以真实进度验证；不支持或仍停滞则同曲重开一次，再失败主动暂停提示重试。代理仅在实际代理来源时检查 / 重启，强制重开后按 30 秒复核，不因输出停滞跳歌。原生前台状态区分请求提交与 OS 尽力观测，代次屏蔽旧观察，未观察到前台时撤销逻辑保留与唤醒锁。通知封面复制至专用 cache 目录，经只读 FileProvider 共享精确 URI；authority 改用 applicationId，Dart 从 PackageInfo 获取实际包名，避免普通版与 OpenList 并存冲突。

新增恢复策略与附带八项 Dart / JVM 状态测试、设计说明，完成 Dart 格式化并同步架构、通知文档与索引。普通版 Android 三 ABI / Windows Release 编译及内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/integrated-playback-lifecycle-build.log。编译出现 getRunningServices 弃用警告，未阻断构建；该 API 只作本应用服务的尽力观测。

未运行 analyze、测试、ADB、启动或设备验证，附件中的分支切换、实验和设备命令未执行；未修改版本号或更新清单，未提交、推送或发布。ao-reload 的实际 AudioTrack 重建、ROM 前台观察与后台恢复效果仍由用户在设备确认。

## 2026-11-09 应用媒体会话状态投影重构补丁

按用户“应用”要求，将 SylphyMusic-MediaSession-Redesign-Bundle.zip 中的补丁直接应用到 main 与 feature/android-openlist-lite，两工作区 git apply --check 通过。保留上一轮音频焦点策略、OpenList 播放租约及其他已有修改；已有播放代码与相关文档备份在各自 .private/media-session-redesign-before/。

新增纯状态映射 MediaSessionProjection，统一 idle、暂停、临时焦点保持、准备、缓冲、恢复、真实推进及失败的媒体会话输出。暂停优先于残留原生缓冲；无可靠进度或恢复期间速度为 0；最终错误且播放意图取消时提供通用失败提示与 Play；空队列移除控制动作。通知明确暂停后退出前台、允许撤销、封面 256×256 降采样及折叠按钮顺序。保留既有 MediaNotificationClock、原生服务与 V3 有界恢复，不增加播放器或 AudioTrack 重建路径。

附带十项状态映射测试及设计说明已纳入，Dart 文件完成格式化，架构正文、媒体通知设计与索引同步更新。普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/media-session-redesign-build.log。未运行 analyze、测试、ADB、启动或设备验证，附件建议不作为额外操作授权；未修改版本号或更新清单，未提交、推送或发布。编译成功不代表通知交互或 AudioTrack 恢复效果已通过设备验收。

## 2026-11-09 应用播放与音频焦点架构重构补丁

按用户“应用补丁”要求，将 SylphyMusic-Playback-Architecture-Focus-Refactor-Bundle.zip 同步合并至 main 与 feature/android-openlist-lite，保留其他已有修改。修正补丁四处重复上下文造成的无法直接应用，OpenList 另适配导入及播放租约上下文；引入 TransientFocusPolicy，统一临时失焦恢复资格、阻塞状态与最长 5 分钟前台保留，重复临时失焦不取消原恢复资格。真实进度恢复释放保留；手动暂停、永久失焦及超时撤销恢复资格。显式 play 在缓存 / 代理重开前申请焦点，原生打开与播放检查已知焦点阻塞，保留 V3 同曲有界重开。

补丁附带策略测试及设计说明已纳入，Dart 文件完成格式化，架构正文与文档索引同步更新。初始队列自动播放和直接切歌仍未统一经过焦点申请入口；长时间手动暂停后的实际恢复能力不因本补丁视为已验证。已有文件备份在各自 .private/playback-architecture-focus-before/。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/playback-architecture-focus-build.log。未执行附件中的测试、analyze、ADB 或设备验证建议，未启动应用；未修改版本号或更新清单，未提交、推送或发布。功能与设备效果交由用户确认。

## 2026-11-09 发布 1.0.36+49 / 1.0.36-openlist.19+49

按用户“推送版本更新”要求发布两通道，包含后台恢复 V3：完整缓存长暂停后重开、Android 本地 / 缓存实际进度检查及同曲一次主动重开、音频焦点与新操作取消保护、原生前台状态重申和恢复诊断。发布标题、正文与清单说明面向用户。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功并保持 Latest；OpenList Android arm64 独立预发布，附对应应用、OpenList 后端 / 前端源码与许可证。四份 APK 正式签名一致，OpenList JNI 未变。

普通版 release.py 与特别版发布入口均输出 Release succeeded，退出码 0；普通版六个附件、特别版三个附件的大小 / SHA-256、Release 状态 / 标题 / 正文，以及四份清单原始 / 加速入口全部匹配。特别版状态 build/releases/1.0.36-openlist.19-49/publish-state.json 为 complete。只提交推送清单：main/version.json 为 6915104，main/version-openlist.json 为 ca54ad3，特性分支 version.json / version-openlist.json 为 f8b13ce。源码、版本配置与其他已有修改保留本地。

普通版产物 build/releases/1.0.36-49/，日志 build/test_logs/release-1.0.36.log；特别版产物 build/releases/1.0.36-openlist.19-49/，日志 build/test_logs/openlist-release-49-*.log。未运行 analyze、测试、启动或设备验收；发布成功不代表设备后台恢复效果已通过功能验证。

## 2026-11-09 应用 Android 后台恢复 V3 补丁

按用户要求，将 SylphyMusic-Android-Background-Resume-V3.patch 直接应用到 main 与 feature/android-openlist-lite，保留其他已有修改，Dart 文件完成格式化。补丁涉及的已有文件备份在各自 .private/android-background-resume-v3-before/；同步补丁附带测试与说明文档、架构正文及文档索引。

完整缓存曲目长暂停后重新打开并保留保存位置；Android 本地 / 完整缓存的显式恢复播放增加 12 秒实际进度检查，同一播放意图最多重开同一首歌一次，再次无进度则暂停提示手动重试，不自动跳曲。进度、暂停、跳转、新加载与关闭会取消检查，并重新核对曲目、加载 / 导航代次、播放意图和音频焦点；代理流继续使用原 45 秒看门狗，本地 / 缓存恢复不再探测 HTTP 代理。原生媒体播放手势重新申明前台状态，被系统拒绝时清理过期标记并释放唤醒锁，增加不含 URL 或凭据的诊断。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/android-background-resume-v3-build.log。未运行补丁文档中的测试、ADB 操作，未运行 analyze、启动或设备验收；本轮未修改版本号或更新清单，未提交、推送或发布，实际后台恢复效果由用户在设备上确认。

## 2026-11-07 发布 1.0.35+48 / 1.0.35-openlist.18+48

按用户“发布版本更新”要求发布两通道，包含 Android 后台恢复 V2 与恢复诊断，普通版同时包含 Windows 桌面歌词操作区域静置自动淡出。发布标题、正文与清单说明面向用户，特别版未将 Windows 能力描述为 Android 更新。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功并保持 Latest；OpenList Android arm64 独立预发布，附对应应用、OpenList 后端 / 前端源码与许可证。四份 APK 正式签名一致，OpenList JNI 未变。

普通版 release.py 与特别版发布入口均输出 Release succeeded，退出码 0；普通版六个附件、特别版三个附件的大小 / SHA-256、Release 状态 / 标题 / 正文，以及四份清单原始 / 加速入口全部匹配。特别版状态 build/releases/1.0.35-openlist.18-48/publish-state.json 为 complete。只提交推送清单：main/version.json 为 98a8ee1，main/version-openlist.json 为 e7684ea，特性分支 version.json / version-openlist.json 为 c21d2dc。源码、版本配置与其他已有修改保留本地。

普通版产物 build/releases/1.0.35-48/，日志 build/test_logs/release-1.0.35.log；特别版产物 build/releases/1.0.35-openlist.18-48/，日志 build/test_logs/openlist-release-48-*.log。未运行 analyze、测试、启动或设备验收；发布成功不代表后台恢复与 Windows 歌词淡出已通过功能验证。

## 2026-11-07 Windows 桌面歌词操作区自动沉浸

按用户要求，Windows 桌面歌词背景面板与右侧关闭按钮在显示或操作后静置约 2.5 秒，再用 350 毫秒淡出至全透明，仅保留歌词；鼠标移动到歌词上、拖动、调整颜色或字号时恢复操作区。歌词内容更新不重置计时，静止鼠标产生的重绘消息也不延长倒计时；拖动期间保持操作区，松开后重新计时。隐藏与销毁停止计时器，完全淡出后不保留动画刷新计时器，关闭按钮隐藏时不响应隐藏按钮点击。两工作区同步原生实现与说明，修改前文件保存在各自 .private/windows-lyrics-auto-immerse-before/。

普通版 Windows Release 编译和内部打包成功，产物 build/internal-review/SylphyMusic-windows-release-internal.zip；日志 build/test_logs/windows-lyrics-auto-immerse-build.log 和 windows-lyrics-auto-immerse-package.log。仅改 Windows 原生代码，Android 包复用现有产物。未运行 analyze、测试、启动或设备验收，未修改版本号与清单，未提交、推送或发布；实际淡出和鼠标交互效果由用户确认。

## 2026-11-07 应用 Android 后台恢复 V2 补丁

按用户要求，将 SylphyMusic-Android-Background-Resume-V2.patch 合并到 main 与 feature/android-openlist-lite。原生 AudioService、ForegroundResumeState、附带 JVM / Dart 测试与说明文档直接应用；播放层与现有 V1 重叠处适配合并，复用暂停时间，保留票据临期刷新、原生命令入队超时保护、淡入期间新暂停保护和 OpenList 播放租约。修改前补丁涉及的已有文件保存在各自 .private/android-background-resume-v2-before/，其他已有修改保留。

媒体播放原生回调在等待 Dart / 数据库前尝试临时前台服务提升，20 秒内未确认播放则撤回。区分服务已启动与前台提升状态，已启动实例恢复时不重复启动；系统限制异常仅记录类型并保留后续重试机会，普通状态更新按 3 秒冷却。新增代理打开标记、播放请求处理阶段及真实进度恢复诊断；文档同步说明 V1 / V2 共存方式。未按补丁说明执行 JVM、Flutter 或 ADB 验证建议。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/android-background-resume-v2-build.log。未运行 analyze、测试、启动或设备验收，未修改版本号与更新清单，未提交、推送或发布；编译成功不代表受限设备的后台恢复已通过功能验证。

## 2026-11-07 发布 1.0.34+47 / 1.0.34-openlist.17+47

按用户“推送更新”要求发布两通道。普通版新增 Windows 桌面歌词，提供播放页更多及设置入口、置顶拖动浮窗、位置记忆、关闭、颜色字号和 DPI 适配；OpenList 特别版继续提供 Android 桌面歌词，发布说明未将 Windows 能力描述为 Android 新增能力。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功并保持 Latest；OpenList Android arm64 独立预发布，附对应应用、OpenList 后端 / 前端源码与许可证。四份 APK 正式签名一致，OpenList JNI 未变。

普通版 release.py 和特别版发布入口均输出 Release succeeded，退出码 0；普通版六个附件、特别版三个附件的大小 / SHA-256、Release 状态 / 标题 / 正文，以及四份清单原始 / 加速入口全部匹配。特别版状态 build/releases/1.0.34-openlist.17-47/publish-state.json 为 complete。只提交推送清单：main/version.json 为 6f6d022，main/version-openlist.json 为 92f955f，特性分支 version.json / version-openlist.json 为 1c575b3。源码、版本配置与其他已有修改保留本地。

普通版产物 build/releases/1.0.34-47/，日志 build/test_logs/release-1.0.34.log；特别版产物 build/releases/1.0.34-openlist.17-47/，日志 build/test_logs/openlist-release-47-*.log。未运行 analyze、测试、启动或设备验收；发布成功不代表 Windows 歌词实际显示与多显示器场景已通过功能验证。

## 2026-11-07 Windows 桌面歌词支持

按用户要求，为 Windows 增加桌面歌词。共享 DesktopLyrics 服务复用既有播放位置、歌词解析与加载、颜色和字号设置，Android 原生悬浮窗授权逻辑保留；旧 AndroidDesktopLyrics 名称提供兼容导出。设置页与播放页更多菜单均支持 Windows，更多菜单保留右侧开启勾选。

Windows Runner 新增 DesktopLyricsWindow：独立无所有者置顶分层窗口，不抢焦点、不显示任务栏按钮，主窗口最小化或隐藏到托盘时仍可显示；GDI+ 绘制半透明圆角背景与最多两行歌词，过长省略，支持拖动及右侧 × 关闭。关闭回调同步开关，位置存于 HKCU/Software/SylphyMusic/DesktopLyrics；按 DPI 缩放并在显示器或工作区变化时修正位置，提供中文字体缺失时的字体回退。窗口在 Flutter 引擎释放前销毁，共享服务在既有 disposeAsync 链中关闭。两工作区同步实现与使用说明；修改前文件位于各自 .private/windows-desktop-lyrics-before/。

普通版 Windows Release、Android 三 ABI 构建成功，内部打包成功，Windows 便携包 build/internal-review/SylphyMusic-windows-release-internal.zip；OpenList Android arm64 Release 构建成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。普通版编译日志 build/test_logs/windows-desktop-lyrics-build.log 和 windows-desktop-lyrics-package.log，最终打包日志 windows-desktop-lyrics-package-final.log；特别版日志 build/test_logs/windows-desktop-lyrics-android-build.log。首次原生编译的 GDI+ 重载错误已修复；打包期间保留旧服务兼容入口后重新打包成功。未运行 analyze、测试、启动或设备验收，未修改版本或清单，未提交、推送或发布；实际显示、拖动、多显示器和托盘场景由用户确认。

## 2026-11-07 发布 1.0.33+46 / 1.0.33-openlist.16+46

按用户“推送版本更新”要求发布两通道，包含播放页更多菜单的桌面歌词开关及右侧勾选状态、后台暂停后远程播放恢复改进、播放器长时间无响应提示和缓存容量说明调整。发布标题、正文与清单说明面向用户。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功并保持 Latest；OpenList Android arm64 独立预发布，附对应应用、OpenList 后端 / 前端源码与许可证。四份 APK 正式签名一致，OpenList JNI 未变。

普通版 release.py 与特别版发布入口均输出 Release succeeded，退出码 0；普通版六个附件、特别版三个附件的大小 / SHA-256、Release 状态 / 标题 / 正文，以及四份清单的原始 / 加速入口全部匹配。特别版状态 build/releases/1.0.33-openlist.16-46/publish-state.json 为 complete。只提交推送清单：main/version.json 为 3e0b133，main/version-openlist.json 为 e55a953，特性分支 version.json / version-openlist.json 为 95637e5。源码、版本配置与其他既有修改保留本地。

普通版产物 build/releases/1.0.33-46/，日志 build/test_logs/release-1.0.33.log；特别版产物 build/releases/1.0.33-openlist.16-46/，构建、打包与发布日志为 build/test_logs/openlist-release-46-*.log。未运行 analyze、测试、启动或设备验收；发布成功不代表后台恢复与桌面歌词已通过设备验证。

## 2026-11-07 播放页更多菜单增加桌面歌词开关

随后按用户要求，将“显示桌面歌词”的勾选标记移到菜单项右侧，保留勾选语义与原开关逻辑；普通版 Android 三 ABI / Windows Release 与内部打包、OpenList Android arm64 Release 重新编译成功。产物位置不变，日志 build/test_logs/player-lyrics-check-right-build.log。未运行测试或设备验收。

两工作区 PlayerQuickActions 的更多菜单增加 Android 专用“显示桌面歌词”勾选项，可开启或关闭并监听 Appearance 同步状态。复用 AndroidDesktopLyrics.setEnabled，未授权时进入系统悬浮窗授权页并提示返回后自动开启，失败显示重试提示；布局编辑预览继续不执行操作。修改前文件保存在各自 .private/player-desktop-lyrics-before/，保留其他已有修改。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-release.apk。日志为各工作区 build/test_logs/player-desktop-lyrics-build.log。未运行 analyze、测试、启动或设备验收，未修改版本或更新清单，未提交、推送或发布；授权与显示效果由用户在设备上确认。

## 2026-11-07 应用 Android 后台暂停恢复补丁

按用户要求，将 SylphyMusic-android-background-resume.patch 直接应用到 main 与 feature/android-openlist-lite，保留已有修改，受影响文件备份在各自 .private/android-background-resume-*/before/。远程代理媒体暂停达到 15 分钟、票据接近过期或时钟回拨时重新打开并恢复保存位置；本地文件与完整缓存继续直接恢复。原生命令入队等待上限 45 秒，超时任务失效并提示重启，不并发销毁仍在运行的原生调用。过期票据保留有限期限的分类元数据，增加不含票据的诊断。包含补丁附带测试文件及说明文档，格式化 Dart 并同步架构与文档索引。

普通版 Android 三 ABI / Windows Release 编译和内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-release.apk。各工作区日志 build/test_logs/android-background-resume-build.log。未运行 analyze、测试、启动或设备验收，未修改版本号或更新清单，未提交、推送或发布；编译成功不代表后台恢复功能已通过设备验证。

## 2026-11-04 发布 1.0.32+45 / 1.0.32-openlist.15+45

按用户「推送版本更新」要求发布两通道，包含音乐缓存管理界面重设计、歌曲 / 歌手 / 专辑 / 来源搜索与排序，以及 Android 媒体通知时钟和标准 MediaStyle 调整。Release 标题、正文和清单说明面向用户，不包含内部协作过程。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功并保持 Latest；OpenList Android arm64 独立预发布，附本轮应用及对应 OpenList 后端 / 前端源码和许可证。四份 APK 正式签名一致，OpenList JNI 未变。

普通版 release.py 输出 Release succeeded、退出码 0；特别版发布入口同样复用 release.py 的结果核对并输出成功、退出码 0。普通版六个附件、特别版三个附件的大小 / SHA-256、Release 状态 / 标题 / 正文，以及四份清单的原始 / 加速入口全部匹配；Latest 保持 v1.0.32+45。只提交推送清单：main/version.json 为 3f186bb、main/version-openlist.json 为 c0f965a，特性分支两份清单为 aa9f42a。源码与其他既有修改保留本地。

OpenList 最初两次创建请求连接中断，每次均读取远端确认没有草稿或标签，未推进清单；随后使用无自动写重试的替代 TLS 传输完成发布。状态 build/releases/1.0.32-openlist.15-45/publish-state.json 为 complete，日志 build/test_logs/openlist-release-45-publish-recovery.log；构建和源码打包日志为同目录 openlist-release-45-build.log、openlist-release-45-package.log。普通版产物 build/releases/1.0.32-45/，日志 build/test_logs/release-1.0.32.log；特别版产物 build/releases/1.0.32-openlist.15-45/。

未运行 analyze / Flutter 或 JVM 测试、真实服务器联调、启动或设备验收。编译与发布成功不代表界面、缓存搜索或媒体通知已通过设备验证，功能由用户确认。

## 2026-11-04 优化音乐缓存管理与搜索

两分支重设计「下载与缓存 → 管理音乐缓存」：空间概览卡与分类占用、搜索和来源筛选、最近使用 / 大小 / 名称排序、歌曲资源卡与展开明细、底部批量清理栏；支持歌曲 / 歌手 / 专辑 / 来源的多关键词搜索。搜索合并输入查询，加载时阻止操作旧结果，关键词和来源变化重置选择，保留全选 / 取消选择与清理确认。继续使用既有 clearCache 链路，保留共享封面、手动歌词和原始文件保护。

新增数据查询层 CacheCatalog，只读取缓存关联身份与匹配元数据，在 SQLite 内聚合、搜索、过滤和排序；使用连接内临时身份表，不依赖 JSON 扩展，不改变持久化结构或数据库版本。同步界面说明，修改前 UI 备份在各自 .private/cache-storage-redesign/。

普通版 Android 三 ABI / Windows Release 与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/cache-storage-redesign-build.log。未运行 analyze / 测试、启动或设备验收，实际显示与操作由用户确认。用户随后授权推送版本更新，发布结果另记。

## 2026-11-04 应用媒体通知重设计补丁

按用户要求，将 SylphyMusic-media-notification-redesign-package.zip 补丁应用于 main 与 feature/android-openlist-lite。main 直接应用；OpenList 仅适配暂停处的上下文，保留播放租约释放与所有已有修改。修改前受影响文件备份在各自 .private/media-notification-redesign/before/。

通知使用单调时间与原生位置样本确认真实推进，加载 / 暂停 / 切歌 / Seek / 进入缓冲时清除旧证据；系统媒体状态按语义变化、偏差或 20 秒校准发布，原生使用标准 MediaStyle 与独立通知刷新策略，缓冲如实报告 BUFFERING，同时按播放意图保留前台服务。Android 10 不再使用自定义白色操作按钮，改用平台默认着色。同步包内设计文档与附带测试文件、架构及文档索引，格式化 Dart 文件；未执行包内新建分支与测试建议。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/media-notification-redesign-build.log。未运行 analyze、Flutter / JVM 测试、启动或设备验收；未修改版本号或更新清单，未提交、推送或发布，通知实际行为由用户验收。

## 2026-11-04 发布 1.0.31+44 / 1.0.31-openlist.14+44

按用户“推送更新”要求发布两版，包含 Jellyfin / Plex 基础接入与 Logo、进度条触摸 / 拖动优化、播放可靠性、全屏封面实时模糊恢复和白色透明媒体通知图标。Release 与清单说明面向用户，不含开发过程描述。普通版 Android 三 ABI、Windows 安装 EXE / 便携 ZIP 发布成功，保持 Latest；OpenList Android arm64 独立预发布，附对应应用及 OpenList 后端 / 前端源码与许可证。四份 APK 正式签名一致，OpenList JNI 未变。

结果核对直接由发布脚本调用 release.py 内置函数完成，不使用独立 verify-release 脚本。普通版六个附件、特别版三个附件大小 / SHA-256 与 Release 状态 / 正文均匹配；八个原始 / 加速清单入口匹配，Latest 仍为普通版。两个发布命令均输出 Release succeeded、退出码 0。发布清单提交：main version.json aafe257，main version-openlist.json 3ad7d3d，特性分支两份清单 23f208f。期间主分支用户提交 a9c2a92 已保留，未覆盖或回退。

普通版产物 build/releases/1.0.31-44/，日志 build/test_logs/release-1.0.31.log；特别版产物在其 build/releases/1.0.31-openlist.14-44/，日志 build/test_logs/openlist-release-44-build.log、openlist-release-44-package.log、openlist-release-44-publish.log，publish-state.json 为 complete。未运行 analyze / 测试、真实服务器联调或设备验收。

## 2026-11-04 媒体通知使用白色透明 Logo

按用户要求，将 logo/white.png 原样替换到两分支 android/app/src/main/res/drawable-nodpi/ic_stat_sylphy.png。原图为 1280×1280 RGBA，背景透明、图形纯白；继续使用既有 drawable/ic_stat_sylphy 媒体通知配置和资源保留规则，不更改应用启动图标。修改前资源备份在各自 .private/notification-white-icon-before.png。

普通版 Android Release 三 ABI、OpenList Android arm64 Release 编译成功，APK 在各自 build/app/outputs/flutter-apk/，日志 build/test_logs/notification-white-icon-build.log。AAPT 资源表确认两个 arm64 APK 中保留专用通知图标。仅 Android 资源变更，未重建 Windows；未运行 analyze / 测试或设备验收，未提交、推送或发布。通知栏实际显示效果交由用户确认。

## 2026-11-04 应用 Jellyfin / Plex 基础接入补丁与 Logo

按用户要求，将 SylphyMusic-jellyfin-plex-basic.patch 应用于两分支，保留 OpenList 与其他已有修改。新增独立 Jellyfin / Plex 适配器、来源枚举 / 工厂 / 能力标记、连接表单与曲目信息名称；接入既有分页索引、代理、缓存及适配器关闭链路。Jellyfin 使用账号密码并读取结构化歌词；Plex 使用已有访问令牌，只接受同服务器相对媒体 / 封面地址。两者云歌单仅支持读取，使用本地收藏，不提供转码、PIN 授权或服务器歌单写入。枚举追加成员，数据库 v9 不变。

将用户 logo/source/jellyfin.png 和 plex.png 原样复制至各分支 assets/source/ 并接入品牌图标，APK 内素材与原文件逐字节一致。补充编辑连接的稳定身份提示条件，避免对 Jellyfin / Plex 显示不适用说明。合入补丁附带说明，更新 README 与架构文档。修改前源码备份在各自 .private/jellyfin-plex-before/。

普通版 Android 三 ABI / Windows Release 编译及内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/jellyfin-plex-build.log。未连接真实服务器、运行 analyze / 测试或设备验收，未修改版本或清单，未提交、推送或发布；协议连接及功能交由用户验收。

## 2026-11-04 应用播放可靠性补丁包

按用户要求，将 SylphyMusic-playback-reliability-package.zip 内的补丁合入两分支。main 直接应用，OpenList 适配专用导入和暂停时释放播放租约的上下文，保留所有既有来源租约与加载代次检查。补丁全部 51 个新增代码块均与合入结果匹配（忽略格式化差异）；包内 README 的测试与新建分支建议仅作为背景，未执行。修改前受影响源码备份在各自 .private/playback-reliability/before/。

新增 NativeCommandGate 与播放失败分类 / 历史辅助逻辑，统一原生传输命令串行入口、补强过期导航和加载保护；连续确认进度推进约 20 秒后恢复同曲重连预算，本地过期票据与远端认证失败分开处理，历史最多 300 项。来源删除通过带来源校验的停止入口操作输出。同步补丁附带的 playback_reliability_test.dart 并格式化，未运行测试。此前进度条触摸优化与全屏封面模糊恢复保留。同步架构说明。

普通版 Android 三 ABI / Windows Release 编译及内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/playback-reliability-build.log。未运行 analyze / 测试、设备验收、提交、推送或发布；未修改版本或发布清单，实际播放可靠性由用户验收。

## 2026-11-04 优化播放进度条触摸与拖动

按用户反馈，两分支共享 PlayerProgress 保留 2dp 轨道与 4dp 滑块，设置 48dp 高度的交互区域，在自定义布局高度受限时自适应收缩；支持整条点击和拖动。拖动期间使用本地进度与时间预览，松手后只执行一次 seek，完成前保留目标位置，避免每次移动都发起异步 seek。曲目、应用实例或预览模式变化时清除拖动状态，过期完成回调不会覆盖新拖动；编辑预览不调用播放器。歌词页及其他复用该组件的页面同步受益。

普通版 Android 三 ABI / Windows Release 编译与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/player-progress-touch-build.log。未运行 analyze / 测试或设备验证，未提交、推送或发布；操作手感由用户验收。

## 2026-11-04 恢复全屏封面实时模糊

按用户要求，两分支 lib/ui/player_visuals.dart 将 BlurredCoverBackdrop 替换回 ImageFiltered(ImageFilter.blur(sigmaX: 48, sigmaY: 48))，使用 CoverArt 全屏铺满；恢复后的文件与历史版本 3ba9e7f 一致。保留背景开关、透明度、500ms 切换动画、减少动画设置及深浅色遮罩。普通版 Android 三 ABI / Windows Release 与内部打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/app/outputs/flutter-apk/app-arm64-v8a-release.apk。各工作区日志 build/test_logs/fullscreen-cover-blur-build.log。未运行 analyze / 测试、设备验证、提交、推送或发布，保留其他已有修改。

## 2026-11-04 发布脚本直接报告结果

按用户要求，两分支 release.py 集成附件大小 / SHA-256、已发布 Release 状态 / 标题 / 正文及清单原始 / 加速入口核对，完成后直接输出 Release succeeded，失败沿用 Release failed 与非零退出码。只对清单读取有限重试；上传摘要不匹配时保留草稿，不自动重放远程写操作。--no-push 明确报告清单未推送。更新两分支 update.md，删除本轮单独的 .private/verify-release-43.py，已有历史核对日志保留。仅做 Python 语法与差异检查，未运行测试、重新构建应用或执行远程发布；改动保留本地。

## 2026-11-04 发布后台播放恢复更新：1.0.30+43 / 1.0.30-openlist.13+43

按用户“推送版本更新”的要求发布两通道，普通版为 `1.0.30+43`，OpenList 为 `1.0.30-openlist.13+43`。两版包含后台播放恢复补丁；特别版同时交付此前已在工作区的多选与桌面界面等改动。Release 标题、正文和 latest 更新说明面向用户，不含签名、编译、测试验收或合入过程描述。

普通版 Android 三 ABI / Windows Release、安装 EXE 和便携 ZIP 构建发布成功，保持 Latest；OpenList Android arm64 独立预发布，附对应应用 / OpenList 后端 / 前端源码及许可证。四份 APK 正式签名一致，OpenList JNI 与上一版一致。普通版六个附件、特别版三个附件大小与 GitHub SHA-256 均匹配本地，Release 正文与本地说明一致。

仅提交推送清单：main `version.json` 为 77d6416、`version-openlist.json` 为 5cb3e11；feature/android-openlist-lite 两份清单为 d9fb0ab。源码、版本配置和流程文档保留本地。普通版产物 `build/releases/1.0.30-43/`、日志 `build/test_logs/release-1.0.30.log`；特别版产物在其 `build/releases/1.0.30-openlist.13-43/`，日志 `build/test_logs/openlist-release-43-*.log`。统一发布 / 清单核对记录 `build/test_logs/release-43-verification.json`。未运行 analyze / 测试或设备验收。

## 2026-11-04 两分支应用后台播放恢复补丁

按用户要求，将 `SylphyMusic-background-playback-recovery.patch` 应用于 main，补齐两个分支：OpenList 工作区已含该补丁，核对两分支全部 28 个新增代码块均匹配（忽略格式化差异）。保留 OpenList 播放租约与租约操作后的加载代次检查。新增原生打开 / 引擎替换互斥、25 秒打开超时重建、50 秒加载 / 切歌卡住恢复，以及过期加载 / 导航 / 切换结果保护；零进度远程歌曲也可按原上限重连，不能安全恢复时停止重试并提示重启。同步架构说明，main 修改前源码位于 `.private/background-playback-recovery-before/playback.dart`。

main 执行 `tool/build_review.ps1` 成功，Android 三 ABI 与 Windows Release 编译及内部打包完成，产物 `build/internal-review/`，日志 `build/test_logs/background-playback-recovery-build.log`。OpenList Android arm64 Release 再次编译成功，产物在其 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`，日志 `build/test_logs/background-playback-recovery-rebuild.log`。保留已有改动，未修改版本与清单，未运行 analyze / 测试、设备验证、提交、推送或发布；实际后台恢复效果交由用户验收。

## 2026-11-01 应用通知进度计时补丁并发布：1.0.28+41 / 1.0.28-openlist.12+41

按用户提供的 SylphyMusic-notification-clock-fix.patch 合入两分支，保留已有改动。普通版补丁检查后直接应用；OpenList 保留专用 openlist_lite 导入，适配导入区上下文后按原改动合入并格式化。新增 notification_clock.dart，分离播放意图与通知时钟：只有原生播放、非打开 / 完成切换、已确认媒体位置推进且新鲜度小于 1500ms 时才发布实际速度，否则发布 0 冻结 Android 外推进度；Android 每 500ms 只在时钟状态变化时刷新。seek 前清除旧推进证据，异步前后分别发布位置锚点；两条退出路径均取消定时器。同步补丁附带测试源码，未运行测试。更新架构说明。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.28%2B41 ：Android Release 三 ABI、Windows Release、安装 EXE 与便携 ZIP 构建发布成功，保持 Latest。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.28-openlist.12%2B41 ：Android arm64 独立预发布，附包含本轮通知 helper、playback 和既有独立更新客户端的实际应用源码及对应 OpenList 后端 / 前端源码；JNI 未变。四份 APK 正式签名通过。

OpenList 首次上传发生 TLS EOF；检查远端原草稿确认无附件后，从该草稿恢复上传，未重复创建 Release。最终普通版六个附件、OpenList 三个附件大小 / SHA-256 及发布说明均与本地一致，八个原始 / 加速清单入口核对通过。仅提交推送清单：普通版 version.json 5deaea0、主分支 version-openlist.json a46b1e7，特性分支 version.json 与 version-openlist.json dec36a1。主分支开始时快进到用户远端清单提交 7f0627a，未覆盖该修改；其余源码和文档继续保留本地。

产物位于各自 build/releases/1.0.28-41/、build/releases/1.0.28-openlist.12-41/。普通版日志 build/test_logs/release-1.0.28.log；特别版 openlist-release-41-build.log、openlist-release-41-package.log、openlist-release-41-publish.log、openlist-release-41-resume.log，状态位于产物目录 publish-state.json。统一核对记录为主分支 build/test_logs/notification-clock-release-verification.json。未运行 analyze / 测试、设备安装或功能验收。


## 2026-11-01 同版本重发文案同步与 OpenList 独立更新接口

按用户在“版本不变”约束下的发布要求，更新现有普通版 1.0.27+40 与 OpenList 1.0.27-openlist.11+40 Release 附件，保留 Tag、版本号、构建号及原下载文件名。普通版重新构建 Android 三 ABI、Windows Release 并生成安装 EXE / 便携 ZIP；OpenList 使用上一轮当前源码已编译成功的 arm64 Release APK，重新生成包含新文案、app_updates 路由修正及 version-openlist.json 的实际源码包，复用对应未变的 OpenList 后端 / 前端源码。四份 APK 正式签名一致。

新附件先以临时文件名上传并逐份核对大小 / SHA-256，全部就绪后更换原附件并清理旧远端附件；此前发布包留在各自 .private/same-version-republish/before/。普通版六附件、OpenList 三附件最终大小 / 摘要均匹配本地，普通版保持 Latest，OpenList 保持独立预发布。

两分支仅提交并推送 version.json 与 version-openlist.json 的同版本说明：main c1467a5、feature/android-openlist-lite 44d7288。新旧 OpenList 清单内容一致；两通道原始 / 加速清单、两个分支 version-openlist.json 原始 / 加速入口均核对通过。源码及文档修改保留本地。由于版本与构建号不变，同版本安装用户需要手动下载覆盖安装，自动检查不会显示更高版本。

产物仍在各自 build/releases/1.0.27-40/ 与 build/releases/1.0.27-openlist.11-40/。普通版日志 build/test_logs/same-version-main-prepare.log、same-version-main-publish.log；OpenList 日志 same-version-openlist-package.log、same-version-openlist-publish.log。核对记录分别为 same-version-main-verification.json、same-version-openlist-verification.json；额外新接口核对位于普通版 same-version-openlist-endpoints.json。未运行 analyze / 测试、设备安装或性能复测。


## 2026-11-01 同步文案并新增 OpenList 更新接口（版本不变）

按用户要求，以普通版当前文案统一两个工作区的更新页提示与图标选择页；同步现有 UI 用例中的提示断言。新增两分支同内容的 version-openlist.json，latest 保持 1.0.27-openlist.11+40；普通版保持 1.0.27+40。仅提交推送新 JSON：main dffc388、feature/android-openlist-lite d16eb1e；现有 version.json、Release 附件和版本号未修改。

公开入口为 https://raw.githubusercontent.com/ymltsh/SylphyMusic/main/version-openlist.json ，默认加速入口加 https://hub.wgen.top/ 前缀。主分支原始 / 加速入口与特性分支原始副本已读取核对，均与当前 OpenList 清单一致。旧 feature/android-openlist-lite/version.json 保留兼容。

OpenList 客户端正式更新改读 main/version-openlist.json，测试入口仍使用特性分支 version-beta.json；正式检查仅接受 openlist.N 特别版，修正此前把 OpenList 清单当作测试版拒绝的问题，避免读取普通版附件。更新相关既有用例夹具和发布文档，记录后续特别版发布需维护新接口及旧接口。源码改动保留本地，未推送源码或替换已发布安装包。

普通版 Android 三 ABI / Windows Release 编译及本地验收打包成功，产物 build/internal-review/；OpenList Android arm64 Release 编译成功，产物 build/internal-review/SylphyMusic-openlist-1.0.27-openlist.11-40-arm64-v8a.apk。各工作区构建日志 build/test_logs/copy-openlist-endpoint-build.log，接口核对记录位于主分支 build/test_logs/openlist-endpoint-verification.json。未运行 analyze / 测试或设备安装。


## 2026-11-01 对齐版本并发布：普通版 1.0.27+40 / OpenList 1.0.27-openlist.11+40

按用户要求，以普通版为基准将两通道基础版本统一至 1.0.27、构建号统一为 40；OpenList 保留 .11 特别版标识、独立包名及更新通道。两版包含此前同步的封面取色后台化、迷你播放器预热和切歌旧配色清理。普通版同时携带当前工作区的更新检查提示与图标选择文案调整；未覆盖其他已有改动。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.27%2B40 ：Android 三 ABI、Windows Release、安装 EXE、便携 ZIP 构建发布成功，保持 GitHub Latest。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.27-openlist.11%2B40 ：仅 Android arm64，独立预发布，附本次实际应用源码与对应 OpenList 后端 / 前端源码及许可证；JNI 与上一版一致。四份 APK 正式签名匹配。

远端普通版六个附件、特别版三个附件大小及 SHA-256 均匹配本地；两通道原始 / 加速清单均返回新版本与 2026-11-01 日期、下载链接匹配。仅提交推送各自 version.json：main f0fbf9c、feature/android-openlist-lite b2bb03b；其余源码、版本配置与文档修改保留本地。未运行静态分析、测试、设备安装或性能复测。

普通版产物 build/releases/1.0.27-40/，日志 build/test_logs/release-1.0.27.log，核对 build/test_logs/aligned-main-release-verification.json。特别版产物 build/releases/1.0.27-openlist.11-40/，构建 / 打包 / 发布日志 build/test_logs/openlist-release-40-*.log，发布状态在产物目录 publish-state.json，核对 build/test_logs/aligned-openlist-release-verification.json。


## 2026-11-01 发布普通版封面取色性能优化：1.0.26+39

按用户授权发布刚合入主分支的封面取色后台化、迷你播放器预热与切歌旧配色清理。通过 release.py 重新构建普通 lib/main.dart 入口 Android Release 三 ABI、Windows Release、Inno 安装 EXE 与便携 ZIP；三份 APK 的正式签名匹配既有证书。发布页 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.26%2B39 ，保持普通版 Latest。

GitHub 六份附件（含摘要清单）的大小及 SHA-256 均与本地一致；原始 / 加速 version.json 均返回 1.0.26+39、日期 2026-11-01，下载链接匹配。仅提交并推送 version.json：f4cef1d；源码、依赖与文档修改继续保留本地。OpenList 本轮未更新。未运行 analyze / 测试、设备安装或补丁后性能复测。

产物 build/releases/1.0.26-39/；构建发布日志 build/test_logs/release-1.0.26.log；远端核对 build/test_logs/cover-palette-release-verification.json。


## 2026-11-01 应用主分支封面取色后台化补丁

按用户提供的补丁.zip，将其中封面取色性能优化补丁应用于 main，补丁检查通过后直接合入，保留已有进度记录。cover_palette 改为 UI isolate 小图解码 / 像素读取，通过 TransferableTypedData 交给后台 isolate 执行 Celebi 量化、Fidelity 方案与 11 个颜色角色计算；保留按文件版本与亮度区分的 12 项 Future 缓存及失败回退。迷你播放器首帧后预热封面和调色板，补齐窄屏预热；全屏页路由动画结束后应用配色，切歌 / 亮度变化时清除旧 FutureBuilder 结果。material_color_utilities 0.13.0 从间接依赖改为直接依赖，未升级其他依赖。同步架构说明。

已执行 dart format、锁文件约束的 pub get 与 git diff --check。通过 tool/build_review.ps1 完成普通 lib/main.dart 入口 Android Release 三 ABI、Windows Release 编译及本地验收打包，日志 build/test_logs/cover-palette-worker-build.log。产物目录 build/internal-review/：三 ABI APK 和保留运行依赖的 Windows ZIP。版本保持 1.0.25+38；未安装、未运行 analyze / 测试或性能复测，性能改善尚待设备验证。本轮仅修改主分支，OpenList 工作区保持原样；未提交、推送或发布。


## 2026-11-01 发布歌单整单入队、底栏阴影及音乐库对齐：普通版 1.0.25+38 / OpenList 1.0.14-openlist.10+36

歌单卡片与详情页的共享「更多」菜单新增「添加到播放队列」。控制器读取本机歌单条目，播放服务一次性追加全部 TrackRef，保留重复歌曲；不更换当前曲目、进度、模式或播放状态。空队列仅准备首曲不自动播放，空歌单显示提示；不写云端歌单。底部导航栏顶部增加 6dp 渐隐阴影。按用户中途补充，音乐库歌曲更多、定位 / 排序行、筛选栏视图切换和顶部设置统一 48dp 占位、右侧 16dp 留白，使图标中心对齐；中止尚在本地构建的发布流程后，将三项改动共同重建发布。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.25%2B38 ：三 ABI Android、Windows Release、安装 EXE 与便携 ZIP 编译打包成功。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.10%2B36 ：Android arm64 独立预发布，附实际应用源码和对应 OpenList 后端 / 前端源码及许可证；JNI 与上一版一致。四份 APK 正式签名匹配，通知图标资源保留。

远端普通版 6 个附件、特别版 3 个附件大小及 SHA-256 均匹配本地，两个通道原始 / 加速清单均返回新版本，日期均为 2026-11-01。普通版保持 Latest。本轮仅提交推送 version.json：main f863b8d，feature/android-openlist-lite 7d403d0；核对过程中保留了主分支另行产生的本地源码提交 3ba9e7f，未额外推送源码。未运行静态分析、功能测试或设备验收。

产物目录：各自 build/releases/1.0.25-38/ 与 build/releases/1.0.14-openlist.10-36/。普通版日志 build/test_logs/release-1.0.25.log，远端核对 build/test_logs/playlist-queue-alignment-release-verification.log；特别版状态 build/releases/1.0.14-openlist.10-36/publish-state.json。

## 2026-11-01 发布播放器 UI v2 补丁：普通版 1.0.24+37 / OpenList 1.0.14-openlist.9+35

应用 sylphy-player-ui-v2.patch 到两个分支。补丁为无上下文格式，采用逐段唯一 / 位置匹配合入并修正设置页一处原有缩进差异，原文件备份在 .private/player-ui-v2-originals/。新增 PlayingSongTile 与动态均衡器，覆盖首页、音乐库、歌单歌曲和队列播放标识；增加空闲封面预热，入场动画期间延后大图模糊。播放器外观设置增加独立编辑入口并重新分组，无当前歌曲也可编辑。布局元素格式升级 v3，快捷操作区可隐藏、删除及重新添加，新保存不再补回；旧 v1/v2 仍迁移。设置容器版本及数据库结构不变，架构 / 编辑器说明同步更新。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.24%2B37 ：三 ABI Android、Windows Release、安装 EXE 与便携 ZIP 构建打包成功。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.9%2B35 ：仅 Android arm64 独立预发布，附本轮实际应用源码以及对应 OpenList 后端 / 前端源码和许可证；JNI 与上一版一致。四份 APK 正式签名匹配，通知图标资源压缩后保留。

远端普通版 6 个附件、特别版 3 个附件的大小及 SHA-256 均匹配本地；两通道原始和加速清单均返回新版本，日期均为 2026-11-01。普通版保持 Latest。只提交推送 version.json：main a9ae98d、feature/android-openlist-lite 8460761；其他源码改动保留本地。本轮未运行静态分析、测试、性能测量或设备验收。

产物：各自 build/releases/1.0.24-37/、build/releases/1.0.14-openlist.9-35/；普通版日志 build/test_logs/release-1.0.24.log，远端核对 build/test_logs/player-ui-v2-release-verification.log；特别版状态 build/releases/1.0.14-openlist.9-35/publish-state.json。

## 2026-11-01 发布独立快捷操作组件及淡入淡出：普通版 1.0.23+36 / OpenList 1.0.14-openlist.8+34

应用 SylphyMusic-layout-independent-quick-actions.patch 到两个分支，快捷操作区成为独立的 PlayerPart.quickActions 组件，支持移动、缩放、锁定以及手机 / 宽屏坐标保存；不再跟随进度条，旧 v1/v2 布局读取时补充独立元素，保留旧内存布局回退入口。快捷组件不可隐藏 / 删除，组件上限 33。补丁附带测试源码同步应用并格式化，但未运行测试。同步更新架构说明。此次也发布此前已应用但未发布的暂停 / 切歌淡出、播放 / 恢复淡入与串行音量写入补丁。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.23%2B36 ：三 ABI Android、Windows Release、安装 EXE 和便携 ZIP 编译打包成功。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.8%2B34 ：Android arm64 独立预发布，附本轮实际应用及对应后端 / 前端源码、许可证；JNI 与上一版一致。四份 APK 正式签名匹配，通知图标在压缩后保留。

远端普通版 6 个附件、特别版 3 个附件大小及 SHA-256 全部匹配本地；两分支原始 / 加速清单均返回新版本，日期均为 2026-11-01；普通版保持 Latest。仅提交推送 version.json：main d2aa573、feature/android-openlist-lite 8b2fa3b；源码改动保留本地。未运行静态分析、功能测试、试听或设备验收。

产物目录：各自 build/releases/1.0.23-36/ 与 build/releases/1.0.14-openlist.8-34/。普通版构建发布日志 build/test_logs/release-1.0.23.log，远端核对 build/test_logs/quick-actions-release-verification.log；特别版状态 build/releases/1.0.14-openlist.8-34/publish-state.json。

## 2026-11-01 应用播放防爆音淡入淡出补丁

应用 SylphyMusic-playback-pop-fade.patch 到两个分支，保留已有修改。播放增益独立于保存音量与音频焦点压低音量；原生音量写入串行化。暂停 / 替换媒体前进行 48 ms 淡出，播放 / 恢复进行 64 ms 淡入，每步 8 ms；通过增益代次取消过期淡入淡出，toggle 使用播放意图，清空与退出同步终止旧增益操作。已执行 dart format 与差异检查。

普通版三 ABI Android Release、OpenList arm64 Android Release，以及两个分支的 Windows Release 均编译成功。APK 位于各自 build/app/outputs/flutter-apk/，Windows 位于 build/windows/x64/runner/Release/。本轮未运行静态分析、测试、试听或设备验收，未提交、推送或发布；实际爆音改善效果由用户确认。

## 2026-11-01 发布透明通知 Logo 更新：普通版 1.0.22+35 / OpenList 1.0.14-openlist.7+33

按用户授权发布媒体通知专用透明 Logo 及旧启动器图标配置兼容处理。普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.22%2B35 ：Android 三 ABI、Windows Release、安装 EXE 与便携 ZIP 构建打包成功。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.7%2B33 ：Android arm64 独立预发布，附实际应用源码及对应 OpenList 后端 / 前端源码与许可证；JNI 与上一版一致。四份发布 APK 均通过正式签名校验，AAPT 确认 drawable/ic_stat_sylphy 在资源压缩后保留。

远端普通版 6 个附件、特别版 3 个附件大小与 SHA-256 均匹配本地，原始及加速清单均返回新版本，日期均为 2026-11-01。普通版保持 Latest。仅提交推送 version.json：main 8919243，feature/android-openlist-lite fc32cc7；源码工作区改动保留本地。未运行静态分析、功能测试或设备验收。

产物：各自 build/releases/1.0.22-35/ 与 build/releases/1.0.14-openlist.7-33/。普通版日志 build/test_logs/release-1.0.22.log，远端核对记录 build/test_logs/notification-icon-release-verification.log；特别版状态 build/releases/1.0.14-openlist.7-33/publish-state.json。

## 2026-11-01 媒体通知使用独立透明 Logo

按用户提供的 logo/about.png 原样复制为 Android drawable-nodpi/ic_stat_sylphy.png，保留透明通道；媒体服务明确使用 drawable/ic_stat_sylphy。原生默认值同步更新，并将已保存的 mipmap/ic_launcher 配置迁移到专用图标，覆盖 Dart 连接前的恢复场景。添加 raw/keep.xml 避免资源压缩移除动态引用的图标。Android 按系统规则显示通知小图标的单色轮廓。两个分支均同步，普通版三 ABI、OpenList arm64 Release 编译成功，AAPT 资源表确认全部 APK 中保留专用图标。未运行测试或设备验收，未提交、推送或发布；产物位于各自 build/app/outputs/flutter-apk/。

## 2026-11-01 发布 Android 媒体恢复修复：普通版 1.0.21+34 / OpenList 1.0.14-openlist.6+32

应用用户提供的 SylphyMusic-android-media-resume-fix.patch 到两个分支：引擎连接 / 销毁时重置就绪状态，连接正确处理器后分发待处理媒体命令；提供 recent 根与当前媒体项查询、当前恢复项播放入口，拒绝过期或其他媒体标识，保留已恢复队列。原生诊断仅记录控制方法、就绪状态与按键码，不记录歌曲身份、地址或凭据。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.21%2B34 ：三 ABI Android、Windows Release、安装 EXE 与便携 ZIP 编译打包成功，三份 APK 正式签名校验通过。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.6%2B32 ：仅 Android arm64，正式签名校验通过，独立预发布；附实际应用及对应 OpenList 后端 / 前端源码与许可证，JNI 与上一版一致。

远端普通版 6 个附件、特别版 3 个附件的大小和 SHA-256 均匹配本地产物。普通版保持 Latest；两个通道的原始及加速接口均返回新版本。仅提交推送 version.json：main 7054495，特别版 d11c7e8，随后以 fed33aa 修正特别版清单日期；GitHub 仓库日期确认为 2026-11-01，原始 / 加速地址的日期缓存可能延迟刷新。源码工作区改动继续保留本地。未运行静态分析、功能测试或设备验收，实际系统媒体恢复由用户确认。

产物目录：各自 build/releases/1.0.21-34/ 与 build/releases/1.0.14-openlist.6-32/。普通版发布日志 build/test_logs/release-1.0.21.log，特别版状态 build/releases/1.0.14-openlist.6-32/publish-state.json。

## 2026-10-31 发布播放通知与歌单界面更新：普通版 1.0.20+33 / OpenList 1.0.14-openlist.5+31

按用户授权发布两个通道，包含连续快速切歌的通知指令串行处理、播放状态与暂停意图保护，音乐库和队列的歌曲定位 / 可拖动滚动条 / 封面，定位与排序按钮等距，以及歌单卡片长按排序。歌单显示顺序只保存在本机，不改歌曲顺序或云端数据。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.20%2B33 ：Android 三 ABI、Windows Release、安装 EXE 与便携 ZIP 构建打包成功；三份 APK 正式签名匹配。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.5%2B31 ：仅 Android arm64，正式签名匹配，独立预发布；附本轮实际应用源码与对应后端 / 前端源码及许可证。OpenList JNI 与上一版摘要一致，沿用对应后端 / 前端源码并更新应用源码快照。

远端普通版 6 个附件、特别版 3 个附件的大小及 SHA-256 均与本地一致；原始与加速更新清单均返回新版本。普通版保持 GitHub Latest，特别版未替换它。只提交推送 version.json：main `334915d`、feature/android-openlist-lite `0a82d09`；其他源码改动保留本地。本轮未运行静态分析、测试或设备验收。

产物位于各自工作区 build/releases/1.0.20-33/ 和 build/releases/1.0.14-openlist.5-31/；普通版日志 build/test_logs/release-1.0.20.log，特别版状态 build/releases/1.0.14-openlist.5-31/publish-state.json。

## 2026-10-31 发布统一缓存更新：普通版 1.0.19+32 与 OpenList 1.0.14-openlist.4+30

按用户授权发布两个通道，并将清理旧缓存提醒置于发布页与应用更新说明首条：升级后到「设置 → 下载与缓存 → 清理所有缓存资源」，再重新缓存歌曲 / 歌单；旧缓存不自动转换或回填关联，手动导入歌词与原始音乐保留。未新增旧缓存关联兼容层。

普通版 https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.19%2B32 ：Android 三 ABI、Windows Release、安装程序和便携 ZIP 构建成功，三份 APK 正式签名校验通过。OpenList https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.4%2B30 ：独立预发布，仅 Android arm64-v8a，正式签名匹配、包内 ABI 确认；附本轮应用源码及对应 OpenList 后端 / 前端源码快照和摘要。后端 JNI 与上一版二进制摘要一致，对应源码沿用固定版本；本轮 Dart / Flutter 改动及测试配置纳入新快照。

仅版本清单提交并推送：main `1149a2a`，OpenList `d53ccfe`，两个提交都仅包含 version.json，源码修改继续保留本地。远端普通版 6 个附件、OpenList 3 个附件大小与 SHA-256 均与本地一致。两个分支的原始与加速清单均返回新版本；GitHub 普通版 Latest 确认保持为 v1.0.19+32，OpenList 专版未替换它。

产物分别位于普通版工作区 `build/releases/1.0.19-32/` 和 OpenList 工作区 `build/releases/1.0.14-openlist.4-30/`。日志：普通版 `build/test_logs/release-1.0.19.log`、`build/test_logs/dual-cache-release-verification.log`；OpenList `build/test_logs/openlist-release-30-build.log`、`build/test_logs/openlist-release-30-publish.log`。发布时重建新版本，沿用本轮已完成的全量与原生离线验证，未重复运行测试或实机验收。Windows 未代码签名。


## 2026-10-31 main 同步统一缓存补丁与可靠性修复

按用户追问，将 OpenList 工作区本轮统一音频 / 封面 / 歌词缓存改动及通用验证修复同步到现有 main 工作区。按改动块合入，保留 main 先前未提交的图标、来源、WebDAV、界面、版本与平台修改。main 保持普通版 `1.0.18+31` 和普通下载入口；未引入 OpenList 服务、租约、设置或专版下载链接。同步数据库 v9 前向迁移、共用配额 / LRU、资源关联与缓存空间页、任务可选资源读取及取消保护，以及共享文件、租约延迟删除和迟到写入边界。

同步旧测试约定修复、Windows 原生测试 PID 指针文件隔离与回归测试，并收敛通用静态分析提示。CacheJobs、MediaAssetStore、UnifiedCacheQuota、AppDb 及核心缓存回归文件与已验证的 OpenList 版本内容一致；播放 / 应用装配 / 下载仍保留普通版和 OpenList 的来源协议差异。

main 独立验证：

- `flutter analyze --no-pub`：**No issues found**，退出码 0；`build/test_logs/unified-main-analyze.log`。
- 首轮发现本工作区缺少 Windows Debug libmpv，原生用例按既有规则跳过；随后实际构建 Debug 原生应用，再完整重跑两次。最终每次 **258 项通过、5 项真实服务器条件跳过、0 失败、0 未完成**，退出码均 0；`build/test_logs/unified-main-full.log`、`build/test_logs/unified-main-full-repeat.log`。相对 OpenList 的 260 项少两项专版设置测试，通用原生播放、歌词和缓存 UI 用例均实际执行。
- Windows 原生 `integration_test/media_assets_test.dart` **1 项通过**：模拟服务关闭后重建应用与 SQLite，离线封面读取 / 解码 / 显示和歌词保持有效。TEMP / TMP 与数据根目录使用本轮项目内独立目录；`build/test_logs/unified-main-native.log`。
- 最终普通 `lib/main.dart` 入口 Android Release 三 ABI（arm64-v8a / armeabi-v7a / x86_64）与 Windows Release 均编译成功，保持 `1.0.18+31`；日志 `build/test_logs/unified-main-android-build.log`、`build/test_logs/unified-main-windows-build.log`。APK 位于 `build/app/outputs/flutter-apk/`，Windows 完整运行目录为 `build/windows/x64/runner/Release/`。
- `git diff --check` 无空白错误。

未使用真实服务器凭据，未执行远程写入、提交、推送或发布。OpenList 工作区及其已验证改动保留。


## 2026-10-30 缓存任务取消 / 移除补丁与双通道更新

将 `SylphyMusic-cache-job-cancel-remove.patch` 同时应用到 main 和 `feature/android-openlist-lite`。CacheJobs 按任务登记 TransferToken，在最后数据库状态检查前建立取消所有权；取消 / 暂停中断对应传输，移除活跃任务时先取消，再事务删除任务及条目。迟到的工作结果通过条件更新跳过已移除条目，已下载并校验完成的整曲缓存保留。缓存任务页统一提供关闭按钮，失败任务同时保留重试，异步结束检查 mounted 并提示移除错误。同步更新架构说明。

普通版 [1.0.18+31](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.18%2B31) 已发布：Android 三 ABI、Windows Release、安装程序与便携 ZIP 构建成功，三份 APK 正式签名匹配。OpenList [1.0.14-openlist.3+29](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14-openlist.3%2B29) 作为独立预发布特别版发布，仅 arm64-v8a APK（签名匹配且仅含该 ABI），另附源码快照和摘要；包含此前未发布的启动就绪媒体通知改动，不替换普通版 Latest。

普通版六个、OpenList 三个远端附件大小与 SHA-256 均匹配本地产物，两个分支原始 / 加速清单均返回各自新版本。仅版本清单提交并推送：main `ae85484`，OpenList `0637f35`，源码改动保留本地。产物分别位于主工作区 `build/releases/1.0.18-31/` 与 OpenList 工作区 `build/releases/1.0.14-openlist.3-29/`。日志为各自 `build/test_logs/release-1.0.18.log`、`build/test_logs/openlist-release-29-build.log`、`build/test_logs/openlist-release-29-publish.log`。未运行静态分析、测试或设备验收，取消与移除交互由用户验证；Windows 未代码签名。

## 2026-10-30 启动就绪媒体通知补丁与普通版 1.0.17+30

将 `SylphyMusic-startup-ready-media-notification.patch` 同时应用到 main 和 `feature/android-openlist-lite`。启动装配媒体控制前，以暂停状态预备恢复队列中的当前曲目，并复用后两首预取，不自动播放。媒体发布状态区分无曲目的 idle、打开 / 切曲 / 播放意图下缓冲的 buffering 和 ready；Android 本地 audio_service 为有元数据的暂停 ready 会话发布初始媒体通知，取消后重置创建状态，元数据更新复用该路径。同步维护架构与第三方补丁记录。

普通版 [1.0.17+30](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.17%2B30) 已发布：Android 三 ABI、Windows Release、安装程序和便携包编译成功，三份 APK 正式签名匹配。六个远端附件大小及 SHA-256 与本地一致；GitHub Latest、原始和加速 main 正式清单均返回本版。仅清单提交 `e85121b` 已推送 main，源码修改保留本地。产物为 `build/releases/1.0.17-30/`，日志为 `build/test_logs/release-1.0.17.log`。

OpenList 分支 Android arm64 Release 编译成功，APK 为其工作区 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`，日志为 `build/test_logs/startup-ready-android-build.log`；本轮未提交、推送或发布该分支，线上版本仍为 `1.0.14-openlist.2+28`。两个分支均未运行静态分析、测试或设备验收，启动恢复与通知表现由用户验证；Windows 未代码签名。

## 2026-10-30 修复来源曲库跳转并发布普通版 1.0.16+29

用户反馈点击来源卡片 /「查看曲库」会意外返回上一级。定位到来源页可从设置二级路由进入，旧逻辑设置主界面的来源筛选后只 pop 一层，仍露出设置页。现先设置所选来源、歌曲视图及音乐库导航，再 popUntil 根路由，直接展示主界面的所选来源曲库。

本轮普通版同时交付 WebDAV 基础目录与扫描层级、图标选择页与素材、音乐空间音源叠卡、播放页打开路径与设置 / 编辑器布局优化，以及按来源独立的同步和启停管理。原 `v1.0.16+29` 草稿在发布前被暂停，修复后重新编译并替换全部草稿附件，未向用户发布中间构建。

正式版：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.16%2B29 。Android 三 ABI、Windows Release、安装程序与便携 ZIP 构建成功，三份 APK 正式签名匹配，六个远端附件大小及 SHA-256 与本地一致。GitHub Latest、原始与加速 main 正式清单均为 `1.0.16+29`；OpenList 分支清单仍为 `1.0.14-openlist.2+28`。仅清单提交 `9a20c75` 已推送 main，源码修改保留本地。

产物：`build/releases/1.0.16-29/`。日志：`build/test_logs/release-1.0.16-fixed-build.log`、`build/test_logs/release-1.0.16-fixed-publish.log`。未运行静态分析、测试或设备验收，导航交互由用户确认；Windows 未代码签名。

## 2026-10-30 应用 WebDAV 扫描范围补丁

在 main 的现有工作区应用 `sylphymusic-webdav-scan.patch`，保留已有未提交改动。新增 WebDAV 基础目录浏览选择、扫描子目录层级与来源范围展示；SQLite 升至 v8，以前向迁移保存范围，旧来源默认保持根目录与不限层级。修改范围取消旧索引及标签补全并重新同步，索引提交检查范围防止过期结果覆盖。补丁同时应用于 `feature/android-openlist-lite`，适配其扫描租约。

Android 三 ABI Release 与 Windows Release 编译成功。APK 位于 `build/app/outputs/flutter-apk/`，Windows 位于 `build/windows/x64/runner/Release/`；日志为 `build/test_logs/webdav-scan-android-build.log`、`build/test_logs/webdav-scan-windows-build.log`。未运行静态分析、测试或设备验证，未提交、推送或发布；功能由用户验证。

## 2026-10-30 合并 AudioTrack 验证分支并发布 1.0.13+26

用户确认 AudioTrack 补丁有效，授权合并 `validation/android-audiotrack`。已合入 main 并推送，保留验证版的音频输出顺序与实际后端诊断逻辑，移除实验专用命名并更新验证说明；源码提交 `2926907`。

正式版 [1.0.13+26](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.13%2B26) 已发布，Android 三 ABI、Windows Release 与安装程序编译成功，Android 正式签名校验通过。六个远端附件大小及 SHA-256 与本地一致，GitHub latest、原始与加速正式清单均指向本版，清单提交 `7e5bb80` 已推送。产物位于 `build/releases/1.0.13-26/`，日志为 `build/test_logs/release-1.0.13.log`。

本轮未运行静态分析、测试或设备验证；补丁有效性依据用户对 Beta 版的验证反馈，Windows 未代码签名。

## 2026-10-30 AudioTrack 验证分支与测试更新 1.0.13-beta+25

在 `validation/android-audiotrack` 分支应用 `SylphyMusic-android-audiotrack-validation.patch`，基于当前已发布的耳机控制改动：Android 请求优先 AudioTrack、回退 OpenSL ES，并在每首曲目进度超过 500ms 后记录实际 `current-ao`。实验代码未合入 main；main 仅更新测试清单。

发布预发布版 [1.0.13-beta+25](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.13-beta%2B25)，标签指向验证源码提交 `0f3a655`。Android 三 ABI、Windows Release 与安装程序编译成功，Android 正式签名校验通过，六个远端附件的大小和 SHA-256 与本地一致。测试清单提交 `b97f38e` 已推送 main，正式版清单保持 1.0.12+24。

产物位于 `build/releases/1.0.13-beta-25/`，日志为 `build/test_logs/release-1.0.13-beta.log`。未运行静态分析、测试或设备验证；实际后端及爆音对比由用户参照 `docs/ANDROID_AUDIOTRACK_VERIFICATION.md` 验证。

## 2026-10-30 应用耳机播放控制补丁并发布 1.0.12+24

应用 `sylphymusic-headset-transport-loop.patch`：Android 原生媒体按键入口拒绝空事件并消费长按重复事件，不重复转发到 Dart。外部播放 / 暂停 / 切换命令在间隔不超过 800 毫秒的连续突发中最多接受六次，超限暂停并忽略后续命令，静默超过 800 毫秒后恢复；耳机单击依据同步播放意图切换，避免原生状态延迟造成反复启停。应用内操作、系统焦点处理与停止命令保留原路径，同步第三方补丁说明。

发布正式版 [1.0.12+24](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.12%2B24)，Android 三 ABI、Windows Release 与安装程序编译成功，Android 正式签名匹配；六个固定名称资产远端大小 / SHA-256 与本地一致，GitHub latest 与远端正式清单已更新。仅清单提交 `32af9b1` 已推送，源码改动保留本地。日志为 `build/test_logs/release-1.0.12.log`，产物位于 `build/releases/1.0.12-24/`。

按用户约定未运行静态分析、测试或设备验证，耳机与蓝牙实际操作由用户确认；Windows 未代码签名。

## 2026-10-30 桌面歌词字号 / 背景自动淡出并发布 1.0.11+23

Android 桌面歌词增加独立字号滑块（12–40，默认 20），复用 settings 保存并经既有通道即时传入原生 TextView；更新去重包含字号。原生背景与关闭按钮在显示、修改颜色 / 字号或操作后静置 2.5 秒，以 350 毫秒淡出，仅保留歌词；触摸恢复操作区域，拖动期间取消淡出，松手重新计时。普通歌词更新保留当前背景透明度，不重置淡出计时；关闭窗口移除计时回调并取消动画。

发布正式版 [1.0.11+23](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.11%2B23)，Android 三 ABI、Windows Release 与安装程序构建完成，Android 正式签名匹配；六个固定名称资产远端大小 / SHA-256 与本地一致，GitHub latest 与远端正式清单已更新。仅清单提交 `4671cb9` 已推送，源码改动保留本地。日志为 `build/test_logs/release-1.0.11.log`，产物位于 `build/releases/1.0.11-23/`。

按用户约定未运行静态分析、测试或设备验证，实际悬浮交互由用户确认；Windows 未代码签名。

## 2026-10-30 应用歌词颜色 / Android 桌面歌词补丁并发布 1.0.10+22

应用 `sylphymusic-lyrics-colors-android-desktop.patch`，适配现有封面预热装配上下文，保留后两首预取。歌词页提供专辑取色、跟随系统与固定颜色；Android 新增默认关闭的悬浮桌面歌词，可在歌词设置中主动开启、授权悬浮窗、拖动或关闭，颜色支持跟随系统与固定值。复用现有播放器、歌词加载与 audio_service 引擎，在 disposeAsync 中先关闭悬浮歌词协调再关闭播放和存储。颜色与开关复用 settings，不修改数据库 schema。修正 Kotlin 关闭按钮 text 属性与函数参数同名导致的编译错误。

本次包含此前炭灰深色主题与自适应导航补丁，发布正式版 [1.0.10+22](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.10%2B22)。Android 三 ABI、Windows Release 与安装程序编译成功，六个固定名称资产远端大小 / SHA-256 与本地一致；GitHub latest 和远端正式清单已更新，仅清单提交 `8a40160` 已推送，源码修改保留本地。

Android 正式签名匹配，Windows 未代码签名。按用户约定未运行静态分析、测试或设备验证，实际功能与悬浮权限流程由用户确认。发布日志为 `build/test_logs/release-1.0.10.log`，产物位于 `build/releases/1.0.10-22/`。

## 2026-10-30 应用炭灰深色主题与自适应底部导航补丁

应用 `sylphymusic-charcoal-dark-adaptive-navbar.patch`：深色 Surface 改为分层炭灰色，保留用户主色作为强调色；一级页纯色底与播放页共用主题 Surface，深色封面模糊遮罩沿用炭灰底色。播放页基础主题复用 sylphyTheme；底部 NavigationBar 根据字体缩放与屏幕高度调整到 68–104 逻辑像素，保留系统安全区处理，深色导航栏与折叠 FAB 使用对应主题层级。同步外观说明。

Android 三 ABI Release 与 Windows Release 编译、内部打包完成，版本保持 `1.0.9+21`，产物位于 `build/internal-review/`，日志为 `build/test_logs/charcoal-dark-adaptive-navbar-build.log`。未运行静态分析、测试或设备验证，未提交、推送或发布。

## 2026-10-30 应用歌词 / 菜单 / 滑动补丁并发布 1.0.9+21

应用 `sylphymusic-lyrics-menu-slide-fix.patch`：LRC 时间标签兼容 Emby 附带的结束标记，避免后缀混入歌词；播放页更多菜单复用歌曲操作入口，加入歌单与黑名单 / 取消屏蔽；迷你播放器打开播放页使用自下向上动画，返回使用向下退出动画，遵循系统减少动画设置。本次同时交付此前未发布的后两首封面、歌词与音频预取补丁。

Android 三 ABI、Windows Release 和安装程序编译成功，发布正式版 [1.0.9+21](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.9%2B21)。六个固定名称资产的远端大小 / SHA-256 与本地一致，GitHub latest 和远端正式清单已指向本版；仅清单提交 `5fbd1d8` 已推送，源码改动保留本地。发布进程通过 NO_PROXY 绕过本机代理，不修改系统代理设置。

按用户约定未运行静态分析、测试或设备验证，实际行为由用户确认。Android 使用正式签名，Windows 未代码签名。日志为 `build/test_logs/release-1.0.9.log`，本地产物位于 `build/releases/1.0.9-21/`。

## 2026-10-30 应用后两首预取补丁

应用 `sylphymusic-two-track-prefetch.patch`，适配补丁中省略的 setRepeat / clearQueue 函数上下文及文件分隔头。播放时按实际队列顺序预热后两首封面、歌词，顺序尝试完整音频缓存；第一首完整缓存失败时回退内存前缀预取。列表循环可跨队尾，随机模式不猜测下一轮顺序，单曲循环不预取其他曲目。队列、模式和播放意图变化使过期计划失效，保留现有来源取消与缓存完整性边界。

自动整曲下载令牌可被手动请求接管，取消自动工作时包含尚未注册活动连接的下载；相同资源签名不因 touch 重复校验摘要。应用装配共用 ArtworkStore 回调，新增诊断 rank 字段进入白名单，避免导出过滤预取顺序信息。同步架构说明。

Android 三 ABI Release 与 Windows Release 编译、内部打包完成，版本保持当前 `1.0.8+20`，产物位于 `build/internal-review/`，日志为 `build/test_logs/two-track-prefetch-build.log`。按用户约定未运行分析、测试或设备验证，未连接私人音源，未提交、推送或发布。

## 2026-10-29 发布 1.0.8+20

按用户要求发布正式版 [1.0.8+20](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.8%2B20)，内容是上一轮的音频焦点恢复补丁，更新日志保持三条面向用户的描述。Android 三 ABI APK、Windows 安装程序、便携 ZIP 与摘要文件共六个固定名称资产上传完成，远端大小与本地一致；正式清单 `latest` 指向 1.0.8+20、history 保留 11 条，清单提交 `7ce3f6d` 已推送。

首轮在发布阶段失败：系统代理仍指向 `127.0.0.1:7890`，本机代理客户端当时未监听，Python urllib 读取注册表代理后连接被拒绝，构建与签名校验已完成但未创建 Release。随后临时关闭系统代理、以 `--skip-build` 复用 `build/releases/1.0.8-20/` 产物重跑，上传与清单推送完成后恢复代理设置。Android 正式签名校验通过，Windows 未代码签名；按约定未运行静态分析、测试或设备验证，实际恢复行为由用户确认。日志位于 `build/test_logs/release-1.0.8.log` 与 `release-1.0.8-publish.log`。

## 2026-10-29 应用音频焦点恢复补丁

应用 `sylphymusic-audio-focus-resume.patch`：把「焦点丢失」与「可恢复播放」拆成两份状态，GAIN 不再立即重启。暂停型丢失时登记恢复资格与曲目；GAIN 后等待 2 秒稳定期，期间校验恢复代次、播放意图代次、加载代次、当前曲目与 15 秒时间上限，任一变化即放弃。12 秒内第二次丢失判定为抖动并取消自动恢复，避免视频类源逐条抢占焦点时反复启停。永久丢失（`unknown`）不产生恢复资格；duck 走 `_ducking` 与统一音量入口，用户调整音量不会覆盖闪避值。

同时修正三处行为：焦点被系统暂停时不再把 `_userPaused` 推断为用户暂停（原 `_loadCurrent` 按 `_playRequested` 覆盖）；释放焦点被拒不再抛出 `StateError` 触发跳曲，改为显示「系统暂时未授予音频焦点」；清空队列与退出时显式 `setActive(false)` 释放焦点。播放、暂停、换曲、重试、清空队列等用户操作会重置恢复状态。

`flutter build windows --debug` 与 Android 三 ABI Release 编译成功。按约定未运行静态分析、测试或设备验证，通话、蓝牙与耳机插拔后的实际恢复行为由用户确认。

## 2026-10-29 发布 1.0.7+19 并将源码同步到仓库

按用户要求发布正式版 [1.0.7+19](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.7%2B19)，更新日志收敛为两条面向用户的变化，不再附带签名与验证过程说明：新增播放页「歌曲信息」，修复部分 Emby 服务器歌词缺失。Android 三 ABI APK、Windows 安装程序、便携 ZIP 与摘要文件共六个固定名称资产上传完成，远端大小与本地一致；正式清单 `latest` 指向 1.0.7+19、history 保留 10 条，清单提交 `07ee94e` 已推送。README 同步补充「歌曲信息」说明。

Android 正式签名校验通过，Windows 未代码签名；按约定未运行静态分析、测试或设备验证，实际界面效果由用户确认。日志位于 `build/test_logs/release-1.0.7.log`，本地产物位于 `build/releases/1.0.7-19/`。

本轮同时把 1.0.4 以来一直保留在工作区的源码、原生补丁与文档提交到仓库，此前各次发布只推送版本清单，`main` 与实际发布内容长期不一致。

## 2026-10-29 重写面向用户的 README，开发说明迁入 CONTRIBUTING

按用户要求参考官网重写 `README.md`：顶部 Logo、三张界面截图（音乐首页 / 沉浸播放 / 歌单封面流）、品牌句与徽章，以及核心能力、支持的音源、下载、快速开始、技术栈、文档索引与许可证。截图与 Logo 取自官网 `assets/`，等比缩放后存放在 `.github/assets/`；`pubspec.yaml` 只声明具体文件，因此不进入 Flutter 资源包。徽章与五个固定名称下载地址均实测返回 200，正式版徽章显示 `v1.0.6+18`。

原 README 的开发内容迁入 [CONTRIBUTING](../CONTRIBUTING.md)：环境与平台 Runner 约定、Windows / Linux 运行命令、用户自主验证清单、私密联调环境变量与测试文件、内部打包体积与产物、验收与发布边界。`docs/README.md` 同步修正 README / CONTRIBUTING 两条用途说明，并把 Emby `Extradata` 内嵌歌词的优先级补充到 [Emby 歌词](EMBY_LYRICS.md)。仅文档变更，未重建应用、未运行静态分析或测试。

## 2026-10-29 应用歌曲信息与 Emby Extradata 歌词补丁

应用外部补丁：新增 `lib/ui/song_info_sheet.dart`，播放页菜单「音质信息」改为「歌曲信息」并分组展示基本 / 音频 / 文件 / 来源信息，过滤鉴权流地址后再展示原始路径；`lib/services/sources.dart` 在字幕流转换接口之前优先解析 MediaStreams 的 `Extradata` 原文，能得出 LRC 时间轴就直接返回，仅纯文本时留作回退，沿用 1 MiB 限制。

两处补丁由 `git apply` 直接应用，行号偏移自动校正；`dart format` 重排 `song_info_sheet.dart`。`flutter build windows --debug` 成功（`build\windows\x64\runner\Debug\sylphy_music.exe`），按约定未运行静态分析、测试或设备验证，界面效果由用户确认。

## 2026-10-29 去除唱片孔、补充歌词过渡并发布 1.0.6+18

按用户要求移除共用 PlayerCover 的圆形唱片中央打孔点，保留外圈、封面和旋转。发布期间用户补充歌词预览缺少动画，停止尚未上传的首轮发布流程后，补充 LyricsPreview 的 320 毫秒滑动 / 淡入淡出及高亮颜色、字重过渡；按粗体测量固定行高，减少高亮改变导致的布局跳动，遵循系统减少动画设置。保留既有可见行数、自适应缩放与两行省略规则。此次同时包含本地 / 云歌单复制菜单互斥调整。

重新构建并发布正式版 [1.0.6+18](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.6%2B18)，Android 三 ABI APK、Windows 安装程序、便携 ZIP 和摘要文件共六个固定名称资产已上传，远端大小 / SHA-256 与本地一致，GitHub latest 与远端正式清单已指向该版本。仅清单提交 `d37f11c` 已推送，源码改动保留本地。

Android / Windows Release 构建成功，Android 正式签名匹配，Windows 未代码签名；按用户约定未运行静态分析、测试或设备验证。日志位于 `build/test_logs/release-1.0.6.log`，本地产物位于 `build/releases/1.0.6-18/`。歌词动画实际效果由用户确认。

## 2026-10-29 歌单复制菜单按目标类型互斥

按用户澄清，云歌单隐藏“复制为云端歌单”，本地歌单隐藏“复制为本地歌单”及原先同类型的“复制歌单”；两类歌单仅保留跨类型复制。收藏保留复制为独立歌单的入口，云端目标仍要求存在已启用的可写来源。网格与详情共用此规则。

Android 三 ABI 与 Windows Release 编译 / 内部打包完成，日志为 `build/test_logs/playlist-copy-menu-build.log`，产物位于 `build/internal-review/`。未运行分析、测试或设备验证，未提交、推送或发布。

## 2026-10-29 发布 1.0.5+17 固定附件名更新

按用户要求发布正式版 [1.0.5+17](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.5%2B17)，安装附件使用五个固定文件名，另附 SHA256SUMS.txt。GitHub latest 已指向本次正式版，远端六个资产大小 / SHA-256 与本地一致，远端正式清单为 1.0.5+17，清单提交 `daff65a` 已推送。官网可使用 releases/latest/download 下的固定名称，历史版本附件保持原名。源码与脚本修改保留本地，未额外提交。

Android 三 ABI Release、Windows 安装程序和便携包构建完成，Android 正式签名匹配；未运行静态分析、测试或设备验收。日志位于 `build/test_logs/release-1.0.5.log`，本地产物位于 `build/releases/1.0.5-17/`。

## 2026-10-29 发布附件改为固定文件名

按用户要求调整 release.py 与 Windows 安装脚本：五个安装附件统一为 `sylphy-music-arm64-v8a.apk`、`sylphy-music-armeabi-v7a.apk`、`sylphy-music-x86_64.apk`、`sylphy-music-setup.exe`、`sylphy-music-windows.zip`。本地版本目录、Release Tag 与安装包内部版本继续保留版本号；摘要、资产上传、复用产物和版本清单链接同步使用固定名称。应用历史清单仍指向各自 Tag，官网可在新正式 Release 发布后使用 releases/latest/download 固定链接。

同步更新流程说明与已有复用产物用例中的文件名。Python 脚本编译成功，未运行分析或测试，未重建应用、上传新资产、修改历史附件或发布版本；当前 1.0.4 的旧附件保持原名，新固定链接尚待下次发布生效。

## 2026-10-29 发布 1.0.4+16

按用户要求一键发布正式版 [1.0.4+16](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.4%2B16)，包含 Android 10 白色媒体控制按钮、内置图标资源裁剪修复、歌单类型菜单 / 逐条移除及 FAB / 横条启动默认项。Android 三 ABI APK、Windows 安装 EXE、便携 ZIP 和摘要文件共六个资产发布完成，远端大小和 SHA-256 与本地一致，远端正式清单已指向新版本。仅清单提交 `e5c3d7f` 已推送，源码修改保留在本地。

Android 与 Windows Release 构建成功，Android 正式证书匹配，Windows 未代码签名；未执行静态分析、测试、启动或设备验证。日志位于 `build/test_logs/release-1.0.4.log`，本地产物位于 `build/releases/1.0.4-16/`。

## 2026-10-29 修复 Release 通知控制图标被裁剪

用户反馈 Android 10 通知按钮不可见但可点击。检查现有 Release 的 `build/app/outputs/mapping/release/resources.txt`，播放、暂停、上一首、下一首等 audio_service 图标均标记为不可达；这些资源名由 Dart 动态传入，原生仅通过 getIdentifier 查找，资源裁剪器无法追踪，按钮视图及 PendingIntent 则仍保留。

原生 getResourceId 对七个内置媒体操作图标改为显式 R.drawable 引用，自定义名称继续使用原查找方式；保留 Android 10 白色图标和封面取色方案。重新构建后的资源记录确认四个主要控制图标均从 R.drawable 引用可达。Android 三 ABI 与 Windows Release 编译 / 内部打包完成，日志为 `build/test_logs/android-media-icons-retention-build.log`，产物位于 `build/internal-review/`，版本保持 `1.0.3+15`。

未运行静态分析、测试或设备验证，实际 Android 10 通知显示待用户确认；未提交、推送或发布。

## 2026-10-29 播放器样式改为启动默认项

按用户补充，播放器外观中的 FAB / 横条仅保存每次启动的默认值；主界面运行时长按横条折叠、点击 FAB 展开只修改本次会话状态，不再写入外观设置。更改设置中的默认项会立即应用；其他外观变化及前后台切换保留本次手动选择。

Android 三 ABI 与 Windows Release 编译、内部打包完成，日志为 `build/test_logs/player-startup-default-build.log`，产物位于 `build/internal-review/`。未运行分析、测试或设备验证，未提交、推送或发布。

## 2026-10-29 歌单菜单、逐条移除与播放器控制偏好

歌单网格右上角更多按钮移除白色圆底，保留带阴影的白色图标；网格与详情共用按收藏 / 本地 / 云端及读写、同步状态生成的操作菜单。收藏不提供改名或删除，本地仅提供本地操作，只读云歌单隐藏改名、编辑、添加、移除曲目和服务器删除，不存在可写云端目标时隐藏复制云歌单。

歌单内单曲更多增加“从此歌单移除”，收藏中显示“从收藏移除”。通过独立 entry_id 删除当前条目，保留同曲其他重复条目及其身份；云歌单沿用待同步 / 冲突状态和既有同步流程。只读来源不显示移除，也排除在添加到歌单目标中。

外观 → 播放器外观新增“播放器控制”，可选择主界面横条或 FAB 悬浮按钮，使用既有 settings 保存 `ui_player_fab` 并在重启后恢复；长按折叠 / 点击展开与该偏好同步。未改变数据库 schema。

Android 三 ABI Release 与 Windows Release 编译、内部打包完成，版本保持 `1.0.3+15`，产物位于 `build/internal-review/`，日志为 `build/test_logs/playlist-player-controls-build.log`。按维护者约定未新增或运行静态分析、测试或设备验证；未提交、推送或发布，功能由用户验证。

## 2026-10-29 应用 Android 10 白色媒体按钮补丁

应用 `sylphymusic-android10-white-media-buttons.patch`：Android 10 / API 29 且有三个媒体操作时，使用 DecoratedMediaCustomViewStyle 和自定义 RemoteViews，将操作图标固定为白色，继续使用原有图标、无障碍说明和 PendingIntent，保留封面取色背景。其他系统版本及操作数量沿用原媒体样式。工程已有本地 audio_service 依赖，因此跳过重复的 pubspec 修改，并移除此前 `setColorized(false)` 的覆盖代码。原补丁缺少标准文件分隔头，归一化后应用 Java 与新增 XML 布局；同步本地依赖补丁说明。

最终 Android 三 ABI Release 与 Windows Release 编译和本地打包完成，版本保持 `1.0.3+15`，产物位于 `build/internal-review/`，日志为 `build/test_logs/android10-white-media-buttons-build.log`。未运行静态分析、测试或设备验证，Android 10 实际通知效果由用户验证；未提交、推送或发布。

## 2026-10-29 快速发布 1.0.3+15

按维护者要求直接运行一键发布，发布 [1.0.3+15](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.3%2B15)，包含飞牛音乐首期接入、后台播放与下载取消隔离、本地代理探测 / 恢复、Android 10 通知配色及返回前台手势条恢复。Android 三 ABI Release、Windows 安装程序 / 便携 ZIP 和摘要文件共六个资产已发布，远端大小与 SHA-256 均匹配本地，正式更新清单已指向新版本。清单提交 `20b0273` 已推送；源码修改和本地版本号保留在工作区，未额外提交源码。

发布日志位于 `build/test_logs/release-1.0.3.log`，本地产物位于 `build/releases/1.0.3-15/`。按当前约定未运行静态分析、测试、启动或设备验证；实际功能由用户验证。Android 使用既有正式签名，Windows 未代码签名，Linux 不分发。

## 2026-10-29 应用后台播放 P0 补丁

应用 `sylphymusic-background-playback-p0.patch`：离线缓存任务暂停 / 取消仅终止所属下载，保留同曲播放 relay；下载注册时等待已有活动传输，避免覆盖取消令牌，取消操作保持幂等。本地媒体代理增加回环 `/health` 探测、串行 start / restart / dispose，重启清除旧票据并关闭旧上游连接；播放停滞恢复仅在本地代理不响应时尝试重启，并通过播放意图代际避免过期恢复继续执行。补充 Dart 计时器延迟与 Android Application / Activity 生命周期日志。

同步将新增 `gap_ms` 加入脱敏日志白名单，避免导出丢失延迟数值，并说明原生 logcat 与应用内诊断开关的区别。保留此前已有的后台播放学习、分块缓存分析文档及其索引 / 进度修改。

Android 三 ABI Release 与 Windows Release 编译和本地打包完成，版本保持 `1.0.2+14`，产物在 `build/internal-review/`，构建日志为 `build/test_logs/background-playback-p0-build.log`。按维护者要求未新增或运行静态分析、测试或设备验证；后台长期播放效果由用户验证。未连接私人音源、提交、推送或发布。

## 2026-10-29 分块缓存参考调查

继续分析棉花音乐 APK，追踪 fragment 的 span / hole 读取切换、范围锁及提交通知、模块外写入包装器的容量判断和滚动提交、片段索引与启动扫描、按访问时间淘汰，以及片段向完整文件迁移时的其他请求保护。整理 [分块缓存参考分析](FRAGMENT_CACHE_REFERENCE.md)，与当前强 ETag 内存前缀复用、完整 SHA-256 缓存及 TEMP 清理对照，提出阶段性升级清单。

明确分块落盘不等于每块独立 HTTP 请求或并行下载；未确认固定片段默认大小、参考软件的全部版本校验、摘要校验与崩溃恢复保证。此次仅修改分析文档与索引，未改业务代码、编译或执行功能测试，不将分块缓存描述为已解决系统后台限制。

## 2026-10-29 后台持续播放参考分析与学习清单

按用户要求继续分析本地棉花音乐 4.13.7 APK，确认播放器 `checkPing` 调用本地代理 ping，失败时调用带互斥保护的重启流程；重启包含先停止、延迟、再启动，播放错误处理具有曲目计数和重试 / 停止分支。结合当前代码整理 [后台持续播放学习清单](BACKGROUND_PLAYBACK_LEARNING.md)，区分 APK 已确认设计、尚不能确认的配置和我们自身的改进建议。

建议优先处理离线下载暂停与播放 relay 的取消所有权、代理健康检查与串行恢复、原生 open / 切歌卡住边界及跨原生 / Dart 的故障证据，随后考虑票据分类、Wi-Fi 和预取策略。仅新增分析文档与索引，未修改业务代码、安装参考应用、编译或运行功能测试；长期后台问题的根因仍待设备证据确认，所有实施项为待办。

## 2026-10-29 应用飞牛音乐首期接入补丁

应用 `sylphy_fnmusic_phase1.zip`，增加 `SourceKind.fnMusic` 和 `FnMusicAdapter`、来源入口与 `/music` 地址提示，接入应用独立账号认证、分页曲库、音频代理、封面、歌词和只读云歌单。云歌单读取与写入能力分离，飞牛来源不出现在新建 / 复制云歌单目标中；连接编辑沿用服务器与账号身份核对。未改变数据库结构。同步来源接入说明与架构文档。

首轮编译发现服务器地址输入框的 const InputDecoration 引用了动态来源类型，移除该 const 后，Android 三 ABI Release 与 Windows Release 编译、内部打包完成，产物位于 `build/internal-review/`，日志为 `build/test_logs/fnmusic-phase1-build.log`，版本保持 `1.0.2+14`。按维护者要求未新增或运行分析、测试和设备验证，未连接真实飞牛服务器；FN Connect 自动寻址与云歌单写入暂不支持。功能验证由用户负责，未提交、推送或发布。

## 2026-10-29 交付流程改为编译成功即可

按维护者要求取消默认验证修复流程：日常交付以相关平台编译成功为准，静态分析、测试、启动冒烟和设备验收由用户负责，代理不默认新增或执行验证测试，也不追修历史验证失败。AGENTS、开发指南、README、更新流程及验收参考同步说明此约定；此前的验证记录保留为历史证据，不构成当前交付前置条件。

初始化脚本和发布脚本移除 analyze/test，CI 仅保留各平台构建；旧 `--skip-checks` 参数兼容但不再需要。现有测试和 `tool/check_local.ps1` 保留供用户主动验证。本次仅调整流程文档与配置，未重新编译应用或执行测试，未提交、推送或发布。

## 2026-10-29 应用后台播放 / Android 10 通知补丁及手势条恢复修复

应用 `sylphymusic-android10-media-notification.patch` 与 `apply_sylphy_emby_background_fix_v2.py`。引入已锁定的 audio_service 0.18.19 运行源码与许可证作为本地依赖，仅在 Android 10 关闭通知封面取色。播放服务新增 45 秒无进度恢复检查、打开 / 切歌卡住诊断、恢复代际校验及自动传输取消；预取和媒体代理补充超时与脱敏阶段事件，预取版本不一致时直接关闭旧连接并重新请求。

根据用户提供的对话继续处理后台返回后底部手势条不再沉浸的问题：全局 AppSystemBars 在 resumed 时重新启用 edge-to-edge，并请求原生插件恢复已保存的系统栏样式，覆盖各路由；继续按主题和手势 Insets 设置图标明暗及三键对比度保护。本轮采用 Flutter 生命周期恢复，尚未增加 Activity 级恢复。

静态分析、改动文件格式检查和全量 244 项测试通过，5 项私密联调默认跳过；包括新增的卡住旧连接重试及 6 项系统栏生命周期 / 样式测试。日志为 `build/test_logs/two-patches-analyze.log`、`two-patches-tests-final.log` 和 `system-bars-resume-tests.log`。最初新增代理用例误用共享请求 gate，修正测试夹具后通过；并行运行 Windows 原生构建期间的一轮全量测试未完整结束，最终串行复测完整通过。

Android 普通主入口 Debug 与 Release 三 ABI 构建通过，Release 正式证书匹配通过。按 `tool/build_review.ps1` 生成本地验收包，版本保持当前 `1.0.2+14`。Windows 原生集成测试首次因系统临时目录权限失败，切到工程内临时目录重试后仍在 `mediaControls` 能力断言处失败，未标为通过。当前无连接的 Android 设备，Android 10 通知图标、锁屏 / 长时间后台播放及返回后的手势条效果、共享引擎 Activity 重建仍待用户设备验证。未连接私人音源，未提交、推送或发布。

## 2026-10-28 关于页更新与 1.0.1 发布准备

应用 `sylphy-about-page-bundle.zip`，设置入口改为独立关于页，包含项目介绍、官网 / 仓库 / 发布链接、实际安装版本和许可证；加入七连击天琴座星图。适配当前设置构造参数，修复彩蛋退出后不能再次打开和横屏大字体溢出；保留后台歌词预热修复。

关于页六项 Widget 测试和静态分析通过，Windows 原生主界面回归通过，覆盖设置入口、实际版本、许可证和星图横竖屏；截图位于 `build/test_logs/ui/about-*.png`，日志为 `about-page-tests.log`、`about-page-analyze.log`、`about-page-native.log`。后台歌词相关 46 项测试已通过。本次按用户授权发布 `1.0.1+13`，复用上述检查，使用 `--skip-checks` 直接构建和发布，不重复运行验收。

## 2026-10-28 应用后台歌词预热修复

应用 `SylphyMusic-background-lyrics.patch`：播放服务在选中 / 恢复曲目及临近下一首预取时，通过应用装配的 LyricsStore 回调后台加载歌词，不再依赖先打开歌词页。同一 TrackRef 会话内去重，来源失效清除对应记录；同步异常和异步失败均隔离，不阻塞音频打开。沿用歌词缓存、来源取消和退出等待边界，在线歌词补充保持默认关闭。

相关播放 / 歌词 / 在线补充 / 预览测试 46 项通过，包含真实 Windows libmpv 下的无歌词页面预热、慢加载不阻塞、去重与来源失效重试、同步 / 异步错误隔离，以及恢复队列后自动写入歌词缓存且保持暂停。静态分析与格式检查通过。日志为 `build/test_logs/background-lyrics-tests.log` 和 `background-lyrics-analyze.log`。仅用合成音频和本机服务器，未运行 Android 设备检查，未生成安装包、提交、推送或发布新版本。

## 2026-10-28 发布 1.0 正式版并对齐参考发布流程

已发布 [1.0.0+12](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.0%2B12)，源码提交 `3041023`，正式清单提交 `f849ab2`。提供 Android 三个 ABI 的正式签名 APK、Windows 未签名安装 EXE / 便携 ZIP 和 SHA256SUMS.txt。六个远端资产的大小与 SHA-256 和本地一致，正式清单及默认加速清单均指向 1.0.0+12，旧正式版保留在 history，测试清单保持 0.2.8-beta+11。Android 包身份 / 构建号 / 正式证书、Windows 版本与运行依赖、包内容扫描通过；未执行本轮设备安装或人工验收，Linux 不分发。

随后按维护者指定的 `Mfuns-Flutter/update.md` 对齐：默认一条命令完成构建、打包、Release 上传和清单提交推送，源码单独处理；删除本地准备 / 发布分段、源码指纹、release-record 依赖、干净工作区要求和验收阻断。基础 analyze/test 按参考工具保留，`--skip-checks` 可跳过且允许发布；`--no-push` 仅停止清单提交推送。文档只保留更新接口、一键命令、构建产物、Release 和清单维护步骤。对应发布工具回归 9 项通过，未重发或改动已经发布的 1.0 资产。

## 2026-10-28 简化发布标准与 1.0 准备

维护者要求直接发布 1.0，并将流程简化为“能跑就行”，随后明确将验收从发布流程移除。发布仅处理版本、构建、正式 Android 证书验证、私密内容扫描、打包上传、摘要核对和清单更新；分析、测试、启动冒烟与设备验收独立执行，不作为发布前置条件。发布脚本不再运行分析 / 全量测试，也不读取验收文档中的未勾选项阻断正式发布。旧门槛仍作为独立验收待办保留，未标记为通过。同步 AGENTS、README、开发 / 更新流程及发布工具回归测试。

本次目标为 `1.0.0+12`，Android 三个 ABI、Windows 安装程序与便携包；Windows 未代码签名，Linux 暂缓，测试签名包不提供覆盖迁移。构建、启动与远端核验结果在完成后追加记录。

## 2026-10-28 签名准备提交与测试版迁移范围确认

用户确认测试版未实际安装使用，允许直接提交并推送签名准备改动；本次切换按全新安装处理，不再以测试版数据迁移作为阻碍。更新签名说明与对应发布门槛，不改变旧证书无法直接覆盖的约束，也不将其他未验收项目标记为通过。私钥、密码与本机恢复副本仍只保留在 Git 忽略路径。

## 2026-10-28 Android 正式签名准备

按用户要求仅准备 Android 正式签名，Windows 代码签名暂缓。生成独立 RSA-3072 / PKCS#12 私钥（有效期 10000 天），存于已忽略的 `.private/android-signing/`，配置 `android/key.properties`，目录和配置 ACL 限制为当前用户与 SYSTEM。公共证书及 SHA-256 指纹纳入源码，更新本地配置示例；增加 `tool/verify_android_signing.py` 并接入 `release.py` 本地准备流程，校验 APK 签名与固定正式证书。

三种 ABI 的普通主入口 Release APK 构建及实际证书匹配通过；旧 0.2.8-beta+11 测试签名 APK 被校验工具拒绝。签名密码、私钥 / 配置文件的源码与 APK 内容扫描通过，私密路径 Git 忽略及 ACL 核对通过；发布工具 11 项测试与静态分析通过。构建日志为 `build/test_logs/android-production-signing-build.log`。

产物保留当前 0.2.8-beta+11 版本，只用于签名链路核验，不替换同版本线上测试包。未安装、卸载或改动设备数据，未提交、推送或发布。私钥独立离线备份与恢复演练尚待维护者执行；旧测试证书不能直接覆盖升级，迁移方案仍待确定和验收。详见 [Android 正式签名](ANDROID_SIGNING.md)。

## 2026-10-28 发布 0.2.8-beta+11 Android / Windows 测试更新

已发布 https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.8-beta%2B11 ，源码提交 `ce2e694`，beta 清单提交 `72e4b6c`。包含 Emby SRT 结束时间兼容与旧缓存读取、默认关闭的 LrcApi 补充、API 设置弹窗生命周期修复、播放页艺术家 / 专辑跳转和引导后台同步期间继续导航。

发布前格式与静态分析通过；全量应用测试 224 项通过、5 项私密联调默认跳过，发布工具测试 11 项通过，Windows 原生界面 / LrcApi 设置、播放页布局 / 跳转和引导后台同步共 4 项通过。Android 三份 APK 身份 / 构建号 / 签名校验、与 0.2.7 测试证书一致性、Windows 文件版本 / ZIP 完整性及运行依赖、输入与安装产物凭据内容扫描均通过。Android 专用 API35 模拟器从 0.2.7-beta+10 直接覆盖安装 0.2.8-beta+11，未卸载，保留引导完成状态并进入首页。

发布后核对六个远端资产（含摘要文件）的大小与 GitHub SHA-256 均和本地一致；测试版清单与默认加速清单均指向 0.2.8-beta+11，历史保留 0.2.7-beta+10，正式渠道保持 0.2.3+5。安装资产位于 build/releases/0.2.8-beta-11/，核验记录为 published-verification.json，日志位于 build/test_logs/release-0.2.8-*。

Android arm64-v8a 31.58 MiB、armeabi-v7a 28.72 MiB、x86_64 33.77 MiB；Windows 安装 EXE 19.06 MiB、便携 ZIP 22.69 MiB。Android 沿用测试签名，Windows 未代码签名；Windows 安装器实际安装 / 卸载、Android 真机及 Linux 本轮未验收，未请求真实公共 LrcApi 或私人音源。

## 2026-10-28 SRT 结束时间修复与 0.2.8-beta+11 更新准备

核对 sylphymusic-srt-end-time-fix.patch：零时长 / 倒置结束时间的处理与旧 Emby 缓存归一化已由此前修复覆盖，本次新增补丁中的完整三段字幕用例，验证纯音乐提示在 12 秒时仍高亮，不生成错误清空标记。此次测试版更新同时包含上次发布后的引导后台同步导航、播放页艺术家 / 专辑跳转及默认关闭的 LrcApi 补充。

发布前原生回归发现 LrcApi 地址 / 密钥弹窗的输入控制器在关闭动画结束前被释放；API 设置统一改用由弹窗 State 管理的控制器，随 Widget 卸载释放。Windows 界面回归新增开关、地址保存、密钥显隐与清除断言。版本提升至 0.2.8-beta+11，沿用 Android 测试签名与 Windows 未签名测试包，仅推进 beta 清单，正式渠道保持 0.2.3+5。

发布前验证：静态分析和全工程格式检查通过，全量串行应用测试 224 项通过、5 项私密联调默认跳过，发布工具 11 项通过。Windows 原生主界面 / LrcApi 设置、播放页布局 / 元数据导航和两项引导后台同步共 4 项通过；已查看 settings-lrcapi-mobile.png。日志位于 build/test_logs/release-0.2.8-*。Android 专用模拟器已覆盖安装上一版 0.2.7-beta+10 并确认首页可用，作为下一步覆盖升级基线。

## 2026-10-28 应用 LrcApi 在线歌词补充补丁

应用 sylphymusic-lrcapi.patch：新增默认关闭的在线歌词补充、可持久化接口地址、系统安全存储鉴权密钥及设置入口；原歌词优先，无可用内容或原来源请求报错时尝试补充，结果复用逐曲歌词缓存。修正补丁的 BytesBuilder 导入和可空字段编译问题，补齐来源取消、配置变更和应用退出的请求关闭 / 等待边界，以及空 JSON 响应识别。设置开关注明会发送歌名、艺术家与专辑；继续保留此前 SRT 修复。

验证：flutter analyze 无问题；LrcApi、API 设置、歌词解析 / 缓存、Emby、歌词页及预览共 48 项测试通过（build/test_logs/lrcapi-tests.log），包括默认禁用、URL / 元数据编码、鉴权与重定向 / 响应大小限制、空 JSON、请求取消、配置重载、原歌词优先、本地缺词补充、缓存离线复用及原错误保留。使用合成数据、MockClient 和回环服务器；未请求真实公共 LrcApi 或私人音源，未运行设备原生验收、构建安装包或发布。

## 2026-10-28 应用 Emby SRT 异常结束时间修复

应用 sylphymusic-emby-srt-fix.patch：零时长或结束时间倒置的字幕保留起始时间与提示文字，不合成清空标记；LyricsStore 读取 Emby 自动缓存时归一化旧 SRT，手动导入保持原文与优先级。此前播放页艺术家 / 专辑跳转及其他未提交改动均保留。

验证：dart format、flutter analyze 和 35 项歌词解析 / 缓存 / Emby 请求 / 歌词页及预览测试通过，补充零时长与已缓存倒置 SRT 的离线读取断言，验证不发网络请求、不改写缓存原文、手动导入保持原文。本轮使用合成数据与本机服务器，未连接真实 Emby，未执行设备验收、打包或发布。

## 2026-10-28 播放页艺术家与专辑跳转

播放页「歌手 / 专辑」组件拆为独立点击区域，分别打开统一音乐库对应艺术家或专辑的歌曲列表；沿用 SQL 分组规则（专辑含专辑艺术家）、分页、播放全部和歌曲菜单。返回保留播放页，浏览不改变当前队列或播放状态。默认与自定义布局共用入口，编辑器预览禁用跳转，空元数据不跳转；短组件框继续缩放与省略显示。歌曲菜单操作提取为共享 UI 方法，保持云歌单来源约束。

验证：flutter analyze 无问题；元数据文本、布局和目录查询相关 23 项测试通过。Windows 原生 integration_test/player_layout_test.dart 通过，新增两类入口、分组参数、实际歌曲列表、返回及暂停状态断言，并通过既有编辑器 / 响应式回归，日志 build/test_logs/player-metadata-navigation.log。原生测试使用 .private/native-temp 避开系统临时目录权限限制。本轮未执行 Android / Linux 原生验收，未打包或发布更新。

## 2026-10-28 引导导航不等待后台来源同步

修复 QuickStartWizard 将来源操作与导航 / 保存共用 busy 条件的问题：连接 / 导入任务继续防重入，但下一步、完成设置和跳过 API 配置只受引导自身保存状态约束。开始后台处理后显示可继续提示；离开并销毁引导 Widget 不等待或取消来源同步，现有应用级任务持有、通知和退出清理保持原行为。

flutter analyze 和格式检查通过；Windows 原生 integration_test/welcome_background_sync_test.dart 两项回归通过（build/test_logs/welcome-background-sync.log）。测试从引导真实添加合成 WebDAV 来源，将首次目录扫描 HTTP 请求保持未完成，分别验证保存 API 和跳过 API 都能进入首页、持久化完成状态，同时扫描仍 active；随后释放请求，索引正常完成，无销毁后 setState 异常。本轮未追加安装验收或生成 / 发布新 Release 包。

## 2026-10-28 发布 0.2.7-beta+10 Android / Windows 测试更新

已发布 https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.7-beta%2B10 ，源码提交 `0890782`，beta 清单提交 `b1dde80`。包含音乐源卡片管理、独立连接表单、三步引导、首次扫描通知授权等待 / 立即显示、歌词预览行距和设置顺序调整。提供 Android 三个 ABI APK、Windows 安装 EXE、便携 ZIP 和摘要文件；正式渠道保持 0.2.3+5。

发布前静态分析、格式、209 项应用测试与 11 项发布工具测试通过；Windows 原生界面 / 歌词编辑器与 Android 通知权限回归证据见前述记录。本轮构建脚本增加 ReleaseVersion 参数，Windows 文件版本为 0.2.7-beta+10，并通过构建参数保留运行时 beta 标记。安装资产完成凭据内容扫描、SHA-256、应用身份与旧版测试证书一致性校验；Android 构建号为 2010 / 1010 / 4010。自建 API35 模拟器从 0.2.6-beta+9 覆盖安装 0.2.7-beta+10，无卸载，保留引导完成状态并进入首页。

发布后核对六个远端资产的大小和 GitHub digest 均与本地一致；测试版清单及默认加速清单均已指向 0.2.7-beta+10，历史保留 0.2.6-beta+9，正式渠道版本不变。核验记录为 build/releases/0.2.7-beta-10/published-verification.json。

arm64-v8a 31.51 MiB、armeabi-v7a 28.70 MiB、x86_64 33.77 MiB，Windows 安装 EXE 19.06 MiB、便携 ZIP 22.68 MiB。产物与发布记录位于 build/releases/0.2.7-beta-10/，构建 / 检查日志位于 build/test_logs/release-0.2.7-*。Android 仍使用测试证书，Windows 未代码签名；Windows 安装器实际安装 / 卸载、Android 真机和 Linux 本轮未验收。

## 2026-10-28 应用音乐源管理与三步引导 UI 修改

应用用户提供的 sylphy_ui_redesign.zip：新增 MusicSourcesPanel 圆角来源卡片与状态开关、MusicSourceConnectionPage 独立连接 / 编辑表单、共享协议图标和 QuickStartWizard 三步引导（标语 → 来源选择 → 公共 API 配置）。Shell 保留实际登录、前台同步、账号身份校验、本地导入、缓存清理与删除入口。可选端口覆盖保留 URL 路径与查询，密码独立传递；编辑锁定协议和账号。API 校验错误在用户改正输入后自动清除。

此前未提交的通知权限 / 立即显示修复、设置页「音乐与存储」置顶和歌词行距修改均已保留。压缩包应用脚本先检查基线再运行，只改动预期 Shell 方法并加入四个 UI 文件；输入包保留在已忽略的 .private/ 目录中，没有覆盖业务服务、数据库或平台 Runner。

验证：格式检查及 flutter analyze 无问题；全量串行测试 209 项通过、5 项私密联调默认跳过（build/test_logs/redesign-unit.log）。新增连接表单测试覆盖可选端口 / 反向代理路径 / 查询保留、错误地址与端口、密码显隐、账号只读和取消返回。Windows 原生界面回归通过（redesign-native-ui.log），覆盖三步引导、取消连接后返回、本地导入方式选择、API 无效时不写配置 / 改正后提示清除 / 保存并重开读取、再次启动不显示引导、音乐源管理 / 添加 / 查看曲库以及原有设置和播放流程。已查看 320×640 / 360×800 的连接表单、来源选择、API 页和音乐源管理截图，位于 build/test_logs/ui/。Android 普通 lib/main.dart 入口 Debug 编译通过（redesign-android-build.log）。

本轮未在 Android 设备执行新界面流程，未运行 Linux 验收；Debug APK 仅用于编译检查，未生成新的 Release 交付包，未提交、推送或发布更新。

## 2026-10-28 播放页歌词预览行距

编辑播放页选中「歌词预览」后新增「歌词行距」滑块：1.00～2.50 倍、步进 0.05，默认 1.50。渲染和文字测量共用此行高，长句换行同时生效，空间不足时优先保留当前句并减少邻句。参数按组件保存在布局 JSON，支持实时预览、撤销 / 重做、保存应用、导入导出和重启恢复；旧 v1 / v2 布局缺少此属性时维持原有 1.50 倍。完整歌词页与全局字号保持原行为，不涉及数据库迁移。

验证：格式与 flutter analyze 检查通过；歌词预览、歌词页、布局模型 / 存储相关 26 项测试通过（build/test_logs/lyric-spacing-unit.log），覆盖实际文字间距、窄高度保留当前句、旧属性兼容、非法数值拒绝及持久化重开。Windows 原生编辑器回归通过（lyric-spacing-native.log）：实际拖动滑块、撤销 / 重做、预览值同步、保存后播放页应用，并保留原有编辑 / 播放隔离和响应式布局检查。已查看 build/test_logs/layout/editor-lyrics-spacing-mobile.png。未运行 Android / Linux 原生验证或生成 / 发布新安装包。

## 2026-10-28 首次授权后同步通知不可见修复

针对添加音源后的首次扫描反馈，确认入口已走前台同步，但原生通知权限 Channel 发起弹窗后立即返回，可能在用户点允许前启动并完成扫描。改为等待 onRequestPermissionsResult，合并并发权限请求，Activity 解绑时结束等待。同步与缓存通知在 Android 12+ 设置立即显示，避免短任务被系统延迟展示；渠道保持静默，不覆盖用户关闭通知 / 渠道的选择。原生诊断补充通知总开关、渠道启用与对应通知是否已提交。

验证：flutter analyze 无问题；通知桥接 6 项测试通过，新增权限选择未结束时不启动同步的回归。Android API35 专用 AVD 两组原生测试通过：从 addSource 登录合成 WebDAV，未选择权限时只有登录请求、没有开始扫描；实际点击允许后展开通知栏确认「风灵音乐 · 同步索引」可见，结束后通知移除；实际点击拒绝后仍完成首次扫描并停服。日志为 build/test_logs/lease-notification-android.log 与 lease-notification-denied-android.log，已查看通知栏截图 lease-notification-android.png。专用 AVD 的临时时限已恢复。

本轮未运行全量套件、Windows / Linux 原生回归或真机验证，未重新生成 Release 包、提交、推送或发布；已发布版本仍为 0.2.6-beta+9。

## 2026-10-28 发布 0.2.6-beta+9 Android / Windows 测试更新

在 0.2.5-beta+8 之后发布测试渠道更新，包含专辑 / 歌单 Cover Flow、歌单页靠左圆角「新建歌单」、搜索胶囊筛选，以及此前已提交的 Android 前台同步与 WebDAV 标签改动。Android 沿用现有测试证书，Windows 未代码签名；正式渠道保持 0.2.3+5。

源码提交 `b17c244`，标签 `v0.2.6-beta+9`，beta 清单提交 `ab1b56d`；发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.6-beta%2B9 。发布源码上通过 `flutter analyze --no-pub`、完整 `flutter test --no-pub`（204 项通过、5 项私密测试跳过）以及两项 Windows 原生界面回归（`build/test_logs/coverflow-release-ui.log`、`coverflow-release-playlist.log`）。构建使用测试签名与 `SYLPHY_RELEASE_VERSION=0.2.6-beta`，三种 APK 构建号为 2009 / 1009 / 4009，证书与 0.2.5 测试包一致。

六个远端资产（含 SHA256SUMS）的大小与 GitHub `digest` 均与本地记录一致；Android arm64 31.51 MiB、armeabi-v7a 28.65 MiB、x86_64 33.71 MiB，Windows EXE 19.04 MiB、便携 ZIP 22.66 MiB。默认加速地址的 Android / Windows / 便携 HEAD 均返回 HTTP 200，测试版清单与默认加速清单均指向 0.2.6-beta+9，正式清单仍为 0.2.3+5。Windows 可执行文件版本为 0.2.6-beta+9，便携 ZIP 包含 `sylphy_music.exe`、`flutter_windows.dll`、`data/icudtl.dat` 与许可证，`testzip` 无错误。本地记录与核验结果在 `build/releases/0.2.6-beta-9/`。

未在 Android 设备安装 / 覆盖升级，未执行 Windows 安装器安装 / 卸载验证；Android 仍为测试签名、Windows 未代码签名，不作为正式发布。

## 2026-10-28 专辑与歌单封面流（Cover Flow）

应用用户提供的 `sylphymusic-coverflow.patch`，新增不依赖第三方库的 `CoverFlowView`：中央封面按距离缩放 / 旋转 / 淡化，只构建当前位置附近最多约 7 项；水平拖动和点击共用同一个 `PageController`，点击中央项打开详情，点击侧边项先移动选中。音乐库专辑视图的筛选栏右侧增加 Cover Flow 图标切换，歌单页头增加网格 / 封面流切换；两者只保留在当前会话，不写入设置。专辑封面流继续使用现有每批 100 行的 SQL 分页和最多六批缓存，歌单封面取首曲封面，空歌单显示类型图标。说明见 [封面流](COVER_FLOW.md)。

原补丁的筛选栏 `SegmentedButton` 与当前胶囊筛选栏、窄屏布局及“分类切换不抽动”回归冲突，因此改为筛选栏右侧 40 dp 图标按钮：高度与胶囊一致，选中时切换图标，Tooltip 提示目标视图；其余补丁按原结构应用。修正补丁测试中 `WidgetTester.drag` 不支持的 `duration` 参数，改用 `timedDrag`。

验证：`flutter analyze --no-pub` 无问题；`test/cover_flow_test.dart` 1 项通过；Windows 原生 `integration_test/ui_refresh_test.dart`、`integration_test/playlist_refresh_test.dart` 通过（`build/test_logs/coverflow-ui.log`、`build/test_logs/coverflow-playlist-ui.log`），新增断言覆盖专辑封面流开启 / 中央点击进入专辑 / 切回列表，以及歌单封面流开启 / 中央点击进入歌单 / 切回网格。已查看 360×800 截图 `build/test_logs/ui/library-albums-cover-flow-mobile.png`、`build/test_logs/ui/playlists-cover-flow-mobile.png`。未执行 Android 设备验证或重新打包 APK。

## 2026-10-28 歌单页新建按钮与搜索分类胶囊栏

按用户要求，歌单页「新建歌单」改为 12 dp 圆角矩形并靠左放置，云同步图标保留在同一行右侧；搜索页「歌曲 / 专辑 / 艺术家」的分类切换由连接式 `SegmentedButton` 改为音乐库同款胶囊标签栏。抽出共享 `CapsuleToggle` / `CapsuleOption`（`lib/ui/capsule_toggle.dart`），音乐库沿用 `library-filter-*` 键、8 dp 圆角、16 dp 左对齐和横向滚动；搜索页使用 `search-filter-*` 键，选中态、图标和半透明底色与音乐库一致。

验证：`flutter analyze --no-pub` 无问题；Windows 原生 `integration_test/ui_refresh_test.dart` 与 `integration_test/playlist_refresh_test.dart` 通过（`build/test_logs/playlist-search-capsule-ui.log`、`build/test_logs/playlist-header-capsule-ui.log`）。新增断言验证搜索页不再有 `SegmentedButton`、3 枚 8 dp 圆角胶囊标签默认选中歌曲；歌单页「新建歌单」左距 16 dp、12 dp 圆角，云同步图标位于其右侧。已查看 360×800 搜索结果与歌单页截图 `build/test_logs/ui/search-mobile.png`、`build/test_logs/ui/playlists-grid-mobile.png` 及 320×640 双倍字号 `playlists-grid-large-text.png`。未执行 Android 设备验证或重新打包 APK。

## 2026-10-28 更新检查与本地发布工具

参考用户提供的 Mfuns Flutter `update.md`，新增设置页手动检查更新、实际安装包版本读取、正式 / 测试版独立清单、更新说明和平台下载入口。仅点击检查时发请求，加速地址失败回退 GitHub，12 秒 / 次、1 MiB 上限、同版 / 旧版不提示更新，下载链接限于本项目 HTTPS GitHub Release。新增 package_info_plus / url_launcher 并锁定依赖，重新生成插件注册与 Dart 许可证清单。

根目录 `release.py` 默认只本地准备：版本 / 构建号、检查、三 ABI APK、Windows 便携 ZIP / Inno Setup 安装程序、凭据内容扫描、SHA-256 与源码指纹记录。显式 `--publish` 才操作 GitHub，先上传草稿再公开，最后仅更新所选渠道清单；不自动提交或推送源码。要求正式签名、干净工作区和可在 GitHub 访问的源码提交，正式版继续受原发布门槛约束；复用产物校验摘要 / 源码，恢复发布核对远程文件且不覆盖已有资产。使用方法见根目录 [update.md](../update.md)。两份清单初始 latest=null，没有虚构已发布包。

验证：`flutter analyze --no-pub` 无问题；`test/app_updates_test.dart` 7 项通过；Python 发布工具 11 项测试通过（模拟 GitHub，覆盖纯预览、构建号、清单历史、资产损坏、上传失败 / 恢复、凭据内容扫描与正式版门槛）。Windows 原生 `ui_refresh_test.dart` 最终通过（`build/test_logs/release-system-ui-final.log`），核对手动更新页不自动检查、实际安装包版本显示及既有设置 / 播放流程；已查看 `build/test_logs/ui/settings-update-mobile.png`。Android Debug 构建通过（`build/test_logs/release-system-android.log`），未安装到设备。

未执行 GitHub 发布 / tag / 清单推送，线上接口需另行授权推送后才可使用。本机没有 Inno Setup 编译器和 `android/key.properties`，尚未实测安装程序编译、正式签名 Release 构建、安装升级 / 卸载或真实 GitHub 事务；未重新生成内部 Release 验收包，未执行 Linux 验收。


## 2026-10-28 设置页分类与二级配置

按用户提供的设置页讨论，将原 `app_shell.dart` 长列表抽到 `lib/ui/settings_page.dart`：一级页为四组八项分类入口及实时摘要；二级页分别处理播放、歌词、主题、背景、播放器外观、下载与缓存、关于。沿用原音乐源管理、缓存任务与逐曲清理页面、外观 / 播放 / 缓存持久化。补充已有唱片旋转偏好的入口；滑块放在标题下方，桌面内容限宽居中。返回目录后刷新缓存上限等摘要。

首轮原生回归发现旧缓存预算弹窗在退出动画结束前释放 TextEditingController；改为表单输入，并验证 1–200 GiB 的整数。最终 `flutter analyze --no-pub` 无问题；`test/appearance_test.dart` 8 项通过；Windows 原生 `integration_test/ui_refresh_test.dart` 通过（`build/test_logs/settings-ui-final.log`），覆盖设置分类、二级跳转、速度调整、歌词字号独立性、主题 / 背景 / 唱片旋转、预算保存、清理取消、缓存空间 / 任务 / 许可证入口和既有来源 / 播放流程。已查看 360×800、320×640 和 1200×850 截图，位于 `build/test_logs/ui/settings-*.png`。未执行 Android 设备验证或重新打包 APK / Release 包。


## 2026-10-27 音乐库分类切换抽动修复

根因是 `LibraryBrowser` 查询等待 / 失败时的布局没有播放数量行，筛选栏会短暂上移。统一加载 / 成功 / 失败的外层布局，保留播放数量行及来源 / 排序操作，等待期间显示「—」并禁用播放；加载完成只更新数量和列表，空结果仍显示 0。数量单行显示，不随位数改变行高。

验证：`flutter analyze --no-pub` 无问题；Windows 原生 UI 回归通过（`build/test_logs/stable-library-header-ui.log`）。测试用受控 SQLite 事务延迟查询，等待期间连续切换艺术家 / 歌曲 / 专辑，逐帧核对筛选栏与数量行坐标不变，播放禁用且来源入口存在；查询完成后数量正确、播放恢复，实际数量 3→1 及空来源 0 的坐标也保持一致。未执行 Android 设备验证或重新打包 APK。

## 2026-10-27 迷你歌词长句两行显示

歌词预览由固定单行槽位改为按实际文字高度排版：每句最多两行自动换行，优先保留当前句，再按剩余高度显示邻近句（最多五句），避免长句在第一行就被省略或第二行被裁切。保留迷你字号、时间高亮、同时间戳主句规则；极小文字框缩放容纳当前句，完整歌词页仍可查看超过两行的极长内容及译文。

验证：`flutter analyze --no-pub` 无问题；`test/lyrics_preview_test.dart`、`test/lyrics_view_test.dart` 共 9 项通过，覆盖长句两行完整显示、两倍字号 / 矮框边界及原有时间高亮 / 歌词页行为；Windows 原生界面回归通过（`build/test_logs/wrapped-lyrics-ui.log`），实际 Seek 到合成长句并核对两行无截断。已查看截图 `build/test_logs/ui/player-lyrics-preview.png`。Android 实机效果尚未验证。

已按用户要求执行 `tool/build_review.ps1`，生成包含本次长句换行及此前圆角分类 / 三分类播放行 / 无顶栏四项快捷操作 / 睡眠定时的内部 Release 包。arm64-v8a APK 29.22 MB、armeabi-v7a 26.17 MB、x86_64 31.52 MB，Windows ZIP 21.70 MB，位于 `build/internal-review/`；三种 APK 签名与全部产物 SHA-256 核对通过，使用本机测试签名。构建日志 `build/test_logs/wrapped-lyrics-build.log`，未安装到 Android 设备验证。

## 2026-10-27 播放页无顶栏与四项快捷操作

移除播放页 56 dp 顶栏，画布与编辑器同步使用完整安全区。第一个可见进度条上方固定显示睡眠定时、歌词页、收藏、更多；更多仍仅含音质信息与编辑播放页，没有进度条时使用底部回退行，删空自定义组件也能进入编辑器。调整内置迷你歌词高度，旧自定义歌词区与快捷行相交时缩短显示边界，进度条最小上边距给快捷行留出空间；下滑收起、左滑歌词保留。

用户确认定时含义为倒计时停止。新增应用级 `PlaybackSleepTimer`：15 / 30 / 45 / 60 / 90 分钟与取消，到期调用当前播放器暂停，切页不丢失；恢复前台复核截止时间，更换定时取消旧任务，应用关闭前取消并等待正在执行的暂停任务。不跨进程保存，Android 后台精确到点未在实机验收。收藏组件抽为共用控件并监听收藏变更。

验证：静态分析无问题；定时、布局及长文字相关测试 21 项通过；Windows 原生 `player_layout_test.dart` 与 `ui_refresh_test.dart` 分别通过（`build/test_logs/quick-actions-layout-final.log`、`quick-actions-ui.log`）。实际验证快捷行顺序 / 位于进度条上方、无顶栏、睡眠预设 / 取消 / 跨歌词页保留 / 到期暂停、收藏写入及反馈、编辑与空布局恢复、既有手势和 320×640 / 360×800 / 1200×850 布局。最终回归捕获并修复收藏同步监听的 setState 回调误返回 Future。已查看手机截图 `build/test_logs/ui/player-lyrics-preview.png`。本轮未执行 Android 设备验证或重新打包 APK。

## 2026-10-27 圆角筛选栏与分组播放全部

按用户修正，将音乐库筛选按钮调整为 8 dp 圆角矩形。歌曲、专辑、艺术家均显示同一播放全部操作行，数量对应歌曲数 / 专辑数 / 艺术家数；来源过滤、排序与升降序统一位于该行右侧，筛选栏保持在其下方靠左。专辑和艺术家播放全部通过 `CatalogQuery.songs` 获取完整匹配歌曲身份，保留来源、搜索、组内范围、排序和黑名单边界，避免只播放分组代表曲目。空分类显示 0 并禁用播放。

验证：`flutter analyze --no-pub` 无问题；`test/library_catalog_test.dart` 4 项通过，新增分组播放全部覆盖完整曲目、来源 / 搜索 / 黑名单、时长 / 年份排序和空来源；Windows 原生 UI 回归通过（`build/test_logs/rounded-library-ui.log`），实际点击专辑 / 艺术家播放全部并核对三首队列，验证数量 3 / 1、空来源 0 与禁用、无重复筛选 / 排序入口及圆角形状。已查看 `build/test_logs/ui/library-albums-mobile.png`。本轮未执行 Android 设备验证或重新打包 APK。

## 2026-10-27 移除播放页迷你歌词缩放按钮

移除迷你歌词右下角缩放按钮及播放页内直接拖动尺寸、自动保存布局的逻辑，尺寸统一在编辑器「歌词预览」内调整。`PlayerScene` 简化为渲染已保存布局，同时移除播放页为缩放手势设置的冲突保护；歌词点击、左滑进入完整歌词及下滑收起继续保留。

验证：`flutter analyze --no-pub` 无问题；Windows 原生界面回归通过（`build/test_logs/remove-lyrics-handle-ui.log`），断言按钮和提示均不存在，保留迷你歌词显示、点击打开完整歌词与原有页面操作。已查看实际截图 `build/test_logs/ui/player-light-cover-blur.png`，确认右下角无缩放覆盖按钮。

已执行 `tool/build_review.ps1` 重新生成包含本次及前面菜单 / 音乐库调整的内部 Release 产物：arm64-v8a APK 29.15 MB、armeabi-v7a 26.16 MB、x86_64 31.46 MB，Windows ZIP 21.69 MB；三种 APK 签名验证和全部 SHA-256 核对通过。日志 `build/test_logs/remove-lyrics-handle-build.log`，文件位于 `build/internal-review/`。使用本机测试签名，未执行 Android 设备安装验证。

## 2026-10-27 播放页更多菜单迁移

按用户要求，播放页「更多」仅保留音质信息和编辑播放页。移除该菜单内的导入歌词、查看完整歌词和完整歌词字号入口；完整歌词仍可点击歌词区或左滑打开，字号由歌词页内入口调整。

编辑器「专辑封面」新增唱片样式、唱片旋转；「歌词预览」新增迷你歌词字号选择；「页面」新增封面模糊开关；「布局操作」提供使用系统默认布局。沿用全局外观偏好与自动保存，面板明确说明，修改即时刷新预览，关闭编辑器后仍保留；组件布局继续保存并应用，放弃提示区分这两类修改。

验证：`flutter analyze --no-pub` 无问题；Windows 原生布局编辑器测试通过，覆盖两项菜单、编辑器内封面切换、旋转预览和持久化、默认布局恢复及原有编辑流程（`build/test_logs/editor-settings-ui.log`）。同次运行的第二组界面测试启动调试连接失败，单独重跑 `integration_test/ui_refresh_test.dart` 通过（`build/test_logs/editor-settings-ui-retry.log`），验证迷你歌词字号 20→24、模糊背景、关闭编辑器后生效及原有导航 / 歌词手势。已查看编辑器手机截图；本轮未在 Android 设备验证或重新打包 APK。

## 2026-10-27 音乐库方形筛选栏位置调整

按用户要求将歌曲 / 专辑 / 艺术家筛选按钮改为直角矩形，将筛选栏移到歌曲列表播放全部操作行下方，左侧边距 16 dp。保留横向滚动、主题选中色及原有分类切换；加载 / 失败状态仍可切换分类，其他列表不增加筛选栏。

验证：`flutter analyze --no-pub` 无问题；Windows 原生 `integration_test/ui_refresh_test.dart` 通过，新增断言检查三个按钮的直角形状、筛选栏位于操作行下方及左侧对齐，原有分类切换 / 来源过滤 / 排序 / 搜索继续通过。已查看 360×800 截图 `build/test_logs/ui/library-sort-mobile.png`。首次测试因系统临时目录拒绝访问而失败，改用项目 `.private/ui-test-temp` 后通过；日志 `build/test_logs/square-filters-ui-retry.log`。未执行 Android 设备验证或重新打包 APK。

## 2026-10-27 播放页长标题与歌手信息

修复自由画布文字固定允许三行、却没有按组件高度限制完整行数的问题。播放页和编辑器共用 `PlayerMetadataText`：标题按实际字体 / 系统文字缩放测量，最多两行；歌手 / 专辑单行，超长末尾省略。极矮文字框缩放容纳完整一行，文字限制在组件内；长按或桌面悬停可查看完整内容。

验证：`flutter analyze --no-pub` 无问题；`flutter test --no-pub test/player_metadata_text_test.dart test/player_layout_test.dart` 共 16 项通过。新增 Widget 测试覆盖长中英标题、歌手 / 专辑、完整行与省略、长按提示、手机 / 宽屏布局、两倍文字缩放及极矮自定义文字框的实际绘制边界。本轮未执行原生设备验证或重新构建安装包。

随后按用户要求执行 `tool/build_review.ps1`，已生成包含此修复的内部 Release APK：arm64-v8a 29.22 MB、armeabi-v7a 26.16 MB、x86_64 31.52 MB，位于 `build/internal-review/`；脚本同步更新 Windows ZIP（21.70 MB）。三种 APK 的 apksigner 签名验证和全部产物 SHA-256 核对通过，使用本机测试签名。日志：`build/test_logs/metadata-review-build.log`。本次未安装到设备验证。

日期：2026-10-27（Asia/Shanghai）。完整首版目标仍有效；当前没有声明正式版完成或发布。

## 已执行的验证

| 验证 | 结果 / 边界 |
|---|---|
| Flutter 升级 | 3.47.8 stable / Dart 3.13.7；依赖已升级并锁定 |
| Windows Debug | 已构建并实际启动 |
| Windows 原生集成 | SMTC 与托盘创建、本地音频播放通过 |
| Android Debug | 已构建并安装到独立 API 35 模拟器 |
| Android 原生集成 | 本地 + BR1 播放、P2、Seek、完整缓存字节一致性、独立 dataSync 缓存服务与任务完成通过 |
| 真实 Emby 只读 | 登录、索引、歌单读取、原始音频 Range 通过；模拟器真实 Emby 播放 / Seek 通过；凭据未输出或打包 |
| Navidrome 0.64.2 | 隔离本机实服；登录、索引、原始流、封面、临时歌单 CRUD / 重复条目 / 重排 / 改名通过 |
| libmpv 核心 | 合成 WAV 加载、Seek、切歌、队列移除、真正关闭后恢复暂停通过 |
| 标签 | 合成 MP3 / 96 kHz FLAC、内嵌封面、增量扫描通过 |
| 小屏 UI | 360×800 主界面与队列无布局溢出 |
| BR1 / 缓存 | 回环 HTTP 集成测试：完整落盘、Range / 后缀 / HEAD、强版本 P2 复用、版本变化重取、来源停用 / 删除拒绝票据通过 |
| 云歌单状态机 | 写入后响应丢失不重复追加、只读刷新保留草稿、重排冲突停写、跨账号拒绝、改名基线通过 |
| 传输 | 安全读有限重试、写入不盲目重放、401 / 重定向不重试、URL 子路径与凭据排除通过 |
| 200 首缓存任务 | 原子快照 / 去重、下载中断、调度器重建恢复、全部 READY 与抽查字节一致、TEMP 清理通过；合成小文件，不等同于真机长时间压力结果 |
| Emby 分页 | 无 TotalRecordCount 时完整翻页、歌单重复曲目保留、无效 / 不前进页拒绝刷新通过 |
| Emby 真实写入 | 经用户授权，仅新建 Sylphy Test 临时歌单；重复条目添加、重排、改名、删除及删除后列表核对通过，未操作已有歌单 |
| 大库索引 | 50,000 首合成元数据、250 首逐页落 SQLite 暂存、完整原子切换；失败 / 取消保留旧索引；重启丢弃残页并记住未完成来源重新扫描通过 |
| 数据库分页浏览 | 歌曲 / 专辑 / 艺术家、来源 / 搜索 / 黑名单过滤均在 SQLite 执行，每页 100 条完整元数据；队列只取身份；Windows 原生分页和分组进入通过 |
| 来源生命周期 | 停用先拒绝新工作并关闭索引、BR1 上游、P2 / 完整缓存及封面读取；READY、索引、歌单与任务快照保留。重新启用先验证身份和认证，再同步，保持暂停，显式播放刷新旧票据。真实 Emby Android 完整流程与 Windows 停用缓存保留通过 |

单元测试最近一次全量通过 **159 项**，另外五项真实环境测试默认跳过（包括 Emby 封面实服验证）。真实 Emby 写入已获准并另行执行通过。Windows / Android 原生集成另行执行；两平台均已实际通过 50,000 条元数据的逐页索引、末页 SQL 读取、艺术家聚合与分页界面导航，以及 WebDAV 原生端到端测试。Android 同时通过新索引链路连接真实 Emby 后播放 / Seek。

原生播放回归本轮复现并捕获到恢复时间断言的 1 ms 差异（预期 2000 ms，实际 1999 ms）；原生时间断言已改为 2 ms 容差，队列身份与暂停状态仍严格断言。其他负载与时序压力继续验证，不据重复通过宣称所有时序风险已关闭。最新完整单元测试输出保存在本机忽略目录 `build/test_logs/assets-full-suite.log`；原生 WebDAV 结果见同目录 `webdav-native-windows.log` 与 `webdav-native-android.log`。

## 已接入但仍需进一步压力 / 平台验证

- PR1：缓冲不足时后台读取让步、播放期间后台限速、接近切歌且缓冲充足时 P2 机会、同一资源共享与取消保护。
- 完整缓存 SHA-256 复核、资源元数据版本校验与 SQLite v1→v5 迁移。
- 来源编辑重新认证使用临时凭据命名空间，不把原 token 发送给新端点；Emby 核对服务器和用户身份。
- 自动重连受次数限制；鉴权 / TLS 明确拒绝时停止重连。
- 三端 CI 配置已加入，但还没有远端 CI 执行结果。

## 完整首版剩余闸门

1. 真实 Emby 的只读账号 / 权限撤销与双客户端并发冲突场景还需补充实服验证；临时歌单基本 CRUD 已完成。
2. 用户要求先本地运行，不推送 GitHub。Linux 本机构建和原生运行环境尚不可用；当前无可用 WSL 发行版且进程不是管理员，用户已明确暂缓 Linux 验收，先继续 Windows / Android；不安装 WSL。
3. Android 物理设备的锁屏、来电、永久 / 短暂失焦、耳机 / 蓝牙、OEM 省电、强停与系统时限验证。
4. 更多 OpenSubsonic 实现的兼容性、服务端歌词差异，以及弱网 / 200 首任务 / Seek / 崩溃时序压力测试。
5. 正式应用标识、签名与安装升级验证、原生 libmpv / FFmpeg 对应源码与许可证分发义务、公开仓库和完整发布包。

原生依赖已记录运行时版本、Windows DLL 摘要及上游构建开关，见 [NATIVE_DEPENDENCIES.md](NATIVE_DEPENDENCIES.md)。尚未据此宣称分发许可验收完成。

下一轮代码审查还需逐项核对规格中的安全签名播放重定向、重定向相关凭据边界等行为；当前实现中的严格拒绝重定向不能代替规格要求的合法播放跳转兼容性。剩余工程工作不限于外部设备验收。

调试 APK 或 Windows Debug 可用于内部验收，不能用它们代替以上完整正式版门槛。

## 当前内部验收输出

2026-10-27 WebDAV：新增来源类型与添加入口，安全存储 Basic 认证密码；按 Depth: 1 递归扫描，每 250 首提交暂存页，失败保留旧索引。对 href 做同源及根目录范围校验，支持编码文件名，同名歌词与目录封面，播放 / Seek / 完整缓存 / 缓存任务复用现有通路，收藏和本地歌单可引用 WebDAV 曲目；隐藏不支持的云歌单目标。首次显示文件名与目录分组，不在扫描时下载远程文件解析内嵌标签；已有完整缓存可读取内嵌歌词。修改地址须建立独立来源。

WebDAV 测试账号已完成真实服务器只读登录、递归扫描与音频 Range 验证。新增 5 项回归测试覆盖编码路径、目录遍历、503 首分批、属性与认证错误、越界 URL / 重定向拒绝及只读歌单能力。全套 66 项通过，4 项私密测试默认跳过，静态分析无问题；Windows 与 API 35 Android 原生 WebDAV 端到端测试均通过（同步、实际播放、Seek、READY 字节一致、歌词、本地歌单、停用保留缓存、重启用验证）。账号只在 Git 忽略目录，服务器仅执行 PROPFIND / GET，不做写入。设置与限制见 [WEBDAV.md](WEBDAV.md)。

2026-10-27 歌词修复：补齐原先直接返回 null 的 Emby 歌词读取。每次首次获取刷新单曲 MediaSources / MediaStreams，按 Subtitle 流索引读取：内嵌 text 使用 Stream.txt，外置 lrc 使用 Stream.lrc；兼容旧版 Videos 路径。认证保持请求头及配置的服务器前缀，不下载整首音频提取歌词。真实测试服务器已验证内嵌 text 返回有效歌词；失败与无歌词分别提示，允许重试，成功内容沿用本地歌词缓存。新增 4 项模拟服务回归测试，完整测试 61 项通过、3 项私密联调默认跳过，静态分析无问题；真实 Emby 只读联调另行通过，测试输出不含歌词、曲目名称或服务器地址。

- `build/internal-review/SylphyMusic-windows-release-internal.zip`：**21.72 MB**，完整解压后运行其中的 `sylphy_music.exe`，保留同目录数据与 DLL；原 Debug ZIP 为 55.4 MB。
- `build/internal-review/SylphyMusic-android-release-internal-arm64-v8a.apk`：**29.28 MB**，64 位 ARM；另提供 armeabi-v7a 26.22 MB 与 x86_64 31.59 MB；原通用 Debug APK 为 207.5 MB。
- Android 使用 Release 优化 / R8 / 图标裁剪并按架构拆分，本轮明确使用本机原测试证书签名，已核对两版证书摘要相同。API 35 x86_64 模拟器已通过 Debug→Release 直接覆盖安装、冷启动、主界面与无运行时错误日志检查；arm64 真机仍待验收。Windows Release 已实际启动。
- 同目录 `SHA256SUMS-optimized.txt` 提供文件摘要。输出由普通 `lib/main.dart` 构建，已覆盖集成测试入口，并检查已知 Emby URL / 密码未出现在已跟踪源码和包内容中。`tool/build_review.ps1` 可重复构建较小的内部验收包；Release 构建保留 pub / 插件注册生成步骤，避免集成测试开发插件残留。

Windows 主界面与来源管理已实际打开检查。测试用 Navidrome 和独立模拟器在验证结束后停止，私密资料继续留在 Git 忽略目录；此记录不表示当前仍有应用窗口运行。

## 开发文档维护

2026-10-27 补齐仓库 `AGENTS.md`、`ARCH.md`、`CONTRIBUTING.md` 和文档索引，工作目录外层增加工程入口。架构更新至 WebDAV、SQL 分页索引、来源生命周期、歌单意图日志和 TEMP / READY 缓存的实际实现。统一最新测试数量与日志位置，保留 Linux、真机及正式发布的未完成闸门。本轮只修改文档，核对相对链接、命令及代码路径，不重新构建安装包。


## 2026-10-27 UI 调整

依据用户提供的界面参考，在原 Flutter 工程中完成四项导航（首页 / 音乐库 / 歌单 / 我的）、右上角设置与设置内音乐源管理、可跳过并保存选择的首次连接引导、Material 3 首页卡片和专辑区、最近播放 / 收藏 / 下载入口、单行迷你播放器，以及封面 / 唱片与滑动歌词视图。外观设置持久化主题、背景和默认关闭的实验性磨砂效果。最近播放只保存最多 50 个 TrackRef，监听已开始的播放，写入排队并在关闭数据库前收尾；暂停队列恢复不生成记录。不改来源协议、数据库版本和缓存 / 云歌单状态机。

静态分析无问题；全量单元 / Widget 测试 66 项通过，4 项私密环境测试默认跳过（日志 `build/test_logs/ui-unit-suite.log`）。新增 Windows 原生 UI 集成测试通过：360×800 与 1200×850、浅色 / 深色、引导跳过后再次进入、四项导航、来源跳转、样式保存、合成 WAV 的真实播放记录、唱片 / 封面切换和滑动歌词，未发现布局溢出（日志 `build/test_logs/ui-native-windows.log`）。测试补获并修复首页首次从空库导入后专辑区未刷新问题；截图保存在 `build/test_logs/ui/`，只含合成数据。

本轮未执行 Android 设备验证或重新生成内部 Release 安装包，Linux 仍暂缓。参考讨论中的新增协议、独立文件夹浏览、智能歌单、唱片旋转、图标 / 语言设置和封面取色主题不在本轮实现范围，见 [界面说明](UI_REFRESH.md)。原有内部验收 ZIP / APK 不包含本轮 UI 变化。

Windows 既有原生桌面回归另行通过（`build/test_logs/ui-desktop-regression.log`）：原生媒体控制、本地 / 回环音频、Seek、完整缓存和新音乐库入口分页导航。此验证使用合成数据，未连接私人服务器。

集成测试结束后已重新构建普通 `lib/main.dart` Windows Debug 入口（`build/test_logs/ui-windows-build.log`）；可运行 `build/windows/x64/runner/Debug/sylphy_music.exe`，需保留整个输出目录的依赖。未重打包 Release ZIP / APK。


## 2026-10-27 UI 版 APK 打包

按用户「打包apk」请求，使用 `tool/build_review.ps1` 完成普通 `lib/main.dart` 入口的 Android Release / split-per-ABI 构建及内部打包。此次输出已包含上文 UI 改动，替代此前不含新 UI 的同名安装包：arm64-v8a **28.69 MB**、armeabi-v7a **25.60 MB**、x86_64 **31.00 MB**，位于 `build/internal-review/`。现有脚本同时刷新 Windows Release ZIP（21.49 MB）。

三份 APK 均通过 apksigner 验证，签名证书与此前内部 arm64 APK 一致；未配置正式签名文件，沿用现有本机测试证书。核对包名 `music.sylphy.sylphy_music`、版本名 0.2.0、最低 Android API 24 与各 APK 单一目标 ABI。使用本机既有私密凭据文件进行已跟踪源码和安装包解压内容扫描，未输出凭据；打包成功且全部产物 SHA-256 与清单一致。日志为 `build/test_logs/ui-review-build.log`，摘要为 `build/internal-review/SHA256SUMS-optimized.txt`。本轮未安装到 Android 设备或重新执行 Android 运行验收；此为内部验收包，尚非正式发布。


## 2026-10-27 独立搜索与歌曲连续滚动

主界面原同步图标替换为搜索入口，进入独立 SearchPage；音乐库移除搜索框，来源与排序功能保留。「同步所有来源」移至设置中的音乐源管理页，沿用原操作及忙碌禁用行为。搜索支持分类、来源过滤、250 ms 输入防抖、提交立即执行、清空与无结果提示。

歌曲视图移除上一页 / 下一页与页码，改为虚拟连续滚动；底层仍按每批 100 行读取 SQLite，滚动缓存最多六批，切换查询或索引版本时丢弃旧代次异步结果。播放全部和点播仍按完整查询建立 TrackRef 队列，未改成仅播放已加载批次。专辑和艺术家的聚合列表保留原分页。

验证：flutter analyze 无问题，全套 66 项单元 / Widget 测试通过、4 项私密测试默认跳过（`build/test_logs/search-unit-suite.log`）。Windows 三项原生集成均通过：五万首曲库跨批次跳转、末尾、返回顶部和请求中改查（`continuous-large-library.log`）；独立搜索、无匹配 / 清空、新按钮位置与小屏布局（`search-ui-native.log`）；本地 / 回环播放、Seek、缓存及连续歌曲列表（`continuous-desktop.log`）。以上日志均在 `build/test_logs/`；新搜索和音乐源页截图在 `build/test_logs/ui/`，仅含合成数据。Android 本轮未安装验收。

已使用 `tool/build_review.ps1` 更新普通主入口 Release APK，包含此次搜索 / 同步入口和连续滚动改动：arm64 28.69 MB、32 位 ARM 25.63 MB、x86_64 31.00 MB，同目录 Windows ZIP 21.50 MB。已通过既有私密值内容扫描、三份 APK 签名验证（证书与旧内部包一致）及全部产物 SHA-256 核对。日志 `build/test_logs/search-review-build.log`；沿用本机测试签名，仍为内部验收包。


## 2026-10-27 歌曲数量行与排序位置

音乐库歌曲列表将来源过滤、排序和升降序按钮移至播放操作行右侧，移除分类下方原按钮行，保留播放图标，文字只显示歌曲数量数字。复用的搜索 / 分组歌曲列表和歌单曲目列表也移除「播放全部 · … 首」文案；播放动作保持不变，播放图标保留 Tooltip。专辑 / 艺术家聚合视图保留原排序入口。

静态分析通过，Windows 原生 UI 集成通过（`build/test_logs/sort-row-ui.log`），确认 360×800 下数量与排序同排、排序可操作且无溢出；3 项播放 / Widget 回归通过（`sort-row-playback.log`）。截图 `build/test_logs/ui/library-sort-mobile.png` 使用合成数据。未新增业务能力或更改曲库查询、音频和缓存逻辑。

数量行的过滤 / 排序调整已通过 `tool/build_review.ps1` 重建并打包普通入口 Release：arm64 28.69 MB、32 位 ARM 25.63 MB、x86_64 31.00 MB。内容扫描、三份 APK 签名及产物摘要核对通过，使用现有内部测试签名；日志 `build/test_logs/sort-row-review-build.log`。本轮未执行 Android 真机安装验证。

## 2026-10-27 Emby 封面修复

真实服务器抽样 250 首中 248 首声明歌曲自身的 Primary 图片，原实现却优先请求 AlbumId，实服复现专辑图片 404、单曲图片 200。现按图片所属对象选择 ID 与 tag，兼容旧索引行与带 / 不带反向代理前缀的配置；缺图 404 可回退专辑 / 继承图，鉴权失败不当作缺图回退。封面请求与磁盘缓存 key 加入图片版本，界面在 tag 更新时换图，失败结果不永久缓存；下载最多六路并发，并增加响应超时。

7 项新增回归通过，覆盖歌曲 / 专辑 / 继承图片身份与 tag、URL 前缀、404 与鉴权边界、失败重试、缓存重用、版本变化和并发限制。真实服务器随机 8 张图片下载与 Flutter 图片解码通过；未记录私有地址、图片身份或内容。完整回归 73 项通过、5 项私密环境测试默认跳过，静态分析通过，Windows 原生 UI 集成通过。日志位于忽略目录 build/test_logs/cover-fix-suite.log、emby-cover-live.log、cover-fix-windows-ui.log。本轮 Android 先做优化包构建，未据此声明真机封面验收。

封面修复已由 tool/build_review.ps1 重建普通入口优化包：arm64 28.69 MB、32 位 ARM 25.63 MB、x86_64 31.00 MB，Windows ZIP 21.50 MB。两组既有测试凭据的私密值内容扫描通过，三份 APK 签名及全部产物 SHA-256、Windows ZIP CRC 均通过；日志 build/test_logs/cover-fix-package.log。沿用本机内部测试签名，未进行远端推送。


## 2026-10-27 手势条、自定义外观与列表补充

查阅 Flutter / Android 官方 edge-to-edge、SystemUiOverlayStyle、SafeArea 与 NavigationBar 文档后，新增统一 AppSystemBars：Android 启动显式启用边到边，手势导航透明并按主题切换图标明暗；三键导航保留系统对比度保护。API 29+ 原生昼夜启动主题同步透明系统栏。首页导航栏只避让一次底部 Insets，全屏播放器、队列弹层、独立页面及列表补齐安全区。未隐藏手势条、未降低 targetSdk 或退出 Android 15 / 16 的 edge-to-edge。

新增主题色与背景图设置。默认实际主色 #5094B2，支持预设 / HEX 输入和恢复默认；背景图保持比例自适应铺满，**仅首页、音乐库、歌单、我的四个一级页面使用**，其他路由保持主题 Surface。图片在应用数据目录保存受管副本，最长边归一化到 2048，源文件上限 40 MB；替换失败保留原背景，清理不删除用户原始图片，关闭数据库前等待写入完成。颜色对话框控制器由自身生命周期管理，修复应用新主题时退场动画中使用已释放控制器的问题。

首页左上角仅显示应用名：系统为英文时 `Sylphy Music`，其他语言「风灵音乐」；另三个一级页面显示对应页名，移除原副标题，并监听系统语言变化。专辑、艺术家与歌曲统一采用虚拟连续滚动，保持每批 100 行与最多六批缓存，不再显示任何分页栏。

验证：静态分析无问题；77 项单元 / Widget 测试通过，5 项私密联调默认跳过（`build/test_logs/appearance-full-suite.log`，包含工作区封面相关回归）。新增 appearance_test 覆盖主色、偏好恢复、原文件独立、坏图失败保留、图片比例 / 尺寸与串行清理。Windows UI 原生集成通过中英文系统名称、一级页面名和 360×800 / 宽屏布局（`appearance-ui-windows.log`）；五万首歌曲及 200 组专辑 / 艺术家连续列表跨 100 行边界、末尾和返回顶部通过（`continuous-all-groups.log`）。日志均位于 build/test_logs。

独立 SylphyTest_API35 模拟器上的手势、三键导航原生测试均通过（`build/test_logs/edge/gesture.log`、`threebutton.log`）：浅色 / 深色、主题颜色应用 / 恢复、自定义背景和设置 / 搜索 / 播放等路由排除、原生软键盘、全屏播放和队列弹层。实测 Insets 及 NavigationBar 总高度，Seek 控件在安全区内；从 Android 合成器获取含系统栏的合成数据截图，未涉及私人音乐库。测试结束恢复原手势模式并关闭本轮启动的模拟器。物理设备、更多系统版本和厂商系统仍待验收。

说明与资料链接：[Android 系统栏](ANDROID_SYSTEM_BARS.md)、[自定义外观](APPEARANCE.md)。

补充：空来源的数量行现在显示 0，并保留过滤与排序入口，可直接切回全部来源；Windows UI 集成已覆盖。Appearance 关闭放在媒体 / 索引等生产任务停止之后、SQLite 关闭之前。Windows 构建曾因并行单元测试占用 sqlite3.dll 失败，已结束占用后串行重建并通过，未删除数据或重建 Runner。

最终补查后 7 项外观 / 原生播放回归通过（`appearance-final-regression.log`）；重新使用 `tool/build_review.ps1` 生成普通主入口 Release 包，三份 APK 均包含本轮所有外观、标题与列表改动：arm64 28.82 MB、32 位 ARM 25.68 MB、x86_64 31.06 MB，Windows ZIP 21.52 MB。安装包内容扫描、三份 APK 签名验证及 SHA-256 清单核对通过，证书与原内部包一致；日志 `build/test_logs/appearance-review-build.log`。沿用本机内部测试签名，未声明正式发布或物理设备验收完成。

## 2026-10-27 播放失败提示改为短暂吐司

移除迷你 / 完整播放栏的常驻错误文字和重试行，应用根页面统一显示浮动吐司，3 秒自动消失；播放恢复后提前收起，重复状态更新不续时或排队，不拦截点击，切换路由仍只有一个通知。通知使用概括文本，不显示含私人连接信息的原生错误明细。播放器在实际播放进度恢复时清空旧 error；失败后再次点击播放重新加载媒体，原有自动重连与连续失败停止规则保留。

4 项吐司 Widget 回归覆盖自动消失、恢复收起、重复与快速事件、路由 / 点击和卸载定时器清理，新增真实 libmpv 进度恢复清错回归；相关 8 项回归通过。完整测试 82 项通过、5 项私密环境测试默认跳过，静态分析通过。日志 build/test_logs/playback-toast-regression.log 与 playback-toast-suite.log。本轮未据桌面测试声明 Android 真机通知验收。

已重新生成普通入口优化包：arm64 28.82 MB、32 位 ARM 25.68 MB、x86_64 31.06 MB、Windows ZIP 21.52 MB。两组测试凭据私密值扫描、三份 APK 签名、产物 SHA-256 和 Windows ZIP CRC 验证通过；日志 build/test_logs/playback-toast-build.log。沿用内部测试签名。

## 2026-10-27 沉浸播放页与歌词完善

依据用户补充的 P2 设计说明，播放页改用全屏封面模糊背景、深色渐变与局部深色主题，大封面 / 唱片成为主视觉。移除全屏底部重复的歌曲信息条，仅保留进度、时间、五项播放控制与队列，音质信息移入更多菜单。手机支持点击与滑动切换封面 / 歌词，歌词视图顶部保留小封面与曲目信息；宽屏并排展示。沿用沉浸背景开关与用户主色，未新增调色板依赖、定时关闭或唱片旋转。

歌词改为按实际文本高度定位和完整换行，同时间戳原文 / 译文合并、空行间奏提示、小 / 标准 / 大字号、系统字体缩放与减少动画；手动滚动暂停跟随，通过「回到当前」恢复，点击歌词仍可 Seek。保留无时间轴文本阅读、错误重试及每曲导入；原生新增测试捕获并修复重试 setState 回调意外返回 Future 的问题。

验证：静态分析无问题；歌词解析 / Widget 与既有播放通知 9 项相关回归通过（build/test_logs/immersive-regression.log）。Windows 原生 UI 集成通过 360×800、1200×850、合成封面与双语歌词、无歌词重试、手动浏览 / 回到当前、单一队列入口与无布局异常（immersive-ui-windows.log）。已查看合成截图 build/test_logs/ui/player-lyrics-mobile.png 与 player-immersive-wide.png。随后重新构建普通 lib/main.dart Windows Debug 入口成功（immersive-windows-build.log）。本轮未执行 Android 设备测试、全量单元测试或重新生成 Release ZIP / APK；现有内部安装包尚不包含本轮变化。

## 2026-10-27 可视化播放页编辑器

按用户指定的共享设计说明实现组件注册表、版本化布局数据、渲染器与独立编辑草稿；不新增播放器实例或替换来源 / 缓存 / 云歌单通路。入口为播放页「更多 → 编辑播放页」。提供沉浸封面、歌词优先和个人模板；分区内拖动、右下角缩放、4 / 8 dp 网格开关、中心 / 边缘 / 等距参考线，最多 80 步撤销 / 重做。组件可添加、锁定、隐藏、删除，支持区域、宽高、透明度、字号、对齐、预设颜色、封面圆形 / 圆角及背景样式；手机与宽屏自适应分区，小窗口保留最小组件尺寸并滚动。

保存并应用、另存、改名、恢复默认、JSON 导入导出已接入；模板与当前选择在现有 SQLite settings 一次写入，不修改 schema，关闭数据库前等待队列完成。导入先到草稿，拒绝未知版本 / 组件、越界数值、重复 ID 和超过 128 KiB 的文件。坏的持久化数据不自动覆盖。固定顶栏不受布局删除影响，删空也能重新编辑或恢复系统默认。编辑和预览均屏蔽组件指针操作，避免误触播放 / Seek。配置不包含曲目身份、音乐源、文件路径和凭据。

补测发现本地旁挂 LRC 会被 mpv 重复作为外部字幕自动加载，在 Windows 扩展路径上报「无法打开外部文件」，触发已有错误处理并暂停播放。现关闭 mpv 的 sub-auto，歌词继续由应用解析；同一合成 WAV + LRC 的原生测试已覆盖正在播放时进入编辑器、保存切换模板与暂停后进度保留。另修复浅色主界面进入深色播放页后图标继承黑色的问题，背景配置统一覆盖到顶栏与内容区。

本轮使用现有 ChangeNotifier、SQLite 和 Flutter 手势能力，不新增布局拖动 / 状态管理依赖。解除分区自由画布、复杂图层、逐字歌词、圆形进度、旋转封面、在线主题分享等后续阶段尚未实现。详见 [播放页布局编辑器](PLAYER_LAYOUT_EDITOR.md)。

本轮最终验证：静态分析无问题；全量单元 / Widget 测试 **93 项通过、5 项私密环境测试默认跳过**（build/test_logs/layout-full-suite.log）。Windows 原生编辑器集成通过：360×800、1200×850、320×640，拖动 / 缩放、撤销重做、编辑与预览不误触播放 / Seek、自定义控件正常开始播放、播放中编辑并切换模板不中断、模板恢复、删空组件后恢复入口及歌词显示（layout-native.log，最终运行未启用 headless）。既有 Windows UI 集成也通过（layout-ui-regression.log）。检查了合成截图 build/test_logs/layout/editor-selected-mobile.png、editor-wide.png 与 custom-lyrics-mobile.png；截图无私人曲库内容。已成功重建普通 lib/main.dart Windows Debug 入口（layout-windows-build.log），格式和 diff 空白检查通过。

初次播放中编辑测试揭示的旁挂 LRC 原生加载错误已修复并由最终同一用例通过验证；不把早期失败或 headless 排查运行计为最终通过。JSON 模型 / 存储的往返、非法文件拒绝及保留旧数据已有自动化覆盖；系统文件选择器的完整人工导入导出流程与 Android 设备尚未验收。未重新生成 Release ZIP / APK，现有内部安装包不含本轮编辑器。

按用户明确要求执行 `flutter build apk`：普通 `lib/main.dart` Release 通用 APK 构建成功，输出 `build/app/outputs/flutter-apk/app-release.apk`，84,967,215 字节（Flutter 显示 81.0 MB），包含本轮播放页编辑器与歌词 / 播放修复。缺少正式 key.properties，沿用既有 SYLPHY_INTERNAL_DEBUG_SIGNING 本机测试签名；进程内临时启用后恢复。apksigner 验证通过、ZIP CRC 完整性通过，包含 arm64-v8a / armeabi-v7a / x86_64 三种 ABI，未发现私密目录、签名配置或密钥文件被打包。日志 build/test_logs/layout-apk-build.log。本次未安装到设备，也未覆盖 build/internal-review 的旧分架构 APK。

## 2026-10-27 合并随机与循环模式

用户要求将随机播放、列表循环、单曲循环合并。迷你播放器、默认全屏与自定义布局统一使用 PlaybackModeButton，一个按钮依次切换列表循环 → 单曲循环 → 随机播放 → 列表循环，图标和 Tooltip 随状态更新。全屏主播放按钮保留居中，原独立随机 / 循环两个入口移除，编辑预览仍不可操作播放。

PlaybackCoordinator 一次更新 repeat / shuffle / order，三种状态互斥，随机模式循环整个队列；切换不加载新媒体，不改变歌曲、进度和暂停状态，保留历史。退出随机恢复自然顺序。旧顺序模式和缺省配置读取为列表循环，旧随机 + 单曲循环组合按单曲循环恢复；队列身份、当前索引、进度与历史继续保留，保存随机排列并在重启后恢复，无数据库 schema 变更。

验证：静态分析无问题，完整单元 / Widget 测试 98 项通过、5 项私密环境测试默认跳过（build/test_logs/mode-full-suite.log），新增覆盖三态循环、旧配置兼容、模式切换期间音频身份 / 进度 / 暂停状态保持、随机排列重启恢复及列表末尾回到第一首。Windows 原生编辑器 / 播放页交互通过（mode-native.log），验证默认与自定义布局共用单一入口、三态切换、保存和播放中编辑。主界面原生回归首次进程提前退出、未完成；独立重新运行通过 360×800 与宽屏布局及迷你播放器（mode-ui-regression-retry.log），不把首次中断计作通过。

已更新普通主入口通用 Release APK：build/app/outputs/flutter-apk/app-release.apk，约 81.0 MiB，包含合并后的模式按钮。沿用本机内部测试签名，签名验证及 ZIP 完整性检查通过；未发现私密目录或签名密钥文件被打包。普通 Windows Debug 主入口同步重建成功。日志 mode-apk-build.log 与 mode-windows-build.log。Android 本轮仅构建、未在设备上安装验证；旧 build/internal-review 分架构包未刷新。

## 2026-10-27 Emby 歌词时间轴修复

按用户提供的 API 与指定凭据执行只读排查：内嵌 Codec=text、IsTextSubtitleStream=true，Stream.txt 返回纯文本而无时间轴，Stream.srt 返回 55 条带起止时间的字幕；该样本的 LRC / VTT 转换为空、JSON 格式返回 404。实际响应仅保存在 Git 忽略的 .private，未把地址、账号、Token、媒体身份或歌词加入源码、公开日志和安装包。

EmbyAdapter 改为文本流优先 SRT 转换，外置 LRC 仍优先原格式；兼容原 Items / Videos 路径，不支持格式回退 TXT，保留认证头、前缀、禁止重定向与 1 MiB 上限。统一转换小时 / 分钟 / 秒 / 毫秒为 LRC，保留同时间译文顺序，间奏按字幕结束时间解除上一句高亮。旧 Emby 纯文本缓存尝试升级至 emby-timed-v2，旧文件保留为失败 / 无新内容时的回退；新手动导入独立保存并优先使用。旧版无来源标记的手动纯文本仍保留原件，但若需继续覆盖服务器时间轴，需重新导入一次。详情见 [Emby 歌词](EMBY_LYRICS.md)。

验证：格式和静态分析通过；109 项单元 / Widget 测试通过、5 项私密环境测试默认跳过（build/test_logs/emby-timing-full-suite.log）。包括 15 项歌词协议 / 解析 / Widget 回归和 5 项缓存迁移 / 导入 / 失败保留测试；私密实服 SRT 快照逐条验证 55 个起始时间全部保留，规范化后 62 行（含间奏空行），不输出实际歌词（emby-timing-snapshot.log）。Windows 原生编辑器 / 播放页回归通过（emby-timing-native.log）。实服验证为实际响应抓取加本地快照对照，不宣称在 Android 上完成真实服务器播放验收。

已重新生成普通 lib/main.dart 通用 Release APK（build/app/outputs/flutter-apk/app-release.apk，约 81.0 MiB），三个 ABI 的 libapp.so 均核对包含本轮时间轴缓存版本。沿用本机内部测试签名，apksigner、ZIP CRC 和指定凭据的源码 / 包内私密值扫描通过，凭据未输出。Windows Debug 普通入口同步构建成功。日志 emby-timing-apk-build.log、emby-timing-windows-build.log。本轮未在 Android 设备安装验收，也未刷新 build/internal-review 旧分架构包。

## 2026-10-27 播放控件、唱片旋转与自定义歌词分页

播放 / 暂停按钮改为支持圆角矩形，自定义布局的「播放控制」面板可调圆角与按钮宽度。队列入口移入模式、上一首、播放 / 暂停、下一首同一排控制区，保留主按钮居中；默认布局移除原下方重复队列按钮。内置模板删除独立队列元素，旧版内置 bottom/queue 元素读取时合并，另行插入或移动到其他区域的用户元素保留。

圆形封面新增「播放时旋转」属性并随模板保存；系统默认唱片样式可在更多菜单设置旋转，偏好持久化。统一 RotatingCover 按播放状态约 20 秒一圈，暂停保持角度、继续后接着旋转，切歌重置；编辑预览、方形封面、隐藏页面及减少动画模式不转。此实现不驱动或重建播放内核。

修复自定义布局直接进入 Renderer 而失去封面 / 歌词 PageView 的问题：正常展示始终支持从右向左进入独立歌词页，反向返回。两页共享一个固定控制区，横向滑动不移动进度与播放按钮，也不影响歌曲或播放进度。是否能进入歌词页不再取决于模板里有没有歌词组件。独立歌词页复用既有获取和时间轴逻辑。

当前验证：静态分析无问题；113 项单元 / Widget 测试通过、5 项私密环境测试默认跳过（build/test_logs/player-polish-full-suite.log）。新增测试覆盖旋转 / 暂停 / 恢复 / 隐藏 / 减少动画、旋转偏好恢复、按钮样式保存和旧布局兼容。Windows 原生播放页编辑器集成通过圆角和宽度实际渲染、保存后右向左滑动进歌词及返回、控制区固定不动、队列打开、播放和编辑恢复（player-polish-native.log）。本轮未做真实服务器联调，未读取私人曲库或凭据。

既有 Windows 主界面 / 默认播放器原生回归也通过（player-polish-ui.log），合成数据截图已查看 build/test_logs/layout/custom-swiped-lyrics.png。已重建普通 lib/main.dart Windows Debug 与通用 Release APK（约 81.0 MiB），APK 三种 ABI 均包含本轮按钮宽度和自定义分页实现，测试签名、ZIP 完整性与私密目录 / 密钥文件排除检查通过；日志 player-polish-apk-build.log、player-polish-windows-build.log。保留此前 Emby 时间轴和合并播放模式修复。Android 仅构建，未进行设备安装 / 手势 / 旋转验收，旧 build/internal-review 分架构包未刷新。


## 2026-10-27 播放页视觉审计落地与控制尺寸

按用户确认的审计方案统一默认与自定义播放页：顶栏保留收起 / 更多，将封面切换、歌词导入和字号移到更多；共用 PlayerBackdrop、PlayerProgress、PlayerControls，统一主题强调色、遮罩、时间与滑轨边界及主按钮默认尺寸。手机使用双圆点提示，保留右向左歌词手势、固定控制区和队列；歌词页统一小封面信息，隐藏常驻状态工具栏与定时歌词桌面滚动条。

同时间戳第一行为主句，后续行按约 65% 字号、较低字重和亮度显示，不自动推断语言；TextPainter 与富文本渲染使用相同度量，焦点调整至可用高度约 43%，保留长句换行、大字体、手动浏览 / 回到当前及 Seek。新模板收拢信息间距；旧自定义竖屏坐标保留。宽屏将封面与信息集中到左侧，右侧歌词、左下控制，内容最大宽度 1200；可选 wideFrame / wideRegion 使宽屏编辑独立保存，旧 v1 文件无需重写。编辑器仅突出所选区域，缩放手柄保持约 36 dp 屏幕尺寸。

按追加要求，播放控制组件新增按钮间距 0–32 dp、主播放按钮高度 48–96 dp，保留独立宽度 56–96 dp 和圆角；图标随主按钮高度变化，两侧按钮尺寸保持稳定。控件不随外框整体缩放，窄屏只限制实际间距而保留保存值，较大主按钮增加控制区最小高度。props.playHeight / controlSpacing 随模板保存，旧布局默认高 64 / 间距 12，不改数据库 schema。

验证：静态分析无问题（audit-analyze.log）；115 项单元 / Widget 测试通过、5 项私密环境测试默认跳过（audit-full-suite.log）。覆盖双语层级、实际文字高度与大字体焦点、模板旧值兼容 / 非法值拒绝、宽屏分组及独立坐标保存。Windows 编辑器原生回归通过 360×800、1200×850、320×640，验证主按钮实际 88×80 尺寸、间距变化和窄屏限制、96×96 按钮、固定队列位置、滑动歌词、播放中编辑与保存（audit-layout-native.log）。已检查合成截图 custom-lyrics-wide.png、custom-swiped-lyrics.png、custom-controls-small.png 和编辑器截图。

默认播放器 / 主界面原生回归首次测试进程提前退出、未完成（audit-ui-native.log）；独立重跑通过（audit-ui-native-retry.log），包括方形 / 唱片菜单、双语歌词、回到当前、手机 / 宽屏和单一队列入口；不将首次中断计作通过。检查了新的 player-lyrics-mobile.png 与 player-immersive-wide.png。随后普通 lib/main.dart Windows Debug 构建成功（audit-windows-build.log）。本轮未访问真实服务器或凭据，未做 Android 设备验证，未重新生成 APK / Release ZIP；现有 APK 不含此次视觉收敛与间距 / 高度配置。

## 2026-10-27 播放页区块与歌词预览

播放页默认布局改为封面、歌词信息、播放控制三个可切换顺序的区块，移除封面 / 歌词指示点。歌词信息区按可用高度显示最多三句当前歌词，点击打开完整歌词；歌词字号 20 / 24 / 28 和区块顺序写入 settings 持久化，可在设置和播放页「更多」调整。播放页按钮、进度和歌词高亮从当前封面提取色板，失败时回退主题色；播放页支持下滑退出。外观新增纯色背景，未设置背景图时默认启用，浅色 / 深色模式分别使用白 / 黑；已有背景图保持显示，重新选择背景图会关闭纯色模式。

验证结果：\dart format\ 与 \lutter analyze\ 通过；\lutter test --no-pub test/appearance_test.dart test/lyrics_preview_test.dart test/cover_palette_test.dart test/lyrics_view_test.dart test/player_layout_test.dart\ 通过；\lutter test integration_test/ui_refresh_test.dart -d windows\ 与 \lutter test integration_test/player_layout_test.dart -d windows\ 通过。截图输出到 \uild/test_logs/ui/player-disc-mobile.png\、\player-zones-mobile.png\、\player-lyrics-preview.png\、\player-immersive-wide.png\。本轮未重新构建 Android / Windows 发布包，正式签名与真机验收门槛不变。

## 2026-10-27 播放页全画布收敛、统一唱片与唯一歌词页

按用户反馈解决播放页审计问题，并把编辑方式收敛为整页自由画布：

- 播放页不再划分封面区、歌词信息区、播放控制区，也不再提供区块顺序。系统默认页和自定义模板共用同一个 `PlayerLayoutRenderer`；编辑器直接载入当前实际页面，按当前安全区、顶栏和最大 1200 dp 内容宽度计算画布，使用封面取色主题、当前封面和真实歌词。
- 编辑器提供 9 宫格（3×3）与 16 宫格（4×4）辅助线及吸附，移除了 4 / 8 dp、区域边框、分区比例和所在区域选项。封面只保留「大小」，圆形边界、选择框和缩放手柄使用同一正方形。
- 唱片形状与旋转改为 `Appearance` 的全局设置；新增共享 `PlayerCover`，播放页、编辑器预览、歌词页头图和折叠迷你播放器共用同一封面组件与形状。唱片模式统一使用黑胶纹路、中心孔、阴影和旋转；编辑器不再显示与播放页不一致的独立圆形开关。
- 完整歌词收敛为唯一的 `LyricsPage`：歌词预览或「更多 → 查看完整歌词」打开同一页面，带返回键、字号菜单、播放进度和控制；删除了底部弹层与自定义布局 PageView。歌词预览最多显示五行，只取每个时间戳的主行，不再把原文 / 译文用 `·` 拼成一行后截断。
- 修复播放键对比度：移除页面级 `iconTheme`，播放 / 暂停按钮显式使用 `primary / onPrimary`，自定义背景色按亮度选择前景。
- 布局数据升级为 v2 全画布格式，存储 key 仍为 `player_layouts_v1`，容器版本 2。v1 区域坐标在读取时按旧公式迁移为整页坐标，并生成宽屏坐标；旧文件在用户保存或选中模板前不覆盖。逐元素 `circle` / `rotate` 不迁移，统一由全局外观控制。
- 设置不再把全局歌词字号写回模板逐元素字号；全局面板只更新歌词预览、完整歌词页和布局中的歌词预览。

验证：

- `flutter analyze` 无问题（`build/test_logs/refactor-analyze-final.log`）。
- 全量单元 / Widget 测试 **127 项通过、5 项私密环境测试默认跳过**（`build/test_logs/refactor-full-suite-final.log`）。
- Windows 原生 UI 集成通过 360×800 / 1200×850：统一完整歌词页、返回、预览与重试、方形 / 唱片切换、主播放键前景为 `onPrimary`、封面取色和下滑退出（`build/test_logs/refactor-ui-final.log`）。
- Windows 原生布局 / 编辑器集成通过 360×800 / 1200×850 / 320×640：从当前唱片页进入编辑器仍为唱片、保存后保持、封面与圆形选择边界重合、9 宫格显示、拖动 / 缩放 / 撤销重做、保存切换模板不中断播放、320 小窗完整歌词页无溢出（`build/test_logs/refactor-layout-native-final.log`）。
- 合成截图：`build/test_logs/layout/editor-mobile.png`、`editor-selected-mobile.png`、`custom-player-mobile.png`、`build/test_logs/ui/player-lyrics-mobile.png`、`player-immersive-wide.png`；均只含合成曲目和封面。
- 已重新构建普通 `lib/main.dart` Windows Debug 入口（`build/test_logs/refactor-windows-build.log`）。正式签名、真机与发布门槛不变。

## 2026-10-27 内部验收打包

按用户「打包」请求，使用 `tool/build_review.ps1` 从普通 `lib/main.dart` 入口重新构建 Android Release / split-per-ABI 与 Windows Release，并通过 `tool/package_review.py --mode optimized` 打包。使用现有私密测试凭据文件做内容扫描，未输出文件内容；扫描通过，未发现凭据进入已跟踪源码或包内容。

- `build/internal-review/SylphyMusic-android-release-internal-arm64-v8a.apk`：**29.43 MB**，versionCode 2002，仅 arm64-v8a。
- `build/internal-review/SylphyMusic-android-release-internal-armeabi-v7a.apk`：**26.40 MB**，versionCode 1002，仅 armeabi-v7a。
- `build/internal-review/SylphyMusic-android-release-internal-x86_64.apk`：**31.74 MB**，versionCode 4002，仅 x86_64。
- `build/internal-review/SylphyMusic-windows-release-internal.zip`：**21.84 MB**，完整解压后运行 `SylphyMusic/sylphy_music.exe`。
- 追加的右向左滑动歌词、迷你歌词缩放手柄、浅深色跟随、可选封面模糊、54 dp 底栏、独立迷你歌词字号与音乐库胶囊筛选已重新打入上述四份产物；包内容重新扫描、签名和 SHA-256 核对通过。
- 包名 `com.ymltsh.sylphymusic`，versionName 0.2.0，minSdk 24，targetSdk 36；三份 APK 均由本机 Android Debug 测试证书签名，签名方案 v2，三份证书 SHA-256 一致。没有正式 `key.properties`，因此仍不是正式发布包。
- 三份 APK 与 ZIP 的 SHA-256 均与 `SHA256SUMS-optimized.txt` 一致；Windows ZIP 与 APK ZIP 完整性检查通过，APK 的 ABI、包名、版本和 SDK 信息已核对。

本轮完成的是内部验收打包，未在 Android 设备安装运行，也未执行 Windows Release 启动或真机发布验收；APK / ZIP 使用合成数据与本地构建，正式签名、物理设备、Linux 和完整发布闸门仍按 [RELEASE_GATES](RELEASE_GATES.md) 执行。打包日志：`build/test_logs/review-build.log`。

## 2026-10-27 播放页滑动歌词与迷你歌词缩放

按追加需求补齐两个交互：

- 播放页内容区域支持从右向左滑动进入完整歌词页。该手势调用唯一的 `LyricsPage`，与点击歌词预览、菜单「查看完整歌词」共用同一页面，不恢复 PageView 或第二套歌词实现。滑动与页面下滑退出、控件点击和迷你歌词缩放手柄分开处理。
- 播放页的「歌词预览」作为独立 mini 歌词控件保留，右下角增加尺寸手柄；直接拖动可同时调整宽高，松手后保存。系统默认布局首次调整会创建一份自定义模板，避免把只读默认模板变成隐式全局偏好；已有自定义模板则直接更新。手柄使用原始指针事件，与页面横滑 / 下滑手势互斥，避免拖动手柄时误开歌词页或退出播放器。
- 迷你歌词区仍是布局组件，9 / 16 宫格编辑器和手柄两种调整方式都写入同一套全画布坐标；完整歌词页仍是独立路由。

验证：

- `flutter analyze` 无问题（`build/test_logs/swipe-analyze-final.log`）。
- 全量单元 / Widget 测试 **127 项通过、5 项私密环境测试默认跳过**（`build/test_logs/refactor-full-suite-final.log`）。
- Windows 原生 UI 集成通过：播放页右向左滑动进入歌词、返回；迷你歌词手柄拖动后歌词预览尺寸改变并创建自定义布局；主播放键、封面和下滑退出保持正常（`build/test_logs/swipe-ui-final.log`）。
- Windows 原生布局 / 编辑器集成继续通过 360×800 / 1200×850 / 320×640（`build/test_logs/swipe-layout-final.log`）。
- 合成截图：`build/test_logs/ui/player-mini-lyrics-resized.png`，只含合成数据。
- 已重新使用 `tool/build_review.ps1` 打包：arm64-v8a 29.22 MB、armeabi-v7a 26.16 MB、x86_64 31.46 MB、Windows ZIP 21.69 MB；四份产物 SHA-256 与签名复核通过（`build/test_logs/review-build.log`）。
- 集成测试后已重新构建普通 `lib/main.dart` Windows Debug 入口（`build/test_logs/swipe-windows-build.log`）。
- 尚未在 Android 设备验证滑动和直接缩放。正式签名与发布门槛不变。

## 2026-10-27 播放页跟随系统深浅色与可选封面模糊

按用户要求修正播放页主题：

- 播放页不再强制局部深色主题；它使用应用当前 `Theme.brightness`，因此跟随系统浅色 / 深色，也跟随用户手动选择的浅 / 深模式。封面取色同样按当前明暗提取并缓存。
- `PlayerBackdrop` 以纯色背景设置（白 / 黑）或主题 Surface 为基础；封面模糊改为默认关闭的可选层，可在设置或播放页「更多 → 封面模糊背景」开启。浅色模式使用白色系遮罩、深色模式使用黑色系遮罩。
- 纯色背景设置现在同时作用于一级页面和播放页基础底色，不再是只有一级页面才生效的设置；播放页局部布局仍可选择主题渐变、纯色或封面模糊。
- 播放页、完整歌词页和布局编辑器预览共享当前明暗、封面取色和背景规则；歌词页在浅色模式下验证了返回、字号、进度和播放控制的对比度。
- 「沉浸背景」设置更名为「封面模糊背景」，默认关闭；未显式保存过的旧安装按新默认值处理。布局编辑器的「封面模糊」选项提示它受该总开关控制。

验证：

- `flutter analyze` 无问题（`build/test_logs/theme-analyze-final.log`）。
- 全量单元 / Widget 测试 **127 项通过、5 项私密环境测试默认跳过**（`build/test_logs/theme-full-suite-final.log`）。
- Windows 原生 UI 集成通过：深色播放页、切到浅色后的白色纯色底、封面模糊菜单开关、浅色封面模糊、浅色完整歌词页、迷你歌词缩放、右向左滑动、下滑退出（`build/test_logs/theme-ui-final.log`）。
- Windows 原生布局 / 编辑器集成继续通过 360×800 / 1200×850 / 320×640（`build/test_logs/theme-layout-final.log`）。
- 合成截图：`build/test_logs/ui/player-light-solid.png`、`player-light-cover-blur.png`、`player-lyrics-light.png`；播放页深色对比截图仍为 `player-disc-mobile.png` 与 `player-immersive-wide.png`。
- 已重新打包内部产物：arm64-v8a 29.22 MB、armeabi-v7a 26.16 MB、x86_64 31.46 MB、Windows ZIP 21.69 MB；SHA-256、签名和 ZIP 完整性复核通过（`build/test_logs/review-build.log`）。
- 集成测试后已重新构建普通 `lib/main.dart` Windows Debug 入口（`build/test_logs/theme-windows-build.log`）。
- 尚未在 Android 设备验证系统深浅色切换与封面模糊；正式签名与发布门槛不变。

## 2026-10-27 底栏高度调整

按用户要求，将手机底部 `NavigationBar` 高度从 72 dp 调整为 **54 dp**（减少 1/4）：

- 只调整底栏总高度，保留 `maintainBottomViewPadding`，继续由 NavigationBar 自身安全区避让系统手势条 / 三键导航，不额外叠加底部 Insets。
- 图标、文字、选择指示和迷你播放器位置随高度自然上移，没有新增溢出。
- 宽屏 NavigationRail 不受影响。
- 更新 Android 系统栏原生测试的期望高度为 `54 + 底部 inset`。
- `integration_test/ui_refresh_test.dart` 在 360×800 实际断言 NavigationBar 高度为 54，并完成原有导航 / 播放页流程。

验证：`flutter analyze` 无问题（`build/test_logs/navbar-analyze.log`）；全量单元 / Widget 测试 127 项通过、5 项默认跳过（`build/test_logs/navbar-full-suite.log`）；Windows 原生 UI 集成通过并实际断言底栏高度 54（`build/test_logs/navbar-ui.log`）；Windows Debug 重新构建（`build/test_logs/navbar-windows-build.log`）。Android 系统栏测试已同步为 `54 + inset`，但本轮未连接 Android 设备执行。内部包已按 `review-build.log` 重新生成并通过 SHA-256 / 签名 / ZIP 完整性核对。文件：`lib/ui/app_shell.dart`。

## 2026-10-27 迷你歌词字号独立设置

播放页的迷你歌词区现在有独立字号，不再跟随完整歌词页：

- `Appearance` 新增 `miniLyricFontSize`（16 / 20 / 24，默认 20）和 settings key `ui_mini_lyrics_font_size`；完整歌词继续使用 `lyricFontSize`（20 / 24 / 28），两者分别持久化。
- 播放页「更多 → 迷你歌词字号」打开选择面板；设置 → 外观与体验新增「迷你歌词字号」，原「歌词字号」更名为「完整歌词字号」。
- 迷你歌词区、布局编辑器预览使用迷你字号；完整歌词页和其顶部字号菜单继续使用完整歌词字号。
- 布局编辑器歌词组件说明已更新，不再声称预览与完整歌词共用字号。

验证：`flutter analyze` 无问题（`build/test_logs/minilyrics-analyze-final.log`）；全量单元 / Widget 测试 127 项通过、5 项默认跳过（`build/test_logs/minilyrics-full-suite.log`）；Windows 原生 UI 集成通过，实际把迷你字号从 20 切到 24 并断言 `LyricsPreview.fontSize` 更新（`build/test_logs/minilyrics-ui-1.log`）；Windows 布局 / 编辑器集成继续通过（`build/test_logs/minilyrics-layout.log`）。已重新打包内部产物（arm64-v8a 29.22 MB、armeabi-v7a 26.16 MB、x86_64 31.46 MB、Windows ZIP 21.70 MB），SHA-256、签名与 ZIP 完整性复核通过（`build/test_logs/review-build.log`）；集成测试后重新构建普通 Windows Debug（`build/test_logs/minilyrics-windows-build.log`）。尚未在 Android 设备验证字号设置。

## 2026-10-27 音乐库胶囊筛选栏

按用户要求，将音乐库的「歌曲 / 专辑 / 艺术家」连接式分段控制器改为胶囊筛选栏：

- 使用 3 枚独立 `ChoiceChip`，`StadiumBorder` 胶囊形；选中项为主题主色 + onPrimary 图标 / 文字，未选中项为 `surfaceContainerHighest` 半透明底 + onSurfaceVariant。
- 保留图标、横向滚动、单选手感和原有 `libraryView` 状态；窄屏可横向滚动，不再出现连接式分段边界。
- 未改动独立搜索页的分类控件及其测试语义。
- 集成测试断言 3 枚 `ChoiceChip` 存在、初始「歌曲」选中、切换「专辑」后对应选中；使用 `library-filter-*` key，避免点到其他同名文字。

验证：`flutter analyze` 无问题（`build/test_logs/chips-analyze-final.log`）；Windows 原生 UI 集成通过（`build/test_logs/chips-ui-final.log`，含 360×800 视觉截图 `build/test_logs/ui/library-sort-mobile.png`）；全量单元 / Widget 测试 127 项通过、5 项默认跳过（`build/test_logs/chips-full-suite.log`）。尚未在 Android 设备验证横向滚动与触摸手感。

## 2026-10-27 媒体资源持久化实现

实现 MediaAssetStore 与 LyricsStore，数据库升级 v6，远程封面 / 歌词统一记录身份、版本、文件、摘要、时效和访问时间。不可变内容文件经唯一 TEMP / flush / rename，再事务提交索引；启动对账清除残片、缺文件记录和无索引对象。封面按实际图片身份与 tag 复用，避免歌曲修改时间误失效；支持 HTTP 条件请求。远程歌词有效期内直接命中，过期先展示本地再刷新，同源同 key 请求合并，后台更新通知页面，不再每次重复拉取纯文本。显式重试强刷，手动导入优先且不参加普通淘汰。

按来源隔离和内容去重复用；封面 200 MiB、远程歌词 20 MiB 配额由 SQL 分批 LRU 管理，读取租约保护旧文件；元数据采用 64 MiB 加本次写入量预留，磁盘不足保留旧版本。来源停用和删除阻止晚到写入，退出等待资源任务。保留旧未区分手动 / 下载歌词作为恢复副本，迁移标记避免清理后重复导回。具体边界见 MEDIA_ASSETS.md。

存储、服务和页面测试覆盖迁移、重开离线命中、SWR、并发合并、版本竞态、损坏 / 磁盘不足、配额、手动保护和页面自动更新。Windows 与 API 35 Android 原生测试均通过：使用本机模拟 Emby 和合成图片，关闭服务器，重建应用服务及 SQLite，以空凭据库再次读取、解码和显示封面 / 歌词。Windows 受执行环境目录写入限制，使用工程内独立测试目录及进程 TEMP / TMP，通过后未修改系统权限。原生日志为 assets-native-windows.log 和 assets-native-android.log；不以服务重建代替物理设备强杀验收。

最终完整测试 159 项通过、5 项私密环境测试默认跳过，静态分析与 Dart 格式检查通过。重建普通入口 Release 优化包：arm64 29.28 MB、32 位 ARM 26.22 MB、x86_64 31.59 MB、Windows ZIP 21.72 MB。两组测试凭据内容扫描、APK 签名、产物摘要及 ZIP CRC 验证通过；API 35 模拟器已成功覆盖安装 x86_64 优化包并冷启动。日志 assets-full-suite.log、assets-review-build.log 位于 build/test_logs。仍使用本机内部测试签名，未推送远端。

## 2026-10-28 Android applicationId 修改

按用户要求，将 Android 包名从 `music.sylphy.sylphy_music` 改为 **`com.ymltsh.sylphymusic`**，并重新打包 APK：

- `android/app/build.gradle.kts` 的 `namespace` 与 `applicationId` 同步修改。
- Kotlin 源文件移动至 `android/app/src/main/kotlin/com/ymltsh/sylphymusic/`，`MainActivity.kt` 与 `CacheForegroundService.kt` 的 package 声明同步更新。
- `tool/bootstrap_platforms.py` 的原生 runner 校验路径同步更新。
- Android Manifest 仍使用相对 Activity / Service 名称，构建后的清单已解析为 `com.ymltsh.sylphymusic.MainActivity` 与 `com.ymltsh.sylphymusic.CacheForegroundService`。
- Linux APPLICATION_ID、Windows 桌面标识和 Dart package 名称 `sylphy_music` 未改变；本轮只变更 Android 应用身份。

验证：`flutter analyze` 无问题；使用 `tool/build_review.ps1` 重新构建并打包成功。三份 APK 经 `aapt dump badging` 核对：包名均为 `com.ymltsh.sylphymusic`、versionName 0.2.0、minSdk 24、targetSdk 36，versionCode 分别为 2002 / 1002 / 4002，ABI 分别为 arm64-v8a / armeabi-v7a / x86_64；启动 Activity 为新包名。`apksigner` 验证 APK Signature Scheme v2 通过，三份均使用同一本机 Android Debug 测试证书。SHA-256 与清单一致，APK ZIP 完整性和内容扫描通过（205 个已跟踪文件）。

产物：arm64-v8a 29.43 MB、armeabi-v7a 26.40 MB、x86_64 31.74 MB；Windows ZIP 21.84 MB。日志 `build/test_logs/package-rename-review-build.log`。未在 Android 设备安装运行。由于 applicationId 改变，新包是独立的 Android 应用身份，旧包数据不会自动迁移；尚未配置正式签名，因此仍不是正式发布包。

## 2026-10-28 应用显示名本地化

按用户澄清，不显示双语名称，也不建立第二个桌面名称；同一应用按系统语言显示单一名称：

- Android Manifest 的 `android:label` 改为 `@string/app_name`。默认资源为 `Sylphy Music`，新增 `values-zh/strings.xml` 为「风灵音乐」。
- 首页标题与 MaterialApp 标题统一通过 `lib/ui/app_identity.dart` 获取名称：英文系统为 `Sylphy Music`，中文及其他非英文系统为「风灵音乐」。MaterialApp 的原双语 title 已移除。
- Android 包名仍为 `com.ymltsh.sylphymusic`，未新增第二个应用身份；三份 APK 只是 ABI 拆分。

验证：`flutter analyze` 无问题；Windows UI 集成测试切换英文 / 中文系统并分别断言 `Sylphy Music` 与「风灵音乐」，测试通过。重新打包后 `aapt dump badging` 显示 `application-label:'Sylphy Music'`、`application-label-zh:'风灵音乐'`；包名、versionCode、SDK、ABI 与 v2 签名均保持通过，SHA-256 / ZIP 完整性检查通过。产物尺寸保持不变：arm64-v8a 29.43 MB、armeabi-v7a 26.40 MB、x86_64 31.74 MB；Windows ZIP 21.84 MB。尚未在 Android 真机切换语言安装验证。

## 2026-10-28 Android 后台播放前台服务修复

应用 `SylphyMusic-android-background-playback.patch`。补丁与当前 `playback.dart` 的上下文已有差异，`git apply --check` 不能直接通过，因此按补丁逻辑逐处合并到现有实现：

- 新增 `_playRequested`，让“用户想播放”的意图独立于底层播放器在切歌间隙短暂上报的 `playing=false`；`audio_service` 的 `PlaybackState.playing` 改用该意图，避免 Android 在换曲时退出前台服务。
- 新增 `_finishingTrack`，完成回调期间上报 buffering，并防止同一完成事件重复触发切歌。
- `_loadCurrent` 在打开下一首和申请音频焦点前先发布状态；打开期间收到暂停则不再自动播放，并在 finally 重新发布最终状态。
- `play` / `pause` / 自动 `next` / `_finished` / `_failed` / 重连 / 清空队列 / shutdown 均同步维护播放意图；移除当前曲目时用播放意图决定是否继续。
- 用户暂停仍然立即把 `PlaybackState.playing` 置为 false，不会因为过渡保护而继续占用前台服务。

验证：`flutter analyze` 无问题；全量单元 / Widget 测试 **166 项通过、5 项默认跳过**（`build/test_logs/background-playback-full-suite.log`），包含真实 libmpv 播放、暂停、切歌、队列移除与恢复测试。日志 `build/test_logs/background-playback-analyze.log`。由于没有连接 Android 真机，尚未实测锁屏跨曲和 FGS 存活的系统行为；本轮未重新打包 APK。

## 2026-10-28 测试签名 0.2.1+3 首次发布

按用户「测试签名即可」的明确授权，完成首个可更新版本的本地构建和 GitHub Release：

- `pubspec.yaml` 版本从 0.2.0+2 提升到 **0.2.1+3**，提交 `54b5f84`，标签 `v0.2.1+3` 已推送。
- 使用 `tool/build_review.ps1` 以本机 Android Debug 测试证书构建三 ABI APK；`aapt` 核对包名 `com.ymltsh.sylphymusic`、versionName 0.2.1、versionCode 2003 / 1003 / 4003、minSdk 24、targetSdk 36，`apksigner` v2 验签通过。
- GitHub Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.1%2B3
  - `sylphy-music-0.2.1-3-arm64-v8a.apk` 29.43 MB
  - `sylphy-music-0.2.1-3-armeabi-v7a.apk` 26.40 MB
  - `sylphy-music-0.2.1-3-x86_64.apk` 31.74 MB
  - `SHA256SUMS.txt`
- `version.json` 已更新为 stable 0.2.1+3 并指向上述资产；`version-beta.json` 保持 `latest: null`。
- 应用内更新入口保持手动检查；未接入自动下载 / 静默安装。

限制：这是**测试签名**的 stable 清单，不是正式签名发布；17 项正式发布门槛仍未通过。由于 applicationId 从旧包名变更，旧包用户不会自动升级且旧数据不会迁移。尚未在 Android 真机安装验证锁屏后台播放、覆盖安装和更新检查。发布脚本因生产签名 / 正式门槛被明确绕过，改由内部构建和 GitHub API 上传；后续正式发布应恢复 `release.py` 流程。

## 2026-10-28 用户主动启用的诊断日志

应用 `SylphyMusic-diagnostic-logging.zip`。原安装脚本因播放器暂停保护和设置页拆分，无法通过当前代码的锚点预检；已按同一逻辑合并到当前结构：

- 新增 `DiagnosticLogs`：默认关闭，状态持久化在既有 settings 表；3 × 512 KiB JSON Lines 轮转、串行写队列、导出前等待队列、清除与关闭；只接受白名单 scope / event / detail 字段，不写曲名、来源 ID、URL、路径、异常正文或堆栈。
- 应用装配：创建 `diagnostics` 目录并恢复开关；注入播放器与媒体代理；退出时先停生产任务、再 flush / 关闭诊断。设置页新增「诊断与反馈」：记录开关、导出、系统分享和清除；Linux 分享转为导出。应用生命周期与播放、缓冲、完成、恢复、代理请求结果写入安全事件。
- 依赖新增 `share_plus` / `cross_file`，重新生成 Windows 插件注册并更新 Dart 许可证清单；Android 原生 Debug 构建通过。
- 新增服务测试 6 项；全量测试 **172 项通过、5 项私密测试默认跳过**（`build/test_logs/diagnostics-full-suite.log`）；Windows UI 集成通过，实际开启诊断、写入日志文件、关闭并截图（`build/test_logs/diagnostics-ui-2.log`、`build/test_logs/ui/settings-diagnostics-mobile.png`）。`flutter analyze` 无问题。
- 本轮未提交、未推送、未重新打包正式版本；已发布的 0.2.1+3 不包含此功能。后续发布需要使用新版本号和新的构建号。
- 未连接 Android 真机验证锁屏长时记录、系统分享附件接收和清除后的真实文件行为。

## 2026-10-28 Android 系统媒体封面修复

应用 `apply_sylphy_media_artwork.py`。脚本因当前播放器已加入诊断日志导入，无法通过锚点预检；已按同一逻辑合并：

- 新增 `mediaItemForTrack`，Android 媒体通知的 `MediaItem.artUri` 使用实际存在的本机封面文件 URI。
- `PlaybackCoordinator` 连接 `ArtworkStore`，对当前曲目封面保留租约并在切歌 / 退出时释放；监听封面缓存更新，重新加载并发布通知元数据。
- 媒体元数据只在曲目、可见元数据或封面 URI 变化时发送，避免播放进度更新造成重复通知刷新。
- Android 启动媒体服务前接入封面仓库；非 Android 不注册该逻辑。
- 保留现有播放意图、诊断日志和播放状态发布路径。

验证：`flutter analyze` 无问题；`test/artwork_test.dart` **10 项通过**（含新增的封面 URI 可读测试）；全量测试 **173 项通过、5 项私密测试默认跳过**；Android Debug APK 构建成功。

限制：尚未在 Android 真机验证锁屏 / 通知栏 / 蓝牙媒体面板能否读取该 `file://` 封面 URI；Android SystemUI 对应用私有文件 URI 的实际访问行为必须真机确认。当前工作树仍未提交、未推送，版本仍为已发布的 0.2.1+3；该发布包不包含本次诊断日志和媒体封面修改，下一次发布需要新版本号与构建号。

## 2026-10-28 Android 备用桌面图标方案

应用 `SylphyMusic_launcher_icon_switch.zip`，并接入用户提供的 7 张图标（`logo/1.png` 至 `logo/7.png`）：

- Android Manifest 改为 `LauncherIconDefault` 启动别名；备用图标使用生成脚本创建的 `activity-alias`，默认只启用默认图标。
- 新增原生 `LauncherIconManager` 与 Flutter `LauncherIconPicker`：设置 → 外观与个性化 → 应用图标（仅 Android 显示），由 PackageManager 保存所选组件状态，不写数据库。
- 7 张源图转换为真实 PNG（其中 3–6 原文件实际为 WebP）并命名为：线形蓝、实心蓝、青绿线形、青绿实心、黑底圆点、白底圆点、银发精灵；默认图标仍为 `assets/icon.png`。
- 生成 7 个备用 alias、`mipmap-nodpi` 资源和 `android/app/src/main/assets/launcher_icons.json`；预览资源加入 Flutter assets。
- Android 13+ 使用原子组件状态切换；旧版本先启用新入口再禁用其余入口，`DONT_KILL_APP` 降低中断风险。

验证：`flutter analyze` 无问题；`test/launcher_icon_service_test.dart` 2 项通过；全量测试 **175 项通过、5 项默认跳过**；Android Debug APK 构建成功，`aapt` 确认 8 个 alias（1 个默认 + 7 个备用）和对应 mipmap，启动器资源打包。未在 Android 真机验证图标切换、启动器刷新、播放中切换和重启保持；桌面平台图标不变。

这些修改已随 `0.2.2+4` 测试签名版本发布；已发布 0.2.1+3 不包含诊断日志、媒体通知封面和本图标方案。

## 2026-10-28 测试签名 0.2.2+4 发布

- 版本提交 `5584814`，标签 `v0.2.2+4`；GitHub Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.2%2B4
- 三份 APK 使用本机 Android Debug 测试证书：arm64-v8a 32.94 MB、armeabi-v7a 29.94 MB、x86_64 35.25 MB；versionName 0.2.2，versionCode 2004 / 1004 / 4004。
- `aapt` 核对包名 `com.ymltsh.sylphymusic`、本地化应用名、8 个 launcher alias 与 mipmap；`apksigner` v2 验签通过。
- `version.json` 更新为 stable 0.2.2+4，历史保留 0.2.1+3；`version-beta.json` 保持 `latest: null`。
- 仍为测试签名，非正式发布；正式发布门槛尚未通过。尚未在 Android 真机验证图标切换、诊断日志、媒体通知封面、后台播放和覆盖安装。

## 2026-10-28 默认图标改为线条蓝

按用户要求移除旧的绿色音符默认图标：`assets/icon.png` 与 Android `mipmap-*/ic_launcher.png` 全部替换为 `logo/1793130613776.png` 的线条蓝缩放版本（此前曾使用 `logo/1.png`，现由该图替代）；备用图标目录移除重复的「线形蓝」，当前为 6 个备用图标 + 1 个线条蓝默认图标。原生默认选项标签保持「线条蓝（默认）」，launcher alias 与 mipmap 资源已同步。该变更已随 0.2.3+5 测试签名版本发布；0.2.2+4 仍是旧的默认图标方案。

验证：`flutter analyze` 无问题；`test/launcher_icon_service_test.dart` 2 项通过；全量测试串行运行 **175 项通过、5 项默认跳过**；Android Debug APK 构建成功，`aapt` 确认 7 个 alias（线条蓝默认 + 6 个备用）和对应 mipmap。并行全量测试曾出现一次 `media_proxy_test` 未完成，单独及 `--concurrency=1` 重跑均通过。未在 Android 真机验证默认图标是否立即刷新；Windows 桌面图标未改动。

## 2026-10-28 首页每日一言、随机探索与 API 设置

按 `SylphyMusic-r.zip` 应用首页、歌单与 API 设置修改：

- 歌单页移除「我的歌单」标题，同步云歌单图标移至「新建歌单」左侧。
- 首页横幅副标题接入每日一言，默认 `https://v1.hitokoto.cn/?encode=json`；同一自然日成功获取后写入 SQLite 缓存，失败保留旧内容或默认文案。
- 首页「探索音乐库」改为读取完整目录队列、随机打乱后开始播放并切换音乐库；空库和错误分别提示。
- 设置 → 网络与接口 → API 设置：可修改每日一言 API 与 GitHub 加速前缀；留空保存恢复默认，仅接受 HTTPS。
- 更新检查、APK / Windows 下载按钮和发布页链接统一使用已配置的 GitHub 加速前缀；清单本身仍只允许本项目 GitHub Release 资源。加速请求失败不再回退 GitHub 原始地址。
- 新增 `ApiSettings` 服务及测试；更新检查测试改为验证自定义 gateway 和无回退行为。

验证：`flutter analyze` 无问题；全量测试串行 **180 项通过、5 项默认跳过**；Windows UI 集成通过；Android Debug APK 构建成功。默认 GitHub 加速清单返回 200，默认每日一言接口返回 200。修复了生成补丁中 API 测试未声明 UTF-8 响应头导致的失败，并把设置页 UI 测试的懒加载滚动改为先回顶再定位。

上述修改已随 0.2.3+5 测试签名版本发布。未在 Android 真机验证每日一言、加速下载和随机播放。

## 2026-10-28 测试签名 0.2.3+5 发布

- 版本提交 `dd19777`，标签 `v0.2.3+5`；GitHub Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.3%2B5
- 三份 APK 使用本机 Android Debug 测试证书：arm64-v8a 32.91 MB、armeabi-v7a 29.95 MB、x86_64 35.22 MB；versionName 0.2.3，versionCode 2005 / 1005 / 4005。
- `aapt` 核对包名 `com.ymltsh.sylphymusic`、本地化应用名、7 个 launcher alias 与 mipmap；`apksigner` v2 验签通过。
- `version.json` 更新为 stable 0.2.3+5，历史保留 0.2.2+4 与 0.2.1+3；`version-beta.json` 保持 `latest: null`。
- 仍为测试签名，非正式发布；正式发布门槛尚未通过。尚未在 Android 真机验证首页每日一言、随机播放、加速下载、默认图标、诊断日志、媒体通知封面、后台播放和覆盖安装。


## 2026-10-28 WebDAV 主动读取内嵌封面与歌词

- 新增共享 WebDavTags：显示封面 / 读取歌词时主动请求有界音频标签区，支持 MP3 ID3v2、FLAC 评论 / 图片及 M4A / MP4 moov；MP4 可跳过音频数据定位末尾标签。目录同步仍不逐首下载音频。
- 修复 USLT 中文、UTF-8 / UTF-16 LE / BE 歌词解码，支持毫秒 SYLT 转 LRC；内嵌图片优先正面封面。缺失或损坏时回退旁置文件，手动导入歌词始终优先。
- 封面和歌词按资源版本持久化，目录共用图片不再导致不同曲目内嵌封面串用；完整音频缓存可离线提取。读取最多三个并发、累计 12 MiB / 64 请求，校验 Range / 长度 / 版本，来源停用和退出取消任务。
- 验证：flutter analyze 无问题；全量串行测试 192 项通过、5 项私密测试默认跳过；提供的 WebDAV 测试源完成只读 Range、内嵌歌词及图片解码验证；Windows / Android API35 模拟器原生测试均验证提取前无 READY、封面显示与服务 / 数据库重启后离线复用。
- 按用户最新授权已发布 0.2.4-beta+6 Android 测试签名更新，使用 beta 清单；正式渠道保持 0.2.3+5。未做 Android 真机验收；Linux 继续暂缓。

发布证据：源码提交 `5f14e0f`，测试版标签 `v0.2.4-beta+6`；beta 清单提交 `ac48377`。Release 提供三份 APK 和 SHA256SUMS.txt，远端四个资产的大小 / SHA-256 与本地一致；arm64 原始及配置加速下载链接均返回 HTTP 200。arm64-v8a 31.45 MiB、armeabi-v7a 28.59 MiB、x86_64 33.71 MiB，三个 APK 验签通过，证书与 0.2.3+5 相同；versionName 0.2.4-beta，versionCode 分别为 2006 / 1006 / 4006。x86_64 Release 在自建模拟器覆盖安装并启动成功。发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.4-beta%2B6 。

## 2026-10-28 应用 WebDAV Artist / Album 元数据补丁

应用用户提供的 SylphyMusic-WebDAV-metadata.patch，并适配现有测试与格式规范：提取 ID3 / FLAC / MP4 文本标签，SQLite 升级至 v7，按资源版本持久化并在重扫时合并；新增进程内分页渐进补全及可见曲目优先调度，分组刷新使用两秒节流。

补充修复：旧版数据库测试正确构造 v1 / v5 结构；退出时先停止补全生产并等待可见任务，异步查询后复核取消代次。增加真实 v6→v7 迁移、来源停用 / 删除后拒绝过期标签、可见任务退出等待的回归覆盖。

验证：flutter analyze 无问题；全量串行测试 197 项通过、5 项私密测试默认跳过；Windows 原生集成验证内嵌标题 / 艺术家 / 专辑落库、封面 / 歌词与离线重启复用。此次未重新运行 Android / Linux 原生测试，未生成或发布新版本安装包；当前发布包仍为 0.2.4-beta+6。

## 2026-10-28 WebDAV 元数据测试更新准备

按用户授权准备 0.2.4-beta2+7，发布到 beta 渠道，Android 使用已有测试签名及三个 ABI 的 Release 包。包含本节前的元数据补丁与 v7 迁移修复；正式渠道保持 0.2.3+5。

本轮复核：flutter analyze 无问题，全量测试 197 项通过、5 项默认跳过；Android API35 模拟器原生集成通过，验证内嵌标题 / 艺术家 / 专辑持久化与离线重启复用。模拟器安装集成测试 Debug 包时因版本号低于上轮按 ABI Release 包，由 Flutter 工具卸载重装自建 AVD 内的测试应用；不涉及真机或用户数据目录。

## 2026-10-28 发布 0.2.4-beta2+7 Android 测试更新

源码提交 `fa59a50`，测试版标签 `v0.2.4-beta2+7`，beta 清单提交 `ba33bc4`。发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.4-beta2%2B7 。正式渠道保持 0.2.3+5，beta 历史保留 0.2.4-beta+6。

三份 APK 与 SHA256SUMS.txt 已公开，远端四个资产的大小与 SHA-256 均与本地一致；arm64 原始和配置加速下载链接返回 HTTP 200。arm64-v8a 31.51 MiB、armeabi-v7a 28.62 MiB、x86_64 33.71 MiB；versionName 0.2.4-beta2，versionCode 分别为 2007 / 1007 / 4007。签名与现有测试版本相同，凭据扫描通过。自建 Android API35 模拟器从 beta+6 Release 覆盖安装 beta2+7 并启动成功。仍为测试签名，尚待 Android 真机验收，Linux 验收继续暂缓。

## 2026-10-28 Android 前台同步补丁及双端测试更新准备

应用用户提供的 Android FGS sync 补丁，适配当前控制器上下文；新增手动同步通知、进度 / 暂停、WebDAV 只补全入口和 Application 引擎持有。补充 audio_service 缓存身份与引擎释放兼容、服务启动确认、取消在线读取和退出等待。准备 0.2.5-beta+8 Android / Windows 测试渠道更新。Android API35 模拟器已验证移除 Activity 后继续同步、系统短时限终止服务、重开 Activity 继续标签补全并跳过已完成网络读取；模拟器设置已恢复。真机 / 厂商后台策略仍待验证。

本轮验证：flutter analyze 无问题；全量串行 201 项测试通过、5 项私密测试默认跳过；Android API35 同步前台服务集成与 Windows 全界面原生集成通过。新桥接测试覆盖启动失败 / 重试、进度节流、原生暂停 / 超时事件与桌面空实现。

## 2026-10-28 发布 0.2.5-beta+8 Android / Windows 测试更新

源码提交 `a4c7b96`，标签 `v0.2.5-beta+8`，beta 清单提交 `7d4c105`；发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v0.2.5-beta%2B8 。测试渠道同时提供 Android 三个 ABI、Windows 安装程序及便携 ZIP，正式渠道保持 0.2.3+5。

六个资产（含摘要）远端大小和 SHA-256 均与本地一致，Android arm64、Windows EXE / ZIP 加速下载均返回 HTTP 200，默认加速 beta 清单已指向新版本。Android arm64 31.51 MiB、32 位 ARM 28.64 MiB、x86_64 33.71 MiB；Windows 安装 EXE 19.03 MiB、便携 ZIP 22.65 MiB。APK 证书与旧测试版一致，构建号为 2008 / 1008 / 4008；从 beta2+7 Release 覆盖安装并启动成功。Windows 可执行文件版本为 0.2.5-beta+8，ZIP 完整性、主程序与 flutter_windows / libmpv 运行依赖校验通过。

全部安装资产和输入完成凭据扫描；仍是测试版本，Android 使用测试证书、Windows 未代码签名。Windows 安装 / 卸载未在用户环境实际执行；Android 真机及厂商电源策略、Linux 验收仍待完成。

## 2026-10-28 按讨论修正 audio_service / dataSync 生命周期兼容

参考用户提供的共享讨论及此前 patch/3 兼容性资料，替换 0.2.5-beta+8 的销毁拦截 / 异步恢复缓存实现。SylphyApplication 只取得 audio_service 创建的引擎；同步与缓存通过 EngineLeaseManager 共享媒体服务绑定，各服务实例独立持有租约，等待连接及引擎身份确认后开始工作，最后租约释放后允许插件正常销毁引擎。绑定失败 / 断开有取消及停止兜底，不创建第二个 Dart main。

普通暂停等待索引、标签遍历、可见行读取或缓存 worker 与数据库状态清理完成，经 Dart 回执后停服；清理过程中的 stop 调用不提前释放租约，避免回执死锁。系统超时立即停止服务，保留已提交记录供恢复。补充每引擎 Dart 启动计数、引擎身份 / 缓存一致性、绑定 / 租约及 Dart 心跳诊断。标签进度区分成功、失败、已缓存跳过，并取消已缓存行的逐首延迟。

验证：格式检查及 flutter analyze 无问题；全量串行测试 203 项通过、5 项私密联调默认跳过（build/test_logs/lease-unit-suite.log）。新增异步暂停回执等待、按来源取消可见任务并等待，以及成功 / 失败 / 缓存跳过与真实数据库记录一致性测试。

Android API35 专用 AVD 两组原生集成通过：系统短时限回调及时停止，恢复时保留并跳过已完成标签（lease-timeout-android.log）；真实慢速缓存与同步并行，播放 / 暂停、Home / 熄屏 / 移除最近任务后 Dart 心跳及 SQLite 写入继续，双方分别暂停不释放另一租约，重新打开 Activity 保持同一引擎且 Dart 仅启动一次，最终全部释放（lease-overlap-android.log）。可复跑工具 tool/check_android_fgs.py 仅允许 SylphyTest_API35，临时时限已恢复为原值 null。Windows 原生 WebDAV 标签 / 封面 / 歌词持久化及离线重启通过（lease-windows-webdav.log）。

本轮仅修改并验证本地源码，未提交、推送、发布或重新生成 Release 安装包；线上仍为 0.2.5-beta+8。真机厂商后台策略、强停后恢复及 Linux 未在本轮验收。普通暂停仍有 60 秒无回执兜底；系统超时 / 进程死亡不承诺清理代码一定执行，恢复依靠原子索引和已提交标签。

## 2026-10-28 更换 7 个应用图标与关于页 Logo

按用户新提供的 `logo/` 素材替换全部 7 个图标：默认改为「微风与低音」（`assets/icon.png`），备用图标改为高气压、春风拂面、杨柳依依、点阵白、点阵黑、风精灵（`assets/launcher_icons/`）。源图按最长边缩放到 512×512（两张点阵原图 384×384 保持原尺寸）；关于页 Logo 改用透明底的 `assets/about.png`，不再复用桌面默认图标。原生默认选项标签同步为「微风与低音（默认）」，旧 alias、旧 nodpi 资源和旧预览图已移除。

生成链路保持零第三方依赖：新增 `tool/png_raster.py`（8 位 PNG 读写、三角滤波缩放、多尺寸 ICO），`tool/generate_icons.py` 改为从 `assets/icon.png` 派生 Android 五档 mipmap 与 Windows `app_icon.ico`（16–256 px 共 9 档）；`tool/generate_launcher_variants.py` 新增文件名数字前缀排序（显示时去掉前缀）与标签唯一性校验。

验证：`dart format` 全仓库无改动；`flutter analyze --no-pub` 无问题；全量单元 / Widget 测试 **235 项通过、5 项私密联调默认跳过**（`build/test_logs/icon-refresh-full-suite.log`）；新增 `test/test_icon_tools.py` 7 项 Python 测试通过；`test/about_page_test.dart` 新增关于页 Logo 资源断言。Android Debug APK 构建成功，`aapt` 确认 7 个 launcher alias（默认 + 6 备用）、五档 mipmap 与 6 张 nodpi 备用图标，APK 内含 `assets/about.png`；Windows Debug 构建成功，`app_icon.ico` 经 `rc.exe` 编译通过，生成的 EXE 内嵌新图标。Windows 原生 UI 集成测试通过，关于页截图 `build/test_logs/ui/about-mobile.png` 确认透明 Logo 正常显示。未在 Android 真机 / 模拟器验证图标切换和关于页渲染，未重新生成 Release 安装包；Linux 验收继续暂缓。

## 2026-10-28 应用歌词预览系统深浅色补丁

应用用户提供的 `sylphymusic-lyrics-preview-system-color.patch`：`PlayerElement` 新增 `lyricFollowSystemColor`（默认 `true`，仅在歌词预览的 props 中序列化，旧模板按 `true` 读取）；编辑器歌词颜色新增「默认」选项，与「主题」及预设色互斥，并显示颜色说明。`PlayerWidgetRegistry.lyricHighlightColor` 统一加载指示器与歌词高亮取色：显式颜色优先，其次按 `MediaQuery.platformBrightness` 使用黑 / 白，未启用默认模式时回退主题主色。

文档补充默认 / 主题 / 预设色行为与 `props.lyricFollowSystemColor` 兼容规则。验证：`dart format` 仅调整补丁排版；`flutter analyze --no-pub` 无问题；全量测试 **237 项通过、5 项私密联调默认跳过**（`build/test_logs/lyrics-system-color-full-suite.log`）；补丁新增 2 项测试覆盖序列化往返、旧模板回读、非法值拒绝，以及系统浅 / 深色、关闭默认模式和显式颜色的取色结果。Windows 原生 UI 集成测试与播放器布局集成测试通过（`build/test_logs/lyrics-system-color-windows-ui.log`、`build/test_logs/lyrics-system-color-layout-ui.log`），编辑器截图 `build/test_logs/layout/editor-lyrics-spacing-mobile.png` 确认「默认 / 主题 / 预设色」和说明文字布局正常。

注意：默认模式按系统 `platformBrightness` 取色，而播放页底色跟随应用内浅 / 深色设置；在应用内强制深浅色与系统相反时，默认歌词颜色可能与底色同色，可改用「主题」或预设色。未在 Android 真机 / 模拟器验证；未重新生成 Release 安装包。

## 2026-10-28 应用欢迎页重设计补丁

应用用户提供的 `sylphymusic-welcome-redesign.patch`：首次引导第 1 步改为浅色留白欢迎页（浅色主题使用 `#F7F9FE` 背景，深色沿用主题底色），包含风形图标、标语、三行简介和圆形箭头按钮，移除底部「开始使用」按钮；`LayoutBuilder` 按可用高度切换图标、字号与间距，320×640 与 360×800 均无溢出。第 2、3 步的进度头、底部按钮和原有流程不变。

同步适配 `integration_test/welcome_background_sync_test.dart`，改用 `find.byTooltip('开始使用')` 触发（旧文字按钮已移除）；`ui_refresh_test.dart` 增加简介、箭头按钮和 320×640 截图断言。文档更新首次引导描述。

验证：`dart format` 通过；`flutter analyze --no-pub` 无问题；全量测试 **237 项通过、5 项私密联调默认跳过**（`build/test_logs/welcome-redesign-full-suite.log`）；Windows 原生 `ui_refresh_test.dart` 与 `welcome_background_sync_test.dart`（保存 / 跳过 API 两条路径）通过（`build/test_logs/welcome-redesign-ui.log`、`build/test_logs/welcome-redesign-sync.log`）；截图 `build/test_logs/ui/welcome-mobile.png`、`welcome-small.png` 确认布局与按钮位置。深色欢迎页仅核对主题取色路径，未单独截图；未在 Android 真机 / 模拟器验证。相关变更已随 1.0.2 正式版发布，见下节。

## 2026-10-28 发布 1.0.2 正式更新

源码提交 `438aa40`，标签 `v1.0.2+14`，清单提交 `a0e0ab3`。发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.2%2B14

- 包含全套新图标（默认「微风与低音」+ 6 款备用）、关于页透明 Logo、歌词预览系统深浅色「默认」选项和欢迎页重设计。
- 六个资产已公开：arm64-v8a 29.80 MiB、armeabi-v7a 26.98 MiB、x86_64 32.05 MiB；Windows 安装 EXE 18.18 MiB、便携 ZIP 21.81 MiB；SHA256SUMS.txt。远端资产大小和 SHA-256 与本地一致，三个 APK 签名校验通过且证书摘要一致，凭据扫描通过。
- `aapt` 核对 versionName 1.0.2、versionCode 2014 / 1014 / 4014；Windows EXE FileVersion 1.0.2+14，安装程序 1.0.2.14。
- 正式清单 `version.json` 的 latest 为 1.0.2+14，history 保留 1.0.1+13、1.0.0+12、0.2.3+5；GitHub raw 与加速地址均返回新版本，五个下载链接 HTTP 200。
- 发布过程：`flutter analyze` 无问题，全量测试 237 项通过、5 项私密默认跳过；本轮仅设置 HTTPS 代理并排除 127.0.0.1，避免 Flutter 测试本地服务被代理拦截。
- 仍待完成：Android 真机 / 模拟器验收（图标切换、关于页、欢迎页）；Windows 安装 / 卸载未在用户环境执行；Windows 未代码签名。

## 2026-10-30 应用自动同步、云端收藏与路由播放栏补丁

按用户要求，将 `sylphymusic-sync-stars-player.patch` 同时应用到 main 与 feature/android-openlist-lite。适配两处界面上下文，歌单详情保留既有播放栏，避免重复参数；退出时等待自动同步任务结束再关闭数据库。OpenList 分支三个 ABI Android Release 编译成功，本轮不运行 analyze、测试或设备验证；既有 OpenList 未提交工作保留，不推送或发布该分支。主分支准备 1.0.14+27 Android / Windows 正式更新，发布结果另记。

主分支 Android 三个 ABI 与 Windows Release 均编译成功；Android 三份包正式签名校验通过且证书一致。功能与设备验证由用户执行，本轮未运行 analyze 或测试。

## 2026-10-30 发布 1.0.14 正式更新

源码提交 `746576c`，清单提交 `05761c4`，正式标签 `v1.0.14+27`。Android 三个 ABI、Windows 安装 EXE / 便携 ZIP 与 SHA256SUMS.txt 六个附件已发布，远端大小和 SHA-256 均与本地一致。原始及加速正式清单均返回 1.0.14+27；历史版本保留。Android 正式签名校验通过。主分支 Android / Windows Release 编译成功；本轮未运行 analyze、测试、应用启动或设备验收。OpenList 补丁提交 `6f01846`，文档提交 `ebb8afb`，该分支只更新本地，原有未提交开发内容保留。

发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.14%2B27

## 2026-10-30 系统同步通知与 Emby 云端收藏

按用户追加要求，自动同步完成提示改为 Android 通知栏 / Windows 系统通知，删除应用内 SnackBar 通知与相关控制器状态。沿用自动同步通知开关，启用时请求 Android 通知权限，拒绝或禁用通知不影响同步；Android 完成通知使用独立频道与通知 ID，避免覆盖前台同步进度。Windows 通过已有托盘发送系统通知并支持点击恢复窗口。

Emby 收藏分页读取当前用户的 Audio 收藏，通过 FavoriteItems POST / DELETE 添加或取消，写操作不自动重试；与 Navidrome / OpenSubsonic 共用按来源隔离的云端收藏镜像和默认收藏选项。本轮仅编译，不运行 analyze、测试或设备验证；未连接私人 Emby 服务器。两个分支均同步修改，主分支准备 1.0.15+28 正式更新，OpenList 保留本地。

编译结果：主分支 Android 三个 ABI 与 Windows Release、Windows 安装程序和便携包均成功；OpenList 分支三个 ABI Android Release 成功。功能和通知显示、Emby 服务端联动由用户验收。

发布完成：源码 `2ef6f92`，清单 `0b73b44`，正式标签 `v1.0.15+28`。六个附件远端大小和 SHA-256 均与本地一致，Android 三份正式签名校验通过；原始 / 加速正式清单均返回 1.0.15+28。OpenList 修正提交 `499c417`，仅本地，保留原有未提交开发内容。发布页：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.15%2B28

## 2026-10-30 播放页打开开销与设置界面优化

按用户要求定位迷你播放器打开播放页的卡顿路径：原播放页在播放进度刷新时重复调用 sylphyTheme 生成整套主题；LyricsPreview 每次构建重新解析歌词并测量窗口；封面取色与歌词读取在路由入场时启动。现复用应用主题与内置布局，延后取色 / 歌词到入场动画结束后；增加有界配色请求缓存，迷你歌词只在文本变化时解析，窗口按当前句和展示参数复用。未做运行时性能采样，不将代码路径优化表述为设备流畅度验收通过。

编辑器组件选择、文字对齐、迷你歌词字号、颜色与页面背景改为直接可见的圆角矩形胶囊按钮，统一尺寸、间距、左边界与换行；增加手机属性面板可用高度。参考用户 1.txt 简化设置首页摘要、图标页和二级页面说明，显示当前响度模式；保留清理缓存、云端收藏与在线歌词请求的操作后果确认。两个分支同步修改，保留 OpenList 既有开发内容。本轮仅本地编译与打包，不提交、推送或发布，不运行 analyze、测试或设备验收。

编译交付：主分支 `tool/build_review.ps1` 成功，Android 三个 ABI 与 Windows Release 均构建成功，内部便携 ZIP / APK 位于 `sylphy_music_main/build/internal-review/`；打包脚本完成已跟踪输入和包内容检查。OpenList 分支三个 ABI Android Release 构建成功，位于原工程 `build/app/outputs/flutter-apk/`。未执行功能测试、启动或性能实测；本轮未提交、推送或发布。

追加调整：编辑器默认辅助网格改为 16 宫格（4×4），吸附同步使用四等分；保留顶部切回 9 宫格。主分支 Android / Windows 编译和内部打包成功，OpenList 三个 ABI Android Release 编译成功；未运行测试、未发布。

## 2026-10-30 我的音乐空间音源叠卡

按用户提供的 logo/source 五份 PNG 原样加入 assets/source/。我的音乐空间整卡进入音乐来源，右侧展示已添加音源的 Logo 卡牌堆叠并循环切换，背景使用对应品牌颜色渐变；单源 / 空源、停留后台、路由不可见和系统减少动画均有静态处理。来源管理、连接类型选择和首次引导复用对应品牌图标；本地文件夹保留图标回退。主分支与 OpenList 分支同步修改，保留既有未提交工作；不运行 analyze、测试或设备检查，不提交、推送或发布。

编译结果：主分支 Android 三个 ABI、Windows Release 与内部便携 ZIP / APK 打包成功；OpenList 分支三个 ABI Android Release 编译成功。主分支产物更新到 `sylphy_music_main/build/internal-review/`。轮播视觉与交互留待用户在设备确认；本轮未运行功能测试、启动应用、推送或发布。

## 2026-10-30 管理按钮对齐与音源启停解锁

编辑器胶囊宽度 120→96 dp。音乐来源顶部四个操作统一尺寸与圆角，按可用宽度两列 / 四列排布，卡片底部曲库入口左对齐、启停状态与开关右对齐。定位到重新启用回调等待完整同步，以及 syncSource 使用全局 busyRun 导致所有来源操作禁用。现远程重新启用通过连接验证后启动按来源合并的后台同步；启停验证 / 清理仅锁定当前来源，其他来源独立管理，同步中仍可取消或停用。自动同步跳过正在启停 / 同步的来源，手动启停和取消记录重试间隔，避免立即重启任务。

停用取消索引、标签读取以及歌单 / 收藏刷新，刷新请求按来源关闭连接并以代次及最新启用状态拒绝过期结果；退出等待在途来源同步。旧索引、完整缓存与个人引用保留，重新启用保持暂停。两个分支同步修改；不运行 analyze、测试或设备验收，不提交、推送或发布。

编译交付：主分支 Android 三个 ABI、Windows Release 与内部 ZIP / APK 打包成功；OpenList 分支三个 ABI Android Release 编译成功。产物更新至主分支 `build/internal-review/` 和 OpenList `build/app/outputs/flutter-apk/`。未做实际服务器启停 / 取消交互或设备验证，交由用户验收。

## 2026-10-30 应用图标选择页原型

应用用户提供的 SylphyMusic_icon_picker_design_and_flutter.zip 设计及 Flutter 示例，适配现有设置页。图标页面采用当前图标卡、8 项网格、点击预览、故事 / 彩蛋及固定底部应用按钮；仅按应用后调用原生选择，完成后重新读取系统状态。深浅色沿用应用主题。用户 logo/ 素材导入并更新 Android 各密度图标、别名 / 目录 / nodpi 和 Windows ICO；新增吹响！上低音号，已有 6 款备用图标 ID / 路径均保留。about.png 不纳入选择。主分支和 OpenList 分支同步修改，保留其他未提交工作，不运行 analyze、测试或设备验证，不提交、推送或发布。

编译交付：主分支 Android 三个 ABI、Windows Release 和内部 ZIP / APK 打包成功；OpenList 分支三个 ABI Android Release 编译成功。主分支产物更新至 `sylphy_music_main/build/internal-review/`。页面视觉及 Android 桌面切换行为未在设备上验收，交由用户验证；本轮未提交、推送或发布。


## 2026-11-13 应用角色卡 V18 补丁

按用户提供的 `SylphyMusic-character-cards-v18-patch.zip` 应用到主分支工作区。新增稳定角色 ID、角色卡管理与 JSON 导入导出、本地角色图片，以及按角色隔离的聊天、记忆和来信；数据库从 v16 前向迁移至 v18，保留未归属旧记录。温迪与希露菲仍经图标彩蛋主动发现，原始角色 JSON 未修改。OpenList 特性工作区未应用此补丁。

补丁全文替换文件与当前源码仅存在 CRLF/LF 差异，规范化核对一致后应用；旧源码已备份至 `.private/character-cards-v18-before/`，模型文件另存 `.private/character-cards-v18-model-before/`。补齐原安装脚本遗漏的 `lib/core/penpal_models.dart`，并将图片选择适配现有 file_picker 13 接口。

编译交付：`tool/build_review.ps1` 成功，Android 三个 ABI 与 Windows Release 构建及内部打包完成，产物位于 `build/internal-review/`；打包脚本完成已跟踪输入和应用包内容检查。本轮未使用私密联调凭据。构建日志：`build/character-cards-v18-build.log`。未运行 analyze、测试、启动或设备检查，功能与数据库迁移验收由用户负责；未提交、推送或发布。


## 2026-11-13 移除未归属旧记忆

按用户要求移除旧版未归属记忆，不再保留其查询、模型字段和折叠管理入口。数据库升级至 v19，通过前向迁移删除 `penpal_memory_events` 中空 `card_id` 的记录，兼容此前已升级到 v18 的安装；已归属角色的记忆继续保留。本次清理仅涉及记忆，旧来信和聊天处理维持原样。

`tool/build_review.ps1` 成功，Android 三个 ABI 和 Windows Release 均编译并完成内部打包检查；更新产物位于 `build/internal-review/`，日志为 `build/character-cards-v19-build.log`。未运行 analyze、测试、启动或设备检查，迁移与功能验收交由用户；未提交、推送或发布。


## 2026-11-13 推荐设置分区与交互重设计

推荐设置改为基础推荐、LLM 增强、换新与数据三个功能区，统一图标标题、说明、状态标记与卡片层级。基础推荐集中喜好选曲和公开热度；基础选曲调整保存后于下次换新生效，可一次“立即更新推荐”，不再每切换一项就强制生成。频率改用可见选项并说明时段；清理统计保持后果确认并明确保留收藏、歌单、笔友内容。

LLM 增强集中开关、专用模型连接入口、辅助／主导选曲、等待时间、角色卡与记忆；参与方式窄屏纵排、宽屏并排。关闭增强仍可配置连接和管理角色，参与方式及等待时间禁用但保留设置。模型连接复用原 API 设置控件；显式连接测试可在增强关闭时执行，使用合成歌曲元数据且不修改开关，普通推荐仍受增强开关控制。删除已无入口的旧 Prompt 对话框。保存与更新状态显示进度并锁定相关操作，失败保留已保存配置并提供重试反馈。详见 `docs/RECOMMENDATION_SETTINGS.md`。

交付：最终 `tool/build_review.ps1` 成功，Android 三个 ABI 与 Windows Release 均编译、打包完成；内容检查完成，产物更新于 `build/internal-review/`，日志 `build/recommendation-settings-redesign-build.log`。本轮未使用私密联调凭据，未运行 analyze、测试、启动或设备检查；页面视觉与功能交由用户验收，未提交、推送或发布。


## 2026-11-13 移除绘画功能并开放角色卡编辑与删除

按用户反馈移除绘画提示词、角色图片选择/显示及其模型、服务和 JSON 导入导出字段；旧数据库列保持兼容但不再读写。角色卡统一提供可见的“编辑提示词与角色”按钮，名称、System 和 User 在同一窗口编辑并一次保存，新建角色也可直接填写提示词。默认、自定义和彩蛋角色均可编辑和删除；编辑彩蛋卡仅修改本地实例并标为自定义，不修改原始角色 JSON。

角色内容与当前配置镜像事务更新，原角色 ID、聊天和记忆保持不变。删除当前角色在同一事务内切换其他角色；删除最后一张卡会创建新 ID 的默认笔友，删除的角色聊天与记忆同步清理，历史来信保留。启动时允许从剩余角色恢复，不再依赖默认卡一定存在。角色卡导入窗口使用组件自身管理文本生命周期。

最终 `tool/build_review.ps1` 成功，Android 三个 ABI 和 Windows Release 均编译并完成内部打包检查，产物更新至 `build/internal-review/`；日志 `build/penpal-card-editing-build.log`。未运行 analyze、功能测试、启动或设备检查；未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 笔友头像、统一外观入口与音乐源管理播放器调整

按用户新要求支持笔友自定义头像，列表点击头像或菜单可选择 PNG/JPEG/WebP，也可恢复默认；角色列表及聊天页头部显示该笔友头像。头像按角色独立，读入上限 8 MiB，最长边缩至 512 像素后以 PNG 原子保存到受管目录，不影响用户原图、不传模型、不导入导出头像。复用原 art_path 数据库列保存相对路径，不增加 schema 版本；绘画提示词和 AI 绘画仍不提供。头像更换、移除与角色删除串行执行，退出等待相关任务后关闭数据库。

设置首页“页面背景”和“主题与配色”合并为“主题与背景”，内部分配配色和背景两个卡片组，统一外观模式、主色、纯色底色、背景图片及可见度，保留既有持久化选项。补充纯色和主题底色关系及图片适用范围的说明。

音乐源管理各入口统一经 _openSources 打开，取消路由迷你播放器及底部占位；最近播放等其他路由保持原播放器行为。

最终 tool/build_review.ps1 成功，Android 三个 ABI 与 Windows Release 均编译并完成内部打包检查，产物位于 build/internal-review/，日志 build/avatar-appearance-sources-build.log。未使用私密联调凭据；未运行 analyze、测试、启动或设备检查，功能和视觉验收交由用户；未提交、推送或发布。


## 2026-11-13 每日精选卡片刷新稳定性优化

根据用户反馈修正重新读取推荐时清空已有内容、反复播放送信动画导致卡片抽动的问题。展示层保留上一份可用结果，内容相同时跳过替换，后台读取失败仍显示原卡片；曲库通知增加 350 毫秒合并延时，专辑与每日精选数据就绪后再提交，父组件更新不再直接重置快照。按应用/角色标识隔离展示，切换笔友不复用旧角色内容；显式“换一批”仍重置展示代次并显示生成反馈。三个相关 Dart 文件已同步到 OpenList 工作区并核对一致，保留其已有修改；该分支本轮修改前副本位于 .private/daily-card-before-20261113-140240/。

主分支 tool/build_review.ps1 成功，Android 三个 ABI、Windows Release 与内部打包检查完成，产物 build/internal-review/，日志 build/daily-card-stability-build.log。OpenList flutter build apk --release --split-per-abi 成功，三个 ABI APK 位于该工作区 build/app/outputs/flutter-apk/，日志 build/openlist-daily-card-stability-build.log。未运行 analyze、测试、启动、设备或性能实测；实际刷新流畅度交由用户验收。本轮未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 发布 1.0.53+66 与 OpenList 1.0.53-openlist.36+66

用户授权“推送更新”，按 update.md 构建并发布普通版 Android 三个 ABI、Windows 安装程序/便携包及源码附件；OpenList 特别版按原渠道发布 arm64 APK 与源码附件。内容包括角色卡编辑/删除和独立头像、推荐设置分区、主题与背景合并、音乐源管理取消迷你播放器及每日精选卡片刷新优化，并在用户说明中提示清理未归属旧记忆。

普通版 Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.53%2B66 。OpenList Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.53-openlist.36%2B66 。普通版 7 个、特别版 3 个附件的远端大小与 SHA-256 均与本地一致，Android APK 正式签名通过，arm64 版本号分别为 1.0.53 / 1.0.53-openlist.36、versionCode 均为 2066。普通版保持 GitHub Latest，OpenList 沿用特别版预发布状态。

仅提交并推送清单：普通版 main/version.json 提交 82e4622；OpenList 分支 version.json 与 version-openlist.json 提交 3e189e0；main/version-openlist.json 提交 75847b8。原始与加速入口的普通、特别版以及旧 feature 兼容清单均核对成功。源码变更保留本地，当前应用源码随发布附件提供，未额外提交源码。

本地正式资产：普通版 build/releases/1.0.53-66/，特别版 build/releases/1.0.53-openlist.36-66/；日志分别为 build/release66-publish.log 和 build/openlist-release66-publish.log。未使用私密联调凭据，未运行 analyze、测试、启动或设备检查；功能与设备验收由用户负责。


## 2026-11-13 横屏/PC 播放器、快捷键与 Windows 自定义字体

按用户截图和需求新增横屏迷你播放器布局：宽屏歌曲信息/收藏、中央播放控制与进度、右侧应用音量/静音/队列，较窄横屏两行适配，更多菜单提供倍速、收藏、打开播放页与收起。拖动进度松手后跳转，音量连续操作合并写入并保留静音前音量；复用原播放协调器及 Android 原生音量入口。

设置新增“横屏与 PC”，集中控制音量栏、宽屏收藏按钮、快捷键，并在 Windows 支持本地 TTF/OTF 界面字体、即时字样预览与恢复系统默认；受管副本独立于用户原始字体文件，启动恢复，失败回退，退出排空持久化与字体操作后关闭数据库。快捷键为空格播放/暂停、Ctrl+左右切歌、左右前后 5 秒、Ctrl+上下音量、M 静音、Ctrl+L 队列；前台应用内生效，输入框/滑块/弹窗避让，聚焦按钮保留空格行为。详见 docs/DESKTOP_LANDSCAPE.md。

已同步 OpenList 工作区，合并时同时保留其 OpenListLite.shutdown 和新 DesktopPreferences.shutdown，原文件备份位于该工作区 .private/desktop-controls-before-20261113-150032/。最终普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 与内部包内容检查完成，输出 build/internal-review/，日志 build/desktop-controls-build.log；OpenList 三 ABI Android Release 编译成功，输出 build/app/outputs/flutter-apk/，日志 build/openlist-desktop-controls-build.log。未运行 analyze、测试、启动或设备检查，未实际验收布局/快捷键/字体效果；未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 横屏迷你播放器参考布局调整

根据用户提供的网易云底栏截图调整横屏/PC 迷你播放器。播放器从内容区下方移到 Scaffold 的全宽底栏，横跨侧栏和内容区；左侧歌曲/歌手、封面及下方收藏/更多，中间圆形播放键、模式/前后曲/歌词与下方细进度条，右侧倍速、队列和应用音量。左右等宽保证中间相对窗口居中，较窄横屏保持两行布局。歌词按钮直接进入已有 LyricsPage，不引入独立歌词实现；沿用应用配色、全局封面形状/旋转、既有快捷键及横屏与 PC 设置。

两个相关文件已同步 OpenList 并保留分支独立修改，备份位于该工作区 .private/wide-player-reference-before-20261113-151431/。普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 及内部打包检查完成，产物 build/internal-review/，日志 build/wide-player-reference-build.log。OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/，日志 build/openlist-wide-player-reference-build.log。未运行 analyze、测试、启动或设备检查，实际布局与操作效果交由用户验收；未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 修复横屏底栏占满窗口

用户截图显示上轮全宽底栏迁移后播放器占据整个主窗口，正文和导航不可见。定位到 Scaffold 底栏提供有界屏幕高度，未约束的音量 Slider 选取最大高度并撑大底栏。WideMiniPlayer 增加明确高度（宽屏 104、较窄横屏 128 逻辑像素，追加字号与安全区空间），音量控件单独约束为 40 高，阻止滑块以整屏高度布局。普通版和 OpenList 同步修正。

最终普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 和内部打包检查完成，产物 build/internal-review/，日志 build/mini-player-height-fix-build.log；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/，日志 build/openlist-mini-player-height-fix-build.log。未运行 analyze、测试、启动或设备检查；实际窗口显示待用户验收。未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 横屏底栏比例收紧

针对用户截图中底栏偏高、封面/播放键偏大和进度区过长的问题，宽屏基础高度由 104 调整为 84，较窄横屏 128 调整为 112，继续追加字号和安全区空间。宽屏封面缩为 52、主播放按钮缩为 44，次要按钮图标与间距同步收紧。歌曲信息由三层改为两行，歌手与收藏/更多同排，使左侧高度接近封面；左右栏等宽限制在 240–320，中央进度区最大 460，避免宽屏过度拉伸。音量行保留明确 36 高约束。原播放行为、快捷键和字体设置继续使用。

已同步 OpenList。最终普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 与内部打包检查完成，产物 build/internal-review/，日志 build/mini-player-proportion-build.log；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/，日志 build/openlist-mini-player-proportion-build.log。未运行 analyze、测试、启动或设备检查，实际视觉比例交由用户验收；未使用私密联调凭据，未提交、推送或发布。


## 2026-11-13 官方字体按需下载

横屏与 PC 的 Windows 字体区新增 HarmonyOS Sans 和 MiSans 官方入口，用户选择后下载原始 Regular 字体并同时保存厂商许可；厂商字体不适用项目 MIT，设置页提供作者、官网与许可说明。启动仅加载已保存字体，不联网获取字体；下载支持进度和取消，失败保留原字体，退出取消并排空任务。同步 OpenList 并保留分支独立修改。

普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 和内部打包完成，日志 build/official-fonts-build.log；OpenList 三 ABI Android Release 编译成功，日志 build/openlist-official-fonts-build.log。未运行 analyze、测试、启动或设备检查；实际字体下载与显示由用户验收。本轮未使用私密联调凭据。用户随后授权推送更新，继续构建正式发布版本。


## 2026-11-13 发布 1.0.54+67 与 OpenList 1.0.54-openlist.37+67

用户授权“推送更新”，构建并发布普通版 Android 三 ABI、Windows 安装程序/便携包及应用源码附件；OpenList 发布 arm64 APK 和对应应用/后端/前端源码。内容包括全宽横屏/PC 播放器及比例修正、应用音量和快捷键、横屏与 PC 设置、Windows 本地字体和 HarmonyOS Sans/MiSans 按需下载。两款厂商字体二进制未包含在应用源码附件，设置中单独说明许可；OpenList 后端二进制与上一版保持一致。

普通版 Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.54%2B67 。特别版 Release：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.54-openlist.37%2B67 。普通版 7 个、特别版 3 个附件的远端大小与 SHA-256 核对一致，Android 正式签名通过；普通版保持 Latest，特别版继续预发布。原始与加速入口的 main/version.json、main/version-openlist.json 及 feature 两个 OpenList 清单均核对完成。

仅提交推送清单：main/version.json 提交 e9a6d5d；feature/version.json 与 version-openlist.json 提交 aeef767；main/version-openlist.json 提交 f3209c7。应用源码保留本地并随 Release 源码附件交付。正式资产分别位于 build/releases/1.0.54-67/ 与特别版工作区 build/releases/1.0.54-openlist.37-67/，日志 build/release67-publish.log、build/openlist-release67-build.log 和 build/openlist-release67-publish.log。未使用私密联调凭据，未运行 analyze、测试、启动或设备检查；实际布局、快捷键及字体下载显示由用户验收。


## 2026-11-13 迷你播放器窗口缩放适配

用户截图中的中等窗口在旧 1050 逻辑像素断点下提前进入两行布局，歌曲信息区被拉长、控制挤到右侧，进度末端与倍速紧挨。改为按实际安全区/内边距和字号预算决定三栏，常规字号下可用宽度达到 800 即保持三栏，左右至少 232 以容纳音量和中央播放控制。窄窗口上排保留歌曲信息及前后曲/播放，下排放模式、进度、倍速、队列与音量；进度与倍速明确分隔，可用宽度小于 680 时音量切为点击展开面板，收藏/歌词保留更多菜单入口。两分支文件同步，保留其他修改。

普通版 tool/build_review.ps1 成功，Android 三 ABI、Windows Release 和内部打包完成，输出 build/internal-review/，日志 build/mini-player-responsive-build.log。OpenList 三 ABI Android Release 编译成功，输出 build/app/outputs/flutter-apk/，日志 build/openlist-mini-player-responsive-build.log。未使用私密联调凭据，未运行 analyze、测试、启动或设备检查；窗口缩放及字体显示效果由用户验收。本轮未提交、推送或发布。


## 2026-11-13 单行极简底栏与发布 1.0.55+68

用户要求取消两行布局并推送更新。WideMiniPlayer 在空间不足时直接从完整三栏切换为基础高度 64 的单行极简底栏，显示 40 像素封面、歌曲/歌手、前后曲、播放/暂停、队列及更多；不再渲染窄窗口两行控制区或进度条。更多集中收藏、歌词、模式、倍速和音量，模式/倍速显示当前值，音量以独立面板操作，进度可进入播放页调整。完整三栏保留之前按实际宽度/字号分配空间的逻辑。同步 OpenList，设置页和功能文档删除两行说明。

普通版 Android 三 ABI、Windows Release、安装程序/便携包与源码编译打包发布成功：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.55%2B68 。OpenList 三 ABI Android 编译完成，按现有特别版渠道发布 arm64 安装包及对应源码：https://github.com/ymltsh/SylphyMusic/releases/tag/v1.0.55-openlist.38%2B68 。普通版 7 个、特别版 3 个附件的远端大小与 SHA-256 核对通过，正式 Android 签名通过；普通版维持 Latest，特别版维持预发布。原始/加速入口的普通和特别版清单以及 feature 两个兼容清单均核对通过。

仅提交推送版本清单：main/version.json 为 d49f621，feature/version.json 与 version-openlist.json 为 1adec94，main/version-openlist.json 为 76f1a5a；源码随 Release 附件提供，本地修改保留。资产位于普通版 build/releases/1.0.55-68/ 及特别版工作区 build/releases/1.0.55-openlist.38-68/，日志 build/release68-publish.log、build/openlist-release68-build.log、build/openlist-release68-publish.log。本轮未使用私密联调凭据，未运行 analyze、测试、启动或设备验收；实际缩放效果由用户确认。

## 2026-11-13 设备间快速迁移补丁应用

按用户当前要求，将 SylphyMusic-quick-transfer-package.zip 应用到 main 工作区，保留原有未提交修改。新增局域网发送 / 接收页面、首次引导导入入口、配置白名单与加密传输服务、Android 本地网络权限通道，以及补丁自带的用户可选测试文件和迁移说明。手动合并依赖及设置页上下文；移除未被代码使用且与 AGP 9 内建 Kotlin 冲突的 cryptography_flutter，保留 cryptography 2.9.0；修正四处非 const StateError 构造错误，补齐权限 / 连接异步完成后页面已退出的资源清理，更新依赖锁文件和许可证清单。

tool/build_review.ps1 成功完成 Android 三 ABI Release、Windows Release 和本地打包，产物位于 build/internal-review/，日志 build/test_logs/quick-transfer-build.log。本轮未使用测试凭据，未运行 analyze、测试、应用启动或设备检查。编译成功不代表局域网发现、配对及配置导入已经实机验证。本轮仅修改 main 工作区，未同步 OpenList、提交、推送或发布。

## 2026-11-13 首次启动第二页迁移欢迎引导

按用户要求，将设备间快速迁移从音乐源列表内的入口提升为首次引导独立第二页。流程为欢迎 → 设备迁移 → 音乐源 → API；迁移页采用双设备插画、同心圆、欢迎标语、局域网 / 配对加密 / 配置范围提示及主次按钮，提供深浅主题与小屏 / 大字号滚动布局。全部配置迁移完成后结束引导，仅音乐源迁移后继续 API，取消返回迁移页；迁移过程沿用来源操作互斥与错误提示，手动设置继续原来源连接流程。

dart format 已执行；tool/build_review.ps1 完成 Android 三 ABI Release、Windows Release 与本地打包，产物 build/internal-review/，日志 build/test_logs/transfer-welcome-build.log。按约定未运行 analyze、测试、启动或设备检查，实际布局与迁移交互由用户验收。本轮只修改 main 工作区，未提交、推送或发布。

## 2026-11-13 迁移设备随机音符名称

按用户要求，局域网迁移设备名改为常用音符（♩ / ♪ / ♫ / ♬）加六位随机设备编号，不读取系统主机名。接收器创建时生成名称，同次接收期间广播与接收页面共用同一名称，重新进入接收页生成新名称；发现 ID 与会话配对码保持独立。

dart format 已执行；tool/build_review.ps1 成功完成 Android 三 ABI Release、Windows Release 和本地打包，产物 build/internal-review/，日志 build/test_logs/transfer-device-name-build.log。未使用测试凭据，未运行 analyze、测试、启动或设备检查；实际显示及发现由用户验收。仅修改 main 工作区，未提交、推送或发布。


## 2026-11-13 接收页故障排除与双版本更新准备

接收页增加独立故障排除入口，采用问题卡片展示设备名、接收阶段、UDP / 临时 TCP 监听、连接占用与本机局域网 IPv4；读取本机接口，不主动探测网络。Windows 提供用户点击后触发 UAC 的专用网络 / LocalSubnet / 当前程序防火墙规则修复、打开防火墙和复制手动命令，Android 可重新请求本地网络权限；等待或错误状态可重新开启接收，不中断正在连接及导入的会话。开发期间未执行防火墙修复。

普通版 tool/build_review.ps1 已成功完成三 ABI Android、Windows Release 和内部打包，日志 build/test_logs/transfer-troubleshooting-build.log。用户随后授权同步 OpenList 并推送版本更新，本轮设备迁移服务、四步首次引导、随机音符设备名及排障页面已同步特别版，保留 OpenList 网盘管理入口、原生运行钩子及其他分支差异。正在准备普通版 1.0.56+69 与 OpenList 1.0.56-openlist.39+69；最终发布结果另行追加。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查。


## 2026-11-13 设备迁移发布 1.0.56+69

普通版 1.0.56+69（三 ABI Android、Windows 安装程序 / 便携包及对应源码）与 OpenList 1.0.56-openlist.39+69（arm64 APK 与包含后端 / 前端的对应源码）已发布。普通版 7 个、特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest 及两分支原始 / 加速版本清单均核对通过。OpenList 原始清单曾命中旧 CDN 缓存，已在不重复发布的情况下通过发布入口补完只读核对，publish-state.json 为 complete；libgojni.so 与上一版字节摘要一致。

仅推送清单：main/version.json 为 993e568，feature/version.json 与 version-openlist.json 为 7553109，main/version-openlist.json 为 0a19dc7；源码保留工作区并随 Release 附件交付。产物位于 main 工作区 build/releases/1.0.56-69/ 和特别版工作区 build/releases/1.0.56-openlist.39-69/；日志为 build/release69-publish.log、build/openlist-release69-build.log、build/openlist-release69-publish.log 与 build/openlist-release69-finish.log（后面三项在特别版）。正式签名保持一致；本轮未使用测试凭据，未运行 analyze、测试、启动或设备验收，迁移功能及网络交互由用户验收。


## 2026-11-13 多层级文件夹与艺术家头像

音乐库文件夹由完整目录平铺分组改为 SQL 层级投影：顶层按来源保留路径根节点，每层显示直属子文件夹及歌曲，文件夹优先；页面展示当前位置，返回键逐层返回。目录歌曲数量、播放与顶层批量操作覆盖目录子树，通过路径分隔边界比较，避免相似目录或百分号 / 下划线被误匹配。未知目录曲目仍有独立入口，WebDAV 编码仅用于显示解码，分组身份保持原始路径。直接复用现有索引，不迁移或清空数据库，不加载全库 Track 元数据。

艺术家行新增圆形头像，Emby / Jellyfin 按艺术家 ID 或同来源精确匹配名称读取 Primary，Plex 使用 grandparentThumb（旧索引按需取元数据），OpenSubsonic / Navidrome 使用 artistId 对应 coverArt。分组分页优先选择当前筛选范围内可提供头像的来源，代表曲目额外读取受当前分页限制。ArtworkStore 与 MediaAssetStore 复用并发、校验、配额、租约和退出流程；头像使用独立缓存键，不覆盖歌曲 / 专辑封面关联，来源停用同步关闭头像元数据查询。无图片或本地 / WebDAV / 飞牛来源显示默认头像，不调用外部搜图服务。

两工作区已同步，保留 OpenList 适配器差异。dart format 已执行；普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 和本地打包（build/internal-review/），特别版三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/library-hierarchy-artists-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查；实际目录浏览、歌曲操作和头像显示由用户验收。该轮新增功能未提交、推送或发布，上一轮 1.0.56+69 发布不包含这些改动。


## 2026-11-13 文件夹初始目录修正与发布准备

用户补充要求：初始列表不从系统根目录开始，使用第一层有歌曲的目录。普通版 1.0.57+70 在该补充到达前已发布、推送清单，保留其资产不覆盖；后续发布改用普通版 1.0.58+71 与 OpenList 1.0.58-openlist.40+71，特别版先前的构建号 70 尚未发布。

目录初始节点改为同来源有效歌曲目录中不存在存歌祖先的节点，跳过没有直属歌曲的系统 / 中间父目录；有直属歌曲的父目录仍包含其下全部子目录，子分支保留真正层级。入口以有效索引为基准，不因搜索关键词而跳变。相对路径规范化到 ./，使来源根目录直属歌曲与子目录正确归入同一树；绝对路径保持不变，歌曲身份及数据库结构不变。修正已同步两个工作区，继续按已授权范围构建、打包、发布；未运行测试、analyze 或设备检查。


## 2026-11-13 初始存歌目录修正版发布 1.0.58+71

普通版 1.0.58+71（三 ABI Android、Windows 安装程序 / 便携包及对应源码）与 OpenList 1.0.58-openlist.40+71（arm64 APK、包含对应后端 / 前端的源码）均已发布。包含最新的初始存歌目录定位、多层级目录浏览及艺术家头像。普通版 7 个和特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始 / 加速清单核对通过，特别版发布状态为 complete。Android 正式证书保持一致。

仅提交推送清单：main/version.json 为 d63a1c2，feature/version.json 与 version-openlist.json 为 6539ea9，main/version-openlist.json 为 ca78807。源码保留在本地工作区并随 Release 附件交付；先前普通版 1.0.57+70 保留为历史版本，当前 Latest 为修正版 1.0.58+71。未发布 OpenList 构建号 70。

产物为普通版 build/releases/1.0.58-71/ 与特别版 build/releases/1.0.58-openlist.40-71/；日志为普通版 build/release71-publish.log、特别版 build/openlist-release71-build.log 及 build/openlist-release71-publish.log。本轮未使用测试凭据，未运行 analyze、测试、应用启动或设备检查；文件夹层级、初始位置及头像显示仍由用户实机验收。


## 2026-11-13 在线封面兜底补丁应用与发布准备

按用户要求应用 SylphyMusic_在线封面兜底补丁.zip，并同步 OpenList。两工作区精确锚点匹配通过，保留既有修改及补丁附带的用户可选测试资料，未运行测试或 analyze。原音源封面 / 艺术家图片优先，404 或无图片时启用 TheAudioDB，专辑可继续使用 MusicBrainz / Cover Art Archive。默认启用，仅发送艺术家 / 专辑名，独立客户端不携带音源凭据；已在 README 和媒体资源说明中记录这一行为。

合并时补齐来源代次与请求取消：同来源查询合并，全局最多两任务；停用取消对应在途及等待操作，退出关闭客户端并等待读取；艺术家元数据 404 可进入在线兜底，认证及其他错误不隐藏。过大响应直接放弃并在任务结束中止请求，错误 / 跳转响应排空有超时。保留校验、原子提交、来源隔离及缓存配额，无数据库迁移、无新第三方依赖。准备发布普通版 1.0.59+72 与 OpenList 1.0.59-openlist.41+72；本轮未使用测试凭据，未运行应用启动或设备检查。


## 2026-11-13 在线封面兜底发布 1.0.59+72

普通版 1.0.59+72（三 ABI Android、Windows 安装程序 / 便携包、对应应用源码）与 OpenList 1.0.59-openlist.41+72（arm64 APK、包含对应后端 / 前端的源码）已发布。普通版 7 个及特别版 3 个附件的远端大小 / SHA-256、Release 标题 / 正文 / 状态、普通版 Latest、两分支全部原始 / 加速清单均核对通过，特别版状态为 complete；Android 正式签名保持原证书。

仅推送清单：main/version.json 为 6913300，feature/version.json 与 version-openlist.json 为 dc82f10，main/version-openlist.json 为 e136bd8。源码修改保留工作区，完整对应源码随 Release 附件提供。产物为普通版 build/releases/1.0.59-72/ 与特别版 build/releases/1.0.59-openlist.41-72/；日志为普通版 build/release72-publish.log、特别版 build/openlist-release72-build.log 及 build/openlist-release72-publish.log。

本轮未使用测试凭据，未运行 analyze、测试、应用启动或设备检查，也未用私人曲库信息请求在线图片站点。编译与发布核对不代表图片命中或实机交互已通过验证，实际在线封面 / 头像效果由用户验收。


## 2026-11-13 播放全部仅按钮响应

按用户截图要求，将音乐库摘要栏及共用曲目列表摘要栏的整行播放事件移至左侧独立 IconButton；点击数量或空白处不创建队列。音乐库未完成加载 / 空结果时按钮禁用；保留定位、排序及多选各自入口。两工作区同点修改，保留已有改动，dart format 已执行。

普通版 tool/build_review.ps1 成功完成三 ABI Android、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志均为 build/test_logs/play-all-button-build.log。未运行 analyze、测试、启动或设备检查，本轮未使用测试凭据；实际触控由用户验收。该轮改动未提交、推送或发布。


## 2026-11-13 Android 13 SQLite 兼容补丁

按用户要求将补丁应用于两个工作区，锚点匹配通过；保留既有源码及播放按钮改动，附带测试资料随补丁保留但不运行。SQL 移除 JSON1 依赖，新增空附属表保存同步目录；歌曲与目录原子切换，既有数据不迁移，需重新同步来源。准备发布普通版 1.0.60+73 及 OpenList 1.0.60-openlist.42+73。本轮无测试凭据，不运行 analyze、测试、应用启动或设备检查。

## 2026-11-13 SQLite 兼容修复发布 1.0.60+73

普通版 1.0.60+73（三 ABI Android、Windows 安装版 / 便携包及对应源码）与 OpenList 1.0.60-openlist.42+73（arm64 APK 及含后端 / 前端源码）已发布，包含 SQLite JSON1 兼容修复与播放全部仅按钮响应。普通版 7 个、特别版 3 个附件的远端大小 / SHA-256、Release 状态 / 正文、普通版 Latest、两分支原始及加速清单核对均通过；特别版发布状态 complete，Android 正式签名证书一致。

仅提交推送清单：main/version.json 为 f349a8e，feature 两清单为 1431de2，main/version-openlist.json 为 d4066db。应用源码改动保留工作区并随 Release 附件交付。普通版产物 build/releases/1.0.60-73/、日志 build/release73-publish.log；特别版产物 build/releases/1.0.60-openlist.42-73/，日志 build/openlist-release73-build.log 与 build/openlist-release73-publish.log。

未运行 analyze、测试、启动或设备检查；编译成功不代表 Android 13 实机效果验证通过。升级提示已写入发布说明及更新清单：已有来源需重新同步 / 扫描恢复目录，保留歌曲数据，无需清除数据或卸载。


## 2026-11-18 Android 横屏刘海区域补丁

按用户要求，将 SylphyMusic_Android_Cutout_Patch.zip 同步应用到 main 与 feature/android-openlist-lite。四套 Android 主题 XML（浅色 / 深色、常规 / v29）的 LaunchTheme 和 NormalTheme 均添加 android:windowLayoutInDisplayCutoutMode=shortEdges，每个工作区八处配置。补丁检查与应用成功，保留原有未提交改动、OpenList 专属集成及各自版本号和更新清单。

两工作区均完成 flutter build apk --release --split-per-abi，三 ABI APK 位于各自 build/app/outputs/flutter-apk/，日志为 build/test_logs/android-cutout-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，横屏刘海适配效果由用户实机验收；未提交、推送或发布。


## 2026-11-18 横屏与 PC 卡片比例可选补丁

按用户要求，将 SylphyMusic_Wide_Card_Ratio_OptIn_PatchKit.zip 应用到 main 与 feature/android-openlist-lite。附件生成器在 Windows 文本管道中自动转换换行导致 git apply --check 失败，本地 .private 副本改为 UTF-8 字节输入 / 输出后，两工作区所有源码锚点和补丁检查通过。应用七个现有源码文件及新增比例辅助函数，保留附件两个可选测试文件但未执行；保留工作区已有修改、Android 刘海适配、OpenList 专属集成、各自版本号与更新清单。

新增默认关闭的“设置 → 横屏与 PC → 横屏页面布局 → 横屏卡片比例优化”，窗口宽至少 700 且宽大于高时按容器宽度优化首页、音乐库、歌单和我的卡片。使用现有 settings 表保存 desktop_compact_page_cards，无 schema 迁移。使用说明更新于 docs/DESKTOP_LANDSCAPE.md，修改文件已 dart format。

普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 与内部打包，产物 build/internal-review/；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/。两工作区日志均为 build/test_logs/wide-card-build.log。本轮无测试凭据，未运行 analyze、测试、启动或设备检查；交互及缩放效果由用户验收。未提交、推送或发布。


## 2026-11-18 横屏卡片比例与 Android 刘海适配发布

按用户“推送更新”授权，普通版 1.0.73+86（三 ABI Android、Windows 安装程序 / 便携包、对应源码）与 OpenList 1.0.73-openlist.54+86（arm64 APK、含后端 / 前端的对应源码）已发布。新增默认关闭的横屏卡片比例优化，并包含 Android 短边刘海区域适配。七个普通版、三个特别版附件大小和 SHA-256、Release 标题 / 正文 / 状态及普通版 Latest 均核对通过，Android 正式签名一致；OpenList libgojni.so 与上一版摘要一致。

仅提交推送更新清单：main/version.json 为 31f961f，feature/version.json 与 version-openlist.json 为 6c5fb64，main/version-openlist.json 为 b70ab19。源码保留工作区并随 Release 附件交付。OpenList 旧分支加速清单首次核对未通过，发布已完成后仅执行 --finish-verification 只读核对，全部原始 / 加速入口最终通过，publish-state.json 为 complete；未重复发布。

普通版产物 build/releases/1.0.73-86/，日志 build/release86-publish.log；特别版产物 build/releases/1.0.73-openlist.54-86/，日志 build/openlist-release86-build.log、build/openlist-release86-prepare.log、build/openlist-release86-publish.log 与 build/openlist-release86-finish.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，功能与实机效果由用户验收。


## 2026-11-18 首页横屏两栏视觉对齐

按用户截图反馈，同步调整两个分支首页的每日精选与专辑精选：标题下间距统一为 8，内容区共用高度；根据实际内容宽度和文字缩放选专辑列数，保持方形封面，专辑文字靠底。每日精选仅在该并排模式填满分配高度，收紧内边距、标题及摘要行数，操作区靠底。其他展示模式保留原尺寸行为。

四个源码文件已 dart format。普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 和内部打包，产物 build/internal-review/；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/。两工作区日志 build/test_logs/wide-card-alignment-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查；编译成功不代表截图效果或文字缩放验收通过。本次视觉调整未提交、推送或发布。


## 2026-11-18 专辑与歌单 Cover Flow 选择持久化

按用户要求，两分支专辑 Cover Flow / 列表和歌单 Cover Flow / 网格分别保存最后选择，重新进入或重启后恢复。Appearance 初始化读取现有 settings 表的 ui_album_cover_flow、ui_playlist_cover_flow，切换通过串行队列写入成功后通知界面，失败显示现有错误提示；退出排空设置队列后关闭数据库。多选临时列表不写入偏好。无数据库 schema 迁移，初始默认仍为列表 / 网格。

四个源码文件已 dart format。普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志为 build/test_logs/cover-flow-preference-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，实际保存 / 恢复交互由用户验收。未提交、推送或发布。


## 2026-11-18 自定义快捷区间距与进度条样式

两分支同步新增：播放页布局编辑器的快捷操作区支持自动均分或 0–64 dp 按钮间距；手动模式居中排列，保留 48 dp 按钮区域，空间不足收紧间距，极窄时可横向滚动。进度条提供经典、波浪、分段样式，粗细 1–8 dp；波浪振幅 0–8 dp、波长 12–64 dp。复用原 Slider 的拖动、跳转、键盘及无障碍行为，只替换轨道绘制，无额外动画计时器。

属性随布局保存、复制及导入导出，编辑预览与正常播放使用同一渲染；布局维持 v4，缺省值兼容原自动均分与经典细进度条，无数据库迁移或旧布局清空。六个共用源码文件已 dart format，说明更新于 docs/PLAYER_LAYOUT_EDITOR.md。

普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 和内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志 build/test_logs/player-style-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，实际视觉与拖动效果由用户验收。未提交、推送或发布。


## 2026-11-18 播放页组件样式与视图记忆发布

用户授权发布的普通版 1.0.74+87（三 ABI Android、Windows 安装程序 / 便携包及源码）与 OpenList 1.0.74-openlist.55+87（arm64 APK、含后端 / 前端的源码）已完成发布。七个普通版和三个特别版附件大小 / SHA-256、Release 状态 / 标题 / 正文、普通版 Latest，以及两分支所有原始 / 加速更新入口均核对通过，特别版 publish-state.json 为 complete。正式签名一致，OpenList libgojni.so 与上一版摘要一致。

仅推送清单：main/version.json 为 2b40039，feature/version.json 与 version-openlist.json 为 acdfaa1，main/version-openlist.json 为 602f639。应用源码保留工作区并随 Release 附件提供。产物为普通版 build/releases/1.0.74-87/、特别版 build/releases/1.0.74-openlist.55-87/；日志为普通版 build/release87-publish.log、特别版 build/openlist-release87-build.log、build/openlist-release87-prepare.log 和 build/openlist-release87-publish.log。未使用测试凭据，未运行 analyze、测试、启动或设备检查。


## 2026-11-18 窄长横屏首页比例修正

根据用户实机截图，修正上一轮仅用专辑宽度决定两栏等高造成的单列封面过大。开启横屏卡片比例优化时，按内容区实际高度的约 48% 分配推荐区高度，标准字号限制为 164–220 dp，大字号增加最低高度；以高度预算反推专辑列数与封面尺寸，封面保持方形、上下边界继续对齐。每日精选压缩为单行标题和摘要，封面组按高度缩小；欢迎区改为文字与探索按钮横向排列。关闭优化与竖屏保持旧布局，窗口极矮或大字号时保留纵向滚动。

两个分支已同步，四个源码文件已 dart format。普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 与内部打包，产物 build/internal-review/；OpenList 三 ABI Android Release 编译成功，产物 build/app/outputs/flutter-apk/。日志均为 build/test_logs/short-landscape-cards-build.log。未使用测试凭据，未运行 analyze、测试、启动或设备检查，窄长屏显示效果由用户验收。本次修正未提交、推送或发布，不在已发布的 1.0.74+87 / 1.0.74-openlist.55+87 内。


## 2026-11-18 窄长横屏首页比例修正版发布

按用户“推送更新”授权，普通版 1.0.75+88（三 ABI Android、Windows 安装程序 / 便携包及对应源码）与 OpenList 1.0.75-openlist.56+88（arm64 APK、含后端 / 前端对应源码）已发布。更新包含按可用高度控制首页两栏尺寸、专辑列数与方形封面自适应、紧凑欢迎横条及推荐摘要。七个普通版和三个特别版附件大小 / SHA-256、Release 标题 / 正文 / 状态及普通版 Latest 核对通过，正式签名一致，OpenList libgojni.so 与上一版摘要一致。

仅提交推送清单：main/version.json 为 b65d304，feature/version.json 与 version-openlist.json 为 16b1938，main/version-openlist.json 为 f8db354。源码保留工作区并随发布附件交付。清单推送后曾读取到上一版 CDN 缓存；只重查远端读取，未重复发布。OpenList 通过发布入口 --finish-verification 核对全部原始 / 加速入口，publish-state.json 为 complete；普通版原始入口改用 requests 传输，原始 / 加速入口分别完整核对 latest 通过，不同传输读取的缓存更新存在时间差，未修改项目发布工具源码。

普通版产物 build/releases/1.0.75-88/，日志 build/release88-publish.log 与 build/release88-finish-final.log；特别版产物 build/releases/1.0.75-openlist.56-88/，日志 build/openlist-release88-build.log、build/openlist-release88-prepare.log、build/openlist-release88-publish.log 和 build/openlist-release88-finish.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，实机效果由用户验收。


## 2026-11-19 沉浸封面四周羽化补丁

按用户要求，将 SylphyMusic_Immersive_Four_Edge_Feather.zip 同步应用到 main 与 feature/android-openlist-lite。两工作区 git apply --check 与应用成功，保留原有改动。CoverFadeDirection 新增 all，沉浸封面通过水平与垂直两轴 dstIn 蒙版使四边及四角透明；编辑器新增“四周羽化”，复用 coverFadeStart 并显示“中心清晰范围”。单向渐隐继续原行为，布局保持 v4，保存 / 导入导出使用现有字段，无迁移或数据清理。

补丁附带模型及 widget 测试文件已保留但未运行，相关 Dart 文件已格式化。普通版 tool/build_review.ps1 完成三 ABI Android、Windows Release 与内部打包（build/internal-review/）；OpenList 三 ABI Android Release 编译成功（build/app/outputs/flutter-apk/）。两工作区日志 build/test_logs/immersive-four-edge-build.log。本轮未使用测试凭据，未运行 analyze、测试、启动或设备检查，实际羽化效果及性能由用户验收。未提交、推送或发布。


## 2026-12-11 插件平台：配置与版本

开发分支新增声明式配置表单、config.get / config.changed、显式本地版本替换与单版本回滚。保留默认关闭，不更改音乐源路由、原生播放、缓存和数据库表。配置随注册表持久化；升级保留兼容字段与私有数据，回滚恢复脚本和声明配置快照，不回滚私有存储或外部操作。#424 Linux 编译成功、Android Maven 429，Windows 状态需以 Actions 为准。新提交待云编译；无 analyze/test 或设备验收，不发布。


## 2026-12-11 插件平台：界面贡献

新增 manifest.ui.pages / shortcuts、独立插件工具入口、基于 Provider 的动态文本/表单/操作页面。宿主校验页面模型和输入，打开页面绑定独立运行会话，停止或替换后旧页面不再调用插件。默认关闭时不显示插件贡献。不改变音乐业务、源路由、播放器、缓存或数据库结构。#426 三平台均因 plugin_configuration.dart 命名参数后多余逗号导致 Dart 编译失败；Android 此次已进入 Flutter 编译。已修复，待新提交云编译确认。不额外运行 analyze/test，不发布。


## 2026-12-11 插件平台：开放分发

新增用户主动 HTTPS 链接安装、第三方静态仓库索引、完整包 SHA-256 和清单一致性检查、取消下载与统一权限确认，沿用本地版本替换和回滚。新增 Node.js 无依赖打包/索引工具及项目模板。仓库不自动查询、不持久订阅，默认关闭时不联网；不涉及具体网络插件或音源路由。#428 Android Maven 429，桌面以 Actions 结果为准。本轮待云编译，不额外运行 analyze/test，不发布。


## 2026-12-11 插件平台：通用音乐业务 API

新增独立授权的曲库分页搜索与单曲查询、播放状态/队列读取、播放控制/队列管理、歌单及收藏读取、本地歌单创建。复用现有 LibraryCatalog、PlaybackCoordinator、PlaylistSyncService；歌单条目查询可选 SQL limit/offset，原调用保持不变。不返回凭据、原始 remote 元数据或原生对象；不修改音源路由、媒体代理、音频引擎或数据库表结构。默认关闭时仅注册宿主方法，无额外音乐查询或任务。#430 Windows/Linux 编译通过，Android 以 Actions 最终结果为准。本轮待云编译，不额外运行 analyze/test，不发布。


## 2026-12-11 插件平台：权限事件与进程内任务

新增 tasks.schedule/cancel/list、task.fired 会话内调度、固定延迟周期任务、停止清理、排队任务撤销检查。新增权限感知 player.trackChanged/player.stateChanged/library.changed/playlists.invalidated；只在有授权订阅时挂接播放器 viewState 和曲库 revision 监听，原生 reload 提供歌单失效通知。api.describe 增加事件发现；全局默认关闭，无任务和业务监听，不实现 OS 唤醒或跨进程任务持久化，不改音源路由/播放引擎/数据库表。#432 Windows/Linux 编译通过，Android 以最终 Actions 为准。本轮待云编译，不额外运行 analyze/test，不发布。


## 2026-12-11 插件平台：生命周期可靠性

新增运行时主动致命退出通知、会话撤销及故障停用持久化、故障隔离状态、宿主调用取消回执与实际工作排空分离、关闭开关持久化和重复 shutdown 同一 Future、代次阻止过期启动批次。若关闭失败则隔离旧会话，拒绝新插件启动直到进程重启。保持默认关闭，不改音乐业务、源路由、原生引擎或数据库表。#434 Linux 已通过，其他平台以 Actions 为准；本轮待云编译，未运行 analyze/test 或设备验收。


## 2026-12-11 播放页编辑器 v5 破坏性重构

统一组件属性定义、校验、序列化和编辑面板；位置、尺寸、图层、透明度、颜色、文字、组件样式分组。标题/歌手/歌词共享文字属性，歌词字号及页面背景不再直接写 Appearance。播放控制和快捷操作共享按钮组布局；移除歌词随快捷区裁切、导入时自动删除队列等隐式约束。新增竖屏/宽屏画布切换；新存储 key player_layouts_v3、容器 v4、布局 v5，不读取旧配置。用户需重新布置播放页，旧记录留存但不加载。插件系统维持默认关闭；不修改音频引擎/数据表。#436 三平台编译成功；本轮待云编译，不额外运行 analyze/test，旧 v4 测试断言需后续重写，功能由用户验收。


## 2026-12-11 插件平台：歌单、收藏与媒体资源能力

恢复通用插件平台开发，新增 playlists.edit、favorites.read/write、lyrics.read、artwork.read 独立权限及 7 个接口。歌单追加保留条目 ID 和重复歌曲，收藏使用本地显式目标状态，歌词复用既有服务，封面仅在缓存中有界读取并持有租约；不提供云写、凭据或文件路径。修复 #438 三平台 Flutter 编译共同失败（player_action_row.dart 间距 num/double）；本轮待云编译。默认关闭，无新增启动查询、具体网络插件或数据库 schema 迁移。未额外运行 analyze/test、设备验收或发布。


## 2026-12-11 插件平台：业务扩展点选择与歌词接入

#440 Android/Windows/Linux Debug 均编译成功（包含播放页 v5 重构修复）。新增受权限保护的公开扩展点注册表、api.describe.extensions、用户在插件管理中选择单个缺失歌词 Provider 和单个展示 Hook，选择存入安装记录，更新/回滚清空选择；启停/选择/配置变化使展示结果失效。仅播放页和完整歌词页使用 loadDisplayLyrics；原始 loadLyrics、手动歌词、缓存、歌曲引用和插件 lyrics.get 不受影响。新增扩展点时不隐式扩张旧权限。忙碌/异常/无效返回降级，不开发具体网络插件，不更改音源路由或数据库表。本轮待云编译；未执行额外测试或设备验收。


## 2026-12-11 插件平台：播放页组件贡献

#442 Android/Windows/Linux Debug 全部成功。新增 player.components 权限、manifest.playerComponents、player.component.<id> Provider、v5 布局 plugin 类型及稳定双 ID 引用。已有 v5 原生布局不迁移；编辑器统一属性与静态预览，实际播放页打开/手动刷新、可选授权切歌刷新；结果仅文本，有界队列、执行及等待预算，失效会话/路由/实例丢弃结果。全局关闭、插件停用或卸载保留占位，不启动脚本；布局导入不安装或启用插件。启用同 ID 的新版本可恢复已有引用。未开发具体网络插件，不改原生引擎、源路由、数据库表。本轮待云编译，不额外运行 analyze/test 或设备验收。


## 2026-12-11 普通版 1.0.95+108 发布准备

按用户推送更新要求，基于插件开发分支 a80e004（Build #444 Android/Windows/Linux Debug 全部通过）准备普通版 1.0.95+108。新增面向用户的发布说明并更新 README。插件默认关闭，播放页旧布局不迁移。通过 main 的既有 Publish standard release 手动工作流发布；本次准备提交不更新 version.json，必须在正式签名附件成功发布并核对后由既有发布流程推送清单。未进行额外测试或设备验收。


## 2026-12-11 插件平台：通用音源与真实读取路由

基于 main 8eb19a5（#446 三平台 Debug 成功），新增独立 sources.provide 权限、manifest.sourceProviders、source.provider.<id> 和 SourceKind.plugin；在插件管理手动添加、验证身份、同步分页索引，复用原生媒体解析、缓存、封面、歌词与本地歌单。新增 sources.endpoint.route、逐地址重新授权、验证后会话 TTL 租约、所有权/CAS/取消与实际 AdapterFactory.createRead 接入。原生源地址、曲目身份、数据库 schema、云歌单及收藏读写不变；不内置路由策略或具体音源插件。已发出的原生媒体地址/HTTP 流不保证立即撤销；用户可停用来源。插件源停用或失效保留已索引数据/缓存，自动同步跳过不可用提供者。源码待本轮云编译，不额外运行 analyze/test 或设备验收，不发布。


## 2026-12-11 音源扩展编译修复

Build #447 三平台编译失败；已确认 plugin_service.dart 与 plugin_endpoints.dart 两处命名参数组后的多余逗号，移除该语法错误。重新云编译，结果以 Actions 为准。按用户要求合入 main，不修改版本清单、不发布，不运行额外测试或设备验收。


## 2026-12-11 音源插件原生页面融合 / 1.0.97+110

#449 Android/Windows/Linux Debug 全部通过；v1.0.96 已正式发布。基于 main 664d457 新增 sources.configure、manifest.sourceEditor（类型/非秘密字段/操作）、sources.config.get 与定向 sources.config.changed、ui.source.action；已有原生音源编辑页按实例独立保存插件配置，用户单独授权/撤销端点并刷新本插件路由状态。新增 manifest.sourceConfiguration，第三方音源进入普通添加入口，验证候选配置后原子提交来源与实例字段，停用后编辑并核对原身份；不改原生账号或 TrackRef。删除来源/卸载清理对应配置；不提供插件密钥安全存储，不把秘密放进普通字段。旧包保留原声明。发布说明合并 1.0.94–1.0.96 的用户可感知变化及本轮新能力；1.0.97+110 已准备，最新云编译待确认，正式发布需 Publish standard release 的 publish 模式，不提前修改 version.json。未额外运行 analyze/test 或设备验收、未运行 dart format。
