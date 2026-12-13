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
