# 插件局域网消息通道（实验性）

同一插件 ID 的设备可发现、连接并交换 JSON。插件自行定义协议，宿主负责连接和资源归属。

- lan.discover：lan.discover 权限。约 900ms 的 IPv4 广播扫描，返回 address、port、name。发现信息未认证。
- lan.advertise({name})：lan.advertise + lan.connect 权限。独立 UDP 43873，动态 TCP 端口；v1 每应用一个监听器。
- lan.stopAdvertise：停止接收新连接，既有连接不受影响。
- lan.connect({address,port})：lan.connect 权限，仅支持 LAN IPv4 地址，返回连接 ID，握手异步完成。
- lan.connections：查询本会话连接状态。
- lan.send({id,data}) / lan.disconnect({id})：lan.connect 权限。只允许自己的连接；send 需要已配对。
- lan.connected / lan.message / lan.disconnected：定向事件，不向其他插件广播。

配对必须在两端的插件管理 → 插件操作 → 局域网连接中核对完整 32 位十六进制指纹并确认。插件 API 不提供配对批准或指纹。配对窗口 90 秒，单次连接有效，不持久化信任。通信与配置迁移使用不同握手域和端口，插件连接采用方向独立的会话密钥以防反射消息。空闲读取超过 2 分钟断开，插件可以自行心跳。不支持脱离应用运行。

最多 8 个全局连接、每会话 4 个，消息 JSON 限制 16 KiB、深度/节点配额，接收等待事件处理以形成背压。插件停用、故障、权限变化或卸载时关闭其连接及监听器。

本接口不是播放投送 API。Android 需要系统局域网权限，桌面防火墙可能阻止广播或连接；可使用已知 LAN 地址和端口。仍需真机集成测试。

## 双端验收示例

两台设备安装 `examples/plugins/remote-control-demo.sylphyplugin`，授权并启用。B 在插件工具中打开“局域网播放遥控”并选择接收端，A 发现或输入目标地址与端口后连接。在两端插件管理中核对完整指纹并确认，再返回工具页刷新。A 可以发送本机当前远程歌曲、播放/暂停、Seek、音量和切歌指令。B 使用自己的音乐源播放。此示例使用独立工具页，不接管 A 原生播放界面，不同步完整队列；若 B 当前队列只有一首，下一首仍由 B 的本地播放模式决定。两端可互换角色。
