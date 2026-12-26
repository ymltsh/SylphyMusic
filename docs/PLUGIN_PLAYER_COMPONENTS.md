# 第三方播放页组件（实验 API 0.2.0）

建立在播放页 v6 统一组件属性和画布基础上。核心只提供通用声明、生命周期、内容协议及渲染，不开发具体业务插件。插件默认关闭。

## 清单与注册

在 manifest 中声明：

    "permissions": ["player.components"],
    "playerComponents": {
      "greeting": {"label":"示例文本","refreshOnTrackChange":false}
    }

每个插件组件清单不设固定数量上限声明，ID 为 1–64 字符（字母数字、点、下划线、连字符），label 为 1–80 字符。需要 player.components 独立权限；refreshOnTrackChange 默认 false，为 true 时还必须声明并获得 player.read。动态组件同步注册对应 Provider，否则插件启动失败；静态视觉组件不要求 Provider。

    sylphy.provider("player.component.greeting", ({instanceId,event}) => {
      return event === "refresh" ? "Hello again" : "Hello, Sylphy";
    });

instanceId 是该布局元素 ID；event 为 open、refresh 或 trackChanged。普通动态组件结果为非空纯文本（最多 4096 个 Dart 字符单位）、下述 UI Tree 或 null；声明视觉数据契约的组件则返回文末的类型化快照。不包含自动传入的歌曲信息、播放进度、文件路径或凭据；需要播放信息时另外申请 player.read，使用 player.state 等公共 API。没有任意 HTML/Widget/JS 渲染；图片与交互使用现有 UI Tree 或声明式视觉协议。文本不会执行代码或自动打开链接。

## 用户使用

安装时展示组件及权限，手动启用插件，在播放页编辑器的添加列表中选择组件。统一控制竖屏/宽屏位置、尺寸、图层、锁定、隐藏、颜色、透明度、圆角裁切、字号、字重、对齐及行距。动态组件在编辑与预览模式显示静态组件名，不执行 Provider；静态视觉组件直接预览。支持同一组件多个实例，仍受布局最多 33 个元素限制。

布局 v6 使用 type: "plugin"、pluginId/componentId 及可选 componentVisual 字段；旧模板不迁移，启用新版默认布局。布局只保存标识、宿主样式及用户选择的实例参数，不包含脚本、凭据、插件全局配置或运行结果。缺失、停用、卸载或关闭插件系统时显示不可用占位，仍可编辑或删除；不会覆盖原生布局。导入模板不会安装、启用或额外授权插件，但已启用且拥有相应权限的匹配组件可在实际显示时运行。授权并启用同 ID 的新版本或重新安装后，稳定 ID 引用恢复；安装确认页说明该行为，不把旧组件结果当作新版本内容。

## 运行及资源边界

组件实际进入播放页、用户点击刷新、获准的切歌刷新或运行会话/配置变化时请求文本。不在 build 内调用 guest，不随高频进度采样调用，不启动轮询或独立后台服务。页面路由不再 current、元素隐藏/移除或新请求替换旧请求时使旧结果失效；返回播放页重新请求。每次请求绑定实例代次、会话和组件声明，排队开始前检查有效性。沿用每插件有界串行邮箱，执行最多 2 秒、包括排队在内的 UI 等待最多 4 秒；队列过期不启动，执行超时沿用现有故障停用规则。已开始的操作仍遵守原有取消边界，不自动重放。失败、忙碌或空返回显示可手动刷新的占位。

全局关闭不请求内容、不加载 JS 动态库、不新增业务查询；已有组件的静态占位不需要插件运行。此轮不接入更自由的复杂页面渲染或具体插件业务，不改变音源、播放引擎、缓存和数据库表。

旧版示例安装包留待维护者移植，不作为 API 0.2.0 可安装示例。SDK：[sylphy.d.ts](../examples/plugins/sylphy.d.ts)。编译结果见对应提交的 GitHub Actions；未执行额外测试和设备验收。

## 可交互组件与独立快捷按钮

