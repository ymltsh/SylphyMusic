# 插件能力 API（实验 0.1.0）

本轮仍保持全局默认关闭，注册宿主方法不创建 HTTP 客户端、不读写插件数据。只有运行中且明确授权的插件会话才能调用。API 与原生播放器、源认证及媒体传输独立；用户无需官方审核即可安装自己制作的插件。以下限制是初期资源预算，并非永久开放性上限。

## 私有 JSON 存储

manifest.permissions 申请 storage.readwrite。所有键自动按宿主会话 ID 命名空间隔离，插件不能提供其它插件 ID。复用现有 SQLite settings 表，每键一条独立记录，按键读写，不再整体加载或重写插件数据。旧单条 JSON 记录首次访问时事务迁移，迁移后旧格式不再写入。取消每插件 256 KiB 总量限制；单次值仍遵循 JSON Bridge 大小/复杂度预算，键长 1–128 个字符。不是加密密钥库，不适合保存秘密凭据。全局关闭或单独停用保留配置；正常卸载会清空，重新安装也不会继承孤立旧数据。已经提交给 SQLite 的操作可能在撤销后完成，停用等待实际宿主操作结束。

| 方法 | 参数 | 返回 |
|---|---|---|
| storage.get | {key} | JSON 值或 null |
| storage.set | {key,value} | true |
| storage.remove | {key} | true |
| storage.keys | {offset?,limit?} | 排序后的键名数组，limit 单页最多 1000；无参数兼容原有全量查询（超出 Bridge 预算时应分页） |
| storage.clear | {} | true |

## HTTP

manifest.permissions 申请 network.access。明确授权范围为任意 HTTP / HTTPS（包括内网、localhost），允许发送插件通过其它已授权 API 得到的数据。只接受用户信任的插件，不自动授予原生来源的密码、Token 或 cookie，不使用音源 Adapter / 连接池。保留标准证书验证；默认不跟随重定向，插件可检查 Location 并自行发出下一次请求。支持自定义 HTTP 方法（不含 CONNECT / TRACE）、普通头部及插件自己提供的 Authorization；拒绝 Host、连接、传输编码等由客户端管理的头。每次请求新建客户端，连接超时 5 秒，宿主调用总预算 10 秒，单个插件任务调度预算 30 秒。请求体和原始响应体分别最多 128 KiB；返回头部最多 16 Ki 字符 / 128 项。默认请求 identity 编码，不自动解压，文本按 UTF-8 解码并替换非法序列；需要任意二进制时指定 base64。

    const r = await sylphy.call('network.request', {
      url: 'https://example.com/',
      method: 'GET',
      headers: {},
      responseType: 'text'
    });
    // r.status, r.headers (string[] values), r.body

可提供 body（UTF-8 字符串）或 bodyBase64（互斥）。responseType: 'base64' 返回 bodyBase64 而不是 body。HTTP 非 2xx 响应仍返回状态和内容；传输失败、预算超时、过大响应走拒绝 Promise。禁止隐式重放写请求；插件自行决定重试。会话撤销及调用超时通过取消钩子 force-close 此客户端；已送达服务器的写入无法撤销，也不保证底层系统 DNS/原生调用可以立即中止。

## 示例

[存储与网络示例包](../examples/plugins/capabilities.sylphyplugin)：安装后默认停用；用户单独启用后，可在插件管理页点击增加计数或明确触发 HTTP 请求。无自动网络行为。[TypeScript 类型初稿](../examples/plugins/sylphy.d.ts) 不需要额外 SDK 运行时。

## 后续音源动态端点接入

目前已新增真实端点授权及协议探测 API，详见 [端点 API](PLUGIN_ENDPOINTS.md)；未实施实际地址切换。现有 SourceConnections.validate 流程以已保存 SourceProfile 为准，AdapterFactory.create 根据 profile 构造协议适配器，Emby/Jellyfin 需要服务端及账号身份验证，Subsonic/WebDAV 等不能仅通过可达性证明身份。后续通用 API 应将用户对指定端点的认证使用授权、身份验证、会话级地址覆盖分开；不允许插件直接修改 SourceProfile 或复用未获授权的原始凭据；为媒体代理、原生播放 URL、同步及写操作审核端点使用时机。不在核心引入主备地址、网络环境判断和切换策略。全局关闭时撤销地址覆盖，原始地址保留。

## 云编译

上一轮 Build #418 Linux 编译失败原因为 FilePicker.platform 在项目依赖版本中不存在，随后 Build #420 仍因 file_picker 13.3.0 不支持 allowMultiple 参数而失败；本轮改为与现有导入代码一致的 FilePicker.pickFiles，并处理 List<PlatformFile> 返回值。Android #420 在 Gradle 阶段遇到 Maven HTTP 429。新提交需重新云编译，未运行 analyze/test 或设备验收。Windows/Linux 的 Build #416 曾成功，Android 当时 Gradle 依赖解析失败，未到 QuickJS 编译阶段。


## 音乐业务能力

参见 [音乐业务 API](PLUGIN_MUSIC_API.md)，包含独立授权的曲库、播放器及歌单接口。

大响应使用 [顺序资源读取](PLUGIN_RESOURCES.md#顺序读取)（network.openStream / resource.readNext），避免完整响应内存限制；小响应接口保留原语义。
