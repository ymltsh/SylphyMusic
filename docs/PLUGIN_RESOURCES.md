# 通用资源句柄

ResourceHandle 是会话内的宿主管理二进制缓冲区，不是文件路径、原生对象或跨会话授权。无需额外权限创建私有缓冲区；由其他能力产生资源时仍需对应权限。

- resource.create({name,mimeType?})、resource.list()
- resource.append({id,base64})：追加最多 64 KiB 原始数据。
- resource.read({id,offset?,limit?})：按字节分页，返回 base64/bytes/offset/nextOffset；null 表示当前末尾。
- resource.seal({id})：封存，之后不可写；由宿主导入的资源直接封存。
- resource.close({id})：释放资源。

每资源最大 8 MiB，每会话最多 8 个、16 MiB，全局最多 64 个、32 MiB；内存按 64 KiB 页计费，空资源也占句柄配额。仅在同一授权会话使用，停止/撤销自动释放。不会保存到磁盘，不持久化，不保证跨会话有效。宿主生产者逐块接收，成功后原子公开句柄；失败不暴露部分数据。仍通过 JSON Bridge 分块访问，不是零拷贝或无限流。
