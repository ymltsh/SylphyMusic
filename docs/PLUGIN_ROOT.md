# Plugin Root · 实验性宿主扩展

普通插件继续使用公共 API。需要干预应用内部业务流程时，开发者可在 manifest 的 permissions 中声明 `host.root`。它只适用于 Sylphy 进程内已经生成适配器的业务对象，无需手机 Root 或 ADB。内部标识、签名和行为会随版本变化。

## 授权与恢复

1. 在设置 → 插件管理中安装并启用插件。安装只记录申请，普通权限列表、更新、回滚均不会授予 Root。
2. 在插件管理右上角的插件设置中打开高级模式，等待 5 秒后点击「确认开启」。返回插件卡片，打开「允许高级扩展」并确认。仅信任的插件才应获得此权限。它可读取曲库和搜索历史，修改本地歌单、收藏、播放队列、播放页模板和偏好，控制播放，改变推荐刷新次数的读取结果，且可以结合另行获准的网络能力发送数据。
3. 关闭单个授权或全局高级模式会移除相应订阅并停止后续高级调用及 Hook。普通插件仍可运行。已交付的数据、已开始执行的原生操作和产生的副作用无法收回。
4. 高级模式初始关闭。正常重启应用会保留开关和授权。仅当插件 ID 和安装包摘要匹配且仍声明 `host.root` 时，宿主才会在 `app.started` 完成后恢复授权。句柄和订阅不会跨会话保留。停用、卸载、更新或回滚插件会清除其授权。关闭高级模式、关闭插件系统或触发异常启动保护会清除全部高级授权。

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
| root.discover | 返回 methods、state、stateTypes。方法签名提供 parameters、可省略参数及其默认值 optional、返回类型 returns。state 映射到写入方法标识，null 表示只读。 |
| root.invoke | 传入 {id,args}，args 为按参数名组织的对象，包含所有必填项，无参数时可省略。直接调用原实现，不进入 Hook 链。 |
| root.get / root.set | 传入 {id} 读取，传入 {id,value} 经原始 setter 写入。沿用原生校验和存储。 |
| root.watch / root.unwatch | 传入 {id}，监听时返回当前值，之后由预先注册的 hook('root.changed', handler) 接收 {id,value}。对同一状态重复监听只注册一次。取消监听返回 null。 |
| root.open | 传入 {id,index?}，返回本次授权内的对象句柄。templates 需传从 0 起算的 index。 |
| root.snapshot / root.release | 传入 {handle}，分别取得 JSON 快照或释放引用。release 返回是否释放成功。 |
| root.original | 在 replace 回调内传入 {token}，等待这次调用的原生结果。 |

无授权时高级方法不可见，直接调用返回 permission_denied。未知目标返回 unknown_method，参数类型或键集合不符返回 invalid_argument。状态通知复用有界邮箱，繁忙时可能丢失。需要最新值时可用 get 重新读取。

## 对象与类型

基础类型包括 bool、int、double、String、32 位无符号 ARGB 颜色和枚举名。发现结果中枚举为合法名称数组，{nullable: T}、{list: T}、{map: T} 分别表示可空值、列表和字符串键的映射。可空参数仍可能必填，例如 PlayerLayoutStore.select 的 id 必须提供，null 表示恢复默认布局。PlayerLayoutStore.save 的 asNew 可省略，默认为 false。

- Appearance.libraryViewPreferences 是曲库视图偏好。写入必须带齐 view、sort、descending、songsByAdded、addedDescending。建议在现有快照上修改。保存的是偏好，当前打开的页面可能要重新进入才会读取。
- PlayerLayoutStore.active 非空时可打开，PlayerLayoutStore.templates 可按索引打开。布局快照使用 PlayerLayout v6 格式，经过原生模型解码、大小和业务约束校验。
- 同一授权重复打开相同位置的同一对象复用句柄。宿主使用弱引用，每次访问校验原对象与当前位置的身份。目标被替换、句柄释放后读取返回 stale_handle。停止会话或撤销授权会清空引用。插件可将 {rootHandle: handle} 用作 invoke 的单个参数值或 set 的 value，宿主取快照后按目标类型重新校验。句柄不能访问任意成员，也不能跨插件复用。

```js
// 在已授权的命令回调中执行。这里只读取，不修改偏好。
const handle = await sylphy.call('root.open', {id:'Appearance.libraryViewPreferences'});
try {
  const prefs = await sylphy.call('root.snapshot', {handle});
  return prefs.sort;
} finally {
  await sylphy.call('root.release', {handle});
}
```

