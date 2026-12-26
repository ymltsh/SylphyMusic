# 通用音乐业务 API（实验 0.1.0）

只提供公共能力，不开发具体插件或网络切换策略。全局默认关闭；注册宿主方法不查询曲库、不监听播放事件、不执行插件任务。方法需用户安装时确认独立权限，宿主逐次校验会话。数据是显式 JSON 投影，不暴露 Dart 对象、文件路径、原始 remote 字段、凭据或 SQL 接口。曲目身份始终为 {sourceId,id}，不按标题匹配，不跨源替换。

## library.read

- library.search({query?,sourceId?,offset?,limit?,sort?,descending?})：现有 LibraryCatalog 曲目视图，保持原生过滤规则和排序，SQL 分页。sort: name/artist/album/year/duration。返回 {items,total,offset,nextOffset}。
- library.get({ref})：按完整 TrackRef 查找一首已索引歌曲（可能是缺失记录），不存在返回 null。
- library.getTracks({refs})：批量查询同一基础曲库能力，结果与输入顺序对应（保留重复项，不存在为 null），复用 SQL 分批查询和通用 Bridge/执行预算；不推断跨设备身份。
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

tracks 每次一个或多个完整 TrackRef（遵循 Bridge 和执行预算）；校验索引、来源及可用性，不移除重复项。播放类队列写入拒绝已知停用、缺失或黑名单歌曲；原生业务仍负责最终播放时的可用性检查。返回 true 表示宿主调用完成，不保证服务器响应、音频已经输出或状态不再变化。与原生用户操作并行时仍以既有播放器的命令及代次机制为准。

## playlists.read / playlists.write

- playlists.list({offset?,limit?})：现有应用歌单顺序，包括本地、云端及收藏；{items,total,offset,nextOffset}。
- playlists.entries({id,offset?,limit?})：SQL 分页返回 {items,offset,nextOffset}，每条为 {entryId,ref}，entryId 独立于曲目 ID；支持重复歌曲和缺失引用。
- playlists.create({name,tracks?})：需 playlists.write；创建本地歌单，初始任意可在 Bridge 内提交的已知曲目（可空），返回 {id,name,kind,sourceId,status}。复用 PlaylistSyncService.newLocal 原子保存，不写云端、不触发收藏同步。

当前不提供现有歌单整表替换、云歌单或云收藏写入；本地歌单编辑和本地收藏使用下面的独立授权，不扩张原有 playlists.write 权限。

## 通用边界

默认分页 30，单页最多 100，nextOffset 为 null 表示没有下一页。分页期间原生曲库/队列/歌单可变化，不提供跨页快照。播放和创建歌单等插件写操作串行，宿主调用预算 20 秒，排队后再次检查会话。关闭或停用撤销授权，未开始的操作不会执行；已经提交的原生操作可能完成，不能承诺回滚已发生的播放或数据库操作，宿主不会自动重试写入。无需插件时原有功能不依赖上述接口。

SDK 类型：[sylphy.d.ts](../examples/plugins/sylphy.d.ts)。只读示例：[music-api-demo.sylphyplugin](../examples/plugins/music-api-demo.sylphyplugin)。示例无额外网络操作，不自动运行播放命令。源码需经对应 GitHub Actions 云编译，功能及设备验收仍未执行。


## 事件订阅

参见 [事件与任务](PLUGIN_TASKS.md)。player.read、library.read、playlists.read 分别控制相应事件；无需为事件重复授予额外读取权限。仅有实际订阅时才增加业务监听器。

## 本地歌单编辑（playlists.edit）

- playlists.rename({id,name})：重命名本地歌单，复用现有领域服务，返回 true 表示调用完成。
- playlists.append({id,tracks})：追加一个或多个已索引歌曲；SQLite 事务内检查本地歌单类型、读取末尾 position、插入新条目，保留既有 entryId 与重复歌曲。返回新增 entryId 数组，顺序与输入一致。
- playlists.removeEntry({id,entryId})：按条目 ID 移除单一条目，不按曲目 ID 删除所有重复歌曲；复用现有移除服务，不存在的条目视为无操作。返回 true 表示调用完成。

以上仅接受本地普通歌单，拒绝云歌单与收藏。插件写操作串行；仍不能保证与原生界面已有的整表替换操作形成跨调用事务，不自动重试。

## 本地收藏（favorites.read / favorites.write）

- favorites.containsLocal({ref})：检查固定本地收藏列表中的成员关系，不读取云收藏。
- favorites.setLocal({ref,selected})：以目标状态而非 toggle 设置本地收藏。事务内检查列表类型、更新成员关系；true 表示确实发生修改，false 表示已满足目标状态。添加要求已索引曲目，移除允许清理失效引用。不改变用户云收藏偏好，不发送云收藏写入请求。

