# 插件 UI contribution（实验 API 0.1.0）

平台建设范围：通用界面能力，不实现具体网络插件或音源切换。不修改原生播放器、媒体代理或数据表。插件系统默认关闭，关闭或单独停用时隐藏相应插件工具入口。原生设置目录仍可独立使用。

## 清单贡献

manifest.ui 为可选对象。pages 为页面 ID 到标题的映射（最多 8 个）；shortcuts 为已声明 manifest.commands 中的命令 ID 列表（最多 16 个）。安装与更新确认页展示贡献名称。页面与快捷操作集中在「设置 → 插件工具」，插件管理页也提供入口。只显示实际运行中的插件，标题由宿主加上所属插件名称，不允许覆盖原生设置项。现有不含 ui 的包保持兼容。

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

Provider 收到 open 或 action 事件。open 的 values 是空对象；action 包含当前页面声明的 action ID 与完整表单值。返回完整页面模型，宿主更新界面。text 为纯文本数组（最多 32 条，单条 4096、合计 16384 字符）；fields 复用 text/boolean/integer/select 配置 schema（最多 24 个）；actions 是 ID 到按钮标题映射（最多 12 个）。所有结果和输入由宿主验证。表单是页面临时状态，不自动持久化，不自动写入用户配置；插件若获 storage.readwrite 权限可自行决定保存。点击操作前校验输入，操作期间禁用重复提交；失败不自动重放动作，用户可重新打开页面。每次结果替换表单，插件可自行将提交值作为新的默认值。

页面绑定不可复用的运行会话身份。关闭、停用、更新或重启插件后旧页面失效，异步过期结果不能用于新会话。页面调用沿用宿主权限、邮箱和预算；界面贡献不会授予额外业务能力。宿主不执行返回的 HTML、Dart、原生 Widget 或任意链接，不隐式执行操作。插件已提交的宿主/外部操作仍遵循原有取消语义。

## 开放性与范围

当前先提供简单跨平台原生渲染协议，不把它作为永久唯一界面能力。以后可独立增加更自由的页面渲染后端（例如专属 WebView）及更多通用贡献位置，不要求重写现有 SDK 或让第三方依赖私有 Flutter 类型。此轮不实现 HTML/WebView、任意页面注入、播放页按钮、复杂布局或后台刷新。

示例 [ui-demo.sylphyplugin](../examples/plugins/ui-demo.sylphyplugin) 无额外权限、无网络行为。TypeScript 类型见 [sylphy.d.ts](../examples/plugins/sylphy.d.ts)。#426 的三平台语法错误已修正；以本轮新 Build 作为编译证据，未执行额外功能/设备验证。


## 播放页组件贡献

新增独立 playerComponents 清单及 player.components 权限，用户在统一 v5 编辑器主动添加第三方组件。当前支持文本组件、手动刷新与可选歌曲切换刷新，详见 [播放页组件扩展](PLUGIN_PLAYER_COMPONENTS.md)。不提供任意原生 Widget 或 WebView。


v1.0.97 新增通用 [音源界面及实例配置](PLUGIN_SOURCE_UI.md)：在原生音源编辑页提供宿主渲染的表单、操作、逐地址授权及路由状态，第三方 Provider 可从普通添加入口创建独立配置的来源。
