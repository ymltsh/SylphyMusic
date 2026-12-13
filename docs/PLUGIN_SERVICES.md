# 插件间服务

平台路由 JSON 请求，不提供共享内存、依赖安装或权限继承。服务方决定服务语义与调用者策略；审核负责服务是否符合发布规范。

服务方声明 services.provide，Manifest 的 services 为服务名到允许调用者列表，如 {"echo.v1":["*"],"private.v1":["example.client"]}，* 表示向所有具有 services.call 授权的插件公开。公开或限制调用者由提供者决定，提供者仍可在 handler 中实现自己的访问规则。注册 provider("service.echo.v1", handler)。调用方声明 services.call，通过 services.list({pluginId}) 查询可调用服务。services.request({pluginId,service,payload}) 立即返回 id，服务方收到 {caller,payload}，caller 由宿主填写；services.result 返回 {id,status,value?}，services.cancel({id}) 取消待处理请求。

双方仍须处于运行状态并获得对应用户权限，不允许调用未声明 Provider。异步 ticket 避免串行事件队列互等。沿用现有邮箱容量作为全局待处理预算（默认 32），不再规定每调用者只能请求 2 次或每提供者只能处理 4 次。JSON 使用通用 Bridge 契约（默认 1 MiB），结果事件整体须满足该契约；15 秒截止与 5 秒执行预算当前仍为运行时保护。取消/超时不交付迟到结果，不回滚已执行的副作用，预算保留至实际工作结束。服务结果尽力交付，调用者负责业务重试。参见 [平台设计原则](PLUGIN_DESIGN_PRINCIPLES.md)。
