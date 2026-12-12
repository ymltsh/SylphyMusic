# 原生音源临时读取路由（实验 API 0.1.0）

插件系统只提供授权、验证和生效边界，不内置任何 LAN/WAN、测速、故障切换或自动重试策略。插件开发者自行决定调用时机、端点与 TTL。原生音源配置、TrackRef、缓存键、歌单引用不因路由改变。

## 授权

申请 sources.endpoint.probe 才能探测地址；另申请 sources.endpoint.route 才能激活读取路由。用户在插件管理中选择特定已启用原生音源，并批准确切的 HTTP(S) 地址（含反向代理路径）使用该源的当前及后续凭据。旧探测授权默认 allowRouting=false，必须重新明确批准读取路由。WebDAV 与 OpenSubsonic 无法证明稳定服务器身份，用户须确认是同一音乐库、同一账号及目录。其他原生协议沿用既有服务器与账号验证。HTTP 明文风险在授权时展示。插件不获得凭据内容；路由读取使用验证时的只读凭据快照。新版本依旧需用户安装并启用，已有逐地址授权保留，可在管理页撤销。

## 宿主 API

- sources.endpoint.list({})：已授权且当前来源配置仍匹配的地址，含 sourceId、url、identity、allowRouting。
- sources.endpoint.probe({sourceId,url})：只验证，不改变路由。
- sources.endpoint.activate({sourceId,url,ttlMs})：重新验证同一授权地址及当前来源/凭据，成功后原子创建当前运行会话的临时租约；返回与 probe 一样的 {ok,identity} 或 {ok:false,reason}。TTL 1 秒至 1 小时，最多 32 个同时生效租约。其他会话已占用时拒绝，不能覆盖；同会话更新会替换旧租约。失败保留仍有效的旧租约，无自动重试。
- sources.endpoint.active({})：本会话有效租约的 sourceId、url、remainingMs。
- sources.endpoint.deactivate({sourceId})：只撤销本会话租约，返回是否撤销。

新读取通过 AdapterFactory.createRead 解析当前租约：音乐索引、Android 原生媒体解析、Windows/Linux 回环代理、整曲缓存、预取、歌词及封面（含艺术家图片）。首次使用、探测、登录、重新启用验证、云歌单及云收藏的读写仍使用原配置。没有租约时不增加网络请求、脚本调用或定时器。没有替代地址时不会猜测或自动切换。路由不适用于本地或插件自有音源。

租约到期、授权撤销、来源编辑/停用/删除、插件停止/故障/关闭、应用退出时释放；已取消租约的适配器关闭并拒绝进一步读取，过期探测不能提交新租约。已经交付原生引擎的媒体地址或已发出的 HTTP 流不保证立即中断，不主动切歌、重播或刷新当前 native stream。正在提交的完整索引事务仍遵守原有原子性。正在读取的索引可能失败并保留旧库，不在原地址自动重试。已完成的缓存不因路由切换而清除。用户要求停止某来源的全部现有传输时，应使用来源停用入口。

插件配置与业务策略不由宿主解释。开发者可使用既有 app.started/app.resumed、任务、诊断、HTTP 能力安排选择策略。SDK 见 examples/plugins/sylphy.d.ts。没有实现具体网络切换插件；当前仅编译验证，未完成设备或实际服务器验收。