Provider 可继续返回文本，或返回 [声明式布局树](PLUGIN_UI.md#ui-tree) 的 `{tree,actions?}`；画布不承载表单字段，使用 button/iconButton/switch/slider，或打开本插件页面、面板、弹窗。普通 UI Tree 组件的点击动作使 Provider 收到 event:'action'、action、可选 value 与 instanceId；必须返回新的模型。只允许上次有效模型已声明的动作，不执行任意命令。布局仍保存原有 pluginId/componentId、用户位置及样式。

组件清单可选 `quickIcon`（宿主图标名，另需 ui.contribute），请求在原有快捷操作区展示独立图标。`canvas` 默认为 true；设为 false 且声明 quickIcon 可仅提供快捷入口，不进入画布添加列表，已有画布实例在非编辑模式隐藏。继续复用同一 Provider 和 UI Tree。Provider 收到 surface:'shortcut'，必须返回单个 iconButton（可含动态图标、selected、enabled、action 或 page）；普通画布实例没有 surface 字段，仍可返回丰富布局。默认自动展示前两个快捷入口；用户可通过播放页更多菜单中的“播放页快捷操作”关闭自动模式、选择最多四个、调整顺序或全部隐藏。偏好保存稳定插件/组件 ID，不包含运行句柄。其他组件仍可由用户在布局编辑器添加。无额外专用业务机制。

<a id="visual-styles"></a>

## 播放页视觉样式贡献（实验 API 0.2.0）

API 0.2.0 清单可声明 playerStyles。
这是一套静态声明而非逐帧 Provider。需要独立 player.styles 权限，用户在 v6
编辑器中选择。未选择、撤权、停用、卸载或目标不匹配时，原生样式保留并回退。
模板仅保存插件/样式稳定 ID、效果浓度及动画速度；不会安装插件或授予权限。
布局实例保存稳定引用与可编辑参数覆盖。

示例清单片段：

```json
{
  "permissions": ["player.styles"],
  "playerStyles": {
    "disc": {
      "label": "透明唱片", "target": "cover",
      "layers": [
        {"kind":"ellipse","colors":[2155905023,4282664004],"radial":true},
        {"kind":"ring","x":0.05,"y":0.05,"width":0.9,"height":0.9,"colors":[4294967295],"stroke":0.006},
        {"kind":"artwork","x":0.19,"y":0.19,"width":0.62,"height":0.62,"circular":true,"motion":"rotate","period":18}
      ]
    },
    "track": {
      "label":"分段进度","target":"progress",
      "options":{"track":"segmented","segmentLength":5,"segmentGap":3,"activeColor":"primary","thumbRadius":5}
    }
  }
}
```

目标 cover/background/decoration 与独立视觉组件共用图层协议：kind rect/ellipse/ring/artwork/image/path/group/text；
坐标 x/y/width/height 为 0–1，图层不得超出画布。colors 为 ARGB 整数或主题语义色
primary/secondary/surface/onSurface/primaryContainer/secondaryContainer/onPrimary/transparent。
渐变由 2–8 个颜色定义，radial 选择径向渐变；angle 为线性渐变角度（度）。
radius 为短边比例 0–0.5；stroke 为短边比例 0.001–0.5；opacity 0–1；
artwork 使用宿主当前曲目封面，可 circular 裁切，cover 必须包含至少一层。
motion none/rotate/pulse，period 1–120 秒；用户可调速度 0.25–4 倍；
预览、系统减少动画、暂停或不可见时不持续动画。图层树的活动节点和路径预算见下文。
不读取任意图片 URL 或外部纹理；使用包内位图及原生绘制原语。

progress 通过原生 Slider 参数扩展：track classic/wave/segmented/one/hyper，
activeColor/inactiveColor/thumbColor，thickness 1–12、thumbRadius 0–12、
amplitude 0–8、wavelength 12–64、segmentLength 2–48、segmentGap 1–24（dp）。
controls 通过原生按钮参数扩展：fill/foreground、radius 0–64 dp、
iconScale 0.3–0.8、icons rounded/outlined/sharp。两类不接受绘制图层，
保留原生定位、语义、拖动、操作和点击目标。不提供任意图标路径、音频频谱或逐帧脚本。

样式仅为视觉数据，不自动切换布局，不需要额外 Provider 注册。插件脚本仍遵循原有
包和会话规则。样式参数可通过原生编辑器调整通用浓度/速度及现有组件属性，
本版提供声明式参数绑定，不提供任意插件自定义属性面板或皮肤整套一键应用。


### 用户可调参数

样式可声明 `editable: {"layers.0.colors.0":"唱片颜色","layers.2.period":"旋转周期"}`。
绑定必须指向实际存在的颜色或数值；层下标从 0 开始。图层数值支持 opacity/radius/stroke/angle/rotation/period；colors.N 绑定颜色；控件 options 支持已声明数值/颜色。宿主复用属性面板，颜色提供主题语义色或 ARGB 输入，数值采用原字段边界。参数保存在布局实例内，更新后不兼容的旧值自动忽略；恢复默认只清理实例覆盖值。rotation 是图层静态角度（度），与 angle 渐变方向独立。

视觉样式作用于播放页与布局预览；完整歌词页、迷你播放器、系统通知仍使用原生外观。


## 独立静态视觉组件（v6 布局）

`playerComponents.<id>.visual` 声明 `layers` 和可选 `editable`，复用上文视觉图层及参数绑定。该组件需要 `player.components` 授权，不注册 Provider，不声明 `quickIcon` 或切歌刷新。宿主直接绑定当前封面和播放状态，不向脚本新增数据访问权限。独立元素由用户在添加列表选择，预览直接绘制，实例保存浓度、动画速度及参数覆盖；缺失插件保留占位。原生封面样式仍由 `playerStyles` 负责。此轮布局升级至 v6，不迁移旧布局。

例：`{"label":"视觉示例","visual":{"layers":[{"kind":"artwork","circular":true,"motion":"rotate","period":22}],"editable":{"layers.0.period":"周期"}}}`。该声明是通用契约示例，不提供具体主题插件。


### 包内位图与矢量路径（API 0.2.0）

`kind: image` 引用 `asset: assets/...`，支持 PNG/JPEG/WebP 与 `fit: contain/cover/fill`，使用同一图层坐标、裁切、透明度和动画。资源必须在批准的 ZIP 包中；不访问外部路径或网络，不执行脚本。独立组件与原生视觉样式使用同一渲染器。

`kind: path` 的 `path` 为指令数组，例如 `[["M",0,0.5],["Q",0.5,0,1,0.5],["L",1,1],["Z"]]`，支持 M/L/Q/C/A/Z，坐标相对图层宽高。`pathPaint` 取 fill/stroke/both；`strokeColor` 可选，`stroke` 为相对短边宽度。填充复用纯色和渐变。每个实时样式路径段合计暂以 4096 为绘制预算。


### 图层组合

`kind: group` 包含 `children` 数组；子节点坐标相对组尺寸，继承父组变换。所有节点可指定 `anchorX`/`anchorY`（0–1，默认中心）、`scaleX`/`scaleY`（默认 1）、静态旋转及已有动画。组可圆形或圆角裁切，根组件仍裁切画布。组不重复应用全局效果浓度。参数绑定路径可嵌套，例如 `layers.0.children.1.period`，并支持锚点、缩放及路径描边色。活动样式暂以 128 个节点、深度 16、合计 4096 路径段保护实际绘制成本。允许多层封面；cover 样式仍需至少一个封面节点。`A` 路径指令为 `["A",rx,ry,rotation,largeArc,clockwise,x,y]`，半径与坐标归一化，两个方向参数使用 0/1。


### 共享文字视觉（API 0.2.0）

`playerStyles` 的 `target: text` 适用于播放页标题、歌手/专辑、音质文字及歌词预览。`options` 支持 `color`、`opacity`、`fontSize`、`lineHeight`、`letterSpacing`、`wordSpacing`、`shadowColor`、`shadowBlur`、`shadowOffsetX/Y`。歌词 active/past/future 状态可覆盖同名属性，例如 `activeShadowBlur`、`pastOpacity`、`futureColor`；未指定时使用通用属性或原生默认。`transitionMs` 设置歌词状态过渡时间（0–2000 ms），尊重系统减少动画设置。歌词时序、行定位及点击仍由宿主控制。通过 `editable: {"options.activeShadowBlur":"高亮光晕"}` 暴露声明的数值与颜色。

独立图层 `kind: text` 选择静态 `text` 或 `bind: track.title/track.artist/track.album`，二者互斥；支持 `textAlign`、`maxLines` 和 `textStyle`（共用上述普通文字属性，不含状态前缀及 transitionMs）。属性绑定例如 `layers.0.textStyle.color`。绑定由宿主绘制，未向 JS 扩大播放器数据授权。完整歌词页、逐字歌词、文字渐变与描边尚不在本轮接入范围。


### 实时属性绑定

图层 `bindings` 将数值表达式绑定到 opacity、rotation、scaleX/Y、translateX/Y（相对本图层宽高）、圆环 progress（0–1），或将布尔表达式绑定到 visible。静态同名属性是缺失值/无效运算的回退值；结果按属性边界裁剪。`visible` 缺失回退显示。例：`{"kind":"ring","bindings":{"progress":{"bind":"playback.progress"}}}`；`{"rotation":{"op":"add","args":[15,{"op":"mul","args":[25,{"bind":"playback.progress"}]}]}}` 可作为 bindings。绑定由原生当前播放目标提供，不新增 JS 权限或轮询。数值源 playback.progress/positionMs/durationMs/speed/volume、layout.width/height（节点 dp）；布尔源 playback.playing/hasDuration。未知时长的进度与时长为缺失，文字节点可绑定 playback.positionText/durationText（未知时长显示 —）。

表达式为 JSON AST：数值/布尔常量、`{bind:source}`、`{op,args}`。支持 add/sub/mul/div/mod/min/max、abs/neg、clamp(value,min,max)、lerp(from,to,t)、lt/lte/gt/gte/eq、and/or/not、if(condition,yes,no)。安装时校验类型与元数；不执行任意字符串或 guest。缺失值、零除、非有限值回退；条件和布尔短路。深度 16、每样式合计 4096 表达式节点暂作实时计算预算。仅依赖播放数据的活动图层订阅播放目标，静态内容保持，预览与非当前路由不持续订阅。


### 属性关键帧动画

节点可声明 `animation: {durationMs,curve?,repeat?,trigger?,tracks}`。durationMs 为 16–120000 毫秒；curve linear/easeIn/easeOut/easeInOut；repeat once（默认）/loop/pingPong；trigger playing（默认）/visible。tracks 的键为 opacity、rotation、scaleX/Y、translateX/Y 或圆环 progress，值为至少两个 `{at,value}`，at 严格递增，从 0 到 1，value 服从对应属性边界。例：`{"durationMs":22000,"repeat":"loop","tracks":{"rotation":[{"at":0,"value":0},{"at":1,"value":360}]}}`。所有轨道共用本节点的原生时钟、逐段缓动和用户速度；pingPong 的 durationMs 为单程时间。暂停保留相位、恢复继续；once 在实例本次声明生命周期仅执行一次。减少动画、预览和非当前路由使用静态/绑定属性，不启动持续动画。禁止同一属性同时数据绑定与关键帧，且 animation 与旧 motion 预设互斥；其他属性可继续绑定。每轨至多 256 帧、每样式合计 4096 帧是当前计算预算。组子节点继承变换，可独立设置动画时钟。


### 重复模板、实例状态与点击

`group.repeat: {count,limit}` 的 count 为数值表达式，向下取整并限制在 0–limit（缺失为 0）；limit 是声明的最大活动副本数。子节点可以读取最近重复组的 `repeat.index`（从 0 起）、`repeat.count`、`repeat.fraction`（0–1，单项为 0），并用已有位移等属性排列。重复组自身读取外层上下文，嵌套组覆盖索引上下文。最大展开后仍共用原 128 活动节点、4096 路径段、表达式及关键帧预算，不按静态模板数量绕开预算。

独立组件 `visual.state` 声明数值或布尔初值，例如 `{"expanded":false}`，表达式读取 `state.expanded`。每个挂载实例独立；离开/移除、声明初值变化或会话变化重置，不写入插件存储或布局。`onTap: {label,set,value}` 在真实点击时计算 value 并更新已声明状态，例如 `{"label":"切换","set":"expanded","value":{"op":"not","args":[{"bind":"state.expanded"}]}}`。也可用 `{label,nativeAction}` 复用原有原生动作及权限；必须在安装清单申请动作所需权限。预览、隐藏、非当前路由或失效会话不能执行。原生组件样式不可拦截点击；无动作叶子不捕获指针。当前不提供逐帧 JS、通用集合 Provider、拖动手势或持久实例状态。

原生点击动作示例 `{"label":"播放或暂停","nativeAction":{"type":"player.toggle"}}`，另需 `player.control`。play/pause/next/previous 同样由现有当前播放目标执行，既支持本机也支持远程播放；原生视觉样式不可使用这些动作。点击区域随图层的空间变换和动画移动。实例临时状态随组件卸载重置，路由覆盖但仍挂载时保持状态。


### 手势坐标与数值动作

独立图层的 `onTap`、`onLongPress`、`onDrag` 共用 `{label,set,value}` 或 `{label,nativeAction}`；`onDrag` 可设 `dragAxis: horizontal/vertical`（默认 horizontal）。手势表达式额外可用 `gesture.x/y`（相对变换后的图层本地坐标 0–1，边缘裁剪）。长按在识别成功时触发，拖动仅在释放时提交一次，取消不提交；无障碍点击及长按使用中心坐标。原生 seek/volume 可声明固定 `nativeAction.value`，或声明 `{label,nativeAction:{type:'player.seek'},value:{bind:'gesture.x'}}` 在手势时计算；结果裁剪至 0–1，未知值不执行。会话和权限在操作时再次核验。不提供持续远程拖动命令或逐帧 JS，实时拖动反馈见下文；暂不支持无障碍增减操作。


### 文字绘制扩展

共享文字属性新增 fontWeight（100–900，取最近的百位字重）、italic（布尔）、decoration（none/underline/lineThrough/overline）、decorationColor、decorationThickness（0.1–5 倍）、gradientColors（2–8 个颜色）、gradientAngle（度）、outlineColor、outlineWidth（0–8 dp，默认 0）。歌词 active/past/future 可覆盖上述属性，独立文字与标题/歌手/专辑/音质继续共享。渐变按文字布局框着色，阴影和描边分别绘制，不改变歌词测量、原有语义或点击。渐变与描边按当前状态切换，不承诺跨状态插值；外层布局裁切仍有效。数值及单色可沿用 editable；具名布尔/枚举和逐个渐变色编辑见下文。


### 自定义数据快照与集合

独立视觉组件可声明 `visual.data: {fields,collections}`，字段类型为 number/boolean/string，集合为具名字段结构。例如 `{"fields":{"title":"string"},"collections":{"items":{"label":"string","value":"number"}}}`。非空数据契约复用既有 `player.component.<id>` Provider，返回 `{title:"...",items:[{label:"...",value:0.5}]}`；请求沿用实例 ID、open/refresh/trackChanged 事件并标记 `surface: visual`。同一 `ui.invalidate` component 通知触发刷新；无定时轮询，预览、非当前路由或失效会话不请求。切歌自动刷新仍须声明 refreshOnTrackChange 和 player.read。纯静态组件不需要 Provider。

数值/布尔表达式绑定 `data.<field>`，文字节点绑定字符串字段。重复组可用 `repeat:{source:"data.items",limit:16}` 替代 count，子节点读取 `repeat.item.<field>`，保留索引/数量/比例上下文。缺失值回退，空集合不展开，超出 limit 的集合只展示前 limit 项。最大展开工作量仍计入原有绘制预算。数据快照严格校验，未知字段或类型错误拒绝，统一快照预算 256 KiB（包含键、容器、空记录及值的估算开销），不再分别限制字段、集合或集合记录数量；活动图层仍受展开预算保护，单字符串长度仍受文字绘制限制；无脚本、资源句柄或任意对象访问。普通刷新失败保留最后有效快照，离开或换会话清空。


### 具名实例参数与渐变颜色编辑

图层型样式或独立组件的 `parameters` 复用 PluginConfigField 字段数组（boolean/integer/text/select），例如 `[{"key":"enabled","label":"显示","type":"boolean","default":true}]`。独立组件在 visual 内声明。数值与布尔表达式读取 `params.<key>`；文本节点可读取 text/select 参数；枚举可在数值表达式中使用 `params.<key>.index`（选项声明顺序的零基索引）。参数值按实例保存、导入导出，并用声明校验，失效值回退默认；不写入 JS 配置或实例临时状态。原有 editable 数值滑块和单色选择不变；渐变的单个颜色可通过 `options.gradientColors.0`、`options.activeGradientColors.1` 或 `layers.0.textStyle.gradientColors.0` 编辑。具名参数现阶段不提供小数滑块或自由颜色数组。数据型组件 Provider 请求附带经过声明校验的 `parameters`（具名参数的有效值，未设置用默认值）；改变参数会刷新数据快照，不向 Provider 传递图层内部 editable 路径。


### 实时拖动反馈

独立组件在轴向拖动识别成功后提供实例内临时 `interaction.dragging`、`interaction.x/y`（0–1）、`interaction.value`（有限数值动作计算结果）。`interaction.progress` 与 `interaction.volume`（均为 0–1）在对应 seek/volume 拖动时返回预览值，其他时候回退当前播放目标数据；未知时长的进度缺失。原 `playback.*` 不修改。图层可绑定 `interaction.progress` 显示即时反馈。手势释放前不发送播放命令、不写入持久参数；取消、组件移除、目标或曲目改变及会话失效不提交。仅单一活动拖动拥有实例预览；预览数据不反馈到同一手势表达式。Provider 帧尾调度主动唤醒空闲页面，仍不轮询。

### 生命周期与解析复用

仅可见且非预览的数据型组件订阅失效通知；无关插件的组件变动不重新请求本组件。曲目变化按实际 TrackRef 判断（含远程曲目）。同一声明与布局覆盖值复用解析结果，弱引用缓存随布局映射释放。原生样式及静态组件不启动数据 Provider。页面被不透明路由遮挡或会话撤销时释放图片租约，恢复可见再按需获取；菜单等非不透明弹层不视为离开页面。

### 契约收敛

切歌刷新要求当前会话实际拥有 player.read（仅清单声明不够）；普通 open/refresh 不扩大该权限。SDK 的组件 Provider 请求区分 surface: visual 与普通/快捷 UI，返回值按实际声明的类型由宿主校验。实例参数沿用包、注册表及布局容量边界，不另设字段数量上限。无效的嵌套 editable 路径在清单解析时拒绝；若导入或旧覆盖与当前声明不一致，解析失败回退已批准声明，避免影响原生播放页。

多指拖动时，只有取得组件预览所有权的手势可在释放时提交；其他手势取消。撤销 player.read 后切歌不触发数据刷新，也不因此清除现有普通数据模型。SDK 在导出类型的同时保留全局 sylphy 声明，供经典 JS 脚本的类型检查使用。

### 声明式属性过渡

图层可通过 `transitions` 为已有数值 bindings 的任意属性声明 `{durationMs,curve?}`，例如 `{"transitions":{"rotation":{"durationMs":250,"curve":"easeOut"},"translateX":{"durationMs":180}}}`。支持 opacity、rotation、scaleX/Y、translateX/Y、圆环 progress；曲线复用 linear/easeIn/easeOut/easeInOut，并提供 easeInCubic/easeOutCubic/easeInOutCubic。0 ms 为立即更新，沿用现有动画时长上限。宿主使用 Flutter 原生 Tween，从当前值重定向，不执行逐帧脚本；识别拖动期间直接跟手，释放后向下一绑定值过渡。预览采用相应静态值，减少动画或不可见时直接更新。旧清单未声明 transitions 且符合原离散旋转条件时，仅在解析阶段保留 360 ms easeInOutCubic 兼容默认；显式 `transitions: {}` 关闭该默认。新样式应明确声明所需策略。既有关键帧互斥规则不变。新增字段要求支持该契约的宿主。

### 条件动作与拖动位移

已有手势动作可组合为 `{label,when,then,otherwise?}`。when 使用已有布尔表达式，then/otherwise 为原有动作或同类条件声明；缺失条件值、未匹配且无 otherwise 均不执行。全部叶子动作安装时校验权限，释放执行时重新核验选中叶子；共享表达式及图层预算。没有增加专用切歌命令。拖动表达式可读取 `gesture.dx/dy`（从被接受手势的按下位置起的全局逻辑像素位移；释放采用最后一次已接受的拖动采样）及 `gesture.velocityX/Y`（释放时逻辑像素/秒，其他事件为零）；跟手图层可读取 `interaction.dx/dy`，非拖动时为零。保持单次释放提交、取消不提交与目标/曲目/会话失效保护。插件自行决定方向、距离、速度及动作。

### 弹层与视觉生命周期

视觉资源及只读数据的可见性根据路由 Overlay 的 TickerMode 与当前路由共同判断，不以 isCurrent 单独决定。打开更多菜单或其他非不透明弹层不重建动画时钟、清除数据或释放位图；不透明页面遮挡时停止实时订阅和时钟工作，保留仍挂载图层的旋转相位。原生动作仍检查当前路由、会话与权限；装饰图片缺失或解码中不插入通用占位图标。

### 独立组件宽高比

组件清单顶层可声明 `aspectRatio`（宽/高，有限正数，例如 1 表示正方形）。未声明保持自由调整。宿主在实际画布尺寸中等比约束已有布局、横竖屏及编辑器预览；拖拽缩放、网格吸附和尺寸滑块都使用同一比例，不将比例重复写入布局。该字段不扩大权限，旧宿主忽略它。

### 队列媒体绑定

封面图层及 `track.title/artist/album` 文字图层可声明 `media:{index:expression}` 或 `media:{offset:expression}`，分别按当前目标的绝对队列索引、当前索引相对偏移选择媒体。`queue.index`、`queue.length` 可参与表达式；未授权、不可用、无队列、越界或缺失均不读取其他媒体。必须声明并实际获准 `player.read`，预览不读取队列。索引向零取整，不隐式循环、不定义随机播放的下一首语义；插件可组合表达式决定范围与排列。原生封面与文字仍复用现有绘制，队列按需复用本机曲目查询和远程分页，结果按目标、队列版本及索引失效；不向脚本传递资源句柄，不新增 Provider 或网络协议。旧图层不声明 media 时保持当前歌曲。

### 属性过渡生命周期

`transitions.<property>` 可声明 `onStart`、`onComplete`、`onCancel`，复用状态赋值与条件动作（仅实例状态，不允许原生动作）。真实目标值变化才启动，不因首次挂载触发；中途重定向取消旧过渡并开始新过渡。拖动或不可见时取消正在执行的过渡；零时长或减少动画仍可完成逻辑状态更新。 拖动期间直接更新当前数值，保持原图层及资源租约，不通过更换 Widget Key 实现跟手；释放后从当前显示值接续过渡。实际完成事件由同一原生动画控制器产生，手势释放已到达声明目标时，仍可完成该次已授权的零剩余距离动作。卸载或失效后不执行回调。不向 guest 发送逐帧事件。生命周期事件不能绕过真实用户手势边界。

### 手势授权的过渡后动作

属性过渡可声明实例内唯一的 `id`（不可位于重复展开的子树）。手势状态赋值叶可附加 `after:{transition:"slide",nativeAction:{type:"player.next"}}`，例如 `{label:"确认滑动",set:"page",value:1,after:{transition:"slide",nativeAction:{type:"player.next"}}}`；同一个实例的目标属性可声明 `transitions:{translateX:{id:"slide",durationMs:250}}`。仅真实手势可授权这一播放命令，且须引起当帧目标属性变化，或从跟手状态释放时已达到该目标（包括拖动开始与释放被合并到同一构建帧的情况）。合法拖动可以再次赋相同状态值并授权新的具名过渡，空操作点击不会重新授权；未开始过渡或取消、重新定向、隐藏、目标/队列/曲目变化或会话失效时不得执行。新手势撤销旧授权。seek/volume 可像即时动作一样指定固定 value 或在 after 外层声明数值表达式，表达式在手势提交时求值并固定；实际完成时重新核验权限、路由及目标。命令至多执行一次，生命周期回调只可写实例状态，循环动画不能自动发命令。不提供延迟文件操作或目标切换。插件决定具体属性、曲线、条件、动作和状态复位策略。
