# Android 音频输出精度

默认自动模式仅在来源明确为 16 位无损且未启用音量衰减、EQ、ReplayGain、变速等处理时选择 s16。未知位深、无损高位深、有损解码或已启用处理时优先 Float。高精度模式始终优先 Float；兼容模式使用 s16。32 位 Float 具有约 24 位有效尾数，不等同于 32 位整数 PCM 无损直通。

Float 首次使用 AudioTrack；如明确收到 mpv `MPV_ERROR_AO_INIT_FAILED`，沿用现有停止/释放租约/重新打开路径，保持焦点及同曲目位置与播放意图，仅一次重试 s16（AudioTrack → OpenSL ES）。普通网络或解码错误不触发精度回退。切换模式不会制造换歌事件。系统混音、设备路由和采样率协商仍由原生后端及 Android 负责。

## 设备验收

1. 可使用 FFmpeg 的合成测试信号创建测试文件，避免使用私人音乐。用 `-f lavfi -i sine=frequency=997:sample_rate=96000:duration=15` 作为输入；按需修改采样率，并分别选择 `-c:a pcm_s16le`、`pcm_s24le`、`pcm_s32le`、`pcm_f32le`（WAV），16/24 位 FLAC（`-c:a flac -sample_fmt s16/s32`，24 位时加 `-bits_per_raw_sample 24`；用 ffprobe 核对实际规格），MP3/AAC 采用编码器支持的采样率。覆盖 44.1/48/96/192 kHz。
2. 开启诊断日志。对三个模式逐一播放这些文件；同时执行 `adb shell dumpsys media.audio_flinger`，按 SylphyMusic 进程 PID 定位活动 Track。核对 PCM 格式（常见 Android 数值 1 为 PCM 16 位，5 为 PCM Float）和 SRate；不要把混音线程格式当成应用 Track 格式。
3. 导出日志核对 `mpv_audio_reconfig` / `mpv_file_loaded` 的 `decoded_format`、`decoded_sample_rate`、`format`、`sample_rate`、`audio_mode`、`precision_mode`、`requested_format`、`fallback_reason`、三个 option error 字段。仅配置接受不证明实际音频输出。
4. 播放中或暂停时切换模式、切歌、拖进度、后台播放、切换设备；验证音量、倍速、EQ、ReplayGain 与暂停状态。确认不支持 Float 的设备最多一次 s16 回退，无重复重试。记录播放异常、性能和功耗。

当前源码策略测试：`dart tool/audio_output_precision_test.dart` 检查元数据分类矩阵；`tool/AudioOutputPrecisionTest.kt` 检查模式与一次回退条件。上述策略测试不替代真机验收。
