# 开放插件分发（实验协议 v1）

原始手动分发无需官方审核、签名或中心服务；开发者可在任意可信 HTTPS 静态站点、GitHub Releases 或自建服务器发布单文件 .sylphyplugin。应用只在插件全局开关已开启、用户主动选择「从链接安装或更新」或「打开第三方插件仓库」时请求网络。原始手动入口无预置仓库；全平台无后台更新、自动安装或远程脚本直接执行，不修改原生音乐业务。

新增可选官方商店入口与持久订阅，见 [插件商店 v1](PLUGIN_MARKETPLACE.md)。本文其余内容描述原始手动分发接口。

## 静态仓库格式

索引 UTF-8 JSON，最大 512 KiB、最多 128 条记录。同一 id + version 不可重复。发布记录字段：

    {
      "format": "sylphy.catalog.v1",
      "name": "我的插件仓库",
      "releases": [
        {
          "id": "org.example.hello",
          "name": "Hello",
          "version": "1.0.0",
          "apiVersion": "0.2.0",
          "description": "示例插件",
          "url": "./hello.sylphyplugin",
          "sha256": "<完整插件包原始字节的64位小写十六进制SHA-256>"
        }
      ]
    }

url 可以是相对索引最终地址的路径或绝对 HTTPS 地址。name/id/version 必须与实际包清单一致；apiVersion 必须受宿主支持。完整包摘要同时作为安装版本标识，涵盖脚本、权限、配置、UI 声明及所有静态资源。用户选择条目下载，先比对完整包摘要及清单，再展示实际下载地址、完整包摘要和实际申请权限。索引摘要只是完整性约束，不证明发布者身份。直接 HTTPS 链接也允许安装，无仓库摘要比对，明确展示这一点。

下载使用独立 HttpClient、标准 TLS、最多五次 HTTPS 重定向（不允许 HTTP、内嵌 URL 用户名/密码或 fragment）、不使用音源凭据或插件授权。索引上限 512 KiB，包上限 16 MiB，下载总时间 30 秒；关闭插件系统或应用时关闭在途客户端并拒绝过期结果。无自动下载、无后台索引缓存、无自动持久订阅；用户再次输入仓库地址检查或选择更新。下载 URL 可能包含服务器提供的临时查询参数，请不要公开分享含秘密的链接。

新版本仍须明确确认全部权限；相同 ID 不同版本使用已实现的替换与回滚流程，新版本保持停用。用户需要判断同 ID 包是否确由信任的开发者发布；没有发布者公钥绑定，不保证防冒充。回滚只恢复脚本与声明配置，不回滚插件私有数据和外部操作。

## 开发工具

Node.js 18+，无需 npm 依赖（TypeScript/ESM 项目可自行使用 bundler 输出单个 classic JS/IIFE，再打包）。

    node tool/plugins/pack.mjs examples/plugins/template/manifest.json examples/plugins/template/main.js hello.sylphyplugin
    node tool/plugins/catalog.mjs "我的仓库" catalog.json hello.sylphyplugin

pack 检查基础清单字段、API 版本、大小与 classic JS 语法（不执行代码），生成包和完整 SHA-256。catalog 从包原始字节生成索引和摘要；包文件应与输出索引部署在同一相对目录结构（工具要求位于索引目录内）。这些是轻量开发工具，不替代宿主完整清单/配置/权限校验或实机验收。SDK 类型见 examples/plugins/sylphy.d.ts，项目模板见 examples/plugins/template。无需官方发布服务。

## 当前边界

原始手动分发仍由用户主动操作；新增商店订阅、来源绑定与可选官方索引签名详见插件商店文档。没有后台检查或自动升级。平台仍默认关闭；不开发具体网络切换插件，不修改音源、播放器、媒体代理、缓存或数据库表。本轮云编译待确认，未运行额外测试或设备验收。

## 治理边界

参见 [插件平台设计哲学](PLUGIN_DESIGN_PRINCIPLES.md)。分发渠道可设定发布、披露、审核与下架规则，不将渠道政策作为所有插件的运行时能力限制；仍保留宿主必要的授权、隔离与资源保护。此处不宣称已建立新的审核制度。

API 0.2.0 的 pack 接受可选第四个参数 assets-directory，递归写入 assets/，生成 stored ZIP；catalog 读取相同 ZIP 协议。官方商店已下架历史 API 0.1.0 条目，仅保留最新正式版本；历史安装包仍保存在 Git 历史中。新宿主不安装旧格式包，不迁移插件包。
