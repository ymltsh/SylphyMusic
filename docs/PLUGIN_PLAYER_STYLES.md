# 播放页视觉样式贡献（实验 API 0.1.0）

从支持 player.styles 的客户端（1.1.13+127）开始，清单可声明 playerStyles。
这是一套静态声明而非逐帧 Provider。需要独立 player.styles 权限，用户在原有 v5
编辑器中选择。未选择、撤权、停用、卸载或目标不匹配时，原生样式保留并回退。
模板仅保存插件/样式稳定 ID、效果浓度及动画速度；不会安装插件或授予权限。
既有 v5 布局无新增必填字段。

示例清单片段：

```json
{
  "permissions": ["player.styles"],
  "playerStyles": {
    "disc": {
      "label": "透明唱片", "target": "cover",
      "layers": [
        {"kind":"ellipse","colors":[2155905023,4282664004],"radial":true},
        {"kind":"ring","x":0.05,"y":0.05,"width":0.9,"height":0.9,"colors":[4294967295],"stroke":0.006},
        {"kind":"artwork","x":0.19,"y":0.19,"width":0.62,"height":0.62,"circular":true,"motion":"rotate","period":18}
      ]
    },
    "track": {
      "label":"分段进度","target":"progress",
      "options":{"track":"segmented","segmentLength":5,"segmentGap":3,"activeColor":"primary","thumbRadius":5}
    }
  }
}
```

目标 cover/background/decoration 共用图层协议：kind rect/ellipse/ring/artwork；
坐标 x/y/width/height 为 0–1，图层不得超出画布。colors 为 ARGB 整数或主题语义色
primary/secondary/surface/onSurface/primaryContainer/secondaryContainer/onPrimary/transparent。
渐变由 2–8 个颜色定义，radial 选择径向渐变；angle 为线性渐变角度（度）。
radius 为短边比例 0–0.5；stroke 为短边比例 0.001–0.5；opacity 0–1；
artwork 使用宿主当前曲目封面，可 circular 裁切，最多一层，cover 必须包含该层。
motion none/rotate/pulse，period 1–120 秒；用户可调速度 0.25–4 倍；
预览、系统减少动画、暂停或不可见时不持续动画。图层最多 24，保护实际渲染和动画成本。
目前不读取任意图片 URL、外部纹理、SVG 或 Shader；可用形状及渐变组合材质。

progress 通过原生 Slider 参数扩展：track classic/wave/segmented/one/hyper，
activeColor/inactiveColor/thumbColor，thickness 1–12、thumbRadius 0–12、
amplitude 0–8、wavelength 12–64、segmentLength 2–48、segmentGap 1–24（dp）。
controls 通过原生按钮参数扩展：fill/foreground、radius 0–64 dp、
iconScale 0.3–0.8、icons rounded/outlined/sharp。两类不接受绘制图层，
保留原生定位、语义、拖动、操作和点击目标。不提供任意图标路径、音频频谱或逐帧脚本。

样式仅为视觉数据，不自动切换布局，不需要额外 Provider 注册。插件脚本仍遵循原有
包和会话规则。样式参数可通过原生编辑器调整通用浓度/速度及现有组件属性，
本版提供声明式参数绑定，不提供任意插件自定义属性面板或皮肤整套一键应用。


## 用户可调参数

样式可声明 `editable: {"layers.0.colors.0":"唱片颜色","layers.2.period":"旋转周期"}`。
绑定必须指向实际存在的颜色或数值；层下标从 0 开始。图层数值支持 opacity/radius/stroke/angle/rotation/period；colors.N 绑定颜色；控件 options 支持已声明数值/颜色。宿主复用属性面板，颜色提供主题语义色或 ARGB 输入，数值采用原字段边界。参数保存在布局实例内，更新后不兼容的旧值自动忽略；恢复默认只清理实例覆盖值。rotation 是图层静态角度（度），与 angle 渐变方向独立。

视觉样式作用于播放页与布局预览；完整歌词页、迷你播放器、系统通知仍使用原生外观。
