<p align="center">
  <img src=".github/assets/logo.png" width="104" alt="风灵音乐">
</p>

<h1 align="center">风灵音乐 · Sylphy Music</h1>

<p align="center">
  你的音乐，自由聆听。<br>
  完全开源免费的多音源音乐播放器，支持国内外数十款常见网盘*
</p>

<p align="center">
  <a href="https://sylphy.ymltsh.com/"><img src="https://img.shields.io/badge/%E5%AE%98%E7%BD%91-sylphy.ymltsh.com-5094B2?style=flat-square" alt="官网"></a>
  <a href="https://github.com/ymltsh/SylphyMusic/releases/latest"><img src="https://img.shields.io/github/v/release/ymltsh/SylphyMusic?label=%E6%AD%A3%E5%BC%8F%E7%89%88&color=5094B2&style=flat-square" alt="正式版"></a>
  <img src="https://img.shields.io/badge/%E5%B9%B3%E5%8F%B0-Android%20%7C%20Windows-5094B2?style=flat-square" alt="Android / Windows">
  <a href="LICENSE"><img src="https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-5094B2?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <img src=".github/assets/home.png" width="200" alt="风灵音乐首页">
  <img src=".github/assets/player.png" width="200" alt="风灵音乐沉浸播放页">
  <img src=".github/assets/playlists.png" width="200" alt="风灵音乐歌单封面流">
</p>

<p align="center"><sub>音乐首页 · 沉浸播放 · 歌单封面流</sub></p>

收藏可以散落各处，喜欢始终在一起。风灵音乐不提供在线曲库，它把你自己已经拥有的音乐接进同一个音乐库：Emby、Navidrome、OpenSubsonic、WebDAV 服务器，或者硬盘与手机里的音乐文件夹。同一套浏览、搜索、歌单与播放体验，横跨 Android 与 Windows。

## 核心能力

### 听歌报告

在「我的 → 音乐管理 → 听歌报告」回看每日、每周、每月和每年的收听时长、歌曲与歌手排行，并导出图片保存或分享。数据保存在本机，记录开关与个性化推荐分别管理。详见 [听歌报告](docs/LISTENING_REPORT.md)。

### 一个音乐库，容纳所有来源

多个服务器、多个账号、本地珍藏，在同一个界面里浏览歌曲、专辑与艺术家。可按来源筛选、搜索与排序；不想见的歌曲加入黑名单后从浏览和搜索中隐藏，随时可以撤销。每个来源保留自己的身份、凭据与索引，互不串用。

### 沉浸播放，细节到位

播放页就是舞台：黑胶唱片或方形封面缓缓旋转，歌词逐行高亮并跟随播放滚动，点击任意一行即可跳转。菜单里的「歌曲信息」把曲目、音频参数、文件与来源分组列出，文件路径可以一键复制。随机与循环模式、播放队列、拖动进度、倍速播放、ReplayGain 响度调整与睡眠定时都在手边。

播放页还可以自己编排——封面、歌词、进度条与控制按钮可以放到画布上的任意位置，宽屏与竖屏各存一套。删空布局后菜单仍然可用，随时进编辑器恢复。

### 离线缓存，把音乐留在身边

为单曲或整个歌单安排缓存任务，查看进度，暂停、继续、取消或重试。只有完整下载并通过校验的文件才会被标记为已缓存，残片不会被当作离线可用；已缓存的音乐在断网后照样能听。

### 歌单与收藏

「设置 → 音乐与存储 → 音乐库与同步」可设置前台自动同步间隔和系统完成通知，并选择默认本地或云端收藏。Emby、Navidrome / OpenSubsonic 支持服务器收藏，其余来源继续使用本地收藏。

本地收藏与本地歌单可以混合多个来源。云歌单绑定单一来源，与服务器同步时保留基线、冲突备份与写入意图，宁可让你决定，也不盲目重放；重复歌曲按原样保留。WebDAV 连接使用本地收藏与歌单，不向服务器写入。

在「新建歌单」菜单可以导入风灵音乐歌单 JSON，在歌单操作菜单可以导出。导入会新建本地歌单，保留曲目顺序和重复条目。JSON 保存歌单名称与曲目引用。缺少对应音源或歌曲索引时，条目会显示为不可用。

### 听音乐，也听自己的

