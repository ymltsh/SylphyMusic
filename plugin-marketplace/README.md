# SylphyMusic 插件商店索引

使用 GitHub Raw 提供 catalog.json，独立于 App 发布。开发者使用现有 pack.mjs 工具生成安装包，可通过应用中「插件仓库 → 投稿插件」直接进入关于页面同一官方 QQ 交流群（亦可复制群号），在群内分享文件、功能简介与版本信息。维护者决定是否收录，并更新固定提交或 GitHub Releases 地址及完整包摘要。不要使用 latest 或可变分支作为包 URL。开发者音源信息示例保留于 examples/plugins，不在面向用户的商店索引中展示。

索引沿用 sylphy.catalog.v1，新增可选 author、category。sha256 必须为安装包完整原始字节摘要。索引上限 512 KiB / 128 个版本记录。CI 静态检查清单与下载摘要，不执行插件 JS。

默认官方索引和 GitHub 插件包均走应用 API 设置中的 GitHub 加速地址（默认维护者提供的服务），不回退 GitHub 直连。未配置公钥时信任该 HTTPS 加速服务；包 SHA-256 仅保证与索引一致，并非发布者认证。可选的索引签名由维护者自行生成 Ed25519 密钥、离线保管私钥、提交 64 字节原始签名 catalog.json.sig，并在构建时传入 SYLPHY_PLUGIN_STORE_PUBLIC_KEY（32 字节原始公钥的 Base64）。签名失败不降级为未签名索引。签名覆盖 catalog.json 原始字节，更新索引时同步更新签名。私钥不得提交或上传。

示例签名命令（本地 OpenSSL）：
    openssl genpkey -algorithm ED25519 -out /private/store-key.pem
    openssl pkeyutl -sign -rawin -inkey /private/store-key.pem -in plugin-marketplace/catalog.json -out plugin-marketplace/catalog.json.sig
    openssl pkey -in /private/store-key.pem -pubout -outform DER | tail -c 32 | base64
    flutter build apk --debug --dart-define=SYLPHY_PLUGIN_STORE_PUBLIC_KEY=<base64>

当前没有生产公钥或签名配置；仓库 Actions Variables 中设置 SYLPHY_PLUGIN_STORE_PUBLIC_KEY 后，Build 与 Publish standard release 会将此值传入 Flutter 构建。必须先在 main 提交与公钥匹配的签名再构建。签名防篡改，不保证索引新鲜或插件安全；旧索引可被重放，客户端禁止普通商店降级。无需账户、后端或 GitHub API token。

## API 0.2.0 移植

现有四款插件已提供新版 stored ZIP 安装包；旧版条目保留以服务 API 0.1.0 客户端。客户端按自身 API 版本选择最新兼容版本，新版需重新安装授权，不迁移旧插件运行数据。唱片主题的三个唱片改为独立播放页组件，背景仍为页面样式。各版本均使用固定提交 URL 与完整包摘要，不替换历史包。
