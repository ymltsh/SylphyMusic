# 通用插件扩展平台（实验 API 0.1.0）

本阶段仅建设插件系统，不开发任何具体网络切换插件，不修改音源路由、播放器、媒体代理、缓存或数据库表结构。系统默认关闭，未启用时原生行为不依赖插件。

维护原则见 [插件平台设计哲学](PLUGIN_DESIGN_PRINCIPLES.md)：宿主定义通用扩展边界，插件决定实现与业务策略，不以任意声明数量限制替代实际运行预算。

## 注册契约

插件入口同步调用 sylphy.on / command / hook / provider 注册处理器。名称由字母、数字、下划线、点和连字符组成，最长 256 字符；同种名称不可重复；没有独立注册数量上限，沿用包、运行时内存及 Bridge 契约预算。入口结束后封存清单，宿主解析并校验，不允许运行中悄悄扩大注册面。每个运行会话独立，停用后注册失效。manifest.commands 必须与实际命令注册一致，否则启动失败；事件不需要全部在 manifest 声明。只向实际订阅的插件派发异步事件；普通通知可能因邮箱满而丢弃。

## 可发现 API

    const {version, methods} = await sylphy.call('api.describe', {});
    if (methods.includes('storage.get')) {
      // 仅使用当前宿主提供且本会话已经获准的能力。
    }

api.describe 返回方法名与实验 API 版本，不授予新权限，不代表特定资源或地址已获额外授权。宿主仍逐次检查权限。新能力应按需添加，不依赖内部 Dart 类型。

## Hook 与 Provider（宿主接入契约）

- Hook：可选的数据变换。受信任宿主指定扩展点名称、输入值、上下文、明确有序的插件 ID 及结果验证器；不隐式执行全部插件。串行组合，以最后有效结果作为下一输入；null 表示不修改。忙碌、未注册、异常、无效输出或预算不足时保留最后有效结果，默认总预算 750ms。运行中超时撤销相应会话，禁止过期结果生效。关闭期间的结果丢弃。该机制不用于必须执行的授权或强制策略。
- Provider：宿主显式选择一个 pluginId/name，传入 JSON payload 并校验返回值；缺失、失败、无效返回时报错，而非伪造原生结果。具体协议、数据结构和是否存在回退由使用该扩展点的业务模块定义。
- 通用 Provider 用于插件独立页面；首批音乐业务扩展点已接入播放页与完整歌词页的展示读取，见 [歌词扩展契约](PLUGIN_LYRICS_EXTENSIONS.md)。其他业务扩展点仍需明确宿主接入；注册本身不代表能修改推荐、播放或网络。

## 声明式配置

插件清单可声明配置字段；宿主渲染表单，用户保存后通过 config.get 读取，运行中的插件可以订阅 config.changed。详见 [配置与版本](PLUGIN_CONFIGURATION.md)。

## 诊断

    await sylphy.call('log.write', {level: 'info', message: 'initialized'});

每插件内存保留最近 64 条日志，单条最多 1024 字符；包括生命周期、宿主错误码和插件主动写入的文本。在插件管理页查看注册情况与日志。没有写磁盘、系统日志或远端遥测；全局关闭、卸载时清理。不要记录密码、令牌、私人 URL 或敏感数据。日志不自动导出。异常详细堆栈仍不穿过宿主桥。

## 示例与交付

[platform-demo.sylphyplugin](../examples/plugins/platform-demo.sylphyplugin) 仅演示注册、能力发现与计数，不依赖网络及音乐源。[TypeScript 初稿](../examples/plugins/sylphy.d.ts) 与实验 API 同步。Build #422 Windows/Linux 已成功；Android Maven 429 在依赖下载阶段失败。本轮新提交待云编译；按仓库约定不额外运行 analyze/test，不发布，设备验收由用户负责。


## 事件权限与通用任务

api.describe 另返回已获授权的 events 列表。业务事件按注册与权限投递，仅在订阅存在时挂接相关业务监听器。进程内任务使用独立 tasks.schedule 权限，参见 [事件与任务](PLUGIN_TASKS.md)。

api.describe 同时返回 extensions（name/kind），仅列出当前会话获准的公开业务扩展点；注册和用户选择仍是独立条件。


新增独立源贡献 manifest.sourceProviders 与 source.provider.<id>，通过原生 MusicAdapter 接入真实索引及媒体读取；另有明确授权的原生音源读取路由 API。参见 [音源 Provider](PLUGIN_SOURCE_PROVIDER.md) / [读取路由](PLUGIN_SOURCE_PROVIDER.md#endpoints)。

<a id="services"></a>

## 插件间服务

平台路由 JSON 请求，不提供共享内存、依赖安装或权限继承。服务方决定服务语义与调用者策略；审核负责服务是否符合发布规范。

服务方声明 services.provide，Manifest 的 services 为服务名到允许调用者列表，如 {"echo.v1":["*"],"private.v1":["example.client"]}，* 表示向所有具有 services.call 授权的插件公开。公开或限制调用者由提供者决定，提供者仍可在 handler 中实现自己的访问规则。注册 provider("service.echo.v1", handler)。调用方声明 services.call，通过 services.list({pluginId}) 查询可调用服务。services.request({pluginId,service,payload}) 立即返回 id，服务方收到 {caller,payload}，caller 由宿主填写；services.result 返回 {id,status,value?}，services.cancel({id}) 取消待处理请求。

双方仍须处于运行状态并获得对应用户权限，不允许调用未声明 Provider。异步 ticket 避免串行事件队列互等。沿用现有邮箱容量作为全局待处理预算（默认 32），不再规定每调用者只能请求 2 次或每提供者只能处理 4 次。JSON 使用通用 Bridge 契约（默认 1 MiB），结果事件整体须满足该契约；15 秒截止与 5 秒执行预算当前仍为运行时保护。取消/超时不交付迟到结果，不回滚已执行的副作用，预算保留至实际工作结束。服务结果尽力交付，调用者负责业务重试。参见 [平台设计原则](PLUGIN_DESIGN_PRINCIPLES.md)。