## 拦截语义

以 `root.before.<方法标识>`、`root.replace.<方法标识>` 和 `root.after.<方法标识>` 注册。输入包含 id 和 args，replace 另含 token，after 另含 value。未作决定时返回 null 或不返回。

1. before 按授权顺序执行。返回 {args} 替换整组参数。
2. replace 按授权顺序取第一个有效决策。{value} 替代原调用，void 用 {value:null}。{original:true} 终止替换，宿主用当前参数执行一次原实现。没有决策也执行原实现。
3. 在 replace 内还可通过 root.original 等待原结果再改写。token 限当前插件和当次回调，回调结束或超时后失效，过期调用返回 expired_original。重复调用共用同一个 Future。原方法一旦启动就不再派发后续 replace，异常或非法输出也不会导致第二次写入。调用方应等待 original 结束。直接调用 root.invoke 会启动独立操作。
4. after 逆序接收成功结果，可返回 {value} 改写结果。推荐刷新次数沿用原有允许值。原实现异常照常传播，不会重试。
5. 当前拦截调用产生的状态通知会合并，在 after 结束后读取最终值并派发。相同内容不重复通知。独立的异步事件没有跨调用的顺序保证。

```js
sylphy.hook('root.replace.RecommendationService.dailyRefreshCount', async ({token}) => {
  const value = await sylphy.call('root.original', {token});
  return {value};
});
```

各阶段共用 250 毫秒等待预算，包含等待插件邮箱和脚本在 replace 中等待 original 的时间。宿主在阶段之间自行等待原生调用时暂停计时。队列满、超时、异常或非法输出时跳过相应决策。迟到结果丢弃，已经开始的原生操作不会被强行中断。脚本仍受运行时预算约束。原调用开始前若已采纳的决策失去授权，回退到原始参数。同一调用的嵌套原生方法跳过拦截。同步渲染和音频实时路径不等待脚本。

## 播放、曲库和本地歌单

### 播放目标

PluginPlaybackTarget 是 Android 与桌面 UI 共用的命令入口。命令随当前播放目标路由。play、pause、toggle、previous、next、seek、setSpeed、setVolume、toggleMute、setPlaybackMode 和 cyclePlaybackMode 保留原生实现。seek 的 target 是非负整数毫秒，倍速为 0.5 到 2，音量为 0 到 100。播放模式为 listLoop、singleLoop 或 shuffle。观察 playing、buffering、playbackMode、speed、volume、duration、queueLength、currentLibraryRef 等状态时使用已有视图通知，逐帧进度不进入插件邮箱。

setQueue、enqueue、enqueueAll、enqueueNextAll 接收来源和歌曲 ID 组成的 TrackRef，格式为 {sourceId,id}。重复引用保留。默认 setQueue 从第 0 首自动播放，可显式传入 autoplay 为 false。queueEntry、jumpTo、removeAt 按从 0 开始的索引操作。clearQueue 会清空当前队列。queueEntry 只返回歌曲快照，展示媒体没有本地身份时 ref 为 null。可先读 queueLength，再按需查询单项。

开始拦截时记录目标代次，原生操作开始前若目标发生变化则返回 target_changed。基于索引的操作还会检查队列。插件提供的引用复用普通插件 API 的曲库批量校验，播放引用还需来源启用、曲目存在且未拉黑。目标提供者不接收自己目标的播放拦截回调，直接通过 Root 命令请求自己的目标会返回 busy。系统媒体会话、音频线程以及绕过此入口的底层调用不在覆盖范围内。

### 曲库分页

LibraryCatalog.page 接受 query、offset 和 limit，默认偏移 0、每页 100 条，沿用原生每页 1 到 250 条限制。返回 {total,rows}。每行只提供 track、count、isFolder。track 含 ref、title、artist、album、durationMs、year 和 missing。不会提供来源连接信息、媒体地址或原始远端元数据。

before 可修改搜索词和排序。请复制原值，保留分页、视图、来源、分组与过滤范围。after 可返回 {order}，要求包含本页每个原始下标且恰好一次。插件不能注入歌曲或伪造总数。重排仅影响当前展示页，跨页排序应在 before 中改写查询。完整播放队列仍按原生队列查询生成。

```js
sylphy.hook('root.before.LibraryCatalog.page', ({args}) => {
  if (args.query.view === 0 && args.query.search === 'root-music') {
    return {args:{...args, query:{...args.query, search:'SylphyProbe'}}};
  }
});
sylphy.hook('root.after.LibraryCatalog.page', ({args,value}) => {
  if (args.query.view === 0 && args.query.search === 'SylphyProbe') {
    return {order:value.rows.map((_,i) => i).reverse()};
  }
});
```

