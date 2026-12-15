# 唱片主题精选 0.6.6

0.6.5 实机诊断：Root 已授权，before/after 各触发一次，playCount=0，last.stage=unchanged；独立的 player.play 测试可以开始播放。撤销暂停状态下按曲目 ID 与队列索引是否变化否决播放的判断。暂停时手动上下首 Hook 完成后，当前曲目存在且未报告错误、仍是本机播放目标、没有检测到新的控制命令，即直接请求一次播放。不使用延迟任务、轮询或重试。对于原本正在播放且曲目未变化的操作，仍不补发。由于 Hook 不区分滑动和原生上下首，暂停时原生上下首即使因队列边界未切换，也可能重新播放当前曲目；未达到滑动阈值则不触发切歌 Hook。保留授权、现有防护、诊断工具、全部视觉定义。更新后需重新授权 Root。**Plugin Root 实际案例：** 维护者已实机确认 0.6.6 解决了暂停时滑动切歌不自动播放的问题。通过上下首 Root Hook 配合普通 `player.play` 接口，仅更新插件即可修复宿主交互，无需修改或重新发布 1.1.28 客户端。

重新打包：

    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.6.6.manifest.json plugin-marketplace/plugins/record-themes-0.6.6.js <新输出文件>

安装包 33474 字节，SHA-256：`1b65b85c87a39bdac3fa2bb7c0c0097d9b06e138970a63996cb0f453aaaff54c`。
