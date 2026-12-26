# HMOS 手机实验构建

目标：仅最新正式版 HarmonyOS 原生手机、ARM64、Release HAP，由用户自行签名侧载。优先复用普通 SylphyMusic 入口、Flutter UI、Dart 业务及非 Android media_kit 播放架构；不发布正式版本，不合并 main，不修改其他平台的依赖或发布流程。

## GitHub Actions（feature/hmos）

[HarmonyOS experimental ARM64 HAP](../.github/workflows/build-hmos.yml) 仅对 `feature/hmos` 的相关提交执行，采用 Ubuntu 26.04、JDK 21、OH-Flutter `3.50.0+ohos-1.4.3`（实际 Dart 3.14.0）。Ubuntu 22.04 上的 OH-Flutter 宿主 Dart 二进制需要更高版本 glibc，不能使用该旧 runner。

HarmonyOS SDK 包含在华为 [官方 Command Line Tools](https://developer.huawei.com/consumer/cn/download/command-line-tools-for-hmos) 中；官方下载中心要求登录华为账号。使用合法授权的 Linux x64 API 26 正式版工具包，在仓库 Settings → Secrets and variables → Actions 配置：

| 类型 | 名称 | 值 |
| --- | --- | --- |
| Secret | `DEVECO_COMMAND_LINE_TOOLS_URL` | 官方工具包下载地址（由维护者授权取得；如果是短效链接，须在有效期内运行） |
| Variable | `DEVECO_COMMAND_LINE_TOOLS_SHA256` | 对应官方完整 ZIP 的 64 位十六进制 SHA-256 |

配置上述两项时，工作流校验 SHA-256 和 SDK API，使用华为 SDK 运行 Flutter 插件解析与 HAP 构建，URL、官方 SDK、签名私钥不进入公开 Git/Artifact/cache。两项未配置时，实验性备选从 OpenHarmony 7.0 Release 官方公开分发下载 API 26 SDK，使用华为公开 OHPM 与固定 SHA-512 的 Hvigor 6.26.9，按 OpenHarmony 模式尝试编译同一 ARM64 手机入口。若 Flutter 插件生成器要求华为 SDK 描述文件，使用华为云公开发布的 5.1 CLI 生成原生插件注册表，不用旧 SDK 编译应用。两条路径使用同一份应用、原生 libmpv、必需插件与产物检查。不把 Dart/AOT 产物、仅能编译的声明或 OpenHarmony 的 default 设备类型伪装成已完成的手机 HAP。

参考公开 [同栈侧载项目的编译边界](https://github.com/eeetechen/dsh-Go-Plus/blob/main/app/ohos/README.md)：其维护者报告使用 OpenHarmony SDK 的完整 HAP 已在 HarmonyOS 手机侧载；不能替代本应用的编译与真机结果。

完整构建结束后，Artifact 应仅含 ARM64 unsigned Release HAP、`SHA256SUMS.txt` 与 `BUILD.txt`；收集脚本检查实际 ZIP 中的包名、设备类型、ELF 架构及 libapp/libmpv，缺失即失败。用户需自行签名才能在真机安装，包名固定 `com.ymltsh.sylphymusic`；覆盖安装需要相同签名身份。

## 本地正式 SDK 构建

准备同版本 OH-Flutter、JDK 21 和官方 API 26 Command Line Tools，配置相同环境变量及 CLI/Node PATH。确保 `HOS_SDK_HOME` 指向官方工具包的 `sdk` 目录。

```bash
export HMOS_FLUTTER=/path/to/flutter_ohos/bin/flutter
export HOS_SDK_HOME=/path/to/command-line-tools/sdk
export DEVECO_SDK_HOME="$HOS_SDK_HOME"
export OHOS_NDK_HOME="$HOS_SDK_HOME/default/openharmony"
export NODE_HOME=/path/to/command-line-tools/tool/node
export PATH=/path/to/command-line-tools/bin:"$NODE_HOME/bin":$PATH
"$HMOS_FLUTTER" doctor -v
bash tool/prepare_hmos.sh /tmp/sylphy-hmos
bash tool/hmos/prepare_mpv.sh /tmp/sylphy-hmos
cd /tmp/sylphy-hmos
"$HMOS_FLUTTER" pub get
"$HMOS_FLUTTER" build hap --release --target-platform ohos-arm64 --no-codesign --no-pub -t lib/main.dart
```

脚本仅修改指定 Git 提交的独立暂存副本，不覆盖 Android/Windows 等定制 Runner 或根锁文件。依赖覆盖见 `tool/hmos/pubspec_overrides.yaml`；OHOS ARM64 原生 libmpv 来源、SHA-256、许可证见 [原生依赖文档](NATIVE_DEPENDENCIES.md) 和 `tool/hmos/mpv-ohos-20260702-NOTICE.md`。

## 已验证与未验证

- OH-Flutter 3.50.0+ohos-1.4.3 / Dart 3.14.0 在 GitHub Ubuntu 26.04 runner 实际启动，OHOS Runner 模板生成成功。
- [依赖解析日志](https://github.com/ymltsh/SylphyMusic/actions/runs/51935991486)：media_kit、path_provider、sqflite、flutter_secure_storage、package_info_plus、disk_space_2 的 OHOS Git 依赖实际求解完成；Flutter 后续注册插件时要求官方 SDK。
- [SDK 配置检查](https://github.com/ymltsh/SylphyMusic/actions/runs/51936503550)：GitHub Actions 的官方下载地址 Secret 和 SHA-256 Variable 均为空；当时未取得官方 SDK。
- 已核验原生 libmpv 的真实 ELF64 AArch64 格式、OHOS 系统动态库依赖和哈希；未在手机实际加载/播放。
- [Dart 入口编译](https://github.com/ymltsh/SylphyMusic/actions/runs/51936749067)：`flutter assemble ... kernel_snapshot_program` 成功完成；CI 此后在官方 SDK 配置检查失败。
- [原生 AOT 编译记录](https://github.com/ymltsh/SylphyMusic/actions/runs/51937343255)：在排除桌面 SQLite FFI、关闭不可用插件后的真实应用入口产出 14,697,432 字节 AArch64 Release ELF。
- 已从华为官方下载并独立验证 Linux x64 Command Line Tools 26.0.1.450 / HarmonyOS 26.0.1 Release（API 26.0.1.130，Hvigor 6.26.22，OHPM 26.0.1.220）。ZIP SHA-256 为 `a884ba67162d1678a352fbe4eddb233042953429b5bd93802232e0feeb2022c3`，分离 PGP 签名通过华为[指纹说明](https://support.huaweicloud.com/intl/en-us/instg-cent-arm-atlas300app3000/atlasdca_03_0010.html)公布的完整指纹 `B1000AC38C41525A19BDC08799AD81DF27A74824` 核验。官方 SDK 保留在获授权的构建机，不上传至仓库或 Artifact。
- **首个完整 unsigned Release HAP 已实际生成**：[CI 输入 c8fbf819](https://github.com/ymltsh/SylphyMusic/actions/runs/51939770516) 编译真实 Dart AOT/Flutter 资源及 6 个原生插件的注册表；官方 SDK 在授权本机完成 ArkTS、原生打包及 PackingCheck，Hvigor 81 个任务成功。该 CI 自身的公开 SDK 打包步骤失败，不能把它写为该轮绿灯。
- HAP `sylphy-music-ohos-arm64-unsigned.hap`：**72,818,207 B**；SHA-256 `41ff168e6647f7de3f8f30fbff26efb7f31e665adb2ce73843626126912d8d34`。实际 manifest：HarmonyOS 26.0.1.130，`com.ymltsh.sylphymusic` 1.1.30+150、`phone`、`debug=false`、`buildMode=release`、INTERNET。实际包内 ArkTS `ets/modules.abc` 913,500 B，仅 AArch64：libapp.so 14,713,816 B、libflutter.so 18,422,296 B、libmpv.so 33,496,216 B、libc++_shared.so 1,262,504 B。
- 应用源码精确提交 `c8fbf819e67796a4bcc16f1a16857755aa09cc8a`；正式 SDK 不上传 CI，用户自行签名并验证安装、启动、账户连接、曲库及音频播放。已用下述入库脚本在全新目录按相同 CI 输入完成第二次正式构建（88 个 Hvigor 任务、相同字节数，ZIP 含打包时间及工具生成的资源/元数据差异，不保证逐字节可复现；上列校验值专属首包）。未运行额外自动测试，也未进行真机验收。

### 本地结束 CI 分阶段构建

无官方 SDK Secrets 且公开 SDK 原生编译失败时，CI 的短效 `hmos-open-build-inputs-<sha>` 仅含公开编译输入（不是可安装包）；不传 SDK、密钥、完整缓存或设备数据。在私有构建机校验 Artifact 中的 SHA256SUMS，并解包到新目录：

```sh
sha256sum --check --strict SHA256SUMS.txt
tar -xzf open-build-inputs.tar.gz
GITHUB_SHA=c8fbf819e67796a4bcc16f1a16857755aa09cc8a python3 /path/to/SylphyMusic/tool/hmos/official_local_build.py \
  ./input /path/to/command-line-tools ./hmos-output
```

示例 SHA 对应首包输入；处理其他输入时改用对应提交，新版 Artifact 自带 SOURCE.txt。官方 CLI 必须完整安装，包括 previewer。脚本只修改一次性输入（不会改原应用或 SDK），用同一真实 release embedding、SQLite、secure storage、文件选择等插件。原生构建命令为 `hvigorw --mode module -p product=default -p module=entry@default -p buildMode=release assembleHap --no-daemon --no-parallel --no-incremental`。
- 公开 SDK 的替代路线尚未取得独立的绿色 GitHub Actions HAP：[最近一次日志](https://github.com/ymltsh/SylphyMusic/actions/runs/51940869024) 中 OHPM 依赖安装成功，但 Hvigor 找不到 build plugin；后续已修正模块搜索路径，等待 CI 验证。该路线不是本次官方 SDK 首包的来源。
- 首包使用 Material 3；由于没有原生 QuickJS-NG 桥，OHOS 不恢复或启用插件并隐藏插件入口，但保留已有偏好。桌面 SQLite FFI / sqlite3 原生构建钩子从暂存副本排除，改用 sqflite_ohos，保留相同 SQL、事务及迁移。后台媒体会话、文件选择、分享等非核心能力未做真机验证。
