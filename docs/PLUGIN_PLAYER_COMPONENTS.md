# 第三方播放页组件（实验 API 0.1.0）

建立在播放页 v5 统一组件属性和画布基础上。核心只提供通用声明、生命周期、内容协议及渲染，不开发具体业务插件。插件默认关闭。

## 清单与注册

在 manifest 中声明：

    "permissions": ["player.components"],
    "playerComponents": {
      "greeting": {"label":"示例文本","refreshOnTrackChange":false}
    }

每个插件组件清单不设固定数量上限声明，ID 为 1–64 字符（字母数字、点、下划线、连字符），label 为 1–80 字符。需要 player.components 独立权限；refreshOnTrackChange 默认 false，为 true 时还必须声明并获得 player.read。同步注册对应 Provider，否则插件启动失败。

    sylphy.provider("player.component.greeting", ({instanceId,event}) => {
      return event === "refresh" ? "Hello again" : "Hello, Sylphy";
    });

instanceId 是该布局元素 ID；event 为 open、refresh 或 trackChanged。结果为非空纯文本（最多 4096 个 Dart 字符单位）或 null。不包含自动传入的歌曲信息、播放进度、文件路径或凭据；需要播放信息时另外申请 player.read，使用 player.state 等公共 API。没有任意 HTML/Widget/JS 渲染、图片或自定义交互协议；之后可增量扩展模型。文本不会执行代码或自动打开链接。

## 用户使用

安装时展示组件及权限，手动启用插件，在播放页编辑器的添加列表中选择组件。统一控制竖屏/宽屏位置、尺寸、图层、锁定、隐藏、颜色、透明度、圆角裁切、字号、字重、对齐及行距。编辑与预览模式均显示静态组件名，不执行 Provider。支持同一组件多个实例，仍受布局最多 33 个元素限制。

布局 v5 新增 type: "plugin" 及 pluginId/componentId 字段；原生 v5 模板不变，不升级存储键。布局只保存标识与宿主样式，不包含脚本、凭据、插件配置或运行结果。缺失、停用、卸载或关闭插件系统时显示不可用占位，仍可编辑或删除；不会覆盖原生布局。导入模板不会安装、启用或额外授权插件，但已启用且拥有相应权限的匹配组件可在实际显示时运行。授权并启用同 ID 的新版本或重新安装后，稳定 ID 引用恢复；安装确认页说明该行为，不把旧组件结果当作新版本内容。

## 运行及资源边界

组件实际进入播放页、用户点击刷新、获准的切歌刷新或运行会话/配置变化时请求文本。不在 build 内调用 guest，不随高频进度采样调用，不启动轮询或独立后台服务。页面路由不再 current、元素隐藏/移除或新请求替换旧请求时使旧结果失效；返回播放页重新请求。每次请求绑定实例代次、会话和组件声明，排队开始前检查有效性。沿用每插件有界串行邮箱，执行最多 2 秒、包括排队在内的 UI 等待最多 4 秒；队列过期不启动，执行超时沿用现有故障停用规则。已开始的操作仍遵守原有取消边界，不自动重放。失败、忙碌或空返回显示可手动刷新的占位。

全局关闭不请求内容、不加载 JS 动态库、不新增业务查询；已有组件的静态占位不需要插件运行。此轮不接入更自由的复杂页面渲染或具体插件业务，不改变音源、播放引擎、缓存和数据库表。

示例：[player-component-demo.sylphyplugin](../examples/plugins/player-component-demo.sylphyplugin)。SDK：[sylphy.d.ts](../examples/plugins/sylphy.d.ts)。源码待 GitHub Actions 编译确认；未执行额外测试和设备验收。

## 可交互组件与独立快捷按钮

Provider 可继续返回文本，或返回 [声明式布局树](PLUGIN_UI_TREE.md) 的 `{tree,actions?}`；画布不承载表单字段，使用 button/iconButton/switch/slider，或打开本插件页面、面板、弹窗。点击动作时 Provider 收到 event:'action'、action、可选 value 与 instanceId；必须返回新的模型。只允许上次有效模型已声明的动作，不执行任意命令。布局仍保存原有 pluginId/componentId、用户位置及样式。

组件清单可选 `quickIcon`（宿主图标名，另需 ui.contribute），请求在原有快捷操作区展示独立图标。`canvas` 默认为 true；设为 false 且声明 quickIcon 可仅提供快捷入口，不进入画布添加列表，已有画布实例在非编辑模式隐藏。继续复用同一 Provider 和 UI Tree。Provider 收到 surface:'shortcut'，必须返回单个 iconButton（可含动态图标、selected、enabled、action 或 page）；普通画布实例没有 surface 字段，仍可返回丰富布局。默认自动展示前两个快捷入口；用户可通过播放页更多菜单中的“播放页快捷操作”关闭自动模式、选择最多四个、调整顺序或全部隐藏。偏好保存稳定插件/组件 ID，不包含运行句柄。其他组件仍可由用户在布局编辑器添加。无额外专用业务机制。
