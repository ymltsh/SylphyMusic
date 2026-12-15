# Plugin Root · 实验性宿主扩展

普通插件继续使用公共 API。需要干预应用内部业务流程时，开发者可在 manifest 的 permissions 中声明 `host.root`。它只适用于 Sylphy 进程内已经生成适配器的业务对象，无需手机 Root 或 ADB。内部标识、签名和行为会随版本变化。

## 授权与恢复

1. 在设置 → 插件管理中安装并启用插件。安装只记录申请，普通权限列表、更新、回滚均不会授予 Root。
2. 在插件管理右上角的插件设置中打开高级模式，返回插件卡片，打开「允许高级扩展」并确认。仅信任的插件才应获得此权限。它可读写搜索历史、修改外观、改变每日推荐刷新次数的读取结果，且可以结合另行获准的网络能力发送数据。
3. 关闭单个授权或全局高级模式会移除相应订阅并停止后续高级调用及 Hook。普通插件仍可运行。已交付的数据、已开始执行的原生操作和产生的副作用无法收回。
4. 每次应用进程启动时高级模式都关闭。单个插件会话结束后也必须重新授权，包括更新、回滚、重新启用和修改普通权限导致的重启。普通偏好与业务数据独立保留。原有插件启动异常保护继续生效。

## 在插件中使用

入口脚本同步注册 Hook。授权发生在启动之后，在命令或其他已派发回调中调用 `api.describe` 查看当前可用方法。运行时封存注册表后不能动态增加处理器。用发现结果开发时，将目标标识写入下一次加载的入口脚本。

```js
// 在 manifest.commands 声明 inspect 后，从插件工具运行。
sylphy.command('inspect', async () => {
  const api = await sylphy.call('api.describe');
  if (!api.methods.includes('root.discover')) return '尚未获得高级授权';
  return sylphy.call('root.discover');
});

// 只改变特定测试词在搜索历史中的写入值，不改变搜索请求。
sylphy.hook('root.before.SearchHistory.remember', ({args}) => {
  if (args.value === 'root-demo') return {args:{value:'Root 已生效'}};
});
```

| 方法 | 参数与行为 |
| --- | --- |
| root.discover | 返回 methods 和 state。方法包含参数名与类型或枚举值列表、返回类型。状态映射到写入方法标识，null 表示只读。 |
| root.invoke | 传入 {id,args}，args 为完整命名对象，无参数时可省略。直接调用原实现，不进入 Hook 链。 |
| root.get / root.set | 传入 {id} 读取，传入 {id,value} 经原始 setter 写入。沿用原生校验、存储和通知。 |
| root.watch / root.unwatch | 传入 {id}，监听时返回当前值，之后由预先注册的 hook('root.changed', handler) 接收 {id,value}。对同一状态重复监听只注册一次。取消监听返回 null。 |

状态标识引用宿主管理的单例，当前没有任意对象遍历、动态实例或跨会话句柄。状态变化通知复用有界邮箱，繁忙时可能丢失，可用 get 重新读取。无授权时方法不可见，直接调用返回 permission_denied。未知目标返回 unknown_method，参数类型或键集合不符返回 invalid_argument。

## 拦截语义

以 `root.before.<方法标识>`、`root.replace.<方法标识>` 和 `root.after.<方法标识>` 注册。输入包含 id 和 args，after 另含 value。返回 null 或不返回表示跳过。

- before 按授权顺序执行。返回 {args} 替换整组参数。
- replace 按授权顺序取第一个有效决策。{value} 替代原调用，void 用 {value:null}。{original:true} 终止替换，宿主用当前参数执行一次原实现。没有决策也执行原实现。不要在替换回调里再用 invoke 模拟继续执行，以免重复写入。
- after 逆序接收成功结果，可返回 {value} 改写结果。推荐刷新次数沿用原有允许值。原实现异常照常传播，不会重试。
- 单次链路从进入起共用 250 毫秒窗口，原生执行时间也计入窗口，但不强制中断原生调用。繁忙、超时、异常和非法输出跳过，迟到结果丢弃。已执行的 JS 仍受运行时预算约束。原调用开始前若已采纳的决策失去授权，回退到最初参数。嵌套原生调用在同一异步上下文内跳过拦截。同步渲染和音频实时路径不等待脚本。

## 生成与扩展

运行 `python tool/plugins/generate_root.py` 生成静态 Dart 子类、索引与类型适配，提交生成文件。Linux CI 运行同一命令加 `--check` 防止代码与索引漂移。应用在 SylphyApp 中使用这些子类，普通 UI 调用和对象内部的虚方法调用均能进入分发器。无活动授权时直接走 super。

首批覆盖 Appearance 的简单设置与切换、SearchHistory 的记录/删除/清空、RecommendationService 的每日刷新次数查询。可读状态包含匹配单参设置方法的外观属性以及只读 SearchHistory.entries。以运行时发现为准。

生成器识别限定形式的 Dart 源码声明，支持 Future 返回、简单位置参数、必填命名参数和本模块枚举。泛型业务对象、可选参数、私有方法、生命周期、文件选择、凭据、插件授权和数据库不在本次开放面内。扩展模块时审查对象的资源归属及业务不变量，在生成器中加入模块与构造参数，在装配处使用生成子类，复核生成差异和用户授权说明。无需为每个方法编写 Bridge API。后续方向见[原始规划](PLUGIN_ROOT_PLAN.md)。
