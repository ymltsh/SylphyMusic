# 声明式布局树

页面可返回 tree，替代旧 text/blocks 的固定顺序，fields/actions 仍为宿主校验的声明。树最多 512 节点、深度 24、文字合计 64 Ki 字符。row 为横排（子节点 flex 可指定比例），wrap 自然换行，column 垂直排列，grid 为 1–4 列，stack 在明确高度的局部矩形内叠放（子节点 anchor 为九宫格位置），box/card 单子节点并可指定宽高；text/icon/divider/spacer/progress 用于展示，button/iconButton、switch/slider 用于交互，field 引用已有表单声明。布局支持间距、内边距、对齐、字号、字重、圆角和主题语义色。image 通过自身会话的封存资源显示 PNG/JPEG/WebP，显式宽高 16–640，压缩数据最大 512 KiB、原图最多 4MP/单边4096、解码单帧最大512px，不拉取任意 URL 或执行 SVG/HTML。暂不支持任意全局坐标、HTML、脚本样式或无限层叠。

按钮 action 必须在 actions 中声明，且每动作/字段仅出现一次；switch 发送布尔 value，slider 在拖动结束发送 0–1 数值，普通按钮无 value。用户点击时验证当前模型；没有隐式动作。button/iconButton 也可指定自身插件的 page 及 presentation:sheet/dialog/page，宿主只打开已声明页面。页面沿用会话、表单验证、主动刷新和错误处理。旧模型保持兼容。

同一布局树用于 V5 画布组件和独立快捷按钮；组件不允许 field，详见 [播放页组件](PLUGIN_PLAYER_COMPONENTS.md)。

不再限制每树的图片数量，全局同时解码最多 4 张、同时保留最多 24 张解码图像；超额显示占位，离开组件释放图像，不使用全局图像缓存。普通刷新保留旧界面直至新模型返回，刷新期间暂不执行旧动作。预览快捷图标仅使用静态声明，不运行插件。

## 原生操作

button/iconButton 可用 nativeAction 替代 action/page。支持 `{type:'lan.connections',id?}`（局域网连接/配对）、`{type:'files.pick'}`（选择文件）、`{type:'files.save',id?}`（保存自身封存资源）。仅真实点击当前有效模型触发；没有 guest 调用入口。复用原生管理界面和既有 lan.connect/files.import/files.export 权限，宿主核对会话、资源归属、有效配对代码。插件不能代替用户批准。操作只打开一个原生交互，文件导入仍通过 files.imported 通知，局域网新增 lan.pairing 事件（不含代码）。

NativeAction 另支持 `player.target.select`、`player.target.local`（player.delegate），由真实手势选择/释放当前插件的播放目标；不能选择其他插件，不要求经过额外的插件管理页面。
