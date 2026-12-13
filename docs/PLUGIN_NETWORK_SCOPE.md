# 网络资源授权

network.access 继续控制 HTTP(S) 请求。插件管理 → 详情与权限可选择限制网络范围，逐行输入完整 Origin（例如 https://api.example.com 或 http://192.168.1.5:8080）。宿主按协议、主机、有效端口精确匹配，禁止通配符、路径、查询、用户信息。空列表拒绝全部；未设置范围保留原本明确授予的广泛权限（包括 LAN）。修改授权后停止旧会话并以新授权启动；更新保留范围，回滚取范围交集。

network.request 在建立网络连接前检查会话范围，仍禁止自动重定向。api.describe 返回 networkOrigins（null 表示广泛授权）。该范围是 URL Origin 限制，不是 IP 防火墙、DNS 固定或局域网隔离，DNS 解析可能指向私有地址；其他网络能力（例如 LAN 消息与音源代理）有自己的权限，不能将该设置视为全局网络隔离。WebSocket 使用同一 Origin 契约，单独需要 network.websocket 且必须显式设置允许的 ws/wss Origin；广泛 HTTP 授权不会自动授权 WebSocket。

不引入复杂策略引擎、额外依赖或插件专用业务。

`network.requestResource` 也使用同一 Origin 策略，但须独立 `network.download` 授权，且 null/空范围均拒绝。详见 [资源句柄](PLUGIN_RESOURCES.md)。

`network.openStream` 复用 `network.download` 及相同 Origin 授权，不额外增加权限或网络策略。

基础 TCP/UDP 传输新增可选目的地址形式 tcp://host:port、udp://ip:port，端口必须显式指定。网络范围检查主动连接和发送，不是入站访问控制或 IP 防火墙。监听和接收由新独立权限授权，详见 [基础传输](PLUGIN_TRANSPORT.md)。
