# 插件 UI contribution（实验 API 0.1.0）

平台建设范围：通用界面能力，不实现具体网络插件或音源切换。不修改原生播放器、媒体代理或数据表。插件系统默认关闭，关闭或单独停用时隐藏相应插件工具入口。原生设置目录仍可独立使用。

## 清单贡献

manifest.ui 为可选对象。pages 为页面 ID 到标题的映射；shortcuts 为已声明 manifest.commands 中的命令 ID 列表。安装与更新确认页展示贡献名称。页面与快捷操作集中在「设置 → 插件工具」，插件管理页也提供入口。只显示实际运行中的插件，标题由宿主加上所属插件名称，不允许覆盖原生设置项。现有不含 ui 的包保持兼容。

    "commands": {"demo.about":"关于"},
    "ui": {
      "pages": {"greeting":"问候工具"},
      "shortcuts": ["demo.about"]
    }

每个页面必须在脚本入口同步注册 provider("ui.page." + pageId, handler)，否则启动失败。快捷操作使用已声明的 command，无需再注册。用户点击才执行，不自动运行贡献页面。

## 动态页面

    sylphy.provider("ui.page.greeting", ({event, action, values}) => {
      const name = event === "action" ? values.name : "Sylphy";
      return {
        text: [event === "action" ? "你好，" + name : "填写名称"],
        fields: [{key:"name",label:"名称",type:"text",default:name}],
        actions: {greet:"问候"}
      };
    });

Provider 收到 open 或 action 事件。open 的 values 是空对象；action 包含当前页面声明的 action ID 与完整表单值。返回完整页面模型，宿主更新界面。text 为纯文本数组（最多 32 条，单条 4096、合计 16384 字符）；fields 复用 text/boolean/integer/select 配置 schema；actions 是 ID 到按钮标题映射。所有结果和输入由宿主验证。表单是页面临时状态，不自动持久化，不自动写入用户配置；插件若获 storage.readwrite 权限可自行决定保存。点击操作前校验输入，操作期间禁用重复提交；失败不自动重放动作，用户可重新打开页面。每次结果替换表单，插件可自行将提交值作为新的默认值。

页面绑定不可复用的运行会话身份。关闭、停用、更新或重启插件后旧页面失效，异步过期结果不能用于新会话。页面调用沿用宿主权限、邮箱和预算；界面贡献不会授予额外业务能力。宿主不执行返回的 HTML、Dart、原生 Widget 或任意链接，不隐式执行操作。插件已提交的宿主/外部操作仍遵循原有取消语义。

## 通用预制组件

动态页面可选 `blocks` 数组，由宿主统一渲染并继承 Material 主题；无需额外权限。已有 text、fields、actions 继续有效。渲染顺序：text → blocks（按声明顺序）→ fields → actions。

| type | 字段 | 用途 |
|---|---|---|
| section | label | 分组标题 |
| status | label, value, tone? | 带语义状态的键值行 |
| keyValue | label, value | 普通信息行 |
| notice | value, tone? | 信息、成功、警告、错误提示 |
| progress | label, progress | 0–1 的进度 |
| divider | 无 | 分隔线 |

`tone` 可为 neutral（默认）、success、warning、error。每页最多 24 个组件；label 最长 100 字符，value 最长 1024，组件文字合计最多 8192。未知组件或字段、非法进度均拒绝。组件只是插件返回的数据快照，不执行代码、链接或动作，不触发轮询；用户点击已有 action 后返回完整新模型以更新状态。配置、音源设置和动态页共享宿主表单控件；音源主备模式共享状态行渲染，但真实路由状态仍由宿主决定。

    return {
      blocks: [
        {type:"section", label:"连接状态"},
        {type:"status", label:"当前使用", value:"主地址", tone:"success"},
        {type:"notice", value:"原地址作为备用"},
        {type:"progress", label:"同步进度", progress:0.5},
        {type:"divider"}
      ],
      fields: [{key:"address",label:"地址",type:"text",default:""}],
      actions: {save:"保存"}
    };

普通文本字段不是凭据授权入口；原生音源切换仍使用 [音源界面](PLUGIN_SOURCE_UI.md) 中的安全授权模式。

## 开放性与范围

