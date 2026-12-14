# 基础网络传输能力

插件直接使用一套基础网络能力。TCP/UDP 不依赖 SylphyMusic 的设备发现、同插件 ID、配对、可信设备或 JSON 消息协议。宿主负责用户授权、句柄归属、实际资源回收；插件负责协议、加密/身份认证（如需要）、数据解释、监听端口、重试、发现与业务策略。已有 HTTP(S)、WebSocket 客户端和 HTTP 顺序流均保留。旧 `lan.*` 迁移见 [迁移说明](PLUGIN_TRANSPORT.md#lan-migration)。

## TCP

- `tcp.connect({host,port})`：network.tcp。连接 DNS 主机或 IP，返回 {id,address,port,remoteAddress,remotePort}。
- `tcp.listen({address?,port,shared?})`：network.listen。address 为 IPv4/IPv6 字面地址，默认 127.0.0.1；可选择 0.0.0.0 或 :: 等监听接口。port=0 由系统分配，否则由插件选择；返回 {id,address,port}。地址冲突返回 address_in_use，其他网络失败返回 network_failed。可同时申请多个监听器，无插件级固定数量。shared 可选（默认 false），采用系统支持的共享监听语义，不保证广播式分发。
- `tcp.accept({id,waitMs?})`：监听者权限，返回连接句柄或 null（这次等待尚无连接）。关闭监听器不关闭已接收的连接。
- `tcp.read({id,limit?,waitMs?})`：返回 {base64,bytes,done,idle}。字节流无消息边界，插件自行分帧。idle=true 只是这次等待没有数据，不关闭连接；done=true 表示读方向 EOF，仍可发送剩余数据；插件主动关闭句柄。一次最多 64 KiB。只允许一个在途读取和一个在途写入。
- `tcp.write({id,base64})`：发送最多 64 KiB，等待底层写入完成，返回字节数。不代表对端应用已处理。
- `tcp.shutdownWrite({id})`：结束发送方向，保留读取；`tcp.close({id})` / `tcp.stopListen({id})`：完全关闭连接 / 监听器。

读写和关闭只接受本次会话创建/接收的连接句柄；接收方无需另外授予出站连接权限。使用普通 TCP，无隐式 TLS、配对或应用层认证。

## UDP

network.udp 授权下，`udp.bind({address?,port,broadcast?,reuseAddress?,reusePort?})` 返回 {id,address,port}。默认本机回环、port=0 自动分配、broadcast=false；可绑定不同接口及端口，显式选择地址/端口复用（默认关闭，实际行为由系统决定）。使用 `udp.send({id,address,port,base64})` 发送单个数据报（目标为 IP 字面地址，最多 65507 字节），返回实际发送字节数，0 表示底层未接受，插件自行决定重试。使用 `udp.receive({id,waitMs?})` 接收一个数据报或 null；保留数据报边界及来源地址、端口。通过 `udp.joinMulticast({id,group})` / `udp.leaveMulticast` 选择组播组（系统默认接口）。`udp.close({id})` 释放。UDP 无送达保证，未读取的数据可能由系统丢弃，不建立无限队列。

## 权限与资源

主动 TCP 连接和 UDP 发送遵循现有可选目的地址范围（tcp://host:port、udp://ip:port，必须显式端口）；null 为明确授权的任意目的地址，空范围拒绝主动访问。监听与接收不是出站地址授权：network.listen 允许绑定并接受入站连接，network.udp 允许绑定与接收。接收端应用协议自行决定是否接受对端业务请求，不自动获得宿主其他权限。HTTP、WebSocket 以及旧 LAN 授权不会自动授予基础传输权限。系统网络权限、防火墙、端口冲突仍适用。

所有句柄绑定运行会话，撤销/停止时释放。当前共用 64 个活跃基础传输句柄预算（包含监听、连接、UDP、正在创建及关闭的监听器），保护真实文件描述符；不是持久数据或插件业务数量限制。waitMs 默认 1000、范围 1–15000，只控制单次等待，插件可重复读取；没有强制心跳/空闲断开，不在后台泵入 JS 队列。TCP 按需读并复用最多一个等待结果（每个监听器至多暂存一个尚未交付的接受结果），UDP 由操作系统队列提供背压/丢包。取消正在进行的宿主调用时关闭对应句柄，避免迟到读写。平台不保证操作系统网络配置、端口可达性或业务安全。

当前不额外封装 HTTP 服务端/WebSocket 服务端或 TLS socket：可按实际需求在这些原语之上提供可选协议适配器，不让适配器成为基础传输的必经路径。参见 [设计哲学](PLUGIN_DESIGN_PRINCIPLES.md)。

Android 复用现有系统本地网络授权：非回环监听/绑定、已知局域网目的地址、.local 主机及组播操作可能触发系统授权，拒绝返回 local_network_permission_denied。公开互联网地址不额外申请；其他 DNS 主机和系统网络限制由底层连接结果体现。不会以配对作为基础传输的前置条件。

## 可选就绪通知

`socket.watch({id,enabled?:true})` 单次订阅本会话 TCP / listener / UDP 句柄，立即返回，不等待 I/O。`socket.ready` 返回 `{id,kind,state}`（readable/accept/eof），只是就绪提示；使用现有 read/accept/receive 消费，再按需重新 watch。`enabled:false` 取消尚未投递的订阅；主动读取也取消等待通知。`socket.closed` 返回 `{id,kind}`。事件仅投递资源所属会话，无额外权限；沿用有界邮箱，可能合并或丢失，插件可继续用主动读取恢复。不会自动泵入字节或强制轮询。EOF 仍遵循半关闭契约。

<a id="lan-migration"></a>

## 旧版局域网接口迁移

宿主不再提供 `lan.*` 专用设备发现、身份、配对、加密消息协议或设备记录。使用 [基础 TCP/UDP 传输](PLUGIN_TRANSPORT.md) 与现有存储、事件能力自行组合，HTTP/WebSocket 等标准协议仍可使用。

插件自行决定设备发现、消息分帧、配对码（如需）、身份验证、重连及业务访问规则。普通 TCP 不提供保密性和身份认证；插件应说明其适用的网络与访问范围。宿主继续检查网络权限、句柄归属、资源预算和撤销。

旧版已安装插件记录可读取、卸载或替换，但声明旧 `lan.*` 权限的版本不能启动，也不能新安装。旧授权不会自动转成网络权限。新版本应删除旧声明，申请实际需要的 `network.tcp` / `network.listen` / `network.udp` 权限。旧宿主设备信任数据不再使用，不会自动转移给新插件。

<a id="websocket"></a>

## WebSocket 客户端

通用异步网络能力，不定义任何插件业务协议。声明 network.websocket，并由用户在详情与权限明确授权 ws/wss Origin。没有显式范围（null 或空数组）时不能建立连接。

- network.websocket.open({url, headers?, protocols?}) → {id, protocol}。
- network.websocket.send({id,text}) 或 {id,base64} → true 表示本地发送完成，不表示远端业务成功。
- network.websocket.close({id}) → true。
- network.websocket.message：定向事件 {id,text} 或 {id,base64}。
- network.websocket.closed：定向事件 {id,reason}，撤销会话时不再向已停止插件发送事件。

在已启动的插件事件或命令中建立连接；不在脚本初始化时等待网络。连接归属会话，不能跨插件或跨重启使用。最多每会话 4 个、全局 16 个连接，单条收发消息 32 KiB（UTF-8 或原始二进制），发送并发单路，接收等待事件分发。SDK 在解析阶段限制消息大小，关闭压缩。独立 HttpClient、正常 TLS 校验，不继承音乐源凭据、不跟随重定向。权限撤销、停止、超时或错误时强制销毁连接。

与 HTTP 相同，Origin 不是 IP 防火墙；不承诺 DNS 固定或排除私有地址。不开放监听服务器、任意 Socket、自动重连或后台常驻服务。

<a id="network-scope"></a>

## 网络资源授权

network.access 继续控制 HTTP(S) 请求。插件管理 → 详情与权限可选择限制网络范围，逐行输入完整 Origin（例如 https://api.example.com 或 http://192.168.1.5:8080）。宿主按协议、主机、有效端口精确匹配，禁止通配符、路径、查询、用户信息。空列表拒绝全部；未设置范围保留原本明确授予的广泛权限（包括 LAN）。修改授权后停止旧会话并以新授权启动；更新保留范围，回滚取范围交集。

network.request 在建立网络连接前检查会话范围，仍禁止自动重定向。api.describe 返回 networkOrigins（null 表示广泛授权）。该范围是 URL Origin 限制，不是 IP 防火墙、DNS 固定或局域网隔离，DNS 解析可能指向私有地址；其他网络能力（例如音源代理）有自己的权限，不能将该设置视为全局网络隔离。WebSocket 使用同一 Origin 契约，单独需要 network.websocket 且必须显式设置允许的 ws/wss Origin；广泛 HTTP 授权不会自动授权 WebSocket。

不引入复杂策略引擎、额外依赖或插件专用业务。

`network.requestResource` 也使用同一 Origin 策略，但须独立 `network.download` 授权，且 null/空范围均拒绝。详见 [资源句柄](PLUGIN_RESOURCES.md)。

`network.openStream` 复用 `network.download` 及相同 Origin 授权，不额外增加权限或网络策略。

基础 TCP/UDP 传输新增可选目的地址形式 tcp://host:port、udp://ip:port，端口必须显式指定。网络范围检查主动连接和发送，不是入站访问控制或 IP 防火墙。监听和接收由新独立权限授权，详见 [基础传输](PLUGIN_TRANSPORT.md)。
