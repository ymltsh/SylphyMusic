# 诊断日志（用户主动启用）

设置 → 诊断与反馈 → 记录诊断日志。默认关闭；开关状态保存在既有 settings 表的 `diagnostic_logs_enabled` 字段。开启后开始记录，关闭后停止，历史文件仍可导出/清除。应用重启时按上次选择继续。

记录内容：事件 UTC 时间、播放器开始/完成/切歌/缓冲/播放状态、失败与恢复尝试、Android/Flutter 应用可见性、媒体代理请求结果。启用诊断或重启后记录当前应用版本/构建号与 Android 厂商、型号、实际 API、版本、ROM 构建、CPU 架构、目标 SDK、媒体读取权限和 SAF 持久 URI 授权数量；导出时另附带带时间标记的当前设备信息（不能视为旧事件发生时的环境）。文件夹选择及扫描记录操作阶段、目录是否存在、匹配歌曲数量和脱敏错误类别/OS 错误码，不记录路径或文件名。刻意不记录曲目名、来源 ID、账号、Token、URL、文件路径、原始异常文字、堆栈、音频字节。日志不能代替系统 logcat；Android 系统杀进程、原生崩溃及进程已经停止时的事件可能无法记录。

后台播放诊断包含本地代理探测 / 重启事件与 `dart_timer_delayed`，白名单字段 `gap_ms` 记录 Dart 看门狗相邻回调间隔。代理健康只表示回环 HTTP 监听器响应，不代表远程音源正常。Android 原生端另以 `SylphyLifecycle` 标签向系统 logcat 记录 Application 创建、Activity 可见 / 隐藏和进程 PID，不含来源、账号或曲目信息；这些原生日志独立于应用诊断开关，不包含在应用导出的诊断文件中。

排查锁屏后无声时，记录暂停、通知栏恢复及返回前台的时间，区分完整缓存和远程播放。按时间和播放代次核对音频焦点、加载及恢复事件。仅凭 MediaSession 的进度不能判断设备是否实际发声。采集脚本见 [播放停滞诊断](../tool/capture_playback_stall.ps1)。

磁盘使用：保存在应用私有目录 `sylphy_music/diagnostics/`，最多 4 × 1024 KiB 的 JSON Lines 日志，满额轮转，追加由异步写队列处理；导出等待队列写入完成。日志记录失败不会中断音乐播放。关闭仅停止写入；清除操作删除保留的轮转文件。卸载应用会清除应用私有文件。

导出：平台文件保存对话框 `.zip`；Android/Windows 可在系统分享界面作为 ZIP 附件分享。Linux 因 share_plus 不支持共享文件，使用“导出诊断日志”保存后通过文件管理器分享。分享前建议检查文件，文件交由用户选择的第三方应用后不再受本应用控制。

以下命令仅供用户自主验证参考，不属于默认交付流程：

```
flutter pub get
flutter analyze
flutter test test/diagnostic_logs_test.dart
flutter test
flutter build apk --release
```

用户可在 Android 真实设备观察长时间锁屏、自动切歌、弱网、手动暂停、媒体通知状态，以及分享应用对附件的接收行为。此功能不申请额外媒体/文件权限。

## 推荐与 LLM 响应诊断

沿用设置 → 诊断与反馈 → 记录诊断日志开关和导出入口。开启后，重新生成每日精选 / 专辑推荐或执行 LLM 连接测试即可采集；命中已有快照时记录 snapshot_reused，不会为了记录日志强制请求 LLM。

- recommendation：generation_started、snapshot_reused、generation_empty、local_selected、llm_applied、local_fallback、generation_completed、generation_failed；type 区分 daily / albums，记录结果数和固定原因码。
- llm：request_started、response_received、request_succeeded / request_failed；request_id 关联同次请求，type 区分 daily / albums / connection_test。记录参与方式、候选数、请求数、HTTP 状态、耗时、实际接收字节数、模型内容字符数、有效结果 / 推荐词数、无效 / 重复 ID 数，以及可用的 Token 用量和结束原因。
- stage：prepare / connect / read_response / response_json / model_json。失败 reason 区分 disabled、configuration_changed、insecure_endpoint、response_too_large、http_error、timeout、network_error、invalid_json、invalid_envelope、missing_choices、missing_message、missing_content、content_too_large、missing_order、no_valid_ids、request_error 等；结合 http_status 可区分鉴权、限流或服务异常。

导出仍只包含白名单字段、整数和固定枚举，不写入服务地址、模型名、密钥、曲目 / 专辑元数据、模型推荐正文、原始服务响应、异常文字或堆栈。详细响应及错误文字仍仅在测试弹窗中查看。日志失败不影响推荐和播放；关闭开关后不新增记录。

## 原始崩溃报告与 ZIP 导出

沿用同一诊断开关；关闭时不记录新崩溃，已有文件可导出或清除。Flutter / Dart 未捕获异常及启动失败保存原始异常与堆栈；Android Application 安装 Java/Kotlin 未捕获异常处理器，尽力同步落盘后继续原处理流程。Android 11 及以上启动时查询上一进程的系统退出记录；Android 10 及以上尝试读取上一 PID 在系统允许访问的 crash buffer 中的原始记录。受系统权限、日志轮转及进程终止方式限制，不能保证获取原生 tombstone、SIGKILL、低内存杀进程或全部启动异常。没有退出记录不代表没有崩溃。

业务日志仍是白名单事件；原始崩溃报告不做脱敏，不主动附加凭据、服务器配置或曲库内容。原始异常可能本身含敏感信息。分享前告知用户检查内容并仅分享给可信接收方，不自动上传。原有导出与分享入口改为 ZIP，包含 diagnostics.txt 与 crashes.txt；清除操作同时清除两种报告。崩溃文件在应用私有目录独立写入，按约 1 MiB 轮转并保留一份历史，不在致命异常路径进行压缩。

歌曲列表分页、刷新、WebDAV 标签排队与解析、Range 读取、封面验证追加白名单事件，用时间、PID 与任务编号辅助定位滚动期间卡住后退出的问题。仅增加观察点，不改变并发、解析、图片解码、列表刷新或播放策略。Android 10 原生崩溃栈可能仍需 ADB 补充。

相关业务操作期间最多每秒采集一次进程 RSS、Flutter 图片缓存字节数、缓存图片数、等待图片数和活跃图片数；不开启独立采样定时器，关闭诊断后不采集。图片缓存指标不代表全部原生图像内存。原生恢复与导出、清除共用现有后台执行队列，避免导出时与上一进程记录回收互相覆盖。
