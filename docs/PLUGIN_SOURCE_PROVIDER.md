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

开发者可按 [SDK](../examples/plugins/sylphy.d.ts) 实现契约。此轮不提供具体第三方音源插件。原生音源路由另见 [读取路由](PLUGIN_ENDPOINTS.md)。


## 原生添加与编辑（v1.0.97）

可在 manifest.sourceConfiguration[providerId] 声明非秘密配置字段，复用原生添加音乐源中的插件类型入口。每次 Provider 请求新增 configuration 对象（含验证候选值）；已安装旧包仍可忽略该字段。停用来源后可编辑连接并验证原身份，身份变化拒绝保存。详情见 [音源界面及实例配置](PLUGIN_SOURCE_UI.md)。
