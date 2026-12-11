# 通用插件配置与版本管理（实验 API 0.1.0）

本阶段仅建设插件平台，不开发具体网络插件或音源切换策略。全局默认关闭，未开启时不读取注册表、配置或脚本；不改动原生播放、缓存或数据库表结构。

## 声明式配置

manifest.configuration 为可选数组，最多 24 个字段，key 唯一。支持 text（最多 2048 字符）、boolean、integer（有符号 32 位整数）、select（最多 24 个固定选项）。default 必须匹配类型；select 的 options 是值到显示名称的对象。例：

    "configuration": [
      {"key":"title","label":"名称","type":"text","default":"Sylphy"},
      {"key":"enabled","label":"启用选项","type":"boolean","default":true},
      {"key":"mode","label":"模式","type":"select","default":"normal",
       "options":{"normal":"普通","compact":"紧凑"}}
    ]

用户可在插件管理页配置已安装插件（不需要启用单个插件）。Flutter 渲染表单，宿主再次校验值并将其与安装记录一起持久化；不是插件自己渲染的任意页面。旧包没有配置字段时保持兼容。普通文本存储，不适合密码、令牌，不提供加密密钥库。

    const settings = await sylphy.call("config.get", {});
    sylphy.on("config.changed", async () => {
      const updated = await sylphy.call("config.get", {});
    });

config.get 仅能读取自身声明配置；无需额外权限，不能修改用户设置。保存后向运行中且订阅的插件发送 config.changed（普通尽力投递通知，不保证每次收到）。脚本读取最新已保存值；私人 storage API 独立。

## 本地更新、回滚

选择同 ID、不同版本的包时显示原版、新版、全部新权限及脚本 SHA-256，由用户确认。不按版本字符串自动判断升降级，允许手动选择任意不同版本，不后台检查、不自动更新。验证并写入新脚本后停止旧会话，原子替换同一 SQLite 注册表记录。新版本默认停用，用户另行启用；保留上一版本的清单、批准权限、声明配置快照、脚本摘要。相同脚本摘要的两个版本可以共享内容寻址文件。

更新时同 key 且新字段仍接受的值保留，其它使用新默认值。私有 storage 及同一插件 ID 的既有资源授权保留，替换确认页明确告知用户；新版本仍须申请相应 API 权限。回滚时验证保存的旧脚本摘要、展示旧权限并经用户确认后恢复旧版本及声明配置快照，保持停用；当前版本成为可回滚版本。私有存储、外部写入、资源授权不回滚。只维护一个历史版本；卸载清除当前及历史脚本、配置和私人存储，清理失败可能留下不被注册表加载的孤立文件。中断更新可能遗留未引用脚本，不影响现有注册表；不是完整文件系统事务或数据迁移方案。

示例 [config-demo.sylphyplugin](../examples/plugins/config-demo.sylphyplugin) 无需额外权限、无网络行为。菜单贡献、独立插件页面、自动更新、签名、远程仓库与多文件包仍待实现。按项目约定只进行云编译，不执行额外测试、设备检查或发布。
