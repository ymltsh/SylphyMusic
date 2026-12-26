<p align="center">
  <img src=".github/assets/logo.png" width="104" alt="风灵音乐">
</p>

<h1 align="center">风灵音乐 · Sylphy Music</h1>

<p align="center">
  <strong>念念不忘，必有回响。</strong><br>
  让喜欢的角色，与你交换关于音乐的信。
</p>

<p align="center">
  <a href="https://sylphy.ymltsh.com/"><img src="https://img.shields.io/badge/%E5%AE%98%E7%BD%91-sylphy.ymltsh.com-5094B2?style=flat-square" alt="官网"></a>
  <a href="https://github.com/ymltsh/SylphyMusic/releases/latest"><img src="https://img.shields.io/github/v/release/ymltsh/SylphyMusic?label=%E6%AD%A3%E5%BC%8F%E7%89%88&color=5094B2&style=flat-square" alt="正式版"></a>
  <img src="https://img.shields.io/badge/%E5%B9%B3%E5%8F%B0-Android%20%7C%20Windows-5094B2?style=flat-square" alt="Android / Windows">
  <a href="LICENSE"><img src="https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-AGPL--3.0--only%20OR%20MITNC--1.0-5094B2?style=flat-square" alt="AGPL-3.0-only OR MITNC-1.0"></a>
</p>

<p align="center">
  <img src=".github/assets/home.png" width="200" alt="风灵音乐首页">
  <img src=".github/assets/player.png" width="200" alt="风灵音乐沉浸播放页">
  <img src=".github/assets/playlists.png" width="200" alt="风灵音乐歌单封面流">
</p>

<p align="center"><sub>音乐首页 · 沉浸播放 · 歌单封面流</sub></p>

风灵音乐是一款免费、开源的私人音乐播放器，将**多来源音乐库、个性化播放与音乐笔友**融为一体。连接自己的音乐服务器、NAS 或本地收藏，让喜欢的角色从你的曲库中挑选音乐，与你交换关于音乐的信。

不内置在线曲库；AI 与插件均为可选功能。即使不开启它们，也可以使用完整的原生播放器。

<p align="center">
  <a href="#下载">下载</a> ·
  <a href="#核心功能">核心功能</a> ·
  <a href="#支持的音源">支持的音源</a> ·
  <a href="#快速开始">快速开始</a> ·
  <a href="#插件生态实验性">插件生态</a> ·
  <a href="#项目文档">开发文档</a>
</p>

## 下载