深浅主题、自定义主色、首页背景图、封面形状与唱片旋转、完整歌词与迷你歌词字号……默认主色 `#5094B2`，其余交给你。播放页编辑器中的每个封面可独立选择圆角、黑胶或沉浸样式，沉浸封面可调整矩形大小与边缘渐隐。升级到 v4 后需重新布置旧版播放页布局。Android 手势条透明沉浸，桌面宽屏自动切换侧栏。

Android 与 Windows 均支持桌面歌词，可在播放页“更多”或设置中的“歌词设置”开启，独立调整颜色和字号。Windows 歌词浮窗可拖动，主窗口最小化后仍保持显示。

### 平台原生体验

Android 提供媒体通知、锁屏与耳机线控、音频焦点处理，以及独立的缓存与同步前台服务；Windows 接入系统媒体控制（SMTC）、媒体键和托盘。App 内的「设置 → 关于风灵音乐 → 检查更新」按你的点击手动检查新版本，不主动联网。

### 隐私与安全

凭据存放在系统安全存储，不写进数据库，也不进入日志与播放地址。本地媒体服务只监听 `127.0.0.1`，用短期随机票据逐次校验来源。诊断日志默认关闭，由你主动开启、导出或分享；可选的在线歌词补充默认关闭，开启后也只发送歌曲标题、艺术家与专辑。 原音源图片缺失时，默认启用在线封面兜底，只向 TheAudioDB / MusicBrainz 发送艺术家和专辑名，并从可信图片站点获取封面或头像，不发送服务器地址或登录凭据。

## 支持的音源

| 音源 | 接入方式 | 云歌单 |
|---|---|---|
| **Emby** | 服务器地址与账号，可选端口和反向代理路径 | 支持，遵循账号权限 |
| **Jellyfin** | 服务器地址与账号，支持反向代理路径 | 只读浏览 |
| **Plex** | 服务器地址与已有访问令牌，播放原始音频 | 只读浏览 |
| **Navidrome / OpenSubsonic** | 服务器地址与账号 | 支持，遵循账号权限 |
| **WebDAV** | 直接连接 NAS 或网盘的音乐目录 | 使用本地收藏与歌单 |
| **本地音乐** | Android 文件选择器，或桌面音乐文件夹 | 使用本地歌单 |
| **飞牛音乐（fnOS）** | NAS 上安装的飞牛音乐应用，首期接入 | 只读浏览 |

在线服务端不提供稳定身份时，修改地址需要另建来源，用来隔离旧的缓存与歌单。飞牛音乐的接入条件与限制见 [飞牛音乐说明](docs/FN_MUSIC.md)，WebDAV 的扫描范围见 [WebDAV 说明](docs/WEBDAV.md)。

## 下载

