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


## 视觉平台开发分支（未完成验收）

- 新版 API 0.2.0 / ZIP 包，旧安装记录及布局不迁移；原生布局回退默认，旧商店插件待维护者移植。
- v6 自由布局支持独立静态视觉组件、实例参数、包内位图及通用矢量路径；不实现具体业务插件。共享文字样式、基础文字节点和歌曲元数据绑定已加入开发分支；更广泛的数据绑定与属性动画仍待实现。
- 以上为源码状态，当前分支的云编译及设备验证尚未确认。
- 独立及样式视觉模型已支持嵌套图层组、锚点和缩放；提交 6f8c3a3 的三平台 Build 通过。本轮新增共享位图租约与并发包读取，待新的 CI 确认。
- 本轮文字样式目标与原生歌词预览、元数据组件共享样式应用，待新的 CI 确认。

- 实时视觉属性绑定已加入开发分支：类型化 JSON 表达式、播放目标/节点尺寸来源、条件显示及圆环进度；待本次 CI 验证。文字提交的 Windows/Linux 构建通过，Android Maven 429，非 Dart 编译错误。
- 属性关键帧动画已接入节点原生时钟，支持多轨、曲线、单次/循环/往返与播放/可见触发；待 CI 验证。
- 视觉重复模板按展开后实际成本计入既有预算；独立组件支持实例临时状态、点击表达式及原有授权原生动作。待本轮 CI 确认。
- 复用现有 NativeAction broker 和 player.control 权限提供真实点击播放/暂停/切歌；不新增 guest 入口。图层点击区域跟随变换；待 CI 确认。
- 视觉点击、长按、轴向拖动释放共用手势值与原生动作；增加当前播放目标 seek/volume，待 CI 确认。
- 共享文字新增字重、斜体、装饰线、渐变填充与描边；独立文字和原生元数据/歌词预览复用文字绘制辅助层。待 CI 确认。
- 独立视觉组件复用现有 Provider/失效通知提供类型化数据快照及集合模板；静态组件保持无 Provider。待 CI 验证。
- 具名实例参数复用 PluginConfigField，支持布尔/整数/文本/枚举及表达式绑定；渐变颜色沿用现有 editable 色值编辑器。待 CI 验证。
- 独立视觉组件新增实时拖动预览绑定，保留释放时单次提交，目标/曲目变化取消；修复空闲页面 Provider 帧尾请求调度。待 CI 验证。
- 生命周期审计第一批：可见数据组件订阅、按所属声明校验失效、远程曲目身份、具名参数到 Provider、弱引用解析复用、非当前路由/会话位图释放。待 CI 验证，实机性能仍由维护者验收。

- 8b9adf5 三平台构建通过；44a0923 参数提交的 CI 报渐变数组 List<dynamic>/Iterable<Object> 类型错误，已显式转换元素类型，等待修复后构建。
- 契约收敛：Provider SDK 请求/结果、切歌刷新实际权限校验、嵌套 editable 路径检查与覆盖回退；取消具名参数独立字段数量上限，沿用既有容量边界。待 CI 确认。
