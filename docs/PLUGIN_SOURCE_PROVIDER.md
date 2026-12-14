# 通用音源 Provider（实验 API 0.1.0）

开发者可以实现新的音乐库协议，无需修改 Flutter 或原生播放引擎。宿主负责来源身份、索引事务、播放、缓存及媒体资源读取；插件负责自身协议和授权。没有内置具体网络音源或路由算法。

## 声明与注册

manifest:

    "permissions": ["sources.provide", "network.access"],
    "sourceProviders": {"catalog": "第三方音乐库"}

sources.provide 必需；使用宿主 HTTP API 需独立 network.access 授权。每个插件最多声明 8 个 Provider，ID 为 1–64 字母数字、点、下划线或连字符，标签 1–80 字符。入口同步注册 sylphy.provider("source.provider.catalog", handler)，缺失注册阻止激活。

用户安装、授权、启用后，在插件管理点击「添加音源」并命名；宿主生成新的来源 UUID，先验证再保存并启动原生索引同步。插件可读取自身配置，按 sourceId 管理每实例数据。更换库/账号须新增来源；不要复用原来的稳定身份。来源绑定不包含账号凭据或媒体 URL。

## 请求与返回

每次请求带 operation 和 sourceId。Provider 的每个响应必须带 identity（1–256 字符的非秘密稳定账号与音乐库标识），宿主在首次验证时绑定，以后每次核对。身份变化明确拒绝，不把旧曲目 ID 解释为新账号的歌曲。此身份由已授权插件诚实提供，宿主无法独立证明第三方协议的服务器身份。

| operation | 请求额外字段 | 返回额外字段 |
|---|---|---|
| validate | 无 | 无（仅 identity） |
| library | cursor: string 或 null, limit: 100 | items: Track[], nextCursor: string 或 null |
| media | id: 曲目 ID | url: HTTP(S) URL, headers?: 字符串映射 |
| cover | id: 曲目 ID | url: HTTP(S) URL 或 null, headers?: 字符串映射 |
| lyrics | id: 曲目 ID | text: LRC/纯文本或 null |

曲目项必填 id（稳定、非秘密，最多 1024 字符）与 title；可选 artist、album、albumArtist、durationMs、year、disc、number、size、revision、contentType、coverId。revision 必须在音频内容变化时更新以隔离旧缓存版本。宿主仅保留白名单元数据；不保存媒体链接、HTTP 头或插件原始对象。每页最多 100 首，最多 10000 页，cursor 最多 512 字符，不得循环，非终止页不能为空；重复曲目身份或异常导致索引失败，旧完整索引保留。空曲库可返回空 items 和 null nextCursor。

媒体/封面使用直接 HTTP(S) 地址和可选插件自行产生的认证头，不接受 file/content 等本地路径、内嵌用户名密码、片段或 hop-by-hop/Range/Host 等宿主管理头。头最多 24 个/8192 字节，现有传输保留 TLS/重定向与 Range 规则。签名 URL 仅用于实际读取，不写入曲目索引或 SDK 日志；不要把秘密放入 id、identity 或 metadata。歌词上限 96 KiB UTF-8。播放解析须快速完成，Windows/Linux 代理本身有 10 秒媒体地址解析限制。Provider 不应递归调用依赖自身结果的宿主 API。

## 生命周期与边界

Provider 通过既有每插件串行有界邮箱执行（最多 20 秒执行、含排队最多 25 秒等待）；调用绑定来源适配器、安装记录及会话，配置更新、停用、关闭、版本替换使旧结果失效，排队过期不启动。原生索引仍使用暂存/完整提交，媒体下载沿用原有长度/摘要/租约和缓存机制。宿主不自动重试失败 Provider。

当前只支持只读曲库和媒体，收藏/歌单使用本地能力；不支持第三方云歌单写入、任意字节流、自定义 DRM、转码或原生 DSP。插件停用、卸载或全局关闭时，新在线读取不可用，保留来源、索引与已完成缓存；不会自动安装或启用插件。已交给原生引擎的地址或在途 HTTP 流不保证立即结束；明确停止来源使用音乐源管理停用。来源可手动删除；重新安装同 ID 并启用相同 Provider 后仍需每次核对身份。设备配置传输不导入/导出插件音源，需在新设备手动安装并添加。

