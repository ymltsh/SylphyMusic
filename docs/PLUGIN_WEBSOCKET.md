# WebSocket 客户端

通用异步网络能力，不定义任何插件业务协议。声明 network.websocket，并由用户在详情与权限明确授权 ws/wss Origin。没有显式范围（null 或空数组）时不能建立连接。

- network.websocket.open({url, headers?, protocols?}) → {id, protocol}。
- network.websocket.send({id,text}) 或 {id,base64} → true 表示本地发送完成，不表示远端业务成功。
- network.websocket.close({id}) → true。
- network.websocket.message：定向事件 {id,text} 或 {id,base64}。
- network.websocket.closed：定向事件 {id,reason}，撤销会话时不再向已停止插件发送事件。

在已启动的插件事件或命令中建立连接；不在脚本初始化时等待网络。连接归属会话，不能跨插件或跨重启使用。最多每会话 4 个、全局 16 个连接，单条收发消息 32 KiB（UTF-8 或原始二进制），发送并发单路，接收等待事件分发。SDK 在解析阶段限制消息大小，关闭压缩。独立 HttpClient、正常 TLS 校验，不继承音乐源凭据、不跟随重定向。权限撤销、停止、超时或错误时强制销毁连接。

与 HTTP 相同，Origin 不是 IP 防火墙；不承诺 DNS 固定或排除私有地址。不开放监听服务器、任意 Socket、自动重连或后台常驻服务。
