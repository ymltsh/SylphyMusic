# 音源界面及实例配置（实验 API 0.1.0，v1.0.97）

本契约让已有音源增强与第三方音乐源融入原生界面。只开放明确贡献位置和宿主表单，不内置网络切换策略或具体协议，不允许直接注入任意 Widget。插件仍默认关闭。

## 增强已有音源

manifest 新增独立 sources.configure 权限，以及：

    "sourceEditor": {
      "kinds": ["emby", "jellyfin", "plex", "subsonic", "webdav", "fnMusic"],
      "fields": [
        {"key":"enabled","label":"启用","type":"boolean","default":false},
        {"key":"address","label":"备用地址","type":"text","default":""}
      ],
      "actions": {"check":"检测连接"}
    }

kinds 为支持的原生远程类型子集。fields 复用既有配置类型（text、integer、boolean、select，最多 24 个）；actions 可选，最多 8 项。声明 actions 时必须同步注册 provider("ui.source.action", handler)，收到 {sourceId,action,values}，values 是当前已保存的实例配置。返回纯文本（最多 4096 字符）或 null；只在用户点击时执行，结果在当前卡片展示。没有自动调用 Provider 或任意 UI 执行。未保存或修改未保存时禁用操作。

已运行插件的贡献显示在原生「编辑音乐源」的插件扩展区域，每个实例单独保存。保存插件设置不提交原生连接表单、不要求重新登录；初次保存前 guest 读取为 null。sources.config.get({sourceId}) 在 sources.configure 权限及声明类型范围内读取自身实例字段或 null；定向 sources.config.changed 事件带 {sourceId}，是尽力通知，插件可主动重新读取。保存会撤销本插件该来源旧路由；不得覆盖其他插件。字段不含原生密码或 Token，不适合填写秘密。

同时取得 sources.endpoint.probe 和 sources.endpoint.route 权限的扩展会显示宿主自己的端点授权/撤销入口及当前本插件租约地址（手动刷新）。逐地址确认仍是必要条件，不能从表单值隐式获得凭据授权。授权可在这里或插件管理中完成。插件停用后贡献隐藏、路由失效，配置保留；卸载或删除来源清理对应配置。没有应用内无缝切换现有媒体流保证。

### 精简主备地址模式

同时声明 `sources.configure`、`sources.endpoint.probe`、`sources.endpoint.route` 的插件可设置 `sourceEditor.endpointMode: "preferred"`；此模式不允许额外 fields 或 actions。宿主仅显示一个主地址输入框与当前读取路由状态。原生配置地址作为备用，首次添加或更改主地址仍须明确确认凭据使用权限；确认新地址后替换该来源旧的路由授权，清空并保存则撤销该来源路由授权。插件依据授权列表自行检测、激活、续租、回退；宿主不内置切换策略。状态每两秒读取宿主租约，不代表已经交付的媒体流立即切换。多个历史授权须重新选定一个主地址。其他插件保留常规表单。示例：`examples/plugins/auto-endpoint-switch.sylphyplugin`。

## 第三方来源

既有 manifest.sourceProviders 保持兼容。可增加：

    "sourceConfiguration": {
      "catalog": [
        {"key":"baseUrl","label":"服务地址","type":"text","default":""},
        {"key":"library","label":"音乐库","type":"text","default":""}
      ]
    }

键必须对应已声明 Provider；每份字段沿用原有非秘密配置 schema。运行中的提供器出现在普通「添加音乐源」和插件管理入口；共用宿主连接表单。用户填写名称与配置，宿主以新 UUID 调用 validate，验证身份后事务保存来源及配置，再同步索引。同步失败保留已创建来源，用户可重试同步，不要求重复添加。Provider 的每个请求附带 configuration，对旧插件是可忽略的新增字段；validate 读取候选配置而不是旧值。

编辑已有插件音源前先停用来源，避免在途播放、索引和缓存读取混合配置。编辑验证必须返回原稳定身份，成功后仅更新名称与该来源配置，保持停用；由用户重新启用。更换账号或音乐库需新增来源。旧包无声明时仍可添加和编辑名称；默认值用于未配置字段。插件停用保留索引、缓存和配置；卸载清理其配置，重装后可能需要重新填写连接参数。

暂未提供安全秘密字段或插件密钥库；不要将密码、Token 写进这些普通字段。未来可独立增加安全凭据契约。设备传输仍不复制插件音源配置。详见 [音源 Provider](PLUGIN_SOURCE_PROVIDER.md)、[读取路由](PLUGIN_SOURCE_PROVIDER.md#endpoints) 和 [SDK](../examples/plugins/sylphy.d.ts)。
