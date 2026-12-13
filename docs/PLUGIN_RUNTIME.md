# QuickJS-NG 运行时（实验阶段）

此轮在原有 PluginRuntime SPI 后接入实际 JavaScript 解释器，不依赖 Node、WebView 或动态 Dart AOT 模块。上游固定为 QuickJS-NG v0.16.2 的提交 1ab8676f4b6d6d669baeb5f21790fb9734636a20；通过 CMake FetchContent 获取，构建静态 qjs 并链接自有 sylphy_qjs 动态库。首次原生配置需访问 GitHub。Windows 安装到 exe 同目录，Linux 安装到 lib，Android 由现有 externalNativeBuild 按 ABI 打包。MIT 原文随 assets/native_licenses 分发。不修改 pubspec、lockfile、音频引擎或数据库。

## 调用链

受信任宿主 -> PluginManager.startScript -> QuickJsRuntime -> Dart 工作 isolate -> C ABI -> 独立 JSRuntime / JSContext。

只有启动已批准插件时才加载动态库。入口是 UTF-8 单文件 classic script（最大 1 MiB）；TypeScript / ES module / npm 依赖应先打包为单个 IIFE。没有文件系统模块加载器、quickjs-libc、std/os、FFI 或 Flutter 对象。通过正式 Host API 已可授权 HTTP 和 JSON 存储，不在运行时硬编码业务策略。现有 smart-endpoint/main.mjs 是策略示例而非当前可加载入口。

### Guest API（实验契约）

    sylphy.on("app.started", async () => {
      return await sylphy.call("sources.list", {});
    });
    sylphy.command("demo.inspect", async () => {
      return await sylphy.call("sources.list", {});
    });

入口同步注册处理器；注册清单在入口运行后封存，重复或无效名称拒绝启动。sylphy.call 返回 Promise，异步宿主操作通过 JSON 请求 / 应答，权限仍由 PluginHost 校验。支持 event / command / hook / provider 四类注册，按实际订阅投递。manifest 命令必须对应实际处理器。Hook/Provider 已有通用宿主调度契约，但暂无业务扩展点调用，详见 [扩展平台契约](PLUGIN_EXTENSIONS.md)。没有 guest 原生定时器或后台常驻 Promise；可通过受授权的宿主任务 API 调度后续独立事件，参见 [事件与任务](PLUGIN_TASKS.md)；单次 dispatch 不再限制累计宿主调用次数；保留执行期限、32 个同时等待 Promise、Host 并发预算、VM 与通用 Bridge 约束。注册处理器不设独立数量上限，仍校验名称、重复注册及通用消息预算。

受信任 Dart 调用示例（实际安装入口通过已校验、已授权的脚本内容启动，参见 [插件安装与授权](PLUGIN_INSTALLATION.md)）：

    await manager.startScript(
      id: 'demo',
      entry: verifiedEntryPath,
      grantedPermissions: {'sources.read'},
    );
    final result = await manager.request(
      'demo', 'command', 'demo.inspect', null,
    );
    await manager.stop('demo');

## 资源与异常边界

每个 worker 的 VM 堆 64 MiB，JS 栈 256 KiB；每次 C eval / Promise job drain 250ms 时间预算、最多 1024 个微任务，使用 JS_SetInterruptHandler，并禁止阻塞 Atomics。单次输入 4 MiB（含协议转义），输出 1 MiB；宿主仍使用自己的 JSON 大小 / 深度 / 节点限制。调度预算仍由 PluginManager 管理（默认 30s；启动脚本预算仍为 5s）。正常停止发送 close，退出 worker 后才确认释放 VM；如果 native 执行无法返回，close 在 4s 后报错并隔离该会话，不强杀可能持有 native 资源的 isolate。宿主 I/O 仍需合作取消并排空。限制值需要实机调优。

JS 解释器是 C 原生依赖，工作 isolate 不等于操作系统进程沙箱，不能保证抵御引擎漏洞、原生崩溃或所有不可中断 builtin。仅在用户明确开启全局开关、安装授权并单独启用插件后运行相应代码，未声称安全生产可用。未来如果需要强隔离，在不变更公共消息协议的前提下替换独立进程后端。

## 交付状态

本轮提交了原生桥、工作 isolate 和三平台 CMake 包装，待 GitHub Actions Build 实际编译确认；未运行 analyze/test、设备检查或功能验收。当前已有默认关闭的本地插件安装入口、持久授权及显式启用后加载；真实端点切换或 SDK 稳定性承诺仍未实现。Build 成功也不能证明脚本执行、死循环中断或 native 加载已经通过功能验证。安装管理及脚本实际运行仍需设备验收。保持开发分支，不发布。


运行时可实现 PluginRuntimeHealth 向宿主报告空闲或执行期间的致命退出。管理器立即撤销该会话，清理任务并拒绝旧 UI；正常关闭不触发故障回调。详见 [故障与停用契约](PLUGIN_RELIABILITY.md)。
