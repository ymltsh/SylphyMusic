# 通用资源句柄

ResourceHandle 是会话内的宿主管理二进制资源引用，不是文件路径或原生对象。无需额外权限创建自己的内存缓冲；其他生产者仍使用对应权限。平台限制实际占用，不按文件业务类型限制可读大小。参见 [设计原则](PLUGIN_DESIGN_PRINCIPLES.md)。

- resource.create({name,mimeType?})、resource.list()
- resource.append({id,base64})：每次最多 64 KiB 原始数据。
- resource.read({id,offset?,limit?})：按字节分页，返回 base64/bytes/offset/nextOffset。
- resource.seal({id})：禁止插件继续写入。
- resource.close({id})：释放资源。

内存缓冲当前单个 8 MiB、单会话 16 MiB、全局 32 MiB，按实际分配页计费。句柄数（会话 8/全局 64）约束活跃对象和文件描述符，而非持久数据数量。停止/撤销时立即失效并释放，不跨会话。

## 用户选择的文件

files.pick 原生操作或插件管理的导入入口通过系统选择器选择文件。宿主只读打开文件描述符，返回 files.imported 和 resource.list 中的句柄。resource.read 按需读取，因此不受内存缓冲的 8 MiB 文件大小限制，不复制整个文件，不向插件暴露路径。bytes 是打开时的长度；sealed 表示插件只读，不保证外部程序不能修改原文件。文件缩短造成读取不足时返回 resource_changed，应用关闭释放描述符。插件自行决定如何处理内容。

files.save 在桌面使用系统目录选择器，以资源名称确认保存或替换，宿主逐块写入同目录临时文件，成功后替换目标。无需整文件内存副本，支持任意可读封存资源；Android 现有选择器仍需要 bytes（当前最多 8 MiB）。复核会话与授权；不会暴露路径给插件，已提交保存无法追回。

## HTTP

network.requestResource 仍把完整响应保存在内存缓冲，受实际内存预算（当前单响应 8 MiB）与 30 秒超时约束，需要 network.download 与明确 Origin。旧 network.request 的 128 KiB 不变。需要处理更大或持续响应时使用下面的按需顺序读取接口，而不是提高完整响应缓冲限制。

### 顺序读取

`network.openStream` 使用与 `network.requestResource` 相同的参数、网络权限及范围，收到响应头即返回 `{status,headers,resource}`，资源 kind 为 stream；bytes 为已读字节，totalBytes 在 Content-Length 已知时提供。使用 `resource.readNext({id,limit?})`（每次最多 64 KiB）按需消费，返回 `{base64,bytes,done}`。done:true 表示 EOF 且句柄已释放；提前停止使用 resource.close。单一读取在途；不支持随机偏移、封存或导出未完成的流。每次等待最多 15 秒，超时关闭流；插件停止也关闭传输。没有整个响应的 8 MiB 上限，也没有宿主后台数据泵；总活跃句柄及单次读预算仍适用。插件自己决定解析、保存和调用节奏。完整响应 API 保持原语义。

## 资源作为数据源

`media.openCached({ref})` 需独立 `media.read`，返回已验证完整音频缓存的只读 ResourceHandle 或 null；沿用原生缓存校验、文件租约，句柄释放后归还租约。不下载、暴露凭据或返回媒体 URL；已打开的本地文件读取与其他资源遵循会话生命周期。在线媒体以及未缓存的本地歌曲读取不在该接口范围。

`network.openStream` 与 `network.requestResource` 可指定 `bodyResourceId`（与 body/bodyBase64 互斥），按块发送本会话已封存的可随机读取资源，自动设置 Content-Length。权限、目标范围、总调用期限和取消行为不变；大文件上传可能受现有总时限影响，不宣称无限上传。使用完成后由插件关闭输入句柄。


## 插件包静态资源（API 0.2.0）

新版 ZIP 包可携带 assets/ 下静态文件，由完整包 SHA-256 标识版本；不解包到任意路径。宿主按当前运行会话读取已批准包的具名资源并复核会话与安装记录。包内位图与会话封存位图共用解码调度、可见组件生命周期及内存预算；包内位图按目标像素分档至 2048，源图不超过 16MP/单边 8192；封存位图保留原源图与 512px 目标限制。临时全局四个解码槽、64 MiB 活跃解码像素预算；等待任务在真正读取前复核代次，超出像素预算显示占位。同一会话、包内资源路径及解码分辨率的可见实例共享解码任务和图像，最后一个租约释放时归还像素内存。会话封存位图不跨实例共享。并发读取同一完整包时共享校验任务，不长期保留包字节；会话变化或实例销毁使在途结果失效。

位图租约仅在当前路由且所属会话有效时保留；路由覆盖或会话撤销即释放，返回时按需重新获取。纯静态组件不订阅数据 Provider 的失效通知。此处的内存预算仍是待设备测量的保护值，不是长期性能承诺。
