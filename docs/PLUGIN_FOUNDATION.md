# 插件基础设施 0.1（实验草案）

## 设计目标

核心提供通用能力，插件决定策略。遵循 [插件平台设计哲学](PLUGIN_DESIGN_PRINCIPLES.md)，分发治理与运行时保护分离，不将业务策略写成宿主硬限制。开放第三方安装、开发与分发；允许明确授权高级能力。官方维护运行时、公共 API 和数据契约，不承担每个插件的业务逻辑。卸载全部插件后核心仍完整可用。

## 当前范围

实验性宿主、QuickJS-NG 运行时、本地插件安装管理及开放分发已接入当前版本。插件系统全局默认关闭；启动只读取显式开关，关闭时不读取插件注册表、不扫描目录、不打开 JS 动态库、不启动运行时、定时器或插件网络请求。不依赖插件完成原生播放。未修改原生音源、播放器、数据库表结构。参见 [插件安装与授权](PLUGIN_INSTALLATION.md)。新增插件独立存储和 HTTP 请求 API；已接入真实协议端点探测及逐地址凭据授权；通用 Hook/Provider、歌词、推荐、音源、界面、播放页样式与读取路由已有扩展点；具体能力及授权见 SDK 与对应契约。详见 [插件能力 API](PLUGIN_CAPABILITIES.md)。

- PluginHost：可信宿主创建 session；权限与会话绑定，方法级授权、并发上限、撤销、合作取消、异常脱敏。撤销后仍有未完成调用时禁止同 ID 重开，防止绕过并发预算。写操作真正提交时必须再次检查会话、取消标志和业务代次。禁止向 JS 暴露宿主对象。撤销后可等待实际宿主操作结束；调用超时不是强制终止，处理器仍需合作取消。
- PluginRuntime：引擎无关契约，start / dispatch / close。
- QuickJsRuntime：固定上游源码版本、原生 C ABI、独立 Dart 工作 isolate、受限 JSRuntime / Promise 调度、异步宿主请求；仅受信任代码可用 startScript 启动已验证入口。详见 [运行时实现](PLUGIN_RUNTIME.md)。
- PluginWireBridge：会话绑定 JSON 消息，方法参数为对象；返回 ok/value 或 ok/error；默认 1 MiB、32 层、20000 节点限制，不暴露宿主对象。
- PluginCapabilities：独立 JSON 存储和显式授权的 HTTP 请求；会话撤销、超时会关闭请求自己的客户端，不接入音源连接池。
- PluginManager：独立插件会话、串行有界邮箱、启动与执行预算、异常撤销、关闭及排空；普通事件异步投递，邮箱满时丢弃新通知，不能用于要求可靠交付的业务事件。关闭失败会隔离旧会话，不重新使用。
- SylphyApp：构造空宿主，注册 sources.list（需 sources.read，返回来源 ID、名称、类型、启用状态及远程 URL，不返回密码或 Token）；发出 app.started / app.resumed，在关闭其他业务服务前撤销并排空插件。仅在全局开关开启、安装已授权且单个插件已启用时加载；不阻塞播放器初始化。
- EndpointOverrides：独立内存态地址覆盖表，不改变 SourceProfile 或 TrackRef，不包含内外网判断。每来源一个覆盖所有者；revision 阻止过期提交。来源删除、停用、编辑和认证变更时 invalidate。先 revoke session 再 releaseOwner；未形成覆盖的在途请求也必须检查会话。owner 使用不可复用会话 ID。该类不负责认证或网络协调。
- selectEndpoint：插件自己挑选候选地址；probe 返回宿主颁发的单次 proof，成功提交才结束。JS 示例使用 mock API，不实际访问服务器。

## 平台建设顺序（当前任务范围）

本阶段仅建设通用插件平台。不开发具体内外网切换插件、音源路由策略或接入播放代理的地址覆盖；已有探测能力暂保留，不继续扩展。核心提供能力，插件决定策略。

