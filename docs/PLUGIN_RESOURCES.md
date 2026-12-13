# 通用资源句柄

ResourceHandle 是会话内的宿主管理二进制缓冲区，不是文件路径、原生对象或跨会话授权。无需额外权限创建私有缓冲区；由其他能力产生资源时仍需对应权限。

- resource.create({name,mimeType?})、resource.list()
- resource.append({id,base64})：追加最多 64 KiB 原始数据。
- resource.read({id,offset?,limit?})：按字节分页，返回 base64/bytes/offset/nextOffset；null 表示当前末尾。
- resource.seal({id})：封存，之后不可写；由宿主导入的资源直接封存。
- resource.close({id})：释放资源。

每资源最大 8 MiB，每会话最多 8 个、16 MiB，全局最多 64 个、32 MiB；内存按 64 KiB 页计费，空资源也占句柄配额。仅在同一授权会话使用，停止/撤销自动释放。不会保存到磁盘，不持久化，不保证跨会话有效。宿主生产者逐块接收，成功后原子公开句柄；失败不暴露部分数据。仍通过 JSON Bridge 分块访问，不是零拷贝或无限流。

## 用户授权文件交换

插件声明 `files.import` / `files.export` 后，用户在插件管理的对应插件操作菜单中选择“导入文件给插件”或“导出插件资源”。导入通过系统文件选择器选取单个文件，宿主分块读取、限制 8 MiB 并封存；插件仅收到 `files.imported` 定向通知和 `resource.list` 中的句柄，不获路径或目录访问权。事件为尽力通知，列表可重新查询。导出由用户选择已封存资源，再通过系统保存对话框另存为文件。插件不能自行弹出选择器、传入路径、覆盖任意文件或持久化文件授权。选择器返回后复核当次会话和授权；已提交的系统保存操作无法被后续撤销追回。导出会产生至多 8 MiB 的临时副本。

## 大型 HTTP 响应

`network.requestResource` 接受与 `network.request` 相同的请求参数（不接受 responseType），需要新增 `network.download` 权限及明确的 http/https Origin 授权。返回 status、headers 和封存的 resource 描述；支持原始响应字节，单资源上限 8 MiB、超时 30 秒，仍不自动重定向、不继承音乐源凭据。响应逐块进入资源缓冲区，全部完成才公开句柄，插件再使用 resource.read 分块读取。旧 network.request 的 128 KiB 限制不变。本机制为有界缓冲，不是响应未结束时可实时消费的 SSE 或无限流；后者按需求独立设计。
