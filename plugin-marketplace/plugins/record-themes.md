# 唱片主题精选 0.6.7

新增「唱片机」组件：在悬浮唱臂的唱盘外观基础上加入滑动黑胶的左右切歌、相邻唱片滑入、阻尼及边界回弹，沿用 280ms 切歌过渡。唱臂固定在上方，拖动及切歌过渡时抬起，结束后按播放状态落针。

保留 0.6.6 全部四种组件、柔光背景、暂停时手动切歌自动播放热修复及诊断工具；插件 ID、API 0.2.0、JS 和权限不变。更新后需重新授权 Root。新版已完成静态结构、表达式与打包检查，尚未进行宿主实机测试。

重新打包：

    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.6.7.manifest.json plugin-marketplace/plugins/record-themes-0.6.7.js <新输出文件>

安装包 62447 字节，SHA-256：`a803270548a5f9897eeb2b8ca2cfc76e41928a3a5c43fd74b38b2114533943a7`。
