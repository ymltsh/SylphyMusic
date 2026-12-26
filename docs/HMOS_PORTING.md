# HMOS 手机实验构建

目标：仅最新正式版 HarmonyOS 原生手机，ARM64 Release HAP，侧载分发，用户自行签名。先让现有应用启动、连接音源并播放；不要求旧系统、PC、平板、应用市场、平台功能对等。Android、Windows 等继续使用原工具链和锁文件。

## 首轮构建准备

候选 SDK：[OH-Flutter 3.50.0+ohos-1.4.3](https://gitcode.com/oh-flutter/flutter_flutter)，Dart 3.14.0，满足当前项目 Dart 下限。参照对应发布说明配置 Linux 宿主引擎、HarmonyOS SDK、JDK 17、Node、Hvigor 和 OHPM；尚未完成本项目的构建验证。

使用配置好的 OHOS Flutter SDK 在独立目录准备提交快照，避免覆盖项目现有定制 Runner 或修改其他平台依赖：

```bash
export HMOS_FLUTTER=/path/to/flutter_ohos/bin/flutter
bash tool/prepare_hmos.sh /tmp/sylphy-hmos
cd /tmp/sylphy-hmos
"$HMOS_FLUTTER" pub get
"$HMOS_FLUTTER" build hap --release --target-platform ohos-arm64
```

准备脚本只读取指定 Git 提交（默认 HEAD），生成或复用 OHOS Runner，仅修改快照内的手机设备声明、网络权限和包名 com.ymltsh.sylphymusic，复制鸿蒙专用依赖覆盖。生成的 Runner 和重新解析的锁文件仅存在构建目录。首次构建时记录 SDK 版本、依赖锁定结果和实际 HAP 输出；未确认无签名之前不将产物标记为 unsigned。签名配置不进入仓库。

## 当前状态和下一步

- 已加入 [media_kit 1.2.6 OHOS 候选覆盖](https://gitcode.com/oh-flutter/media-kit)。上游验证环境与本项目候选 SDK 不完全相同，音频专用 libmpv/FFmpeg 打包尚未核实，不使用 Android ABI 库替代。
- 必须补齐 path_provider、sqflite、flutter_secure_storage 等启动依赖。保留真实安全存储及 SQLite schema，不能使用明文凭据或清空数据库规避适配。
- 优先复用非 Android PlaybackCoordinator、MediaProxy 和缓存。手机本地文件导入使用应用自有副本。其他插件及系统功能根据实际阻塞情况处理。
- QuickJS、后台媒体会话、文件选择、分享等非首包阻塞功能可逐步补齐；未支持的功能应隐藏或明确不可用，而非报告成功。
- Linux 云构建环境、SDK 获取方式及原生音频库需要实际确认后再增加独立 GitHub Actions 工作流。不要修改正式发布工作流或更新清单。
- 当前未运行 HAP 编译、签名或真机测试，无可安装产物。