### 本地歌单

LocalPlaylistActions.create 接受 name 和可选 tracks，返回 {id,name,kind}。rename 接受 id 和 name，append 接受 id 和 tracks，toggleFavorite 接受 ref。手动新建、本地歌单选择器、歌单重命名和本地收藏入口使用这些操作。追加歌曲保留重复条目。云端歌单、云收藏、导入、同步、冲突处理继续使用原有路径。歌曲、歌单与曲库页是只读结果快照，不可用 {value} 替换成自造对象。需要真实结果时可调用 root.original。

插件通过普通 Bridge API 发起的嵌套调用不再次触发 Root 方法拦截。没有为某个业务方法注册 Hook 时，该方法通常直接进入原生实现，避免为大队列创建无用的参数快照。

## 实际案例

**实际案例：** 唱片主题精选 0.6.6 通过 `PluginPlaybackTarget.next/previous` 的 Root Hook，在暂停时手动切歌完成后调用普通 `player.play` 接口，修复了滑动唱片切歌后不自动播放的问题。维护者实机验证成功，宿主保持 1.1.28，仅更新插件，无需重新编译或发布客户端。

## 生成与扩展

在仓库根目录执行以下命令，提交生成的 Dart 文件。生成工具独立锁定依赖，不进入应用运行时。

```sh
cd tool/plugins/root_generator
dart pub get --enforce-lockfile
dart run generate.dart
dart run generate.dart --check
```

生成器通过 Dart Analyzer 解析源码声明，从无名构造器、字段、getter、异步实例方法提取参数和类型，生成静态子类、签名与适配器，并更新 [TypeScript SDK](../examples/plugins/sylphy.d.ts) 末尾的 SylphyRootMethods 和 SylphyRootStates。Linux CI 通过 --check 检查结果漂移。SylphyApp 使用生成子类，未授权时直接走 super。未改写参数时保留原生参数对象。

当前覆盖 PluginPlaybackTarget、LibraryCatalog、LocalPlaylistActions、Appearance、DesktopPreferences、PlayerLayoutStore、SearchHistory、RecommendationService，合计 44 个方法与 52 个状态，以设备发现结果为准。Appearance.update 中涉及桌面歌词启用的调用走原生权限流程，插件不可修改此字段。文件选择、下载、凭据、数据库、授权与生命周期管理不在本次开放范围内。

### 通过标记接入

业务文件通过无前缀的相对路径导入 [root_contract.dart](../lib/core/root_contract.dart)。生成器扫描 lib 下的 Dart 文件并读取类标记。新增模块无需再编辑生成器的类名和路径表。

| 标记 | 适用对象 | 生成行为 |
|---|---|---|
| `@rootModule` | 有显式无名构造器的公开具体类 | 生成 Root 子类和 SDK 索引。仍需在宿主装配处使用生成子类，传入当前 PluginRoot 实例。 |
| `@rootBase` | 允许继承业务方法的父类 | 沿无前缀 extends 链解析实例成员，子类同名声明优先，遇到未标记父类停止。父类不会单独注册。 |
| `@rootModel` | 仅含公开 final 实例字段的简单数据对象 | 按无名构造器的 this.field 参数生成 JSON 编解码器和 TypeScript 声明。快照必须包含全部字段，包括有默认值的字段。 |

例如，SearchHistory 继承 _RecentHistory<String>。父类的 remove(T query) 和 List<T> entries 在插件侧仍为 SearchHistory.remove 的字符串参数和 SearchHistory.entries 的字符串数组。支持具体泛型父类参数、List、Map<String,T> 和可空类型。暂不展开带前缀的父类、mixin、接口或方法自身声明的泛型。

TrackRef 与 LibraryViewPreferences 使用生成的[模型编解码器](../lib/plugins/plugin_root_models_generated.dart)。解码时先校验字段集合和类型，再由 validateRootModel 校验非空身份、视图范围和排序选项。模型标记允许全部实例字段通过消息桥，含私有信息的模型须保留精简投影。Track、PlaylistModel 和 CatalogPage 仍只返回约定字段。模型转换不会自动授予对象句柄或开放任意返回类型。

提交时同步生成的适配器、模型编解码器和 SDK。复核授权说明、资源归属和原生业务约束。参见[原始规划](PLUGIN_ROOT_PLAN.md)。