前往 [官网](https://sylphy.ymltsh.com/) 或 [GitHub Releases](https://github.com/ymltsh/SylphyMusic/releases/latest) 获取最新版本。Android 与 Windows 为正式支持平台；Linux、macOS 和 HarmonyOS（HMOS）提供实验性构建。

| 平台 | 文件 | 适合 |
|---|---|---|
| Android | [sylphy-music-arm64-v8a.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-arm64-v8a.apk) | 大多数手机 |
| Android | [sylphy-music-armeabi-v7a.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-armeabi-v7a.apk) | 32 位 ARM 设备 |
| Android | [sylphy-music-x86_64.apk](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-x86_64.apk) | 对应设备与模拟器 |
| HMOS（实验性） | [sylphy-music-ohos-arm64-unsigned.hap](https://github.com/ymltsh/SylphyMusic/releases/download/v1.1.30-hmos.2%2B150/sylphy-music-ohos-arm64-unsigned.hap) | 鸿蒙原生手机（HarmonyOS 7，API 26.0.1），需自行签名侧载 |
| Windows | [sylphy-music-setup.exe](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-setup.exe) | 安装程序 |
| Windows | [sylphy-music-windows.zip](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-windows.zip) | 便携版，解压即用 |
| Linux（实验性） | [sylphy-music-linux-amd64.deb](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-linux-amd64.deb) | amd64 Debian 系发行版 |
| macOS（实验性） | [sylphy-music-macos-experimental.zip](https://github.com/ymltsh/SylphyMusic/releases/latest/download/sylphy-music-macos-experimental.zip) | Apple Silicon / Intel |

- HMOS 版为未签名 HAP，请使用小白调试助手签名安装；后续更新使用相同签名覆盖安装。详见 [HMOS 安装说明](https://github.com/ymltsh/SylphyMusic/releases/tag/v1.1.30-hmos.2%2B150)。
- Android 与 Windows 可在「设置 → 关于风灵音乐 → 检查更新」手动检查版本；Linux 与 macOS 以发布页实际附件为准。
- 发布页附带 `SHA256SUMS.txt`，可校验安装包。Windows 安装包暂未代码签名，macOS 实验包未公证，请从可信发布渠道获取。
- 网盘扩展可通过官网提供的 OpenList Lite 特别版使用，支持范围以对应驱动为准。

## 核心功能

### 私人音乐库

- 聚合多台服务器、多个账号与本地音乐，统一浏览歌曲、专辑及艺术家，支持来源筛选、搜索、排序与歌曲黑名单。
- 歌曲支持按添加时间排序；已有曲库重新同步后可读取服务器提供的日期。艺术家支持列表、网格及紧凑网格。
- 本地歌单与收藏支持跨音源混合；部分服务器支持云歌单和云收藏。歌单支持搜索、定位当前播放歌曲及 JSON 导入导出。
- 支持单曲与整张歌单离线缓存，任务可暂停、继续、取消或重试，完整缓存可断网播放。

### 播放、歌词与个性化

- 黑胶、方形及沉浸封面样式，逐行同步歌词，点击歌词跳转播放。
- 播放队列、随机与循环、倍速、ReplayGain 响度调整、睡眠定时及歌曲音频信息。
- 独立竖屏与宽屏播放布局，自由调整封面、歌词、进度条与按钮的位置、大小、颜色、字体及间距。
- 深浅主题、自定义主色、首页背景、Android 与 Windows 桌面歌词；Android 支持 Material 3 / Miuix 界面风格；主要界面图标可独立选择 Material、Cupertino（类苹果风格）、PUI（双色实心）或 MIUI（Miuix 矢量），偏好自动保存。
- Android 媒体通知、锁屏及耳机控制；Windows 系统媒体控制、媒体键和托盘。

### 音乐笔友与角色书信

音乐是相遇的理由，书信让思念有了回声。选择或创建音乐笔友，让 TA 带着自己的故事、性格与审美，从你的音乐收藏中分享旋律。

- **角色设定**：编辑名称、头像和提示词，支持角色卡 JSON 导入导出，各角色拥有独立的来信、聊天与记忆。
- **每日精选与来信**：结合私人曲库候选、角色设定与允许引用的上下文，生成音乐推荐、来信和逐曲分享理由。
- **交流与回响**：从当前或历史来信进入聊天，亦可通过角色管理入口独立交流。支持世界书、角色状态及轻量随机事件。
- **日记与长期记忆**：用户主动交流形成记忆素材，按日记、周记、月记分层整理；可管理记忆记录与引用范围，也可填写自己的称呼及简介。
- **私人存档**：回看历史来信、导出或分享图片，按角色管理交流与记忆。

角色书信与聊天需要自行配置兼容 Chat Completions 的 LLM 服务，可能产生服务费用。关闭模型增强或推荐请求失败时，原生播放器与本地推荐仍可使用。

[音乐笔友与来信](docs/PENPAL_RECOMMENDATIONS.md) · [角色卡](docs/PENPAL_RECOMMENDATIONS.md#角色卡) · [聊天](docs/PENPAL_CHAT.md) · [日记与长期记忆](docs/RP_LAYERED_V25.md) · [LLM 配置](docs/LLM_RECOMMENDATION.md)

### 听歌报告

在「我的 → 音乐管理 → 听歌报告」查看每日、每周、每月及每年收听时长、歌曲和歌手排行，支持导出分享图片。收听记录保存在本机，记录开关与个性化推荐分别管理。[了解更多](docs/LISTENING_REPORT.md)。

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
| **第三方插件音源** | 安装并启用声明音源 Provider 的插件，由用户添加独立来源 | 使用本地收藏与歌单 |

各来源独立管理身份、凭据和索引。WebDAV 不向服务器写入歌单。服务器无法提供稳定身份时，修改地址需另建来源，避免混用旧缓存及歌单。

[飞牛音乐接入说明](docs/FN_MUSIC.md) · [WebDAV 扫描说明](docs/WEBDAV.md)

## 快速开始

1. 下载并安装风灵音乐，首次启动可迁移设备配置、连接音乐服务器或导入本地音乐。
2. 在「设置 → 音乐源管理」添加、验证并同步音乐来源；也可稍后添加。
3. 通过首页、音乐库、歌单及我的浏览音乐，桌面宽屏自动使用侧栏。
4. 如需音乐笔友，在「设置 → 在线服务 → 模型连接」配置模型服务，再在推荐与音乐笔友设置中开启模型增强。
5. 如需第三方插件，在「设置 → 插件管理」开启插件系统，安装并启用所需插件。

Android 通过文件选择器导入的音乐会复制到应用管理目录；桌面文件夹来源直接引用原文件。停用来源会保留索引、完整缓存和个人引用，重新启用时先验证账号再同步。

## 插件生态（实验性）

**核心提供通用能力，插件决定具体功能。** 风灵音乐提供基于 JavaScript / TypeScript 的开放插件平台，支持独立开发、安装与分发，不需要修改播放器源码。插件系统默认关闭。

| 扩展方向 | 支持的能力 |
|---|---|
| 歌词增强 | 缺失歌词补充、翻译、罗马音及展示文本处理 |
| 曲库与歌单 | 查询曲库、生成歌单、整理本地歌单及收藏 |
| 播放自动化 | 读取播放状态、监听事件、定时执行已授权的播放控制 |
| 第三方服务 | 授权 HTTP 请求与独立插件存储 |
| 通用界面 | 独立工具页、配置表单、按钮、状态行、提示、进度条等原生预制组件 |
| 播放页扩展 | 用户在播放页编辑器添加插件文本组件 |
| 第三方音源 | 接入只读曲库、媒体地址、封面与歌词 |
| 音源增强 | 每个音源独立设置、逐地址授权、临时读取路由与精简主备地址界面 |

这些是公共接口支持的扩展方向，并非全部都有内置成品插件。

### 安装与使用

1. 打开「设置 → 插件管理」，启用插件系统，进入「插件仓库」或点击「＋」。
2. 在商店搜索、分类浏览、检查更新或订阅第三方仓库；也可从本地 `.sylphyplugin` 文件或 HTTPS 链接安装。阅读并确认实际申请权限。可先分享或保存完整插件文件，交给信任的 AI 助手分析；投稿可在官方 QQ 交流群分享插件。
3. 手动启用插件，按需配置、更新、回滚或卸载。
4. 在「插件工具」打开独立页面；兼容插件也可扩展音乐源编辑页、添加音乐源入口或播放页编辑器。

仅安装可信来源的插件。第三方插件可能读取或向外部服务发送其获准访问的数据；原生音源凭据不会直接提供给脚本，端点路由需单独授权。进程内隔离并非绝对安全沙箱。

### 示例：内外网音源自动切换

安装[自动切换示例插件](examples/plugins/auto-endpoint-switch.sylphyplugin)后，可在支持的原生音源编辑页配置一个主地址，原音源地址作为备用。插件负责检测主地址可用性并选择读取路由；宿主显示当前使用主地址还是备用地址。首次配置或变更需确认地址授权；清空主地址可撤销对应路由授权。

临时路由不修改原音源配置、曲库身份、歌单和缓存，已交付的媒体连接不保证立即切换。

### 插件开发与分发

宿主提供受限 QuickJS-NG 运行时、权限与会话管理、JSON 消息桥及统一原生 UI。开发者可以用声明式组件构建界面，在自己的仓库独立维护插件，通过 HTTPS 或静态仓库索引分发。API 仍处于实验阶段（0.1.0），不承诺长期向后兼容。

- [插件商店与收录](docs/PLUGIN_MARKETPLACE.md) · [开发指南](docs/PLUGIN_FOUNDATION.md) · [TypeScript SDK](examples/plugins/sylphy.d.ts) · [示例与模板](examples/plugins) · [打包分发](docs/PLUGIN_DISTRIBUTION.md)
- [通用 UI 组件](docs/PLUGIN_UI.md) · [音源界面](docs/PLUGIN_SOURCE_UI.md) · [播放页组件](docs/PLUGIN_PLAYER_COMPONENTS.md)
- [音乐业务 API](docs/PLUGIN_MUSIC_API.md) · [事件与任务](docs/PLUGIN_TASKS.md) · [音源 Provider](docs/PLUGIN_SOURCE_PROVIDER.md) · [读取路由](docs/PLUGIN_SOURCE_PROVIDER.md#endpoints)

## 隐私与安全

- 原生音源凭据和 LLM API Key 使用设备安全存储。回环媒体代理只监听本机，使用短期票据校验来源。诊断日志默认关闭。
- 可选在线歌词补充默认关闭；缺失封面默认使用在线兜底，查询发送相关音乐元数据，不发送原音源登录凭据。
- 启用模型增强后，向所选 LLM 服务发送有限候选音乐元数据、角色设定及必要上下文；聊天发送当前消息及按设置附带的历史内容。已填写的用户称呼、简介也会用于模型请求，清空后后续请求省略。推荐请求不上传音频文件、音源地址或登录凭据。
- 模型服务的数据处理与费用取决于所选服务。详细发送范围见 [LLM 说明](docs/LLM_RECOMMENDATION.md)、[聊天说明](docs/PENPAL_CHAT.md)及[长期记忆说明](docs/RP_LAYERED_V25.md)。

## 升级提醒

- **诊断报告**：新增原始崩溃记录，沿用现有诊断开关，导出和分享改为 ZIP。原始异常可能含文件路径、服务器地址、账号或凭据；数据仅存本地，分享前请检查内容，仅发送给可信接收方。

- **播放页布局 v5**：旧自定义模板不再加载，需要重新布置；音乐源、曲库、歌单与收藏不因布局升级而清除。
- **角色记忆迁移**：从 SQLite v23 升至 v24 会重建旧日记队列、日记及连续记忆，保留聊天、留言、来信、推荐快照、角色卡、世界书及音乐数据；更早版本仍会经过相应的历史清理迁移。升级前请备份实际 SQLite 数据库及 WAL / SHM 文件。
- [角色记忆与迁移说明](docs/RP_LAYERED_V25.md) · [版本更新日志](docs/releases)

## 技术栈与开发

| 模块 | 技术 |
|---|---|
| 界面 | Flutter / Dart · Material 3 · Android Miuix |
| 音频 | media_kit / libmpv |
| 数据 | SQLite · SQL 分页与索引 |
| 媒体传输 | 回环代理 · Range 读取 · 完整缓存校验 |
| 角色书信 | 可选 Chat Completions 兼容服务 |
| 插件 | QuickJS-NG · Dart isolate · JSON 消息桥 |
| 平台 | Android Media3 / 原生服务 · Windows SMTC / 托盘 |

本地开发及 GitHub Actions 云构建见 [CONTRIBUTING.md](CONTRIBUTING.md)，正式版发布见 [update.md](update.md)。请勿使用 `flutter create` 覆盖仓库内已有的定制 Runner。

## 项目文档

| 文档 | 内容 |
|---|---|
| [文档索引](docs/README.md) | 完整文档入口 |
| [开发与构建](CONTRIBUTING.md) | 环境、云开发、构建与联调 |
| [架构说明](docs/ARCHITECTURE.md) | 模块划分、数据流与生命周期 |
| [播放页编辑器](docs/PLAYER_LAYOUT_EDITOR.md) | 自定义布局与组件 |
| [角色与推荐设置](docs/RECOMMENDATION_SETTINGS.md) | 推荐与模型设置 |
| [插件开发](docs/PLUGIN_FOUNDATION.md) | 插件 SDK、安装、授权及运行时 |
| [更新与发布](update.md) | 发布流程与更新清单 |
| [第三方许可证](docs/THIRD_PARTY_LICENSES.txt) | 依赖许可证与分发义务 |

使用中遇到问题，欢迎到 [Issues](https://github.com/ymltsh/SylphyMusic/issues) 反馈；请勿公开账号密码、私人服务器地址或私人曲库内容。如果喜欢这个项目，欢迎 Star。

## 交流与反馈

欢迎加入风灵音乐 QQ 交流群：**1130281898**，一起交流使用体验、分享建议与插件开发心得。

## 许可证

项目源码采用 [双重许可](LICENSE):[AGPL-3.0-only](LICENSES/AGPL-3.0-only.txt) OR [MITNC-1.0](LICENSES/MITNC-1.0.txt)

libmpv、FFmpeg 等第三方依赖遵循各自许可证，详见 [原生依赖记录](docs/NATIVE_DEPENDENCIES.md)。

> 每一封信，都是别人重要的思念，不存在不必送达的信件。
>
> ——《紫罗兰永恒花园》

<p align="center"><sub>音乐与书信交织的浪漫，至死不渝。<br>
© 2026 Sylphy Music · <a href="https://sylphy.ymltsh.com/">官网</a> · <a href="https://github.com/ymltsh/SylphyMusic">GitHub</a> · <a href="LICENSE">AGPL-3.0-only OR MITNC-1.0</a></sub></p>