开发者可按 [SDK](../examples/plugins/sylphy.d.ts) 实现契约。此轮不提供具体第三方音源插件。原生音源路由另见 [读取路由](PLUGIN_SOURCE_PROVIDER.md#endpoints)。


## 原生添加与编辑（v1.0.97）

可在 manifest.sourceConfiguration[providerId] 声明非秘密配置字段，复用原生添加音乐源中的插件类型入口。每次 Provider 请求新增 configuration 对象（含验证候选值）；已安装旧包仍可忽略该字段。停用来源后可编辑连接并验证原身份，身份变化拒绝保存。详情见 [音源界面及实例配置](PLUGIN_SOURCE_UI.md)。

<a id="endpoints"></a>

## 原生音源临时读取路由（实验 API 0.1.0）

插件系统只提供授权、验证和生效边界，不内置任何 LAN/WAN、测速、故障切换或自动重试策略。插件开发者自行决定调用时机、端点与 TTL。原生音源配置、TrackRef、缓存键、歌单引用不因路由改变。

### 授权

申请 sources.endpoint.probe 才能探测地址；另申请 sources.endpoint.route 才能激活读取路由。用户在插件管理中选择特定已启用原生音源，并批准确切的 HTTP(S) 地址（含反向代理路径）使用该源的当前及后续凭据。旧探测授权默认 allowRouting=false，必须重新明确批准读取路由。WebDAV 与 OpenSubsonic 无法证明稳定服务器身份，用户须确认是同一音乐库、同一账号及目录。其他原生协议沿用既有服务器与账号验证。HTTP 明文风险在授权时展示。插件不获得凭据内容；路由读取使用验证时的只读凭据快照。新版本依旧需用户安装并启用，已有逐地址授权保留，可在管理页撤销。

### 宿主 API

- sources.endpoint.list({})：已授权且当前来源配置仍匹配的地址，含 sourceId、url、identity、allowRouting。
- sources.endpoint.probe({sourceId,url})：只验证，不改变路由。
- sources.endpoint.activate({sourceId,url,ttlMs})：重新验证同一授权地址及当前来源/凭据，成功后原子创建当前运行会话的临时租约；返回与 probe 一样的 {ok,identity} 或 {ok:false,reason}。TTL 1 秒至 1 小时，最多 32 个同时生效租约。其他会话已占用时拒绝，不能覆盖；同会话更新会替换旧租约。失败保留仍有效的旧租约，无自动重试。
- sources.endpoint.active({})：本会话有效租约的 sourceId、url、remainingMs。
- sources.endpoint.deactivate({sourceId})：只撤销本会话租约，返回是否撤销。

新读取通过 AdapterFactory.createRead 解析当前租约：音乐索引、Android 原生媒体解析、Windows/Linux 回环代理、整曲缓存、预取、歌词及封面（含艺术家图片）。首次使用、探测、登录、重新启用验证、云歌单及云收藏的读写仍使用原配置。没有租约时不增加网络请求、脚本调用或定时器。没有替代地址时不会猜测或自动切换。路由不适用于本地或插件自有音源。

租约到期、授权撤销、来源编辑/停用/删除、插件停止/故障/关闭、应用退出时释放；已取消租约的适配器关闭并拒绝进一步读取，过期探测不能提交新租约。已经交付原生引擎的媒体地址或已发出的 HTTP 流不保证立即中断，不主动切歌、重播或刷新当前 native stream。正在提交的完整索引事务仍遵守原有原子性。正在读取的索引可能失败并保留旧库，不在原地址自动重试。已完成的缓存不因路由切换而清除。用户要求停止某来源的全部现有传输时，应使用来源停用入口。

插件配置与业务策略不由宿主解释。开发者可使用既有 app.started/app.resumed、任务、诊断、HTTP 能力安排选择策略。SDK 见 examples/plugins/sylphy.d.ts。没有实现具体网络切换插件；当前仅编译验证，未完成设备或实际服务器验收。
