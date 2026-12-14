# 唱片主题精选 0.2.0

适用于 SylphyMusic 1.1.15+129 或支持 API 0.2.0 的新版宿主。经典黑胶、悬浮唱臂和发光黑胶现在是独立播放页组件，不再占用原生专辑封面的样式槽。安装、启用后在播放页编辑器添加对应插件组件；可单独拖动、缩放、设置旋转周期、盘面与光晕颜色。整个唱片盘面和中心封面同组旋转，唱臂固定，发光黑胶的外侧光晕独立呼吸。播放暂停时停止旋转；编辑预览静止。柔光背景仍通过页面背景样式选择。

只请求 player.components 与 player.styles，无需网络、曲库、文件或播放控制权限。全部由原生图层绘制，不需要数据 Provider。旧版布局不迁移。

重新打包：

    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.2.0.manifest.json plugin-marketplace/plugins/record-themes-0.2.0.js <新输出文件>
