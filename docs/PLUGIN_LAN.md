# 插件局域网消息通道（实验性）

同一插件 ID 的设备可发现、连接、验证身份并交换 JSON。宿主提供传输及可选的用户连接授权，插件决定自己的设备列表、业务信任策略、重连时机和协议。参见 [设计原则](PLUGIN_DESIGN_PRINCIPLES.md)。

- lan.discover：lan.discover 权限。IPv4 广播扫描，返回 address、port、name、peerId。发现信息未认证。
- lan.advertise({name,requireConfirmation?})：lan.advertise + lan.connect 权限，独立 UDP 43873 与动态 TCP 端口。
- lan.stopAdvertise：停止接收新连接，既有连接不受影响。
- lan.connect({address,port,peerId?,name?,requireConfirmation?})：lan.connect 权限，返回连接 ID，握手异步完成。可指定任意预期公钥身份，实际签名必须匹配；未匹配时断开。指定 ID 不等于获得用户批准。
- lan.peers({offset?,limit?})：读取用户记住的设备授权，返回数组，默认 100 条、单页最多 500 条（不是持久化数量上限）；插件可另行使用私有存储管理自己的设备列表。
- lan.connections：查询本会话连接状态。
- lan.send({id,data}) / lan.disconnect({id})：只允许访问本会话连接。
- lan.pairing / lan.connected / lan.message / lan.disconnected：定向事件。

## 身份与授权

应用安装实例共用一个 Ed25519 身份，仅私钥种子保存于系统安全存储。签名绑定当前 X25519 握手的完整摘要、方向与插件协议域。身份是应用实例的稳定公开标识，不是插件权限，也不证明现实身份。设备名称仅供显示。配置迁移线协议不变；LAN v2 两端需兼容版本。开发分支此前的每插件密钥不迁移，需要重新配对。

首次连接须由用户核对完整 32 位十六进制代码。NativeAction lan.connections 可在当前界面打开确认。用户可记住设备，记录为普通 SQLite settings 数据，按插件隔离，不设置固定设备数量上限。已记住的双方默认可跳过人工确认；插件可通过 requireConfirmation:true 要求每次确认。用户仍可忘记并断开连接。插件可依据经过验证的 peerId 自行建立业务层信任规则，不必采用宿主设备列表。禁止插件自行伪造用户确认或读取私钥。

停用、撤销权限会关闭连接但不销毁设备身份或删除偏好；重新授权后可使用保留记录。卸载清除该插件的授权记录，新安装不继承旧授权。不会自动连接，也不向其他插件授予连接权。

## 实际运行边界

保留活跃连接数、单条消息、握手期限及背压保护，当前全局 8 个连接、每会话 4 个、消息 JSON 16 KiB、配对窗口 90 秒、空闲读取 2 分钟。每个运行会话可独立发布一个服务，宿主复用单一 UDP 发现端口并按插件 ID 路由，各自拥有 TCP 监听器；停止一个发布不影响其他插件。IPv4 是当前传输实现边界。连接停用/故障时释放。Android 需系统局域网权限，桌面防火墙可能阻止广播；可使用已知地址和端口。实际设备验证由用户执行。

现有遥控示例仅为历史验证夹具，不是平台功能交付目标。
