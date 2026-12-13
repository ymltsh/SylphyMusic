# 轻量开放插件平台

保持 QuickJS、JSON Bridge、PluginHost/PluginManager 和声明式 Flutter UI。通过 API、Event、Hook、Provider、Command 和 Contribution 开放通信、数据、业务、界面、生命周期，以真实插件验证原子能力。

## 已接入

- 独立授权：声明和实际授予分离，单项撤销、会话重启、更新不自动新增权限。

- library.exportRef / library.resolveRef：跨设备映射远程歌曲引用。
- player.queueChanged / player.parametersChanged：低频状态变化通知。
- 播放控制补齐：speed、jumpTo、removeAt、clearQueue。
- 原生播放器/歌曲菜单贡献：ui.playerActions、ui.trackActions，命令上下文与授权校验。
- [局域网消息通道](PLUGIN_LAN.md)：同插件发现、双向连接、宿主确认指纹、会话资源释放。

## 后续验收（尚未完成）

1. 资源级网络授权。
2. 真机验证局域网消息通道，后续完善连接发现与重连体验。
3. 已加入双端遥控示例，仍需真机验证发现、连接、歌曲映射与接收端播放控制。
4. [前台播放目标](PLUGIN_PLAYBACK_TARGET.md) 已加入独立控制器、状态契约、原生前台 UI 路由及双端示例 Provider；系统媒体会话、硬件媒体按键及真机验证仍需完成。
5. 声明式界面主动更新及更多原生贡献位置。
6. 后续以真实需求逐步补齐数据、网络和事件。

验收目标：A 原生界面控制 B，A 不解码音频，断线不得自动恢复播放。协议由插件定义，宿主无投送专用 API。本阶段不是完整投送实现。