当前先提供简单跨平台原生渲染协议，不把它作为永久唯一界面能力。以后可独立增加更自由的页面渲染后端（例如专属 WebView）及更多通用贡献位置，不要求重写现有 SDK 或让第三方依赖私有 Flutter 类型。此轮不实现 HTML/WebView、任意页面注入、播放页按钮、复杂布局或后台刷新。

示例 [ui-demo.sylphyplugin](../examples/plugins/ui-demo.sylphyplugin) 无额外权限、无网络行为。TypeScript 类型见 [sylphy.d.ts](../examples/plugins/sylphy.d.ts)。#426 的三平台语法错误已修正；以本轮新 Build 作为编译证据，未执行额外功能/设备验证。


## 播放页组件贡献

新增独立 playerComponents 清单及 player.components 权限，用户在统一 v5 编辑器主动添加第三方组件。当前支持文本组件、手动刷新与可选歌曲切换刷新，详见 [播放页组件扩展](PLUGIN_PLAYER_COMPONENTS.md)。不提供任意原生 Widget 或 WebView。


v1.0.97 新增通用 [音源界面及实例配置](PLUGIN_SOURCE_UI.md)：在原生音源编辑页提供宿主渲染的表单、操作、逐地址授权及路由状态，第三方 Provider 可从普通添加入口创建独立配置的来源。


### 宿主菜单贡献

`ui.playerActions` / `ui.trackActions` 为已声明命令 ID 的数组。需要 `ui.contribute`，歌曲菜单另外需要 `library.read`。宿主播放快捷操作区的插件菜单及曲库/搜索/歌单歌曲菜单会展示带插件名称的入口。命令接收 `{location, track?}`，其中 track 仅在获得 `library.read` 且有歌曲上下文时提供；原有工具命令仍接收 null。菜单项执行时重新校验插件、版本、会话与权限。宿主不再按固定数量截断已启用的菜单贡献。


### 主动刷新

`ui.invalidate({kind:'page'|'component',id})` 通知宿主重新读取本插件已声明且可用的界面贡献。不直接注入 UI 或修改其他插件；无额外权限（组件仍需原有权限）。每会话 500ms 合并，同一界面的重复通知去重，停止会话取消待处理通知。仅可见界面消费：页面重新执行原有 open Provider，组件执行 refresh；后台页面不发起调用，恢复可见后处理待刷新状态。表单存在用户输入时延后自动刷新，用户可确认放弃输入后刷新，或提交原有操作。通知不保证立即渲染，也不用于高频动画。


### 用户交互

`ui.prompt({title,message?,fields?})` 需要 `ui.prompt` 权限，立即返回请求 id，不阻塞插件事件队列，不自动弹窗。用户在插件工具中打开请求，可确认、取消、填写或选择声明式字段。`ui.prompt.result` 为定向尽力事件，返回 `{id,status,values?}`；status 为 accepted、dismissed、cancelled、expired。`ui.prompt.cancel({id})` 只取消本会话请求。每会话最多一条、全局 16 条，5 分钟过期，停用时移除且不向已停止插件发事件。宿主始终显示插件名称；插件不能伪造系统权限确认。无字段请求可用作通知或确认。此接口不是系统通知或后台弹窗。


`ui.homeActions` 和 `ui.playlistActions` 使用同一已声明命令 ID 列表，分别在首页及歌单菜单展示，需 `ui.contribute`，歌单额外需 `playlists.read`。命令上下文为 `{location:'home.actions'}` 或 `{location:'playlist.context',playlistId}`；不自动附带整份歌单数据。菜单令牌绑定当次运行实例，重启后的旧菜单无效。

