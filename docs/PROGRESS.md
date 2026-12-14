# 当前状态与验证边界

本页维护当前状态与待办，不逐次记录修改、编译和推送过程。历史实施记录见 [整理前完整记录](https://github.com/ymltsh/SylphyMusic/blob/702213fe642c33e93a8d54564369b9ad95974aaf/docs/PROGRESS.md)，用户版本说明见 [Release](https://github.com/ymltsh/SylphyMusic/releases) 与 [当前版本说明](releases/1.1.4-openlist.68.md)。

## 当前基线（2026-12-14）

- OpenList 1.1.4-openlist.68+119，见 [特别版清单](../version-openlist.json) 和 [旧版兼容清单](../version.json)。
- SQLite schema v29；角色记忆采用日记、周记、月记；播放页布局 v5。
- Android 由 Media3 原生服务持有队列与 mpv；桌面沿用 media_kit。插件 API 0.1.0 为实验性，默认关闭。
- [OpenList Android 构建说明](OPENLIST_LITE_ANDROID.md)涵盖原生依赖、包名和服务进程。
- Android、Windows 为正式支持平台；Linux、macOS 实验构建。

## 持续关注

- 用户自主验证：Android 后台、焦点与耳机/蓝牙、来源权限、歌单冲突、数据库升级、大型曲库和多设备性能。
- 插件平台：SDK 与公共契约一致、资源生命周期、权限、分发信任边界。
- 分发：保留原生依赖许可证、对应源码、签名和 OpenList 构建溯源；普通版与 OpenList 独立发布。
- 现有 [测试计划](TEST_PLAN.md) 和 [独立验收事项](RELEASE_GATES.md) 供用户自主参考，不新增发布阻断条件。

按 [AGENTS](../AGENTS.md) 及 [发布流程](../update.md) 执行。编译成功不等于功能验证通过。
