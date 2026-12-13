# 前台播放目标（实验性）

PluginPlaybackTarget 独立于实际 PlaybackCoordinator，保留本地音频引擎、媒体会话、听歌统计和系统睡眠定时。

插件声明 player.delegate、player.read、library.read，注册 provider('player.target', handler)。原生 UI 选择时调用 {operation:'activate'}，必须返回 true；宿主暂停本机并绑定当次会话。插件发布 player.target.publishState：本机歌曲引用列表（最多 100）、index、positionMs、durationMs、playing、buffering、volume、speed、mode。只有选中会话可以发布。20 秒超时、权限撤销或主动 unavailable 停止路由；不会自动恢复本机。

命令 {operation:'command',action,args} 返回 true 表示接受命令，实际完成以远端状态为准。原有 player.* 插件调用仍指向本机。前台 UI 已接入播放器、迷你播放器、进度、歌词、曲库、歌单、批量操作与应用快捷键。示例 remote-control-demo 0.2.0 注册该 Provider。两端配对后，A 可从播放设置或播放栏选择该插件作为前台目标。B 队列必须能够完整映射（最多 100 首且在 LAN 消息大小限制内），否则目标不可用，不静默裁剪。实际执行以 B 反馈为准。Android/桌面系统媒体会话、硬件媒体按键、本地睡眠定时仍作用于本机；未完成真机验证，不宣称完整系统投送接管。

远程进度由宿主根据最近状态和单调时钟轻量外推（缓冲/暂停不前进，500ms 仅刷新进度监听，不产生插件消息）；状态变化重新校准。切换目标时阻止新的本机前台命令，滑动手势绑定目标代次，避免旧手势误操作新目标。

双端示例对不变队列复用有界引用映射缓存，曲库变化时失效，实际接收端写操作重新校验。`node --test tool/plugins/remote_control_test.mjs` 使用模拟两端宿主验证消息转换、控制端无本地播放调用、接收端歌曲映射及断线失效；不代替真实局域网或音频测试。

## 目标选择和状态寿命

`player.delegate` 即可注册目标，读取本地曲库或播放器另行授权。插件 UI 可声明 NativeAction `{type:'player.target.select'}` 选择自身目标，`{type:'player.target.local'}` 释放自身目标；仅真实手势触发。选中或退出通过 `player.target.changed` 定向事件 `{selected}` 通知。`publishState.validForMs` 可选，未设置不强制心跳；`unavailable({release:true})` 允许插件决定主动退出，默认保留不可用目标以便恢复。停用或撤销时回到本机但不自动恢复本机播放。仍不接管系统媒体会话。
