# HMOS 移植交接（供下一位开发 Agent 执行）

交接日期：2026-12-26  
仓库：[ymltsh/SylphyMusic](https://github.com/ymltsh/SylphyMusic)  
工作分支：[feature/hmos](https://github.com/ymltsh/SylphyMusic/tree/feature/hmos)  
建分支基线：`e9901bcb7508d03c2c4bddbbe0d241358a8f979e`  
交接前最后一笔提交：`8030653779f98cc58ff62f2904a660312967e3e9`  
状态：**已开始准备，尚未完成任何 HMOS 实际编译，没有可安装 HAP。**

## 1. 用户已确认的目标（无需重新询问）

用户原话：“我只考虑提供侧载包，hmos仅考虑手机平台”“要求不高，可以跑就行，默认兼容最新即可”。

- 只支持最新正式版 HarmonyOS 原生手机（不是 Android APK 兼容运行），目标 ARM64。
- 仅提供可由用户自行签名、侧载的 Release HAP；不考虑应用市场上架、正式商店签名或审核、PC、平板、旧系统兼容。
- 以最小改动让真实 SylphyMusic 普通入口启动、连接音乐服务器、加载曲库、播放音乐为目标；不是制作只能展示界面的空壳。
- 复用 Flutter UI、Dart 业务、SQLite、缓存和优先复用现有非 Android media_kit/libmpv 播放实现。
- 不要求后台播放、锁屏、蓝牙按键、QuickJS 插件、Miuix、桌面歌词、音质高级选项等首包齐全；遇到实质阻塞可以暂时禁用不必要的功能，须明确说明。不允许用假成功模拟核心能力。
- 新平台为实验性支持；独立 GitHub Actions 云构建，产出 HAP Artifact 即可，不合并 main、不发布正式版本、不修改正式更新清单或其他平台发布流程。
- 按仓库 AGENTS.md，编译成功即交付给用户真机验收；默认不新增/运行 analyze、单元、Widget、集成测试或设备验证，不把这些作为额外阻断条件。不要仅因未具备真机而停止编译工作。

## 2. 已做工作与证据

交接前已直接提交以下四笔变更，均在 feature/hmos；当时 compare main...feature/hmos 为 ahead 4 / behind 0。开始时以实际最新 Git 状态为准。

| 提交 | 文件 | 内容与状态 |
| --- | --- | --- |
| c166661aa0abfb75d4652bb46a5ca3e0563b7b42 | tool/prepare_hmos.sh | 从 Git 提交快照创建独立构建目录；生成或复用 ohos Runner；将设备声明限制为 phone、添加 INTERNET 权限、设置包名；复制覆盖文件。尚未执行，不能视作有效构建。 |
| bd04dbef0789b9313ec13211b559cf260931eadc | tool/hmos/pubspec_overrides.yaml | 候选 media_kit OHOS Git 依赖，保留现有 Android 本地依赖覆盖。尚未验证 URL、ref、path 或依赖求解。 |
| 28984060debd73e1709ec37c784a158e4b5d8960 | lib/services/local_library.dart | ownAndroidImport 对 operatingSystem == 'ohos' 也复制音频到应用管理目录，保留摘要命名。尚未确认 OHOS Dart 平台字符串或 picker 返回路径语义。 |
| 8030653779f98cc58ff62f2904a660312967e3e9 | docs/HMOS_PORTING.md | 初始构建说明及未完成事项。 |

目前没有提交完整 ohos Runner、没有已解析的 OHOS 专用锁文件、没有 OHOS libmpv/FFmpeg 原生二进制、没有 HMOS CI、没有 HAP、没有真机运行证据。此前的可行性及时间估算仅是推断，不能当作已经验证的结论。

## 3. 接手先做什么

按 AGENTS.md 阅读 README.md、ARCH.md、docs/ARCHITECTURE.md、docs/PROGRESS.md、CONTRIBUTING.md、docs/NATIVE_DEPENDENCIES.md；如涉及插件运行时，再读插件平台设计约定。

在已有工作树检查状态，不覆盖用户未提交修改：

```sh
git status --short
git fetch origin feature/hmos
# 工作树干净且未处于目标分支时才切换；保留已有本地工作。
git switch feature/hmos
git log -5 --oneline
git diff origin/main...HEAD --stat
```

如果本地尚无分支，可使用 git switch --track origin/feature/hmos；不要重复建分支，不强制重置、不强推。若工作环境仅提供 GitHub API，需要能运行命令的开发环境或可触发的 CI 才能实际编译；只写文件不算完成移植。

优先直接实施下面的 P0，不重新输出大篇评估文档，也不要为可选功能卡住首包。

## 4. P0：打通工具链、依赖与真实应用编译

### 4.1 工具链与 Runner

交接时 pubspec.yaml 版本为 1.1.30+150，Dart 约束 >=3.13.0 <4.0.0；CONTRIBUTING.md 锁定其他平台 Flutter 3.50.3 / Dart 3.14.3。以当前分支实际文件为准。

候选 OHOS Flutter：OH-Flutter 3.50.0+ohos-1.4.3（候选 Dart 3.14.0），参考 https://gitcode.com/oh-flutter/flutter_flutter 。CPF-Flutter 可作为备选：https://gitcode.com/CPF-Flutter/flutter_flutter 。这些版本、下载地址、宿主平台、引擎 artifact 及 Dart API 兼容性都需从上游实际发布与命令输出核实，不能直接照抄以前的版本假设。选择支持最新正式 HarmonyOS 手机的可用版本；无需为旧系统降级。

确认实际 SDK 发行方式、许可、下载校验、HarmonyOS SDK/API level、JDK、Node、OHPM、Hvigor、Flutter 引擎缓存和 Linux runner 支持。仅在具备合法可取得的 SDK 时配置云环境；如公共 runner 不支持，记录确切阻塞并尝试合适的合法构建宿主或由维护者提供自托管 runner。不要硬编码猜测的下载 URL 或无效 Actions。

优先复用 tool/prepare_hmos.sh，但它是未验证的起点，不是不可更改的设计。需要特别审查：

- git archive 只包含指定提交的已跟踪内容；若依赖 Git 子模块、LFS、生成文件或原生构建输入，应确保它们被正确带入。不要把未提交改动误认为已进入快照。
- 生成模板时 project-name 当前为 sylphymusic，与 Dart 包名 sylphy_music 不同；按实际生成工程要求处理，不盲目复制名称。核对 OHOS Runner 中所有模板文件、插件注册、资源和依赖路径；不要覆盖已有 Android/Windows/Linux 定制 Runner。
- JSON5 字符串替换只处理当前脚本预期的结构；模板变化时修正，保留原有权限，不要重复键值。Bundle Name 使用 com.ymltsh.sylphymusic，设备仅 phone。
- 同步实际 pubspec 的版本号/build number、应用名和现有图标；优先使用 SDK 支持的标准方式。
- 若生成 Runner 不可靠，可在该分支提交必要的 ohos/ 工程文件并固定生成依据。仍须隔离其他平台的依赖和构建。
- 不提交开发者证书、签名私钥、用户设备标识或私密 SDK 账户信息。

### 4.2 第三方依赖

从实际 pubspec.yaml / pubspec.lock 和生成的插件注册出发，先解决编译及启动依赖。鸿蒙覆盖仅在独立构建目录生效；根 pubspec.lock 保持原平台用途，不为 OHOS 全局降级。

| 依赖或模块 | 当前基线 | 处理方式 |
| --- | --- | --- |
| media_kit | ^1.2.6 | 现有候选 OHOS fork，核对 Dart API、NativePlayer、FFI 路径、版本和传递依赖。 |
| media_kit_libs_audio | ^1.0.7 | 查明 OHOS native libs 包和实际打包逻辑；不可指望 Android 音频库在 OHOS 上加载。 |
| path_provider | ^2.1.5 | 必须取得可靠应用私有目录；启动时会调用 getApplicationSupportDirectory。 |
| sqflite / sqflite_common_ffi | ^2.4.2 / ^2.4.5 | 优先 API 兼容实现，或使用可靠 OHOS SQLite FFI；保留实际 SQL、事务和数据库迁移。 |
| flutter_secure_storage | ^11.2.0 | 必须保留安全的凭据读写；核对 AuthVault 使用的 API、OHOS Keystore/HUKS 或适配插件。 |
| package_info_plus | ^10.2.2 | 处理启动与诊断中的平台包信息调用。 |
| audio_service / audio_session | 本地定制 / ^0.2.2 | 现有非 Android 路径通常无需 Android 系统媒体服务；保留公共类型编译，不移植 Android 服务。 |
| file_picker / share_plus | ^13.3.0 / ^13.3.1 | 可兼容则接入；非核心入口遇阻可隐藏；本地音乐导入优先复制到沙箱。 |
| disk_space_2 / url_launcher | ^1.0.13 / ^6.3.3 | 检查启动调用，缺失时采取安全降级；不得伪造可用磁盘容量。 |
| flutter_miuix | 1.3.0 | HMOS 首版只用 Material 3；保留其他平台正常编译。 |
| QuickJS-NG / 自有 FFI | 见原生依赖文档 | 不阻塞首包。若无法加载，确保插件功能真正停用且无启动必需的 FFI 调用。 |

这些是交接时的版本约束，不是已经存在对应鸿蒙适配版本的证明。先核对上游的仓库、tag、目录、许可证及 API 兼容性，再固定可复现的提交/版本，避免依赖浮动分支。记录 OHOS 专用依赖解析结果，最好保留独立锁文件或同等确定性的依赖输入。不要用全局覆盖破坏原来的 Android 本地插件 override。

### 4.3 音频（关键路径）

优先使用现有非 Android 播放架构，现有候选仓库：

- https://gitcode.com/oh-flutter/media-kit （候选 1.2.6-ohos-1.0.0-beta.1，当前覆盖文件使用 atomgit.com 镜像，实际 clone URL/ref/path 未验证）。
- https://github.com/mpv-ohos/libmpv-ohos-build （候选 libmpv 交叉构建项目，实际 API、构建配置与源码需核对）。

确认 media_kit 如何在 OHOS 识别系统、调用动态库、初始化、输出音频，以及所需 OHOS arm64 的 libmpv、FFmpeg 和全部传递共享库。必须使用针对 OHOS ABI 的库，不能复制 Android .so。若上游只支持视频包，评估可复用的音频运行库、包体和加载方式，勿重复引入播放器实例。

沿用 PlaybackCoordinator、MediaProxy（127.0.0.1 回环短期票据）、CacheManager 和现有来源适配器。不要移植 Android Media3/JNI/原生队列服务。若 media_kit 适配不可用，优先修补现有 FFI 后端；只有确认阻塞后才考虑小型 ArkTS/AVPlayer 替代方案，并明确解码/功能限制，禁止两套队列或播放实例并行控制。

原生库记录真实来源、版本、构建参数、哈希、对应源码和 GPL/LGPL 等分发义务；侧载不等于免除许可证要求。更新 docs/NATIVE_DEPENDENCIES.md 及相关告知资源。

### 4.4 启动及平台差异的代码入口

| 路径 | 检查点 |
| --- | --- |
| lib/main.dart | 非 Android 执行 MediaKit.ensureInitialized；另有原生启动记录、系统栏及崩溃记录，检查未注册插件是否阻塞。 |
| lib/core/app_controller.dart | bootstrap 先创建应用目录、AppDb、诊断、AuthVault、缓存、MediaProxy，再按 Platform.isAndroid 选择后端；HMOS 保持非 Android 播放路径。检查插件、生命周期、设置、文件导入和清理逻辑。 |
| lib/data/app_db.dart | 现有 Windows/Linux 才选择 sqflite FFI；OHOS 按已选数据库实现适配，保留 schema 和迁移（交接基线 v29）。 |
| lib/services/playback.dart | 非 Android media_kit Player、队列、代理；保留单实例、播放状态与 EOF/seek 语义。检查 NativePlayer API 及系统判定。 |
| lib/services/local_library.dart | 已有候选 OHOS 沙箱复制；检查 picker 返回 URI、临时副本、路径权限，不能把临时文件路径长期保存成可播放媒体。 |
| lib/services/native_lifecycle.dart、lib/ui/system_bars.dart、相关平台桥及 UI | 审查 MethodChannel、EventChannel、FFI DynamicLibrary、Platform.*、缺失插件调用和菜单能力。实际文件以仓库为准。 |
| 插件运行时及初始化入口 | QuickJS 不可用时安全关闭运行时和入口，确保应用仍可启动、播放。 |

重点审查所有 Platform.isAndroid/isIOS/isWindows/isLinux/isMacOS、operatingSystem、defaultTargetPlatform、条件导入、NativeLibrary loader：确认 OHOS Flutter 的真实平台标识。不要伪装 Android 或 Linux；不要把“非 Android”直接等同“桌面”。只在实际需要时抽取最小能力判断，避免为了新平台大规模重构。

确保私密音源、HTTP/HTTPS 与回环代理可按现有安全规则运行；只声明必要系统权限。不得关闭 TLS 校验、把凭据写入日志/明文数据库、把未验证缓存标为 READY、清空 SQLite 或改变现有来源身份语义。保留生命周期、退出及资源释放顺序。

## 5. P0：独立构建及产物

已有准备脚本的调用方式（命令需按真实 SDK 帮助修正）：

```sh
export HMOS_FLUTTER=/absolute/path/to/ohos/flutter/bin/flutter
"$HMOS_FLUTTER" doctor -v
bash tool/prepare_hmos.sh /tmp/sylphy-hmos-build
cd /tmp/sylphy-hmos-build
"$HMOS_FLUTTER" pub get
"$HMOS_FLUTTER" build hap --release --target-platform ohos-arm64
```

实际执行并逐轮修复编译错误。独立小工程可用于定位工具链或 native library 构建问题，但不能替代最终 SylphyMusic 普通入口的完整 Release HAP。

若需要云构建，新增独立 .github/workflows/build-hmos.yml；初期 workflow_dispatch 或仅 feature/hmos 的明确触发，不修改普通版发布工作流，不需要正式签名 secrets。工作流需实际可执行并上传产物，而不是只有占位步骤。注意 GitHub 手动工作流在默认分支不存在时可能无法 dispatch；可在授权开发分支配置限定 push 触发来解决，不要为触发而直接改 main。

建议固定工具链/依赖，记录 commit SHA、编译器版本、HAP 的真实输出路径与签名状态。只上传目标 entry/ARM64 Release HAP（依据实际产物核对）及 SHA256SUMS.txt，失败时保留脱敏日志；没有产物则失败，不生成空的占位 HAP。

建议文件名 sylphy-music-ohos-arm64-unsigned.hap，仅在确认实际未签名时使用 unsigned；否则准确标识签名类型。由用户自行签名后侧载，明确同包名、兼容签名身份及系统限制对覆盖升级的影响。无需在本任务中发布 Release 或提供通用签名证书。

## 6. P1：不阻塞首包的功能

若 P0 编译完成，按实际成本处理：AVSession/长时任务、音频焦点与锁屏/耳机控制、QuickJS-NG OHOS ARM64 FFI、文件夹导入、系统分享、磁盘空间查询、更新入口、高级音质设置。暂不支持的能力应隐藏或明确不可用，不留点击即异常的入口。不要为了功能对等重写 UI 或播放系统；用户只要求先跑起来。

## 7. 完成标准与交付报告

**开发交付：** 在 feature/hmos 上实际成功完成 SylphyMusic 普通入口 Release ARM64 HAP 构建，并提供用户可取得的产物（优先 GitHub Actions Artifact）。编译失败不能报告完成；确实无法构建时给出首个确定阻塞、日志和已尝试方案。仓库默认不额外执行测试或设备验收。

**用户真机最低验收（由用户负责）：** 在最新 HarmonyOS 手机自行签名安装、启动、连接一个已支持的音乐服务器、同步/浏览曲库并正常播放。后台播放等非首包硬性条件。编译成功不等于真机验收通过。

最终报告必须包括：

- 分支与最终 commit SHA、实际改动路径和依赖来源；
- 实际工具链版本、执行的构建命令、CI run 链接或本地 HAP 路径、签名状态及校验值；
- 暂时禁用/未支持的功能、已知缺陷、未验证事项和实际编译结果；
- 是否改动其他平台依赖、发布流程或 main（预期均未改动）。

下一位 Agent 的任务是继续写代码、跑构建、修复错误并交付，而非继续设计。遇到非核心兼容问题直接按上述边界降级；核心能力和安全边界不能降级。若无构建工具或权限，如实报告限制，不虚构产物或运行结果。

参考：[初始构建说明](HMOS_PORTING.md) · [开发协作约定](../AGENTS.md) · [构建指南](../CONTRIBUTING.md) · [架构](ARCHITECTURE.md) · [原生依赖](NATIVE_DEPENDENCIES.md)