1. 引擎无关运行时、QuickJS-NG、权限桥、默认关闭、安装与启停：已有实验实现，需持续云编译。
2. 扩展注册清单、按订阅分发、命令发现、Hook 可选转换、Provider 显式调用与本地诊断：参见 [扩展平台契约](PLUGIN_EXTENSIONS.md)。业务模块尚未接入 Hook/Provider，避免为了示范而修改原生行为。
3. 声明式配置表单、本地版本替换与单步回滚已提交实验源码，参见 [配置与版本](PLUGIN_CONFIGURATION.md)。新增独立插件工具入口、声明式动态页面和快捷操作，参见 [界面扩展](PLUGIN_UI.md)。新增手动 HTTPS 链接安装、第三方静态仓库索引及开发打包工具，参见 [分发协议](PLUGIN_DISTRIBUTION.md)。下一步完善通用业务 API 和 SDK；复杂页面的自由渲染后端尚待设计。
4. 已新增曲库分页查询、播放状态与控制、歌单/收藏读取及本地歌单创建 API，参见 [音乐业务 API](PLUGIN_MUSIC_API.md)。已新增权限感知业务事件、进程内任务调度，参见 [事件与任务](PLUGIN_TASKS.md)；后续完善其它业务能力；不在平台中实现具体插件业务。独立进程运行时可作为后续增强，当前 isolate 不隔离原生崩溃。

## 维护约定

API 独立版本化，先标 experimental。增强插件异常回退原生行为；插件专属 provider 不可用时保留索引与缓存；用户指定的强制代理/路由不得静默绕过。允许用户从任意可信来源安装插件，不要求官方审核或官方签名。高级能力显式授权，不因为风险一律禁止。

## 验证与云开发

遵循 AGENTS.md / CONTRIBUTING.md：GitHub Actions Build 编译 Android / Windows / Linux Debug，不上传安装包或发布。默认不运行 analyze / test；已有测试供用户主动验证。旧的 Build #402（4f75ac1）三平台编译成功，但当时插件模块未接入应用入口，不能证明插件运行正常。本轮包含真实引擎源码及构建集成，需以当前提交对应的 Build 为准。本地安装和管理已提交源码；真实端点切换和运行时 / 设备验收尚未完成。

可选验证（用户主动执行）：

    flutter test test/plugins/plugin_host_test.dart
    node --test examples/smart-endpoint/main.test.mjs


## 生命周期可靠性收敛

参见 [故障与停用契约](PLUGIN_RELIABILITY.md)：运行时退出主动撤销、故障状态持久化、会话隔离、排队宿主调用取消、全局关闭持久化及重复关闭一致性。不改变原生播放器或具体插件策略。

新增独立授权的本地歌单编辑、收藏成员关系和歌词/缓存封面读取，详见 [音乐业务 API](PLUGIN_MUSIC_API.md)。原授权不自动扩张；不开发具体网络插件。

首批实际音乐业务扩展点：缺失歌词 Provider、歌词展示 Hook，具备独立权限、用户显式选择、原生降级及会话/配置代次失效。参见 [歌词扩展契约](PLUGIN_LYRICS_EXTENSIONS.md)。

新增播放页声明式组件扩展，使用 v5 统一属性和独立授权、稳定组件引用、静态编辑预览、会话绑定与有界内容提供，参见 [播放页组件扩展](PLUGIN_PLAYER_COMPONENTS.md)。


原生音源临时读取路由与独立插件音源已接入现有适配器、索引、缓存和播放服务，见 [音源 Provider](PLUGIN_SOURCE_PROVIDER.md) / [读取路由](PLUGIN_SOURCE_PROVIDER.md#endpoints)。仅提供通用契约，具体选择策略及第三方协议由插件实现。


v1.0.97 新增通用 [音源界面及实例配置](PLUGIN_SOURCE_UI.md)：在原生音源编辑页提供宿主渲染的表单、操作、逐地址授权及路由状态，第三方 Provider 可从普通添加入口创建独立配置的来源。
