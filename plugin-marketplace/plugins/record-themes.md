# 唱片主题精选 0.6.4

保留 0.6.3 全部视觉定义，新增可选 Plugin Root 热修复：本机暂停状态手动上下首后，若队列位置确实变化、没有错误且仍暂停，则补发一次播放。通过 Root before/after Hook 确认动作，使用一次性短任务避开同步 Hook 等待预算；不监听所有暂停自动播放，不接管远程目标。检测到已播放、缓冲、错误、快速重叠切歌或后续播放控制时放弃。普通主题不依赖 Root；需单独开启高级模式及本插件高级授权。新增一次性任务权限，无网络权限。Root 目前不公开系统中断与所有媒体控制命令的代次，因此极端并发情况下无法完全识别新的暂停；关闭高级授权即可停止补偿。未进行实机验收。

适用于支持 Plugin Root 的 SylphyMusic 1.1.24+139 或更新版本，建议使用 1.1.28。

重新打包：

    node tool/plugins/pack.mjs plugin-marketplace/plugins/record-themes-0.6.4.manifest.json plugin-marketplace/plugins/record-themes-0.6.4.js <新输出文件>

安装包 31549 字节，SHA-256：`3a1a4ca612d4151f5cc437ee949a0d499e5c4fd8ebc1b0268587dab2e545ab71`。