只有交互权限而无页面/快捷操作声明的插件，也可以从插件工具处理请求。界面文案规范见 [界面文案](PLUGIN_UI.md#ui-copy)。

新增可嵌套的 [声明式布局树](PLUGIN_UI.md#ui-tree)，兼容旧页面协议。

## 首页卡片与导航

在 `ui.pages` 声明页面后，`ui.homePages` 与 `ui.navigationPages` 可分别列出页面 ID（需 ui.contribute）。首页卡片直接复用动态页面渲染、表单、UI Tree、刷新、NativeAction 与打开完整页面；导航菜单打开同一页面，横屏无标题栏时首页也提供入口。没有新 UI 协议，不新增强制导航 Tab。停用、授权撤销或会话变化隐藏贡献。宿主控制外层卡片，插件定义内容。

<a id="ui-tree"></a>

## 声明式布局树

页面可返回 tree，替代旧 text/blocks 的固定顺序，fields/actions 仍为宿主校验的声明。树最多 512 节点、深度 24、文字合计 64 Ki 字符。row 为横排（子节点 flex 可指定比例），wrap 自然换行，column 垂直排列，grid 为 1–4 列，stack 在明确高度的局部矩形内叠放（子节点 anchor 为九宫格位置），box/card 单子节点并可指定宽高；text/icon/divider/spacer/progress 用于展示，button/iconButton、switch/slider 用于交互，field 引用已有表单声明。布局支持间距、内边距、对齐、字号、字重、圆角和主题语义色。image 通过自身会话的封存资源显示 PNG/JPEG/WebP，显式宽高 16–640，压缩数据最大 512 KiB、原图最多 4MP/单边4096、解码单帧最大512px，不拉取任意 URL 或执行 HTML。暂不支持任意全局坐标、HTML、脚本样式或无限层叠。

按钮 action 必须在 actions 中声明，且每动作/字段仅出现一次；switch 发送布尔 value，slider 在拖动结束发送 0–1 数值，普通按钮无 value。用户点击时验证当前模型；没有隐式动作。button/iconButton 也可指定自身插件的 page 及 presentation:sheet/dialog/page，宿主只打开已声明页面。页面沿用会话、表单验证、主动刷新和错误处理。旧模型保持兼容。

同一布局树用于 V5 画布组件和独立快捷按钮；组件不允许 field，详见 [播放页组件](PLUGIN_PLAYER_COMPONENTS.md)。

不再限制每树的图片数量，全局同时解码最多 4 张，共享 64 MiB 活跃像素内存预算；超额显示占位，离开组件释放图像。包内静态位图按会话、路径及分辨率共享租约，封存资源不跨实例缓存。普通刷新保留旧界面直至新模型返回，刷新期间暂不执行旧动作。预览快捷图标仅使用静态声明，不运行插件。

### 原生操作

button/iconButton 可用 nativeAction 替代 action/page。支持 `{type:'files.pick'}`（选择文件）、`{type:'files.save',id?}`（保存自身封存资源）及原生播放目标操作。仅真实点击当前有效模型触发；没有 guest 调用入口。宿主核对会话、权限与资源归属，文件导入通过 files.imported 通知。设备发现、配对和连接页面由插件使用布局树自行实现。

NativeAction 另支持 `player.target.select`、`player.target.local`（player.delegate），由真实手势选择/释放当前插件的播放目标；不能选择其他插件，不要求经过额外的插件管理页面。

<a id="ui-copy"></a>

## 插件相关界面文案

面向使用者，而不是面向插件开发者。菜单使用操作名称（导入文件、保存文件、连接、断开）；状态仅在有必要时显示（已启用、未连接、等待确认等）。不为普通操作堆叠权限、宿主、会话、Provider、资源句柄、封存等实现术语。没有额外信息时不增加副标题。权限界面仍须明确告知插件能读取或修改哪些数据、可访问哪些网站，以及安全操作的实际后果；配对时必须核对完整代码，不弱化安全确认。技术详情归开发文档或诊断页。错误信息尽量说明可采取的动作，不显示底层异常或秘密。

遵循 [插件平台设计哲学](PLUGIN_DESIGN_PRINCIPLES.md)。平台提供交互能力，插件负责具体业务内容和策略。

原生动作另支持 `player.play`、`player.pause`、`player.toggle`、`player.next`、`player.previous`，复用 `player.control` 权限及当前播放目标路由。可由 UI Tree 的 button/iconButton 或独立视觉组件真实点击调用；无新增 JS 入口。播放命令不占用文件对话框互斥锁。

`player.seek`、`player.volume` 支持 `value` 归一化数值 0–1，复用 `player.control`；分别映射当前目标时长、0–100 音量。未知时长时 seek 不执行并提示操作失败。独立视觉组件可在真实手势中计算该值。
