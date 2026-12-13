# 插件安装与授权（实验 API 0.1.0）

## 默认关闭

- 新安装与原有用户没有显式开启记录时，插件系统关闭。播放器照常初始化，随后异步读取一个全局设置；不扫描插件目录、不读取插件注册表、不加载动态库、不创建插件工作 isolate、不发出插件网络请求。
- 设置 → 应用与帮助 → 插件管理 → 启用插件系统。全局开启后才读取注册表；安装后单个插件仍默认停用。已有单独启用偏好在全局关停后保留。
- 关闭全局开关立即停止派发、撤销所有插件会话授权并请求释放运行时；保存关闭状态。正常停止等待已开始的宿主操作完成，无法安全停止的运行时隔离并提示重启，绝不宣称强制终止原生代码。
- 在脚本启动及 app.started 回调期间记录启动标志。若进程在此期间异常结束，下次启动发现标志则关闭全局开关，不加载任何插件。此机制不保证检测运行中任意原生崩溃；普通 isolate 不是 OS 进程级沙箱。
- 不改源配置、媒体缓存、播放队列、原有音源身份、音频引擎或数据库表结构。插件设置使用现有 settings 表；批准的脚本保存在应用私有 plugins 目录。未启用时这些目录不会被读取。

## 本地包

当前采用单文件 UTF-8 JSON（.sylphyplugin）而非 ZIP；以后再扩展多文件包、签名及分发协议。包上限 2 MiB，脚本上限 1 MiB，安装数量初始上限 32。只接受 API 0.1.0 与当前宿主支持的权限。示例：[source-info.sylphyplugin](../examples/plugins/source-info.sylphyplugin)。

```json
{
  "format": "sylphy.plugin.v1",
  "manifest": {
    "id": "org.example.sourceinfo",
    "name": "音源信息",
    "version": "0.1.0",
    "apiVersion": "0.1.0",
    "permissions": ["sources.read"],
    "commands": {"sourceinfo.inspect": "查看音乐源"}
  },
  "script": "sylphy.command('sourceinfo.inspect', async () => await sylphy.call('sources.list', {}));"
}
```

安装时展示名称、ID、版本、全部申请权限及脚本 SHA-256；用户明确确认后保存，不执行。重复 ID 不静默覆盖；选择同 ID、不同版本的本地包时明确确认全部权限后替换，保留上一个版本并停用新版本。详见 [配置与版本](PLUGIN_CONFIGURATION.md)。启动前重新读取私有脚本、校验摘要，并把已校验的内容直接交给运行时，避免校验后再读取入口文件的竞争。摘要仅用于内容一致性检查，不证明发布者身份。用户可自行选择本地可信来源，不要求官方签名。

## 当前能力

sources.read：读取音乐源 ID、名称、类型、启用状态和远程地址，不提供密码或 Token。新增 storage.readwrite（每插件独立 JSON 数据）和 network.access（用户显式授权任意 HTTP / HTTPS，包括局域网；不共享原生音源凭据）。详见 [插件能力 API](PLUGIN_CAPABILITIES.md)。插件可以注册 app.started / app.resumed 与手动命令。声明的命令在插件管理页可执行并显示有限长度 JSON 结果；插件故障不改变原生连接策略。新增 sources.endpoint.probe 权限及单独地址授权；详见 [端点 API](PLUGIN_ENDPOINTS.md)。真实协议探测已接入，已新增通用扩展注册、可选 Hook/Provider 调度及内存诊断，尚未接入业务扩展点；地址覆盖与具体网络插件开发不在本阶段范围。支持本地版本替换与回滚、用户主动从 HTTPS 链接或第三方静态仓库安装/更新，统一审查权限。参见 [开放分发协议](PLUGIN_DISTRIBUTION.md)。无自动更新或官方商店。

## 验证

此为开发分支实验实现，以对应提交的 GitHub Actions Build 为云编译证据。编译成功不证明安装、授权、禁用、启动恢复、脚本执行或原生隔离通过实际设备验收。按项目约定默认不运行额外 analyze/test，不发布。


### 独立授权

安装记录单独保存实际授予的命名权限；旧记录沿用此前已批准的权限。用户可在“详情与权限”选择并保存权限，旧会话停止后以新授权重启。更新保留仍声明的已有授权，新增权限默认关闭；回滚不会重新授予已撤销权限。
