# 播放页编辑器（v6）

## 统一组件规则

播放页为全画布。组件是同等的 PlayerElement，按 elements 顺序叠放；无自动裁切相邻组件、不因存在播放控制而删除独立队列组件。拖动、缩放、吸附和属性面板使用共享最小尺寸规则；圆角/黑胶封面为正方形，沉浸封面自由矩形。所有组件支持 X/Y、尺寸、透明度、锁定/隐藏/删除、图层上下移和重置样式。手机与宽屏几何独立；工具栏可选择当前窗口、390×844 竖屏、1100×700 宽屏设计画布。实际宽度超过 850 dp 使用宽屏 frame，其他使用竖屏 frame。样式共享，不按屏幕保存两份。

## 属性与渲染

PlayerProperty 是属性面板、合法值检查与 JSON style 的共同定义，按组件只保存自身支持的属性。通用选择器负责数值、选项、开关、颜色（主题/系统黑白/预设/自定义 ARGB）；共同类型使用一致单位和规则。标题、歌手/专辑、歌词预览共享字号、字重、对齐与颜色，歌词额外行距。歌词预览字号按组件保存，不再读取 ui_mini_lyrics_font_size。播放控制与快捷区共用 PlayerActionRow 自动均分或手动间距（0–64 dp），不足时压缩间距、必要时横向滚动，收藏、队列、快捷区颜色在实际组件生效。播放键填充独立于图标色，可透明；保留宽高和圆角。进度条经典、波浪、分段及粗细；波浪为静态绘制。封面圆角/黑胶/沉浸样式、旋转、渐隐方向与范围保留；切换样式不再重置两个画布的位置。

页面背景纯色、主题渐变、封面模糊均是布局属性，封面模糊由选择的背景直接启用，无第二个全局开关。背景浓度与组件样式都通过草稿保存、撤销、重做及导入导出；不在编辑器中直接写 Appearance。默认纯色避免引入模糊开销；完整歌词页从播放页打开时继承布局背景及首个可见播放控制的播放键填充/圆角。完整歌词自身字号等全局外观、迷你播放器与桌面歌词不纳入播放页自由画布重构。

## 版本与范围

- 布局 JSON v6；每个元素保存 id/type/frame/wideFrame、locked/hidden、按类型校验的 style。严格拒绝 v1–v5，未知或缺少 style 属性也拒绝。播放器布局仅由本机编辑器及其独立文件导入导出管理，不参与设备间快速迁移。
- settings key player_layouts_v6，容器 version 5。旧 key 不读取或迁移；原有模板必须重新编辑。旧记录保留但不加载，不改数据库 schema。
- 预览与实际播放共用 PlayerWidgetRegistry，预览不触发真实播放操作。保留歌词页、快捷操作、睡眠定时、歌词/封面资源、PlaybackCoordinator 与原音源/缓存；不新增任何插件业务。
- 源码需经云 Build 编译，设备视觉、触摸、撤销和不同窗口尺寸由用户验收。

## 代码

lib/core/player_layout.dart + player_layout_properties.dart：布局与属性 schema；player_layout_store.dart：新存储；lib/ui/player_layout/layout_editor.dart / layout_editing.dart：通用面板、草稿及几何；layout_renderer.dart：共享组件渲染；lib/ui/player_action_row.dart：共享按钮组。


## 第三方组件

v6 的 plugin 类型使用 pluginId/componentId 引用及 componentVisual 实例参数；旧版布局不迁移，使用原生默认布局。插件组件与内置组件共用位置、尺寸、锁定、隐藏、图层、透明度、颜色、圆角、字号、字重、对齐和行距。编辑器预览不请求 Provider；声明式视觉组件可由原生渲染器静态预览。插件不可用时保留布局占位，不删除引用。详见 [播放页组件扩展](PLUGIN_PLAYER_COMPONENTS.md)。


## 第三方视觉样式

支持 [播放页视觉样式贡献](PLUGIN_PLAYER_COMPONENTS.md#visual-styles)：封面、背景、进度条、播放控件、装饰及文字（标题、歌手/专辑、音质和歌词预览）。布局使用 visualStyle/backgroundVisualStyle 相关字段保存稳定引用及实例参数；缺失插件时保留引用并回退原生样式。样式插件不接管原生播放交互。预览由宿主绘制，不运行脚本。


独立组件在 `playerComponents` 声明视觉图层，可选用原有 Provider 提供数据快照；原生样式使用 `playerStyles`。两者复用图层渲染及实例参数编辑。布局只保存用户选择的覆盖值，不保存运行时数据、临时状态或脚本。深层 editable 路径不额外限制长度，仍受布局文件 128 KiB 总容量约束。
