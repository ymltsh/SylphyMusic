# 声明式布局树

页面可返回 tree，替代旧 text/blocks 的固定顺序，fields/actions 仍为宿主校验的声明。树最多 64 节点、深度 8、每容器 16 子节点、文字合计 8192 字符。row/wrap 自然换行，column 垂直排列，box/card 单子节点；text/icon/divider/spacer/progress 用于展示，button/iconButton、switch/slider 用于交互，field 引用已有表单声明。布局支持间距、内边距、对齐、字号、字重、圆角和主题语义色。暂不支持任意坐标叠放、HTML、脚本样式或外部图片。

按钮 action 必须在 actions 中声明，且每动作/字段仅出现一次；switch 发送布尔 value，slider 在拖动结束发送 0–1 数值，普通按钮无 value。用户点击时验证当前模型；没有隐式动作。button/iconButton 也可指定自身插件的 page 及 presentation:sheet/dialog/page，宿主只打开已声明页面。页面沿用会话、表单验证、主动刷新和错误处理。旧模型保持兼容。

同一布局树用于 V5 画布组件和独立快捷按钮；组件不允许 field，详见 [播放页组件](PLUGIN_PLAYER_COMPONENTS.md)。
