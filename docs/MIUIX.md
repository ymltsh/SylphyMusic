# Android Miuix 与共享界面规范

Material 3 是默认与稳定回退路径；Android 支持选择 Miuix。依赖固定 flutter_miuix 1.3.0，以锁文件及实际 Widget 为准。

- 同一 MaterialApp、SylphyShell、导航状态、播放器、SQLite 和播放页布局。主题切换不创建第二个业务实例。
- Appearance 持久化风格；主题桥接与适配组件位于 lib/ui/design_system/，Miuix 控件位于 lib/ui/miuix/。使用包公开 API，不导入 src 内部实现。
- 自定义背景及纯色设置优先；图标、材质、主题偏好独立；播放页布局见 [编辑器](PLAYER_LAYOUT_EDITOR.md)。
- Android 竖屏悬浮导航使用共享页面与回调，局部玻璃表面保留单一底部系统安全区；迷你播放器及列表底部留白避免遮挡，尊重减少动效设置。
- 歌曲、搜索、收藏、历史、队列使用连续密集列表，不给每首歌曲增加独立大卡片。保留 SQL 分页、菜单、长按与播放监听，当前曲目及选中状态使用语义色。紧凑专辑/艺术家网格可复用适配卡片。
- 按需验证手势/三键导航、横屏、键盘、大字体、明暗主题、迷你播放器、滚动末尾及低端设备性能；不新增发布阻断。

具体尺寸和平台门控以当前实现为准，不将各阶段的历史尺寸写成永久规范。[历史阶段方案](https://github.com/ymltsh/SylphyMusic/blob/20d69f390df9c3e77a3397e8bf151676e386ed88/docs/README.md)。
