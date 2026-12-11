# 插件基础设施 0.1（实验草案）

## 设计目标

核心提供通用能力，插件决定策略。开放第三方安装、开发与分发；允许明确授权高级能力。官方维护运行时、公共 API 和数据契约，不承担每个插件的业务逻辑。卸载全部插件后核心仍完整可用。

## 当前范围

非侵入式增量起点，不是可安装插件系统。不修改原生音源、播放器、数据库或构建配置。当前无 QuickJS 桥接、安装器、权限 UI、事件总线或实际端点验证。参考 manifest 尚非正式格式。

- PluginHost：可信宿主创建 session；权限与会话绑定，方法级授权、并发上限、撤销、合作取消、异常脱敏。撤销后仍有未完成调用时禁止同 ID 重开，防止绕过并发预算。写操作真正提交时必须再次检查会话、取消标志和业务代次。禁止向 JS 暴露宿主对象。消息序列化、大小和深度限制待实现。
- EndpointOverrides：独立内存态地址覆盖表，不改变 SourceProfile 或 TrackRef，不包含内外网判断。每来源一个覆盖所有者；revision 阻止过期提交。来源删除、停用、编辑和认证变更时 invalidate。先 revoke session 再 releaseOwner；未形成覆盖的在途请求也必须检查会话。owner 使用不可复用会话 ID。该类不负责认证或网络协调。
- selectEndpoint：插件自己挑选候选地址；probe 返回宿主颁发的单次 proof，成功提交才结束。JS 示例使用 mock API，不实际访问服务器。

## 生产接入顺序（未实现）

1. Runtime SPI：QuickJS-NG 独立工作线程或进程，内存、栈、CPU 中断，取消在途宿主操作；不暴露 FFI、系统模块或原生对象。验证 Windows 和 Android ABI；普通 isolate 不隔离原生崩溃。
2. 生命周期和桥接：SylphyApp.bootstrap 装配，disposeAsync 先阻止新任务并取消、排空插件操作，再关闭服务和数据库。ZIP 安装校验、授权存储、撤销、启动安全模式。事件、命令、Hook 注册由插件使用。权限由宿主执行。
3. 连接 API：sources.list / probe / commitEndpoint。probe 前检查用户明确授权目标地址和允许凭据发送的 origin/path；不携带旧 Token 探测未知地址。独立临时凭据命名空间，校验服务端与账号身份。Subsonic/WebDAV 等无强身份协议需用户明确绑定等价端点。proof 绑定 session、sourceId、候选 URL、连接/认证 revision、失效时间并单次消费；提交前再次校验。禁止插件直接调用 overrides.commit。
4. 统一路由：审计 AdapterFactory.create、URL 构建、认证刷新、封面、歌词、缓存、同步、云写入。不直接改 sources 表。Android NativeStreamAdapter 使用已解析 URL/headers；Windows MediaProxy 的新上游采用新地址。正在播放的流不强制重建。一次同步或写操作固定端点，不重放不确定写入；无法验证资源一致性不跨端点拼接 Range。无插件时路径不变。
5. 参考插件：注册 app.started 和手动命令，配置在插件私有 storage；不后台轮询，不自动回切。社区可以自行订阅网络、故障事件并扩展；官方插件无私有 API。
6. 后续开放通用播放器、曲库、歌单、网络、存储、UI、音源 Provider、推荐和 RP 扩展。先用实际插件验证，再冻结 API。

## 维护约定

API 独立版本化，先标 experimental。增强插件异常回退原生行为；插件专属 provider 不可用时保留索引与缓存；用户指定的强制代理/路由不得静默绕过。允许用户从任意可信来源安装插件，不要求官方审核或官方签名。高级能力显式授权，不因为风险一律禁止。

## 验证

在项目根目录运行：

    dart format lib/plugins test/plugins
    flutter analyze lib/plugins test/plugins
    flutter test test/plugins/plugin_host_test.dart
    node --test examples/smart-endpoint/main.test.mjs

此前本地 Node mock 测试 3 个通过；当前分支包含进一步的异常脱敏、撤销排空和更严格的测试断言，需要重新跑测试。尚未运行 Flutter 分析、Dart 测试、构建和 Android/Windows 设备验收。不直接发布。
