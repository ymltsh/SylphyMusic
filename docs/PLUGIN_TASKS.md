# 通用事件与任务调度（实验 API 0.1.0）

仅提供插件平台能力，不开发具体网络插件或业务策略。全局默认关闭，不创建插件定时器、不挂接播放器或曲库业务监听器、不产生额外查询或网络请求。事件和任务通过既有每插件串行有界邮箱执行，宿主业务不等待异步事件处理器。

## 事件

入口同步注册 sylphy.on(name, handler)。api.describe({}) 返回 version、methods、events，events 为当前宿主支持且会话已经获得相应权限的事件名。注册不自动授权；未获权限的业务事件不投递。插件完成 app.started 后才参与普通广播。

| 事件 | 权限 | payload |
|---|---|---|
| app.started | 无额外权限 | null；每次插件激活 |
| app.resumed | 无额外权限 | null；应用恢复 |
| config.changed | 无额外权限 | null；自身配置保存 |
| player.trackChanged | player.read | {previous,current}，TrackRef 或 null |
| player.stateChanged | player.read | {current,playing,buffering,hasError} |
| library.changed | library.read | {revision} |
| playlists.invalidated | playlists.read | {revision} |
| task.fired | tasks.schedule | {id,payload} |

播放事件监听既有 viewState，排除高频进度采样，按曲目身份和状态差异发送；初次订阅建立基线，不伪造切歌事件。library.changed 是曲库 revision 失效通知，playlists.invalidated 是应用 reload 的歌单失效通知，可能重复或包含非歌单变化，不是精确增量日志。收到通知后可查询最新快照。普通通知尽力投递，邮箱满可能丢弃，不作为可靠交易事件。仅实际授权订阅存在时挂接对应监听，停用/故障/关闭后撤销。

## 任务

manifest.permissions 申请 tasks.schedule，入口注册 task.fired。通过宿主 API 安排独立事件，不在 JS worker 中保留跨事件 Promise 或无限等待。

    sylphy.on("task.fired", async ({id, payload}) => {
      await sylphy.call("log.write", {
        level: "info", message: "Task fired: " + id
      });
    });

    sylphy.on("app.started", async () => {
      await sylphy.call("tasks.schedule", {
        id: "refresh",
        delayMs: 5000,
        intervalMs: 60000,
        payload: {kind: "example"}
      });
    });

- tasks.schedule({id,delayMs,intervalMs?,payload?})：返回 true。id 在当前会话唯一（1–96 字符，字母数字点下划线连字符），重复拒绝；每会话最多 16 个任务；延迟 50ms–7 天，周期 1 秒–7 天；省略 intervalMs 即一次性。保留 payload 的 JSON 最大 16 KiB、深度 16、节点 2048。
- tasks.cancel({id})：存在则取消定时器与尚未开始的排队回调，返回 true；不存在返回 false。已经执行的回调不被单任务取消强制中止，其已开始的操作也不回滚。
- tasks.list({})：返回 {id,delayMs,intervalMs,running} 数组；running 包括已经进入邮箱等待或正在执行的任务。intervalMs 可为 null。

周期任务为固定延迟：上一轮结束或投递失败后再安排下一轮，不积累错过的周期，不重放写操作。一次性任务投递失败不自动重试，诊断记录 task_delivery_failed。所有任务沿用宿主权限、执行预算及有界邮箱；停用、更新、全局关闭或关闭应用时清理该会话所有任务，已排队的旧任务不能在新会话中执行。

任务仅在应用进程和插件会话存活、系统允许调度时运行；不提供 Android 系统后台服务、精确闹钟、进程重启恢复或设备休眠唤醒保证。不增加前台服务，不要求系统电池豁免。插件可在下一次 app.started 自行重新安排；跨进程持久化任务是后续可独立扩展的能力。

[任务示例包](../examples/plugins/tasks-demo.sylphyplugin) 只演示手动安排、取消、列举与本地日志，不触发音乐或网络操作。SDK 见 [sylphy.d.ts](../examples/plugins/sylphy.d.ts)。源码待对应云编译及设备验收，未额外运行测试。


运行时致命退出（包括空闲状态）主动撤销会话，取消所属定时器与排队任务；不等待下一次任务发现运行时故障。详见 [故障与停用契约](PLUGIN_RELIABILITY.md)。

`app.backgrounded` 无额外权限，在应用首次进入 hidden/paused 时投递 null，每次退到后台只发一次；应用恢复仍发 app.resumed。不是系统后台服务。

`player.seeked`（player.read）提供 `{ref,positionMs}`，桌面原生 seek 成功后、Android Flutter 发出的 seek 命令返回且曲目未变后通知；不是逐帧进度，也不保证覆盖 Android MediaSession 直接处理的系统操作或实验性外部播放目标。`socket.ready` / `socket.closed` 为定向通知，详见 [基础传输](PLUGIN_TRANSPORT.md)。
