# 当前状态与验证边界

本页维护当前状态与待办，不逐次记录修改、编译和推送过程。历史实施记录见 [整理前完整记录](https://github.com/ymltsh/SylphyMusic/blob/20d69f390df9c3e77a3397e8bf151676e386ed88/docs/PROGRESS.md)，用户版本说明见 [Release](https://github.com/ymltsh/SylphyMusic/releases) 与 [当前版本说明](releases/1.1.14.md)。

## 当前基线（2026-12-14）

- 普通正式版 1.1.14+128；OpenList 独立版本 1.1.4-openlist.68+119，见 [正式清单](../version.json) 和 [OpenList 清单](../version-openlist.json)。
- SQLite schema v29；角色记忆采用日记、周记、月记；播放页布局 v5。
- Android 由 Media3 原生服务持有队列与 mpv；桌面沿用 media_kit。插件 API 0.1.0 为实验性，默认关闭。
- 基线提交 [20d69f3](https://github.com/ymltsh/SylphyMusic/commit/20d69f390df9c3e77a3397e8bf151676e386ed88) 的 [Build](https://github.com/ymltsh/SylphyMusic/actions/runs/49137642338) 和 [插件商店验证](https://github.com/ymltsh/SylphyMusic/actions/runs/49137642273) 成功。此证据仅对应原提交，不代表本轮重新编译或实机验收。
- Android、Windows 为正式支持平台；Linux、macOS 实验构建。

## 持续关注

- 用户自主验证：Android 后台、焦点与耳机/蓝牙、来源权限、歌单冲突、数据库升级、大型曲库和多设备性能。
- 插件平台：SDK 与公共契约一致、资源生命周期、权限、分发信任边界。
- 分发：保留原生依赖许可证、对应源码、签名和 OpenList 构建溯源；普通版与 OpenList 独立发布。
- 现有 [测试计划](TEST_PLAN.md) 和 [独立验收事项](RELEASE_GATES.md) 供用户自主参考，不新增发布阻断条件。

按 [AGENTS](../AGENTS.md) 及 [发布流程](../update.md) 执行。编译成功不等于功能验证通过。


## 统一视觉平台开发分支（API 0.2.0）

### 已提交的源码范围

- ZIP 插件包、完整包摘要、包内位图、原生路径、图层树、共享位图租约及资源生命周期。不支持 SVG 渲染。
- v6 播放页布局，独立视觉组件与原生样式共用视觉渲染器；旧插件安装记录与旧布局不迁移。用户负责具体插件移植。
- 共享文字属性及歌词状态效果、类型化数据绑定/表达式、关键帧动画、动态模板与集合、现有 Provider 数据快照及失效通知。
- 具名实例参数、editable 数值/颜色/渐变停止点、参数到 Provider、实例临时状态、原生授权动作、实时拖动预览及释放提交。
- 生命周期、权限、参数路径、解析复用与多指拖动所有权审查；SDK、打包及布局协议文档同步。无新增第三方依赖，不开发具体业务插件。

### 构建证据与交付边界

- 提交 8b9adf5 的 Android/Windows/Linux CI 成功。44a0923、dc5bf22、2915855 曾因渐变数组泛型编译错误失败；修正提交 3b59fd9 的三平台 CI 成功（[Build](https://github.com/ymltsh/SylphyMusic/actions/runs/49278898220)）。
- 后续 8100e6b、a3341cb 与本次布局协议清理的构建需查看各自 GitHub Actions，不能沿用前一提交的成功结论。
- 功能及设备验证由维护者负责，[独立验收事项](RELEASE_GATES.md#视觉平台自主验收参考) 提供参考，不新增发布门槛，不运行额外 analyze/test。
- 本轮冻结功能扩张；音频分析、额外合成原语、字体等由真实需求驱动，不作为当前交付前置。未合入主分支、未发布版本。

- 旧插件处理明确为停用并提醒更新：仅在插件系统开启时读取旧注册表展示用 ID/名称，旧脚本、授权和配置不进入新运行时；同 ID 新版安装后隐藏旧提示项。保留旧安装文件，不主动清除；新版仍走全新安装授权流程。待本次 CI 确认。

- 修复播放页更多菜单覆盖时视觉组件因 isCurrent 变更而重置、装饰图片释放显示图标及动态组件模型清空的问题。区分可见性与交互门控，稳定动态图层包装，保留旋转相位与可见图片租约；待 CI、实机验证。

- 顶部无染色模糊改为随垂直位置渐弱至清晰，Impeller 使用原生着色器滤镜，其他后端用分段近似；无新增依赖。待 CI 及实机视觉验收。

- 修复 1.1.19 顶部模糊重复采样条纹，统一回到分段递减原生高斯模糊；补齐歌单、专辑/艺术家及多类滚动详情页面的透明工具栏和滚动内边距。实机效果与性能仍由维护者验收。

- 1.1.21-beta：顶部模糊恢复为 Impeller 连续可变半径滤镜，修正 Flutter 3.47+ OpenGLES 纹理方向和稀疏采样；Windows 恢复默认 Impeller，保留 `--sylphy-skia` 启动回退。参考 Aura Player/Miuix 的独立背景、连续半径和相邻采样合并思路。测试频道独立发布；实际构建状态见本提交 Actions，实机视觉和此前 ANGLE 内存问题尚待确认。

- 1.1.21 正式版：基于已成功构建及发布的 [1.1.21-beta](https://github.com/ymltsh/SylphyMusic/actions/runs/49366605050)，仅将顶部渐进模糊及其回退的 sigma 降低 25%，同步收紧高 DPI 采样上限；其余玻璃材质不变。保留 Flutter 3.50.3 的 Mali GLES 纹理上传兼容性修复和 Windows 默认 Impeller/Skia 启动回退。本次正式构建及实机效果需分别确认。

- 1.1.22：采用维护者选定的顶部模糊参数（8dp、10% 至 100% 渐变、36px 上限、9dp 回退、54 次合并采样上限），保持 Flutter 3.50.3 和 Impeller 渲染策略。上一正式版已发布，本次构建和实机效果需分别确认。