正式版发布在 [GitHub Releases](https://github.com/ymltsh/SylphyMusic/releases/latest)，也可以从 [官网](https://sylphy.ymltsh.com/) 下载。

| 平台 | 文件 | 适合 |
|---|---|---|
| Android | [sylphy-music-arm64-v8a.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-arm64-v8a.apk) | 大多数手机 |
| Android | [sylphy-music-armeabi-v7a.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-armeabi-v7a.apk) | 32 位 ARM 设备 |
| Android | [sylphy-music-x86_64.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-x86_64.apk) | 对应设备与模拟器 |
| Windows | [sylphy-music-setup.exe](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-setup.exe) | 安装程序 |
| Windows | [sylphy-music-windows.zip](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-windows.zip) | 便携版，解压即用 |

每个版本附带 `SHA256SUMS.txt`，可自行校验安装包。Linux 暂缓发布。Windows 安装包暂未代码签名，请从官方发布页获取，不要使用来源不明的副本。

## 快速开始

1. 下载并安装，打开风灵音乐。
2. 首次启动可迁移旧设备配置、连接或导入音乐；随后在「念念不忘，必有回响（LLM 增强）」专页配置模型连接、选择音乐笔友并按需开启角色书信，也可稍后配置，再继续每日一言等其他在线服务设置。
3. 之后在「设置 → 音乐源管理」中添加、验证或停用来源，随时重新同步索引。
4. 底部导航为首页、音乐库、歌单、我的；桌面宽屏自动变成侧边栏。

Android 通过文件选择器导入的音频会复制到应用管理目录；桌面上的文件夹来源直接引用原始文件，重新扫描时按大小与修改时间增量更新。停用来源会暂停相关播放并保留索引、缓存与个人引用，重新启用时先验证账号再同步。

## 技术栈

| 领域 | 选择 |
|---|---|
| 界面 | Flutter 3.47 · Dart 3.13 · Material 3 |
| 音频播放 | media_kit / libmpv |
| 数据与索引 | SQLite，过滤、分组与分页在 SQL 完成 |
| 媒体传输 | 回环媒体代理，短期票据、Range 读取与完整校验 |
| Android | Media3 原生媒体会话 / libmpv，缓存 / 同步前台服务 |
| Windows | 定制 Runner：SMTC、媒体键、系统托盘 |

## 项目文档

| 文档 | 内容 |
|---|---|
| [文档索引](docs/README.md) | 全部文档入口 |
| [开发与构建指南](CONTRIBUTING.md) | 环境、运行、编译、打包与私密联调 |
| [架构说明](docs/ARCHITECTURE.md) | 模块划分、数据流与生命周期 |
| [界面说明](docs/UI_REFRESH.md) | 导航、首页、播放器与外观范围 |
| [更新与发布流程](update.md) | 版本清单、打包与发布边界 |
| [进度与验收](docs/PROGRESS.md) | 最新验证证据与剩余工作 |
| [第三方许可证](docs/THIRD_PARTY_LICENSES.txt) | Dart 依赖与原生许可证 |

使用中遇到问题，可以到 [Issues](https://github.com/ymltsh/SylphyMusic/issues) 反馈；想参与改进，请先阅读[开发与构建指南](CONTRIBUTING.md)。反馈时请勿公开账号密码、私人服务器地址或私人曲库内容。

## 许可证

自有代码以 [MIT 许可证](LICENSE) 发布。原生 libmpv、FFmpeg 等第三方依赖遵循各自许可证，其分发义务不由 MIT 覆盖，详见[原生依赖记录](docs/NATIVE_DEPENDENCIES.md)。

<p align="center"><sub>每一封信，都是别人重要的思念，不存在不必送达的信件。<br>
© 2026 Sylphy Music · <a href="https://sylphy.ymltsh.com/">官网</a> · <a href="https://github.com/ymltsh/SylphyMusic">GitHub</a> · <a href="LICENSE">MIT License</a></sub></p>

## 角色状态与新版布局升级

v22 新增「角色日记与连续记忆」，可从 RP 管理页查看和编辑。已保存的对话会按批次、会话或日期边界使用现有 LLM 服务整理为日记，也可手动整理，可能产生额外模型费用。v21→v22 为增量迁移，保留已有数据，详见 [RP Journal V22](docs/RP_JOURNAL_V22.md)。

角色与记忆管理入口提供独立聊天、角色状态、结构化记忆和世界书。升级会清空旧推荐、来信、聊天、记忆、留言及推荐统计，请先备份实际数据库；音乐库、歌单、收藏、角色卡和配置保留。旧版播放页布局需重新布置。详见 [RP Core V21](docs/RP_CORE_V21.md)。

聊天、每日精选与专辑精选现共用当前角色的连续记忆、日记和允许引用的上下文；已有推荐结果保留，手动换新或下一时段生成才使用新逻辑。详见 [RP 统一上下文 V22](docs/RP_SHARED_CONTEXT_V22.md)。

「关于我的音乐笔友」统一展示日记、连续记忆、角色状态与世界书；来信聊天保存的经历可立即查看，生成新推荐前自动整理日记。详见 [RP 日记生命周期 V23](docs/RP_JOURNAL_LIFECYCLE_V23.md)。

本次日记优先记忆升级会在首次启动时清空旧推荐、来信、聊天、留言、日记及推荐统计，请先备份实际数据库。音乐库、歌单、收藏、缓存、角色卡、世界书及角色状态保留；长期记忆统一使用日记与四项连续认知，旧碎片记忆和话题锁移除。详见 [日记优先记忆 V24](docs/RP_JOURNAL_FIRST_V24.md)。

分层长期记忆使用日记、周记、月记三种密度，仅用户主动交流形成新素材；生成新推荐前按需整理。升级会重置旧日记、待整理经历和连续记忆摘要，请先备份数据库；原有聊天、留言、来信和音乐数据保留。详见 [分层长期记忆 V25](docs/RP_LAYERED_V25.md)。
