# 媒体通知设计历史记录

保持单一播放权威、实际进度时钟、暂停和缓冲的状态区别，以及不以过期回调覆盖用户意图。当前 Android 由 Media3 MediaLibraryService 管理队列、会话与通知；Flutter 通过网关读取快照并发送明确命令。非 Android 路径见 [架构说明](ARCHITECTURE.md)。

旧 audio_service 通知专用 JVM 测试及实施命令已移除。当前 Android 实现见 [Media3 原生播放服务](MEDIA3_NOTIFICATION_IMPLEMENTATION.md)，历史通知补丁与验证记录见 [原文](https://github.com/ymltsh/SylphyMusic/blob/20d69f390df9c3e77a3397e8bf151676e386ed88/docs/MEDIA_NOTIFICATION_DESIGN.md)。
