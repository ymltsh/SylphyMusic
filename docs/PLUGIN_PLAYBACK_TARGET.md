# 前台播放目标（实验性）

通用播放目标 Provider 与实际 PlaybackCoordinator 分离。平台负责 UI 状态、命令、选择和会话生命周期，不实现任何通信协议或具体播放投送插件。不要求设备、账号或本机数据库同步。系统媒体会话、硬件媒体键、本机睡眠定时仍属于本地播放器；不宣称系统级播放接管。

## 注册与选择

声明 player.delegate，注册 provider('player.target',handler)。本机播放/曲库访问需要各自权限，不是注册 Provider 的前置条件。用户通过原生选择器或插件 UI 的 NativeAction {type:'player.target.select'} 选择插件自身目标，{type:'player.target.local'} 释放自身目标。宿主调用 {operation:'activate'}，返回 true 后暂停本机（仅从本机切换时）并绑定该会话。定向 player.target.changed {selected} 通知选择结果；插件可据此主动发布状态，或按照自己的策略发布。没有强制心跳。停用/撤销回到本机但不自动恢复本机播放；显式退出也不命令外部设备停止，由插件决定。

插件可在 manifest 声明 `playerTargetPicker: false`，仅使用自己的组件/页面 NativeAction 选择或释放目标，不在宿主通用播放设备菜单重复展示。默认 true 保持既有插件兼容；此属性不改变 Provider、权限、资源归属或目标生命周期。自管理插件须提供明确的返回本机操作，停用仍由宿主释放目标。

## 状态与媒体描述

player.target.publishState({
  media?: {id,title?,artist?,album?,durationMs?,ref?,artworkResource?,lyrics?},
  queueLength, queueRevision?, index,
  positionMs,durationMs,playing,buffering,volume,speed,mode,validForMs?
})

media.id 是提供者定义的身份（与库内 TrackRef 不同）。可选 ref 是本机 TrackRef；在获得 library.read 且存在有效曲目时使用本机记录，否则以媒体描述展示，不要求导入曲库。无关联媒体的封面可引用本会话已封存的 PNG/JPEG/WebP ResourceHandle，复用既有 UI 图片解码预算；歌词可由描述提供。无关联媒体不得用于本机收藏、黑名单、歌词写入、曲库导航等需要真实 TrackRef 的操作，贡献上下文不提供伪造歌曲引用。不会将媒体描述写入 SQLite、听歌统计或本机音频引擎。queueLength=0 仍允许有当前媒体，例如不提供队列的播放目标。index 表示队列位置。mode 为 listLoop/singleLoop/shuffle。

旧版 tracks:TrackRef[] 完整列表仍支持（单次 Bridge 容量约束，而非 100 首限制），可同时提供 media 作为当前描述。新分页形式不传 tracks，queueLength>0 时提供 queueRevision（插件自行决定变化时更新的字符串）；原生队列滚动按需调用同一 Provider {operation:'queue',offset,limit,revision}，返回按顺序的媒体描述数组。当前每次请求 50 项，缓存四个工作页，并非总队列限制。过期结果被丢弃。单条消息仍遵循 Bridge；插件自行决定网络层分页、分片和存储。队列变化时发布新 revision，保持 index 与队列版本一致。

validForMs 为可选正整数毫秒；省略/null 不设状态有效期。状态变化或插件决定时发布；暂停/缓冲时进度不外推。player.target.unavailable({release?:true}) 标记不可用或主动释放，默认保留目标以便恢复。不自动恢复本机音频。会话撤销必然释放。

## 命令

{operation:'command',action,args} 返回 true 表示接受命令，实际状态由插件发布。旧小列表命令仍为 args.tracks:TrackRef[]。较大的用户选曲在超过实际 Bridge 消息预算时改传 args.trackBatch={id,total}；同一命令处理期间通过 player.target.commandTracks({id,offset?,limit?}) 分页读取 {items,total,nextOffset}，null 表示结束。每次最多 100（必要时按 Bridge 缩小），无全队列数量限制。批次只在当前选中会话与当前命令期间有效，不持久化。宿主不把一个整体替换队列擅自拆成多个播放操作。插件不支持大批次可返回 false。原有 player.* 仍是本机播放器，传入的曲库队列只受通用 Bridge 与实际执行预算，未引入新的持久任务。

原生 UI 已接入播放器、迷你播放器、进度、队列、曲库、歌单、批量操作及应用快捷键。宿主不会擅自发送消息、选择远端设备、解析协议、控制外部播放或重连。旧遥控示例及模拟测试仅为历史夹具，未更新为新契约的投送插件，不代表设备验收。

`player.target.status()` 查询调用插件自身是否被选中及是否已有可用状态，作为定向事件的补充。队列 Provider 可以少于请求 limit 返回，由宿主继续读取剩余可见项；空数组表示当前无法再提供。分页队列的 jumpTo/removeAt 命令附带当前 revision，供插件判断是否仍匹配自己的队列。用户可在外部命令尚未完成时退出，旧命令的完成不会重新接管本机，已发送的外部命令不可追回。
