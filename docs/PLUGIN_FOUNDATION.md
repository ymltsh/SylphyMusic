# 插件基础设施 0.1（实验草案）

## 设计目标

核心提供通用能力，插件决定策略。开放第三方安装、开发与分发；允许明确授权高级能力。官方维护运行时、公共 API 和数据契约，不承担每个插件的业务逻辑。卸载全部插件后核心仍完整可用。

## 当前范围

实验性宿主、QuickJS-NG 运行时及本地插件安装管理已接入开发分支。插件系统全局默认关闭；启动只读取显式开关，关闭时不读取插件注册表、不扫描目录、不打开 JS 动态库、不启动运行时、定时器或插件网络请求。不依赖插件完成原生播放。未修改原生音源、播放器、数据库表结构。参见 [插件安装与授权](PLUGIN_INSTALLATION.md)。新增插件独立存储和 HTTP 请求 API；已接入真实协议端点探测及逐地址凭据授权；尚无实际路由覆盖或通用宿主 Hook 仲裁。详见 [插件能力 API](PLUGIN_CAPABILITIES.md)。

- PluginHost：可信宿主创建 session；权限与会话绑定，方法级授权、并发上限、撤销、合作取消、异常脱敏。撤销后仍有未完成调用时禁止同 ID 重开，防止绕过并发预算。写操作真正提交时必须再次检查会话、取消标志和业务代次。禁止向 JS 暴露宿主对象。撤销后可等待实际宿主操作结束；调用超时不是强制终止，处理器仍需合作取消。
- PluginRuntime：引擎无关契约，start / dispatch / close。
- QuickJsRuntime：固定上游源码版本、原生 C ABI、独立 Dart 工作 isolate、受限 JSRuntime / Promise 调度、异步宿主请求；仅受信任代码可用 startScript 启动已验证入口。详见 [运行时实现](PLUGIN_RUNTIME.md)。
- PluginWireBridge：会话绑定 JSON 消息，方法参数为对象；返回 ok/value 或 ok/error；默认 1 MiB、32 层、20000 节点限制，不暴露宿主对象。
- PluginCapabilities：独立 JSON 存储和显式授权的 HTTP 请求；会话撤销、超时会关闭请求自己的客户端，不接入音源连接池。
- PluginManager：独立插件会话、串行有界邮箱、启动与执行预算、异常撤销、关闭及排空；普通事件异步投递，邮箱满时丢弃新通知，不能用于要求可靠交付的业务事件。关闭失败会隔离旧会话，不重新使用。
- SylphyApp：构造空宿主，注册 sources.list（需 sources.read，返回来源 ID、名称、类型、启用状态及远程 URL，不返回密码或 Token）；发出 app.started / app.resumed，在关闭其他业务服务前撤销并排空插件。仅在全局开关开启、安装已授权且单个插件已启用时加载；不阻塞播放器初始化。
- EndpointOverrides：独立内存态地址覆盖表，不改变 SourceProfile 或 TrackRef，不包含内外网判断。每来源一个覆盖所有者；revision 阻止过期提交。来源删除、停用、编辑和认证变更时 invalidate。先 revoke session 再 releaseOwner；未形成覆盖的在途请求也必须检查会话。owner 使用不可复用会话 ID。该类不负责认证或网络协调。
- selectEndpoint：插件自己挑选候选地址；probe 返回宿主颁发的单次 proof，成功提交才结束。JS 示例使用 mock API，不实际访问服务器。

## 生产接入顺序（部分实现）

1. Runtime SPI 与 QuickJS-NG 工作 isolate 实现已提交源码，等待三平台编译。内存、栈、执行片段中断和异步消息；不暴露 FFI、系统模块或原生对象。普通 isolate 不隔离原生崩溃，不能承诺任意原生阻塞可强制中止。
2. 生命周期、受控消息桥、应用装配、默认关闭、单文件 JSON 安装与持久授权、插件管理页、手动命令及中断启动恢复已提交源码。ZIP 多文件包、扩展菜单与 Hook 仲裁仍待实现。权限由宿主执行，拒绝 guest 自报权限。
3. 连接 API：sources.list / probe / commitEndpoint。probe 前检查用户明确授权目标地址和允许凭据发送的 origin/path；不携带旧 Token 探测未知地址。独立临时凭据命名空间，校验服务端与账号身份。Subsonic/WebDAV 等无强身份协议需用户明确绑定等价端点。proof 绑定 session、sourceId、候选 URL、连接/认证 revision、失效时间并单次消费；提交前再次校验。禁止插件直接调用 overrides.commit。
4. 统一路由：审计 AdapterFactory.create、URL 构建、认证刷新、封面、歌词、缓存、同步、云写入。不直接改 sources 表。Android NativeStreamAdapter 使用已解析 URL/headers；Windows MediaProxy 的新上游采用新地址。正在播放的流不强制重建。一次同步或写操作固定端点，不重放不确定写入；无法验证资源一致性不跨端点拼接 Range。无插件时路径不变。
5. 参考插件：注册 app.started 和手动命令，配置在插件私有 storage；不后台轮询，不自动回切。社区可以自行订阅网络、故障事件并扩展；官方插件无私有 API。
6. 后续开放通用播放器、曲库、歌单、网络、存储、UI、音源 Provider、推荐和 RP 扩展。先用实际插件验证，再冻结 API。

## 维护约定

API 独立版本化，先标 experimental。增强插件异常回退原生行为；插件专属 provider 不可用时保留索引与缓存；用户指定的强制代理/路由不得静默绕过。允许用户从任意可信来源安装插件，不要求官方审核或官方签名。高级能力显式授权，不因为风险一律禁止。

## 验证与云开发

遵循 AGENTS.md / CONTRIBUTING.md：GitHub Actions Build 编译 Android / Windows / Linux Debug，不上传安装包或发布。默认不运行 analyze / test；已有测试供用户主动验证。旧的 Build #402（4f75ac1）三平台编译成功，但当时插件模块未接入应用入口，不能证明插件运行正常。本轮包含真实引擎源码及构建集成，需以当前提交对应的 Build 为准。本地安装和管理已提交源码；真实端点切换和运行时 / 设备验收尚未完成。

可选验证（用户主动执行）：

    flutter test test/plugins/plugin_host_test.dart
    node --test examples/smart-endpoint/main.test.mjs