## 歌词及封面（lyrics.read / artwork.read）

- lyrics.get({ref})：复用 LyricsStore.load；尊重来源启用状态、手动歌词优先级和用户已配置的歌词获取服务。返回 {text,timed} 或 null；UTF-8 上限 96 KiB，过大返回 asset_too_large。可能发起宿主既有来源或在线歌词服务请求，不提供凭据、文件路径或任意 URL。宿主预算 20 秒；超时/停用后不交付结果，在途共享资源读取可能继续完成，不能承诺撤销已开始的获取。
- artwork.cached({ref})：仅读取已存在的专辑封面缓存，不主动下载、不强制刷新；沿用 MediaAssetStore 的身份与租约，最多 384 KiB 原始图片，返回 {base64,bytes,mimeType} 或 null。支持 JPEG/PNG/WebP/GIF 文件签名识别，不暴露文件路径，不解码或执行图片内容；超限/未知格式明确报错。

两项均要求存在且启用的音乐源；接口只在插件主动调用时初始化相关服务，不在应用启动时额外加载媒体资源。

`lyrics.get` 仍读取原始歌词；播放页与完整歌词页另支持用户选择的展示扩展，不将插件结果写回原始缓存或提供给 `lyrics.get`。见 [歌词扩展契约](PLUGIN_LYRICS_EXTENSIONS.md)。


### 跨设备引用与状态事件

`library.exportRef({ref})` / `library.resolveRef({reference})` 需要 `library.read`，返回可移植引用/本地引用或 `null`。v1 使用保守的配置指纹（可关联同一音源，非认证凭证），不直接暴露账号或服务器 URL；配置不同、本地/插件音源、歧义和未同步歌曲不自动匹配。`player.queueChanged` 与 `player.parametersChanged` 需要 `player.read`；两者是状态通知，不代表用户命令。队列事件只返回摘要，可调用 `player.queue` 分页读取。


新增 `player.speed({value})`（0.5–2）、`player.jumpTo({index})`、`player.removeAt({index})`、`player.clearQueue({})`，沿用 `player.control`，复用现有播放服务。


### 通用数据补齐

- `library.groups({kind:'album'|'artist',query?,sourceId?,offset?,limit?,descending?})`：按现有曲库规则分组，返回稳定于当前曲库契约的分组 key、名称、曲目/音源数量及代表曲目引用；`library.search` 可传 `group:{kind,key}` 查询组内歌曲（`library.read`）。分组 key 为不透明本地标识，不作为跨设备永久 ID。
- `favorites.listLocal({offset?,limit?})`：本地收藏引用分页（`favorites.read`）。
- `playlists.replace({id,tracks})`：显式替换本地歌单全部曲目，可空，遵循 Bridge 容量；`playlists.delete({id})`：删除本地歌单。替换沿用 `playlists.edit`，删除需要新增的独立 `playlists.delete` 授权，不操作云端歌单或收藏容器；写入事务内部重新校验歌单类型。替换复用原有歌单业务，不承诺对重复歌曲保留每一条独立 entry ID 的顺序。
- `history.recent`（`history.read`）：最近不同歌曲引用，按最近播放顺序分页，包含可能已经失效的引用；不是完整播放日志，无时间戳。
- `listening.report({period,day})`（`listening.read`）：复用宿主按日/周/月/年收听报告，day 为本地日期 YYYY-MM-DD，返回含首不含尾日期范围、累计时长、有效播放次数、分桶和有限排行。只查询已记录统计，不生成新记录，不绕过既有记录设置。历史与统计均须独立授权。
- `player.boundary`（`player.read`）：实际本机播放边界，含 ref 和 completed/manualSkip/replaced/repeatOne/stopped；不是收听时长或精确计数事件。`history.changed`、`sources.changed`、`favorites.invalidated` 分别由对应读取权限保护，均为 best-effort 失效通知，消费者重新读取 API；收藏通知可能由一般歌单刷新触发。

新增 `lyrics.set({ref,text})`（lyrics.write）保存手动歌词；`media.openCached({ref})`（media.read）读取已验证完整音频缓存，返回只读资源句柄或 null；详见 [资源](PLUGIN_RESOURCES.md)。

队列及歌单写入不再有独立 100 首总量上限；每次调用仍使用通用 Bridge 和宿主执行预算，查询分页大小不变。前台插件播放目标支持独立媒体描述和分页队列，见 [播放目标](PLUGIN_PLAYBACK_TARGET.md)。
