# 唱片主题精选 0.3.0

适用于 SylphyMusic 1.1.15+129 或支持 API 0.2.0 的宿主。经典黑胶、悬浮唱臂和发光黑胶为独立播放页组件；柔光背景仍在背景样式中选择。

- 三款唱片增加原创透明 PNG 盘面纹理（512×512），保留原生盘面颜色与纹理强度调节、中心专辑封面和整体旋转。
- 悬浮唱臂使用独立的 512×512 透明 PNG，支点为组件坐标 (0.82,0.15)，播放时唱针落在盘面，暂停或停止时旋转 -43° 归位至盘面外侧。播放恢复时回到播放位置。底座不动；当前绑定直接切换角度，不提供缓动。
- 保留组件 ID、背景样式及既有旋转周期设置。唱臂由原生绘制改为位图，原唱臂分段颜色编辑不再适用；新版可调底座颜色与纹理强度。

只请求 player.components 与 player.styles，无网络、曲库、文件或播放控制权限。PNG 随包提供，不请求网络，不需要 Provider。原生图层负责播放状态与旋转，不运行逐帧 JS。真实设备观感待维护者验收。

素材生成（无额外依赖）与重新打包：

    node plugin-marketplace/record-themes/generate-assets.mjs
    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.3.0.manifest.json plugin-marketplace/plugins/record-themes-0.3.0.js <新输出文件> plugin-marketplace/record-themes/assets

安装包 381941 字节，SHA-256：`80a62a3ae34323e1117336730a7689701d74e5d6579cf236675e3e7ee8692fbe`。
