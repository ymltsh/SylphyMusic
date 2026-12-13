# 公共歌词扩展契约（实验 API 0.1.0）

首批实际业务 Hook / Provider 接入通用平台。核心负责原生歌词获取，插件提供可选增强；不包含具体网络歌词插件或网络切换策略。

## 公开扩展点

| 名称 | 注册类型 | 独立权限 | 输入 | 返回 |
|---|---|---|---|---|
| lyrics.missing | provider | lyrics.provide | {ref,title,artist,album,durationMs} | 非空歌词字符串或 null |
| lyrics.display.transform | hook | lyrics.transform | {value,context}，value 为歌词字符串，context 同上 | 非空歌词字符串或 null |

ref 为 {sourceId,id}。返回文本沿用现有 LRC 或纯文本解析器，UTF-8 上限 96 KiB。空字符串、超限或非字符串结果无效；null 表示不提供、不修改。扩展点不提供源凭据、源路径或 remote 原始字段。若需联网，插件仍需申请既有 network.access 权限。

## 授权和用户选择

安装包声明相应独立权限，入口同步注册 handler。api.describe.extensions 返回当前会话权限允许的公共扩展点名称和类型，不表示已注册或被用户选择。安装、注册、启用不会自动生效。用户在插件管理内分别选择一个运行中的提供者和一个处理器，或恢复原生行为。选择随安装记录保存；全局或单独停用时不调用，重新启用后恢复选择；版本替换、回滚清空选择，需再次手动指定。卸载删除选择。不可用或歧义设置使用原生行为。

## 接入及故障行为

仅播放页歌词预览和完整歌词页使用 loadDisplayLyrics。先执行原生 loadLyrics；原生成功但没有文本时才调用 Provider，预算 8 秒；原生读取异常仍按原有异常路径处理。原生或 Provider 有有效文本时，可调用 Hook，预算 750ms。两者仅在闲置且实际获准、被选择、会话有效时运行；忙碌不入队，异常、超时、无效返回保留原结果（或暂无歌词）。执行超时仍适用现有故障停用机制。已开始的插件宿主操作不保证回滚。派发前检查来源启用状态，返回前再次确认。播放页以选择/会话/配置代次为展示键，配置或停用变更会重新读取展示歌词；过期异步结果不应用。

不修改原始歌词缓存、手动歌词、资源版本、原生歌词获取优先级、桌面歌词或歌曲引用。lyrics.get 读取原始文本而非展示结果，避免递归调用。无活动扩展时不增加歌曲来源查询、guest 调用或定时器。当前未提供第三方音源协议、任意业务拦截或自定义播放页组件。

## 开发示例

    sylphy.provider("lyrics.missing", ({title}) => null);
    sylphy.hook("lyrics.display.transform", ({value}) => value);

以上只展示契约，不实现具体业务。SDK 类型见 examples/plugins/sylphy.d.ts。编译验证使用既有 Build；未执行功能、设备或额外测试。

`lyrics.set({ref,text})` 需独立 `lyrics.write` 授权，沿用原生手动歌词存储及资产更新；原始歌词读取和展示转换仍独立。非空 UTF-8 文本遵循既有文件/Bridge 容量，写入成功后保留手动歌词优先级。
