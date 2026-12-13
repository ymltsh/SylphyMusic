# 插件间服务

平台仅路由 JSON 请求，不提供共享内存、跨插件资源句柄、依赖安装或权限继承。

服务方声明 services.provide，Manifest 的 services 为服务名到允许调用的插件 ID 列表，例如 {"echo.v1":["example.client"]}；注册 provider("service.echo.v1", handler)。调用方声明 services.call，可通过 services.list({pluginId}) 查询对自己开放的服务。services.request({pluginId,service,payload}) 立即返回 id，服务方收到 {caller,payload}，caller 由宿主填写。结果通过定向 services.result 事件返回 {id,status,value?}，可以 services.cancel({id}) 取消待处理请求。

仅运行且授权的双方可交互，不允许自身调用、通配调用者或任意调用未声明 Provider。每调用方最多 2 个未完成请求、每服务方最多 4 个、全局最多 16 个；请求/响应 JSON 各 32 KiB，15 秒截止，服务方执行预算 5 秒。超时/撤销后不交付迟到结果，已开始执行的副作用无法回滚，配额保留至实际工作结束。结果事件尽力交付，调用方应自行处理超时。服务方必须自行验证输入、避免泄露受其权限保护的数据，不得将调用者身份视为用户授权；服务名版本由开发者约定。异步 ticket 而非同步跨插件 RPC 避免串行事件队列互等。
