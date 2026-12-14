# 通用音乐业务扩展

所有 Provider 复用既有用户选择、权限、调用超时和会话代次检查；不自动执行所有插件，不读取原生凭据，不实现具体推荐、搜索或封面插件。null/失败为原生回退，插件可以使用公开 library API 自行构建候选或结果。

| 扩展 | 权限 | 输入 | 返回 |
| --- | --- | --- | --- |
| recommendations.candidates | recommendations.provide | {kind:'tracks',limit} | TrackRef[] 或 null |
| search.results | search.provide | {query,sourceId,offset,limit} | TrackRef[] 或 null |
| artwork.missing | artwork.provide | {ref,title,artist,album,durationMs,kind:'cover'或'artist'} | Base64 图片或 null |

推荐候选用于每日歌曲推荐，按现有推荐候选工作集大小（1200）请求；保留原生候选过滤、听歌统计、推荐算法、排序 Hook 与快照机制。插件可以选择其他已存在曲目；禁用来源、缺失、拉黑、隐藏的曲目不进入候选。空数组表示没有候选，null 回退。专辑候选未开放独立 Provider。候选 Provider 不接收收听历史或私人信件。

搜索页歌曲模式可切换本地搜索/插件搜索；请求每页 100 个引用、offset 从 0 起。结果按插件顺序，过滤不可用、拉黑、来源范围外的曲目；返回原始长度等于 limit 时可翻页。插件自行实现查询/筛选/排序；本地 SQL 搜索和队列不受影响。播放当前结果页，专辑/艺术家仍使用原生搜索。失败可返回本地搜索。没有把外部陌生歌曲直接写入宿主曲库。

封面 Provider 在原生资源未提供图像时、在线兜底之前调用；使用现有媒体资产验证与普通缓存生命周期（已有缓存优先；停用插件不删除已经缓存的图片）。Base64 受 Bridge 和现有图片校验约束。原生封面来源异常沿用既有错误处理。插件不能写任意文件或伪造来源凭据。

lyrics.set 复用原生手动歌词持久化，独立授权；不混同歌词展示 Hook。参见 [歌词扩展](PLUGIN_LYRICS_EXTENSIONS.md)。


## 曲库名称排序（library.sortKey）

用户在插件设置中选择一个排序键 Provider；需要独立的 `library.sort` 授权。
宿主只批量提供启用音乐源中已索引的歌曲、艺术家和专辑名称，不提供身份、
文件路径、凭据或 SQL。插件同步或异步返回与输入等长、同位置对应的字符串数组：

```js
sylphy.provider('library.sortKey', ({names}) => names.map(name => name.toLowerCase()));
```

返回值按 SQLite BINARY 顺序比较，允许空字符串；同键继续按稳定曲目身份排序。
Provider 应根据文本、已保存配置和脚本版本产生确定性排序键，不依赖时间、网络或可变私有状态。
宿主负责分批、去重、持久化派生缓存及增量更新，插件不需要读取完整曲库。
缓存按插件 ID、脚本摘要及配置摘要隔离。首次生成或更新期间使用默认排序，
全部有效后刷新曲库。异常、停用、撤权、切换提供器或关闭插件系统时恢复默认排序；
短暂忙碌会有限重试，仍失败可在插件设置重新选择提供器或等待下次曲库更新；插件设置和已选插件卡片显示统计、处理进度、失败或已生效状态。进度为去重后的名称数量（包含已缓存排序键），不是歌曲数量；统计期间显示不定进度，批量写入成功后更新计数。
排序键不修改原始名称、曲目身份和添加时间等其他排序模式。
原生歌曲、艺术家、专辑视图及歌曲播放队列使用同一规则；文件夹路径和黑名单
保留默认名称排序。自定义排序键查找使用索引，SQLite 仍在分页前执行全局排序，
但自定义排序可能无法使用原生名称排序索引，实际大曲库性能需要设备验证。


`library.sort.status({})`（需要已有 `library.sort` 权限）返回调用插件自身的
`{selected,active,status,completed,total}`。status 为 idle/preparing/ready/failed，
total 为未知时 null；completed 包含已缓存的名称且在成功写入后更新。
未选中或未运行时不提供其他插件的计数或身份。只读内存快照，不触发曲库扫描。
插件工具页可按需读取；通过 api.describe 发现接口。旧宿主不提供此方法，
插件只能报告本会话实际生成的键数，不能由此推断全库处理进度或已生效状态。

<a id="recommendation-order"></a>

## 推荐排序扩展点

声明 recommendations.order 权限并由用户在插件管理中选中“推荐排序”。注册 hook("recommendations.order", handler)。宿主在新一轮推荐生成完成、保存之前发送 {kind:"tracks"|"albums",items:[{ref,title,artist,album,durationMs}]}。专辑使用代表曲目。仅包含宿主已选候选项的基础元数据，不传递个人收听统计、推荐理由、对话或角色记忆。

返回候选数组的完整索引排列（例如 [2,0,1]），不允许增删、重复、替换候选或修改原有理由。返回 null、数据不合法、插件忙、异常或权限变动时使用原排序。执行预算 750ms；没有选中扩展时不调用插件。推荐快照继续由宿主保存，已生成的快照保持原顺序，选择变更在下一轮生成生效。不是新的推荐算法或插件产品实现。
