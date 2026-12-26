# 原生媒体依赖记录

Android 音频输出精度（1.1.30-beta）：继续使用下述固定的 mpv v0.41.0-1049-g0b7ed670f / FFmpeg 原生库，不更换播放器内核。该版本的 [AudioTrack 实现](https://github.com/mpv-player/mpv/blob/0b7ed670f/audio/out/ao_audiotrack.c) 默认允许 Float PCM，但仅在协商格式为浮点时采用它，并将采样率限制为请求值与系统原生采样率中的较小值。应用明确设置 `audio-format=float/s16`、`audiotrack-pcm-float=yes` 并记录返回值，不设置 `audio-samplerate`。Float 初始化失败时仅一次同曲目 s16 回退，仍优先 AudioTrack，随后 OpenSL ES；不承诺系统混音后的输出精度。

2026-12-11 插件开发分支：新增 QuickJS-NG v0.16.2（[固定源码提交](https://github.com/quickjs-ng/quickjs/commit/1ab8676f4b6d6d669baeb5f21790fb9734636a20)，MIT），CMake 构建静态 qjs 并链接自有 sylphy_qjs 共享桥；不链接 quickjs-libc、不向脚本暴露 OS 或 native 模块。Android / Windows / Linux 云编译及实际加载尚待确认。原版许可证随现有 Flutter 原生许可资源目录分发：[许可证](../assets/native_licenses/quickjs-ng-LICENSE.txt)。未更换任何 mpv / FFmpeg 二进制。

2026-11-13 De-click 更新：Android 使用固定的 mpv-android 2026-09-17 原生库（mpv v0.41.0-1049-g0b7ed670f），通过本地 media_kit_libs_android_audio 包装包提供三个 ABI；逐个核对上游 APK 的 SHA-256 后仅提取列出的原生依赖，不导入上游播放器应用、权限或 libplayer.so。替换旧精简库以获得 afade、ashowinfo 等音频滤镜。来源、对应源代码与完整依赖版本见 [新运行库说明](native_licenses/mpv-android-2026-09-17-NOTICE.md)，保留 GPL / LGPL 版权及许可证文本；原有 LGPL-only 构建记录属于历史。VM 注册改用 FFmpeg 的 av_jni_set_java_vm，仍只有 Media3 服务创建一个 mpv context。Windows 运行库未更换。

2026-11-13：Android 媒体会话切换到固定版本 AndroidX Media3 common / session 1.11.1（Apache-2.0），未引入 ExoPlayer。新增自有 JNI 桥通过公开 client ABI 动态加载现有 media_kit_libs_android_audio 的 libmpv，不更换 mpv / FFmpeg 二进制。loadfile 使用兼容现有 mpv 0.35 的调用方式。旧 audio_service 路径依赖保留供公共类型与历史代码编译，Android Manifest 不再启用其 Service / Receiver。

2026-10-29：`audio_service` 0.18.19 使用仓库内 `third_party/audio_service` 路径依赖，保留上游运行源码及 MIT 许可证。Android 10 / API 29 且媒体操作数为三个时，通知使用自定义 RemoteViews 和 DecoratedMediaCustomViewStyle，固定操作图标为白色，保留封面取色；替代此前 `setColorized(false)` 的处理。其他系统版本及操作数量沿用上游样式。来源摘要和维护说明见 [本地补丁记录](../third_party/audio_service/SYLPHY_PATCHES.md)。

记录日期：2026-10-27。以下为当前调试构建实际加载的库及上游构建配置证据，不能代替完整的分发许可验收。

| 平台 | 运行时版本 | 已观察配置 |
|---|---|---|
| Windows x64 | mpv `v0.36.0-403-g652a1dd907`，FFmpeg `n6.0` | mpv `-Dgpl=false` |
| Android API 35 x86_64 | mpv `0.35.1-dirty`，FFmpeg `n6.0` | mpv `--enable-lgpl --disable-cplayer` |
| Linux | 尚未执行本机构建 | 使用系统 libmpv，实际版本需由发行构建补录 |

Windows 当前 `libmpv-2.dll` SHA-256：

```text
0A5A0B476866C91A639A4E511E8153968F8FA23564461B0AA09ACDBA816164A4
```

运行时记录由 `integration_test/desktop_test.dart` 的 `SYLPHY_NATIVE_AUDIT=true` 开关读取，只输出组件版本与配置，不输出服务器地址或凭据。

已检查上游源代码：

- [media-kit/libmpv-win32-audio-build](https://github.com/media-kit/libmpv-win32-audio-build)：`packages/mpv.cmake` 使用 `-Dgpl=false`；`packages/ffmpeg.cmake` 使用 `--disable-gpl --enable-version3`，FFmpeg 引用提交 `ea3d24bbe3c58b171e55fe2151fc7ffaca3ab3d2`。
- [media-kit/libmpv-android-audio-build](https://github.com/media-kit/libmpv-android-audio-build)：`buildscripts/scripts/mpv.sh` 使用 `--enable-lgpl`；`buildscripts/scripts/ffmpeg.sh` 使用 `--disable-gpl --disable-nonfree --enable-version3`；`buildscripts/include/depinfo.sh` 标明 FFmpeg 6.0、mpv 0.35.1。

尚需核对最终二进制与对应源码 / 构建补丁、全部传递依赖、许可证和告知文件，以及可替换 / 重链接要求。配置中的 GPL 开关本身不足以完成这些核对。Android arm64 真机库也需补录；当前模拟器结果不能替代所有 ABI 的验收。

`tool/collect_licenses.py` 已收集 117 个已解析 Dart / Flutter 包的许可证，见 `THIRD_PARTY_LICENSES.txt`；这份清单与原生依赖审计分开维护。

已补入 mpv、FFmpeg、Android libxml2 / mbedTLS 的上游许可与版权文本，具体引用见 [native_licenses/README.md](native_licenses/README.md)，内部 Windows 验收包同步包含这些文本。

进一步追溯发现：Windows 二进制发布标签 `2023-09-24` 对应的仓库提交 `f0f6ac7483396f345820660176cc84e2dd6ba220` **只有 version 文件**，并非完整构建输入快照。发布页标明 mpv 提交 `652a1dd90711839acdccc08004056d25514ef2d8`，但不能据此还原全部静态依赖。当前 master 配方仅作调查线索，不能视为该历史二进制的对应源码证明。正式分发前需要获得完整可核对的历史构建输入，或自行从固定源码和补丁重建；现有机器还缺少该交叉构建所需的 Linux 环境。

Android 发布标签 `v1.1.8` 对应构建仓库提交 `87744be8b337c50ed54961249b7a97c5e8cc37c9`；该引用可直接读取脚本和补丁，版本表标明 mbedTLS 3.6.1、libxml2 2.10.3、FFmpeg 6.0、mpv 0.35.1。仍需对实际各 ABI 库与构建输入逐一核对。

## HMOS ARM64 实验分支

仅 feature/hmos 的独立 staging 构建使用 [20260702 OHOS libmpv 源码构建](https://github.com/ErBWs/libmpv-ohos-build/tree/642acf26bccb7c9336ef31f5161faa6abde92467)。[原生库告知](../tool/hmos/mpv-ohos-20260702-NOTICE.md) 记录来源、实际 ZIP/ELF SHA256 与对应构建参数；构建时复制进既有许可资源目录。实际下载并验证了 AArch64 ELF、SONAME、mpv_create 和 libohaudio.so 等 OHOS 依赖，尚未验证真机播放。不得用 Android .so 替代；只在 OHOS 应用入口明确加载该库。尚未完成正式发布所需的全部传递依赖许可审计。
