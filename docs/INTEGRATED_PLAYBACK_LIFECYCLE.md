# 播放生命周期历史记录

原文针对早期 Android audio_service 与 Dart 播放恢复路径，其中的补丁、独立 JVM 测试命令及验收结论不再是当前 Android 实现的操作指南。

- 当前 Android： [Media3 原生播放服务](MEDIA3_NOTIFICATION_IMPLEMENTATION.md)。
- 当前非 Android、共享缓存和播放生命周期： [架构说明](ARCHITECTURE.md)。
- 诊断及设备自主验证： [诊断日志](DIAGNOSTIC_LOGGING.md)、[测试计划](TEST_PLAN.md)。
- 原始分析、补丁与已执行记录： [整理前历史文档](https://github.com/ymltsh/SylphyMusic/blob/20d69f390df9c3e77a3397e8bf151676e386ed88/docs/INTEGRATED_PLAYBACK_LIFECYCLE.md)。

不要将旧方案中的计时器、FGS 或恢复行为重新引入 Media3 服务。
