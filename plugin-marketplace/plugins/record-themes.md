# 唱片主题精选 0.6.5

视觉定义保持 0.6.4 不变。简化 Root 热修复：手动上下首的 after Hook 直接调用 player.play，不再创建延迟任务，不再要求新曲目处于非缓冲、暂停或队列长度相同状态。A 暂停后切换到 B 时发送新的播放请求，即使 B 的状态已报告播放。跳过未换曲、失败、远程目标或被新操作取消的切换。调用结果与失败写入插件日志，并在插件工具提供「切歌热修复状态」和用户主动执行的「测试开始播放」。Root 授权仍需单独开启；普通视觉主题不依赖 Root。移除 tasks.schedule 权限，无轮询或自动重试。

注意：现有宿主 Root 阶段共享 250ms 等待预算。已开始的原生调用不会因 Hook 等待超时自动中断，因此较慢的播放请求可能留下宿主 Hook 超时记录。当前接口也不提供所有系统暂停命令的代次；不保证所有极端并发。15 项模拟桥接场景通过，实际设备尚未验证。建议 SylphyMusic 1.1.28。

重新打包：

    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.6.5.manifest.json plugin-marketplace/plugins/record-themes-0.6.5.js <新输出文件>

安装包 33062 字节，SHA-256：`7debf457da4a483c06a0c5726c811935c1dd0e8b7d4b2c872aba29f2c6bcd036`。
