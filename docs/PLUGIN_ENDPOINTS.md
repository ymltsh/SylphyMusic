# 插件端点 API（实验阶段）

本阶段只提供授权与真实协议探测，不提交运行时地址覆盖。核心没有 LAN/WAN、主备选择、定时探测或自动切换策略。全局默认关闭；关闭时不读取端点授权，不访问网络，不加载脚本运行时。

## 用户授权

安装插件时确认 sources.endpoint.probe 权限，再在插件管理页为该插件逐个批准「音乐源 + 完整 HTTP(S) 地址」。授权是持久的，绑定插件 ID、音乐源 ID、已配置 URL、协议、用户名、远端账号标识和 WebDAV 目录范围；配置不再匹配或音乐源停用时拒绝探测。仅允许直接使用已批准的地址，不跟随重定向。卸载、重新安装清空授权，单独停用或全局关闭保留配置。可随时通过插件管理页撤销授权。用户授权包括该源当前及后续更新的凭据，源配置变化需重新授权；原配置恢复时仍可能匹配旧授权，故可手动撤销不用的地址。每插件最多 16 个授权地址。

插件无法调用 grant/revoke，也无法获得原始密码、Token、账号凭据快照或授权记录中的内部绑定字段。HTTP 明文风险与弱身份协议的同源确认在授权 UI 明确提示。

## API

- sources.endpoint.list({}) 返回当前有效授权的 [{sourceId,url,identity}]。
- sources.endpoint.probe({sourceId,url}) 对已授权地址执行现有 MusicAdapter.validateConnection；成功返回 {ok:true,identity}，常见验证失败返回 {ok:false,reason}；未授权、权限撤销、超时等拒绝 Promise。

使用独立适配器和只读内存凭据快照，不登录或修改原凭据，不写原音源、播放队列、曲库或缓存。Emby/Jellyfin/fnOS 要求原服务器 ID、用户 ID、Token；Plex 要求服务器 ID 和原 Token，结果标记服务器及令牌验证；OpenSubsonic/WebDAV 缺少稳定身份，只能依靠用户明确确认，再进行协议连通性/认证验证，成功结果明确标记 user_trusted。校验前后检查当前源和凭据快照；调用超时/撤销关闭适配器，底层不可中断操作仍可能需要等待。默认探测宿主预算 12 秒，完整插件任务预算 30 秒；沿用现有协议网络限制。

## 示例

[endpoint-probe.sylphyplugin](../examples/plugins/endpoint-probe.sylphyplugin)：本地安装，单独启用，批准一个或两个地址，手动点击探测；不主动发网络请求，不切换地址。

## 路由后续边界

AdapterFactory 是通用连接创建入口，但直接替换 profile.url 仍不足以安全切换。MediaProxy 的票据当前保存原 SourceProfile，Range 请求可复用预读字节；Android 原生播放器则取得 URL 与认证头。下一阶段必须让新连接选择已验证端点、旧票据保持固定端点或明确失效，预读/分片不得跨未经确认的端点拼接；同步与云写入固定操作端点，不盲目重放。授权撤销、源编辑、禁用、删除、插件关闭需清理路由及未提交结果。不能将探测成功等同于已实现切换。本阶段未改原生播放、媒体代理、缓存或数据库表结构。

## 云开发

Build #420 Linux 报 file_picker 13.3.0 无 allowMultiple 参数，Windows 也失败；Android Gradle 下载 Kotlin 依赖时 Maven 429。改为项目已有 FilePicker.pickFiles API 并读取 List<PlatformFile>。本轮源码待云编译；未运行分析、测试、功能或实机验收。
