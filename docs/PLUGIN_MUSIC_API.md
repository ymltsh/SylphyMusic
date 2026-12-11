# 通用音乐业务 API（实验 0.1.0）

只提供公共能力，不开发具体插件或网络切换策略。全局默认关闭；注册宿主方法不查询曲库、不监听播放事件、不执行插件任务。方法需用户安装时确认独立权限，宿主逐次校验会话。数据是显式 JSON 投影，不暴露 Dart 对象、文件路径、原始 remote 字段、凭据或 SQL 接口。曲目身份始终为 {sourceId,id}，不按标题匹配，不跨源替换。

## library.read

- library.search({query?,sourceId?,offset?,limit?,sort?,descending?})：现有 LibraryCatalog 曲目视图，保持原生过滤规则和排序，SQL 分页。sort: name/artist/album/year/duration。返回 {items,total,offset,nextOffset}。
- library.get({ref})：按完整 TrackRef 查找一首已索引歌曲（可能是缺失记录），不存在返回 null。
- Track: {ref,title,artist,album,albumArtist,durationMs,year,disc,number,missing}。不含媒体直链、封面路径等内部数据。

## player.read

- player.state({})：current（Track 或 null）、playing、buffering、positionMs、durationMs、volume（0–100）、speed、index、queueLength、shuffle、repeat、hasError。快照不是底层播放成功证明，不返回私有错误文本。
- player.queue({offset?,limit?})：队列身份分页，返回 {items,total,offset,nextOffset}，items 为 TrackRef。保留重复项。

## player.control

- player.play / pause / next / previous：调用现有 PlaybackCoordinator。
- player.seek({positionMs})：整数毫秒，在当前已知时长范围内。
- player.volume({value})：0–100，有效有限数。
- player.mode({mode})：listLoop / singleLoop / shuffle。
- player.setQueue({tracks,start?,autoplay?})：替换队列；start 默认 0，autoplay 默认 false，必须显式请求立即播放。
- player.enqueue({tracks})：追加队列，沿用原生空队列行为。

tracks 每次 1–100 个完整 TrackRef；校验索引、来源及可用性，不移除重复项。播放类队列写入拒绝已知停用、缺失或黑名单歌曲；原生业务仍负责最终播放时的可用性检查。返回 true 表示宿主调用完成，不保证服务器响应、音频已经输出或状态不再变化。与原生用户操作并行时仍以既有播放器的命令及代次机制为准。

## playlists.read / playlists.write

- playlists.list({offset?,limit?})：现有应用歌单顺序，包括本地、云端及收藏；{items,total,offset,nextOffset}。
- playlists.entries({id,offset?,limit?})：SQL 分页返回 {items,offset,nextOffset}，每条为 {entryId,ref}，entryId 独立于曲目 ID；支持重复歌曲和缺失引用。
- playlists.create({name,tracks?})：需 playlists.write；创建本地歌单，初始 0–100 首已知曲目，返回 {id,name,kind,sourceId,status}。复用 PlaylistSyncService.newLocal 原子保存，不写云端、不触发收藏同步。

当前不提供现有歌单整表替换、云歌单写入或收藏写入；后续通过稳定的领域接口开放，不直接绕过同步冲突、写入意图和条目身份规则。

## 通用边界

默认分页 30，单页最多 100，nextOffset 为 null 表示没有下一页。分页期间原生曲库/队列/歌单可变化，不提供跨页快照。播放和创建歌单等插件写操作串行，宿主调用预算 20 秒，排队后再次检查会话。关闭或停用撤销授权，未开始的操作不会执行；已经提交的原生操作可能完成，不能承诺回滚已发生的播放或数据库操作，宿主不会自动重试写入。无需插件时原有功能不依赖上述接口。

SDK 类型：[sylphy.d.ts](../examples/plugins/sylphy.d.ts)。只读示例：[music-api-demo.sylphyplugin](../examples/plugins/music-api-demo.sylphyplugin)。示例无额外网络操作，不自动运行播放命令。源码需经对应 GitHub Actions 云编译，功能及设备验收仍未执行。


## 事件订阅

参见 [事件与任务](PLUGIN_TASKS.md)。player.read、library.read、playlists.read 分别控制相应事件；无需为事件重复授予额外读取权限。仅有实际订阅时才增加业务监听器。
