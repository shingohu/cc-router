# CCRouter Managed 路由架构与混合导航规范

本文统一维护原生 Managed 的所有权、栈操作、Host/Outlet 与混合导航边界。当前实现不依赖 GoRouter，不提供 GoRouter attach；旧总设计和混合导航阶段方案保留于[归档索引](archive/20261024-consolidation/README.md)。首次接入按[接入指南](../skills/ccrouter-integration-development/references/first-integration.md)完成最小闭环；具体生成语法见[Route Contract](CCRouter-route-contract-design.md)和[注解校验](CCRouter-annotation-validation.md)。

## Flutter Navigator 行为兼容性约束

> 在没有显式声明额外导航策略的情况下，接入 CCRouter 后，应保持 Flutter Navigator 原有的可观察行为，包括页面栈、返回值、生命周期、回调次数、转场和手势。

这条约束适用于框架设计、实现、评审和 SDK 升级。应用或组件显式配置策略时，只有该策略声明的行为可以改变。例如，PopGuard 可以拒绝离页；允许离页时，框架内部的检查和重试不得让业务额外收到一次 `didPop=false`。

导航授权、结果和生命周期绑定到实际操作和目标 Route。返回等待期间，切换分支或改变子栈顶会使原 Shell 退出请求失效。手势授权只覆盖 Flutter 本次同步资格检查，同帧其他返回操作仍须独立判断。

> **导航状态的变化应限制在实际受影响的范围内。未发生变化的 Page、Route、Outlet 和 Shell 应保持原有身份与内容，避免无关导航操作触发业务 Widget 重建。**
>
> 框架应保留 Flutter 正常的依赖更新、生命周期通知、Host 主动刷新以及显式声明的刷新行为。

> **框架查询导航状态、判断手势资格或读取 Theme、平台、Route 和 Host 等环境信息时，不应给调用方、被查询的 Navigator 或其他 Widget 注册与其渲染职责无关的依赖。**

一次性导航决策、身份解析和配置初始化默认只读取当前值。生命周期绑定只订阅重新绑定所需的 Host 变化，读取当前 Route 身份时不订阅其显隐状态。渲染需要响应环境变化时，把依赖放在实际使用该值的组件上。检查范围包括 Flutter 构造函数和工具方法间接读取的 MediaQuery、主题及本地化信息。

`CCRouter.navigatorOf(context)`、导航操作的 `context:` 和 `resolveOutlet` 按调用位置解析 Host。需要响应 Host 替换时，Host UI 显式使用 `CCRouterApp.of` 或 `maybeOf`。弹窗创建时读取当前遮罩文案，Cupertino 遮罩按当前亮度选取 Flutter 定义的色值。弹窗正文仍使用实际构建位置的 Context。

区分 Route 类型与转场平台。显式指定的 Route 类型优先，默认类型按最近的 MaterialApp 或 CupertinoApp 选择。判断 Material 手势和转场平台时尊重局部 `ThemeData.platform`，直接使用 `Platform.isAndroid` 会忽略应用覆盖。只读 Context 限同步查询使用，禁止缓存或交给 builder。Flutter 3.44.9 在调试模式下解析 `CupertinoDynamicColor` 需要真实 Element，框架按亮度读取 `kCupertinoModalBarrierColor` 的具体 `Color`。升级时核对动态颜色的各个变体和实际色值。

> **Route、Outlet 或 Shell 退场期间，实际渲染内容未变时应保留已有 Widget 和 Navigator 身份，避免逻辑状态清理触发退出子树重建。**

> **以最终渲染输入决定是否更新。同一 Navigator 的 Page 对象、顺序、配置和渲染所有权都未变化时，应复用已有渲染结果，保留各次导航的事件、结果和生命周期语义。**

预测返回先筛选活动 Navigator 的当前 Route。Managed 和自建 Navigator 都按当前祖先 Route 检查遮挡，开始和提交时分别读取最新状态。Managed 已因覆盖取消的手势不会在弹窗消失后恢复。创建 Route 时按调用位置读取平台，转场组件继续订阅 Theme 变化。页面生命周期只在存在订阅者时解析所属 Route。

根级 `go` 或 `reset` 移除整个 Shell 时，在提交前保留现有分支的渲染内容。Flutter 处理移除前若同帧重新进入，可继续使用同一结构 Route 并更新各分支。Flutter 已开始移除时，旧 Shell 应让出 Navigator 键，不能与新 Shell 同时挂载同一分支。单独替换分支、保留目标 Shell 的重置、精确关闭和 shutdown 仍遵循各自的资源释放规则。

同帧切换分支又切回时，如果选中分支和各分支占用情况都未变，可复用 Shell 布局。每次激活、显隐和地址通知仍按原有时序交付。Router 处理地址通知时可以重建，不能因此重建未变化的分支。Host 在 Shell builder 中主动订阅的依赖仍会生效。

Managed Store 在一次导航提交时合并同一分支的变更，按变化的 Outlet 和 Shell 分发渲染通知。根页面覆盖和返回时，复用同一 Navigator 内保留的 Shell Page 和 Route。替换分支唯一页面时，如果根页面顺序和 Shell 布局保持不变，只更新该分支的 Navigator。

分支 `replace` 一次提交旧 Entry 的移除和新 Entry 的加入。根页面或其他 Shell 覆盖目标 Shell 时，替换已有分支栈顶保留原有根栈顺序、前台 URL、焦点与返回目标。后台 Navigator 的自动聚焦不能改变返回归属。跨 Shell 的 `push` 仍会提升目标 Shell。外层 Shell 退出时，退场布局一并保留选中分支、各分支的 Pages 和 `hasEntries` 快照。逻辑结果按正常时机交付，退场正文的 Route Scope 保留到转场完成。

单独改变焦点或可见区域时，继续更新返回判定与显隐事件，保留各 Navigator 的页面栈和正文。Router 根据当前位置对应的 Entry 变化报告地址，关闭后台分支内的页面不会重复上报前台地址。同一 URI 的新 Entry 仍要上报。

Shell 根据选中分支、各分支是否为空和退场状态更新布局。每个 Navigator 独立更新自己的 Pages。外部弹窗关闭与同一 Navigator 的 Push 同帧发生时，只额外刷新刚露出的 Managed 页面。Host 主动替换 `CCManagedOutlet` 时刷新该 Outlet 的底页和目标页。Flutter 依赖变化、转场和生命周期照常生效。

验收时，在相同 Flutter SDK、平台、路由类型和初始栈下，对纯 Flutter Navigator 和接入 CCRouter 的应用执行相同操作，比较受影响的行为。

- 移除或替换页面后，核对页面栈、返回值及完成时机。继续进退栈，确认已移除的页面不会重新出现，退场中的正文仍能访问其 Route Scope。
- 返回时，核对 `maybePop` 的处理与冒泡结果、`LocalHistoryEntry` 的消费，以及 `PopScope` 回调的次数、顺序和参数。
- 转场和手势分别覆盖完成与取消，核对页面状态、生命周期和结果交付。
- 核对保留的 Page 和 Route 对象身份，分别统计 Store 监听器调用次数，以及 Navigator、Shell 布局、目标 builder 和正文的重建次数。覆盖同帧导航、跨分支操作、Host 主动刷新和业务订阅变化。
- 在多个分支各压入多层原生 `MaterialPageRoute`，分别验证默认路径和预测返回取消后的根弹窗开关、整个 Shell 退场。统计非活动分支和被覆盖页面的构建次数。同一 Navigator 变更 `pages` 时，以 Flutter 声明式 Navigator 为对照，保留 Flutter 自身的 Route 更新。
- 验证根级 `go`、`reset`、同帧及退场动画中重入，自建 Navigator 的手势探测，RouteFactory 调用方局部 Theme 变化，以及同帧打开临时页面再激活原页面。
- 对照 Material 和 Cupertino 的原生弹窗，核对遮罩色值、无障碍文案、关闭策略和结果。弹窗退出后分别改变键盘高度、尺寸、明暗、主题和语言环境，检查调用方重建次数。对 Managed 和外部 PageRoute 分别统计显隐回调与订阅者重建次数。

以上是设计与验收要求。尚未满足的行为应记录为框架兼容性问题，优先在框架内修复，保留已有业务调用方式。当前支持范围以接入文档和实际验证结果为准。

## 1. 所有权与 API 分层

这里的 **Managed** 指由 CCRouter Runtime 统一管理路由状态与生命周期，不是托管整个 Flutter App。
CCRouter 自有 Managed Stack 是导航事实来源，Flutter `RouterDelegate + Navigator.pages` 是渲染投影。Runtime 负责契约解析、策略、Entry identity、结果与 Scope；Managed Backend 负责 RouterConfig、各 Outlet 页面投影和 Flutter Route 的精确关联。Runtime 仍由应用 Composition Root 显式初始化和关闭；业务不得修改后端页面列表或 Flutter 内部 match tree。Flutter 或第三方 Navigator 创建的页面属于 Foreign Route，不获得 Managed Entry、Scope 或 typed result。

| 调用方 | 入口与职责 |
| --- | --- |
| 业务组件 | `ccrouter.dart`、自身生成 Client/Intent、公开 contracts；导航使用 `CCRouter.navigator` 或 `CCRouter.navigatorOf(context)` 返回的 `CCNavigator` |
| Composition Root | `ccrouter_host.dart`；Assembly、初始化/关闭、Backend、Shell、全局策略和外部 ingress |
| 自定义 Backend | Host-only Adapter SPI；明确声明可选能力，执行 Runtime 已校验请求 |
| 生成代码 | Generated SPI；业务不能手写身份或通过 SPI 绕过依赖 |

普通应用的唯一推荐 Host 路径是 `CCRouterHost.initialize` 加
`CCManagedRouterApp`。`CCRouterApp.managed` 与显式 Backend 组合只用于高级 Host、
自定义 Shell/Outlet、MultiHost 或测试；业务组件不得导入 Host/Backend SPI。该分层减少
首次接入时的选择数量，但不删除高级能力。

默认 Runtime 由应用 Composition Root 创建和关闭；导航 Host 的卸载不等于 Runtime shutdown。Session 的业务操作与 Runtime 生命周期分开。跨组件页面通过 Route Contract 协作，不导入目标页面实现。测试使用真实测试 Host/Backend，不为方便让业务访问 Core Runtime。

## 2. Host 接入与渐进迁移

新应用在初始化同一个 Assembly 后使用便捷入口：

```dart
import 'package:flutter/material.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'ccrouter_host.dart'; // 当前 Host 的稳定生成 barrel

void main() {
  CCRouterHost.initialize(hostAssembly: ccrouterGeneratedHostAssembly);
  runApp(const CCManagedRouterApp());
}
```

示例中的生成 barrel 路径以本工程输出为准。该 Widget 从初始化时的 Catalog 创建由 CCRouter Runtime 管理路由状态的 Managed Backend，组合 `CCRouterApp.managed` 和 `MaterialApp.router`；不隐式初始化或关闭 Runtime。主题、国际化等非路由参数可以直接配置，路由配置由 Backend 唯一拥有。

复杂 Shell 使用一次性的 `backendFactory`；高级 Host 可直接组合 `CCManagedRouterBackend`、
`CCRouterApp.managed` 与 `MaterialApp.router(routerConfig: backend.routerConfig)`。Catalog
必须来自同一 Assembly，不在业务门面开放覆盖。挂载后 Backend 构造输入不可原地替换。
更换配置时先卸载旧 App、等待 `CCRouterHost.shutdown()`、
重新初始化 Runtime，再挂载新 App／Backend；仅换 Key 不会转移所有权。managed 和
HostBinding 共享装配预留，拒绝复用仍被持有或清理中的 Backend／Adapter，不销毁原 Owner 资源。
TestHost overlay 在 managed 接管资源前拒绝该入口；便捷 App 不调用 Backend factory。

已有应用可以在局部功能区挂载 `CCManagedOutlet`，逐步迁移页面，保留外围 Navigator。Managed 页面始终经 CCRouter 操作；普通局部 Dialog/BottomSheet 可继续使用 Flutter API。当前没有接管任意外部 Router 的通用 attach，也没有 Navigator 1.0 Backend。

`initialLocation` 默认是可信 Host fallback `/`；平台非根启动地址优先，按外部入口校验。显式 `overridePlatformDefaultLocation: true` 才忽略平台启动链接；`initialLocation: null` 始终读取平台 URI 为外部输入。自定义 Factory 必须传递这两个字段。辅助 Host 的固定首页应显式强制 fallback，避免再次消费主 Host 的平台链接。

## 3. 路由身份、地址与参数

Route ID 是稳定能力身份，Pattern 是地址匹配/生成规则，RouteEntry 是一次实际打开的实例。同一 Route ID 可以有多个 Entry；不能用路由名、当前栈顶或相同 URI 代替实例 identity。

支持 Path、完整 URL、custom scheme、多 Pattern alias 和只匹配的 Regex。Path/Query 由对应 Codec 校验与转换，Query 支持标量、enum、集合及自定义 Codec，具体限制以注解规范为准。Regex 兼容入口不保证反向生成。typed Intent 的参数与 Pop 结果由生成 API 约束。

不要先对完整 URI 字符串做 decode，再匹配；Path segment 与 Query 在结构层处理。外部可分享字段放 Path/Query；`@CCExtraParam` 仅传进程内强类型对象，不用于 Deep Link、跨进程或恢复，不写入诊断。参数类型错误使用脱敏的标准错误，不输出原对象。

## 4. 导航操作

| 操作 | 栈与完成语义 |
| --- | --- |
| `push` | 新增 Entry；Future 等待该 Entry 的 typed Pop 结果 |
| `replace` | 替换当前 Managed Entry；等待替换页的结果，不是任意位置替换 |
| `go` | 按目标 location 重建声明式栈与父链；不提供 typed Pop 结果 |
| `reset` | 明确重设根位置，并按声明重建必要父链 |
| `open` | 动态 URI；默认 push，可选 Go；后端接受即完成，无 typed Pop 结果 |
| `maybePop` | 尊重框架 Guard、实际 Flutter Route/PopScope、LocalHistory 与 foreign Popup |
| `pop` | 业务显式返回；先校验结果类型，错误类型不移除页面 |
| `canPop` | 查询当前目标的可返回状态，不预先执行 Pop |
| `close` | 按 handle 精确关闭实例；独立结果状态与 Guard 规则见[精确关闭](CCRouter-targeted-close-design.md) |

`go/reset` 是声明式位置切换，不能当成“逐页执行 maybePop”。需要权限失效后逐页重校验，使用[路由重验证](CCRouter-route-revalidation-design.md)。不要用多个操作拼出并声称具有事务保证的 `pushAndRemoveUntil`；原子组合栈和任意位置 replace 尚未提供。

同一个实际 Route 同时只接受一项未完成的 Managed `maybePop`；重复请求被消费，不排队回退下一页，不覆盖结果。不同 Outlet 独立返回；等待中 push、close、卸载或 shutdown 不能把别的操作的移除归给旧请求。

## 5. Host、Outlet、Shell 与调用点定位

一个 Host 表示独立导航树，不等于原生 Window。大屏左右分栏、Bottom Tab、自适应布局通常用一个 Host 的多个 Outlet；确有独立 Router surface 时才使用 `CCManagedMultiHostBackend.managed`。

Composition Root 通过 `CCManagedShellBinding`、`CCManagedOutlet` 显式声明拓扑。每个命名 Outlet 只能归属一个 Shell，不能使用保留的 `root`；同一 Outlet 的 Navigator Key 只挂载一次。生成器不猜布局或 Tab。

业务 `push/replace/go/reset/open/pop/maybePop/canPop` 可传调用点 `context`。框架同步解析稳定 Host/Outlet ID，不保存 BuildContext；解析失败报错，不猜另一个 pane。目标显式声明的 Host/Placement 保持权威，Context 不把 Shell/parent 强制改成 root。

同一组件反复导航时，使用 `CCRouter.navigatorOf(context)` 获取绑定当前 Host/Outlet 的
`CCNavigator`，后续调用无需重复传 Context；所有操作仍经过同一 Runtime 管线。
在目标 Navigator 内的 build、didChangeDependencies 或交互回调中获取，不在 initState 获取。
对象不保存 Context、Navigator 或 Runtime，无须 dispose；组件移动到其他 Host/Outlet 后重新获取。
显式目的 placement 仍优先，`pop` 仍返回绑定区域，`close` 仍按 handle 精确定位。
若另传 per-call Context，必须解析到相同 Host/Outlet，否则同步抛出
`CCNavigationOutletResolutionError`，不会重新绑定。

绑定对象属于原 Host 注册轮次。Host 注销或 Runtime 关闭后，全部操作同步抛出
`CCRouteCancelledError`（`code == 'host_detached'`）；同名 Host 或 Runtime 重建不能复活旧对象。
页面退出或 Outlet renderer 卸载本身不会使其失效，它不代替页面异步任务取消。
具体用法与入口选择见 [README](../README.md#buildcontext-与-outlet)。

使用未绑定的 `CCRouter.navigator` 且不传 Context 时，使用调用开始时的 active Host fallback。Host 的 Pointer/Focus 接入可调用 `activateHost` 更新默认目标；一次操作已固定的归属不会因异步拦截、redirect、recovery、defer/resume 期间焦点改变而漂移。原 Host 退役则取消，不把旧请求转给同名 replacement。

同名 Host 重开属于新的注册轮次；动态绑定失败也会撤销 Runtime 已观察到的临时 Host 生命周期
和活动 Backend 状态，旧 scoped navigator 不会复活。MultiHost 丢弃子事件重复／倒退的 sequence，
保留跳号以报告 desync；聚合器自身事件不推进子序列基线，新注册独立计数。
解绑／销毁回调返回前旧 Adapter 仍由旧注册持有；同名重建必须使用新 Adapter。子事件与
聚合 Outlet 事件每次投递前复核注册身份，避免重入注销后污染 replacement；显式 detach 完成投递。
普通 Backend／Outlet 事件在监听者同步重入时按 FIFO 投递，detach 仍为同步终止边界。
operation 去重不阻止有效 sequence 推进；过期事件不占用 operation ID，真实缺口始终更新健康诊断。
初始快照描述读取开始时的活动栈，读取期间事件在导入后按 FIFO 重放。快照 Entry 版本的最大值
仅作为判旧下界，不作为实时连续性基线；MultiHost 先在子域判旧，再映射聚合读取边界。
无序号时以交付顺序为准，不能保证识别延迟旧报告。
退出监听登记前已预留 Scope 关闭任务，shutdown 会等待异步销毁；shutdown／Host detach
均可中断退出监听，不依赖额外 UI 帧。
聚合 backend Entry ID 是不透明身份，不能与子后端原始 ID 混用。聚合器不负责原生窗口创建、Flutter View 映射或平台关闭手势。动态注册、注销、shutdown 和异步等待的边界按[接入模式](../skills/ccrouter-integration-development/references/implementation-patterns.md#multiple-hosts-and-shells)执行。

Shell 支持保留分支与跨 Shell push。返回先处理当前选中 Outlet，再在允许时退出外层 Shell 揭示来路；同一 Shell 重入复用保留容器，不创建第二套 Outlet Navigator。分支激活更新 URL；独立 pane 焦点只改变默认 Back 目标。关闭被覆盖的种子 Entry 不撤掉仍被其他 Entry 使用的 Shell。

应用决定 breakpoints、折痕和可见 pane。在 Host 边界调用 `setActiveOutlets(hostId: ..., outlets: ...)` 同步可见性；它不激活 Host、不导航、不删除 Entry 或 Scope。输入必须非空、唯一、非空白，无效输入不改变状态。

独立 pane 的本地底层 UI 可用 `CCManagedOutlet(baseBuilder: ...)`；该 surface 没有 Managed Entry、结果或 Route Scope。从它的 Context push 仍进入同一 Outlet；需要 Route Service 的页面应声明为 Managed Route。

## 6. 父链重建与外部入口

Managed Go/Reset/Open-Go、启动和浏览器位置变化，按 `parentRouteId` 先构建祖先到叶子的完整计划。每个父页用自己的 Codec 从子页 Path/Query 重建参数，不复制 Extra；缺少必填数据、依赖无法重建的 Extra、取消或失败，均不改变原栈。

祖先策略先于目标执行；redirect 重新规划，defer/resume 重新验证。每个安装的祖先有独立 Entry 与 Scope，没有业务调用者等待其 Pop 结果。普通 push/replace 不自动补祖先。自定义 Backend 通过可选 `CCNavigationParentStackAdapter` 接受计划，必须在修改前拒绝不支持的事务。

外部入口只能进入显式允许 Deep Link 的目标；结构父页不因此变成公开入口，其策略仍收到原始 external origin。URI 的绝对/相对形式不决定信任。Host 负责平台、通知或扫码 ingress 与 allowlist；`CCNavigationSource` 只是脱敏归因，不能绕过 policy。

三个 `CCDeepLinkIngress` 入口返回只读 `CCDeepLinkAcceptanceReceipt`，在原有 Backend
acceptance Future 成功后返回本次调用及最终 Entry 的身份，不查询最新栈。`navigationId`
属于调用方，`entryNavigationId` 属于实际 Entry producer；singleFlight 跟随者保持独立调用
身份并共享 Entry。`routeId` 表示 redirect／failure recovery 后的实际目标。defer 等待 resume，
拒绝、取消仍抛错；acceptance 不承诺页面可见、业务成功或 Entry 仍存活。receipt 不持有
Scope、业务参数或关闭权限，Host 自行拥有业务 ID 映射和清理。普通导航结果通道、并发策略
和 Adapter SPI 保持不变。

返回类型升级仅保证忽略返回值的普通 `await` 和 `async/await + try/catch` 用法无需转换。
旧 `catchError` 若以 void/null 返回来消化失败，必须先用 `.then<void>((_) {})` 转换
（不需要 receipt 时）；声明 `Future<void>` 变量或转发函数并不改变 Future 的运行时泛型，
拒绝或取消时可能新增抛出 `ArgumentError`。需要 receipt 的调用应使用 `try/catch`。

动态 `open` 的 push/go 是栈行为，与 origin 独立。运行中的通知或扫码通常 push，保留原 Tab 返回；需要重建层级时选 Go。每个 Host 的新平台/浏览器位置取消旧 ingress，包括新 URI 已等于当前位置；迟到结果/错误被消费，不影响其他 Host 或普通业务 push。

## 7. 策略、并发与回退

Interceptor 负责进入前 allow/cancel/redirect/defer；PopGuard 是同步退出决策；Aspect/Lifecycle 是观察；Failure Policy 决定特定失败如何恢复。观察回调不执行策略，框架回调中不通过重入导航替代返回决策。

Host 可配置并发策略：默认 allow；singleFlight 共享同类在途执行；rejectDuplicate 拒绝同类重复。identity 包含 origin、Host/Outlet、operation、Open mode、routeId、URI；携带 Extra 不去重。各调用者保留独立观察身份和 error Zone；共享失败不能丢失原错误/堆栈。

Host/Session/Runtime 或原调用 Owner 结束后，旧策略等待、Failure Policy、deferred continuation 与并发 gate 必须结束；晚到结果不能提交到 replacement。框架结束等待不代表能强制停止外部 Future，应用仍须按取消 token 清理请求。登录恢复等具体流程见[生产场景](../skills/ccrouter-integration-development/references/production-scenarios.md)。

返回协调、页面异步确认、iOS 跟手与 Android 自动桥统一见[返回协调与平台手势](CCRouter-predictive-back.md)。`close` 不使用当前栈顶替代目标；不支持时不能降级成 pop 关闭别页。精确关闭和策略失效批量处理分别保留独立规范。

## 8. Entry、渲染与 Scope 生命周期

初始 Managed 页面与后续页面一样拥有 Entry 和 Route Scope。普通 Pop 先结束逻辑 Entry 与结果，退出渲染和 Scope 保留到 Flutter 转场完成，避免动画中重建访问 Service 时黑屏；业务不得在退出期启动新工作。精确 close 和仅剩 foreign anchor 的路径按其语义及时释放资源。

当原生操作移除最后一个 Managed Entry，Outlet 中仍然存活的原生 Route 可以维持 Shell 和子 Navigator。原生替换先登记新 Route 再移除旧 Entry，观察事件仍按移除、压入的顺序交付。外层 Shell 实际退出时，子 Route 不会再次创建 Shell。

只有选中分支在本地退到栈底后可以退出 Shell。对未选中分支发起的返回以该分支为边界，未处理的回执保留请求的 Outlet。页内历史在等待期间消失时，原先跳过的离页 Guard 必须在冒泡前补做。仅消耗页内历史时，无论所属 Route 是否由框架管理，均报告未移除。

子 Navigator 冒泡和外层 Shell 提交返回前，框架核对选中 Outlet、Entry 和子 Route，确认子页面仍允许冒泡。目标改变时，原请求以已处理、未移除结束。等待中的 `maybePop` 不预存返回值，实际退出由 `Route.popped` 交付结果。

Shell 外层退出时，已渲染分支与 Scope 保留到转场完成。途中重新进入同一 Shell，旧 renderer 交出 Outlet 渲染权，不能争用 Navigator Key 或清除新 generation。卸载与 shutdown 结束渲染等待，不依赖下一帧；可选退出 SPI 使用可解绑回调，不能永久用 Future 持有 Runtime。

待关闭的 Route 以结果数据汇合，包括原始错误与堆栈，因此另一 error Zone 的 shutdown 也能等待其完成。退出监听解绑回调重入 shutdown 后抛错，不得阻断 Adapter、App Scope 和 Backend 的后续清理；各 shutdown 调用方在自己的 Zone 收到清理失败。
批量移除会在单个 Adapter release 抛错后继续处理全部 Entry、状态终结和 Scope 关闭；
Host detach 仍完成 Backend ledger 清理。shutdown 返回首个原始清理错误，业务 `go/reset`
继续保持既有脱敏 Adapter 错误语义。导航失败后的清理错误不覆盖主错误或跳过终态；
同步 release 错误与异步 Scope 关闭合并到同一结果，重入 shutdown 等待关闭后恢复首错。
初始化回调启动销毁后不能重新启用 Runtime；TestHost overlay 在 managed 资源接管前被拒绝。
生命周期 Binding 解绑的首错不会被后续 Runtime／Adapter／Backend 清理失败覆盖。

Renderer 真正卸载会释放 Route 关联、Guard 绑定、foreign 记录与页面 top 观察，不关闭保留的 Managed Entries、Scopes 或业务结果。重挂使用新 renderer generation 投影当前 Stack，不重放完成的启动 Go；已 dispose 的 Widget State/foreign Popup 不会恢复。同帧移动与真正卸载区分，前者保留原 Navigator 与 native gate。

Scope-owned Service、共享 readiness 和清理在 Host 上下文运行，不保留首次调用者任意 Zone 值。资源归属、释放顺序和初始化失败回收见[Service 生命周期](CCRouter-service-lifecycle-design.md)。所有结果只完成一次；旧 backend callback 不得修改新 Entry。

## 9. Foreign Route 与非 Route UI

普通 Flutter Dialog、BottomSheet、Popup 和外部 Navigator Route 以 foreign identity 观察；返回优先处理真正顶层 Route，不让底页 Guard 拦截上方弹窗。它们不建立 Managed Scope，也不借用底页 Scope 拥有独立资源。

同一 Managed Navigator 的 `didPop`、`didRemove` 和 `didReplace` 在解绑前按实际 Route 确认退出。Adapter 同步移除对应 Entry，采用 `Route.popped` 交付原生结果，等待 `TransitionRoute.completed` 后释放退场 Scope。重复通知不重复完成结果。直接 Pop、移除和替换属于已执行的操作，Observer 无法追溯拦截。

Flutter 3.44.9 的 `onDidRemovePage` 可能先于 `NavigatorObserver.didPop` 到达。前者只安排微任务兜底，给同步 Observer 留出登记原生结果和退场资源的机会。反过来，移除事件也可能早于异步 `maybePopOutcome` 回执。Runtime 按请求时的目标身份核对迟到的回执，即使诊断历史容量为零也能识别已处理的退出。身份缺失或冲突仍须记录诊断。

原生替换或清栈后仅剩命令式 Route 时，Renderer 保留当前 Navigator 的 pages 列表身份，释放已移除的页面内容。这样可以满足 Flutter 对非空 pages 的要求，也避免空白占位页覆盖原生 Route。新 Managed Page 入栈时恢复正常投影。

有 PopGuard 的 Route 先沿用 Flutter 的 `popDisposition`，保留首屏冒泡、LocalHistory 和本地拒绝。原生 `maybePop` 请求实际离页时，框架在 Flutter 通知 `PopScope` / `Form` 前同步判断策略，放行后只交付成功通知。Runtime 已批准的返回只对本次操作和目标 Route 生效。

调试面板可以读取 `CCRouter.runtimeHealth`，观察当前 Managed Entry、退出中 Entry、挂起请求、
Backend ledger、已跟踪 Host 生命周期、观察队列和生命周期计数。健康摘要是只读的瞬时快照，不改变栈，
也不把无 Runtime identity 的 Foreign/opaque backend 事件解释成直接 `Navigator.pop`。

LocalHistory 由实际 Flutter Route 的返回流程协调；系统/业务 maybePop 只能移除一次。精确 close 则按目标身份执行，不消费覆盖 Popup 或 LocalHistory。关闭最后一个 Managed Entry 仍保留覆盖的 foreign Popup；空 anchor 在最后一个 Popup 真正离开后回收。

精确关闭的目标只有在栈底且仍需承载原生覆盖层时才保留空锚点。下方已有原生 Route 时，由它承接返回。原生移除或替换空锚点后，Adapter 按框架 Page 身份撤销对应记录，后续渲染不再插回空白页面。

Host 的 `foreignRouteBridge` 用于报告无法由内置观察覆盖的第三方 Route。返回的不透明 handle 只用于诊断关联，push/replace/pop/remove 报告不执行导航、不创建 Scope、不完成业务结果。已被内置 Observer 覆盖的 Route 不双报；opaque 非 Route UI 显式报告，不按 Widget 文本猜测身份。

Route/Context/payload 只在必要的活动期关联，退出、替换、移除、卸载与 shutdown 后释放。历史诊断只留脱敏值，不保存 Flutter Route、Widget、Context、完整 URI 或业务参数。

## 10. 能力边界与验证入口

当前有 Managed Navigator 2.0、Shell/多 Outlet、MultiHost、typed result、精确 close、策略重验证和可选返回桥。自定义 Adapter 必须对不支持能力给明确结果，不可先部分改栈再失败。

未提供：Navigator 1.0 Backend、任意外部 Router attach、原子组合栈、任意位置 replace、原生多窗口桥、完整 restoration、动态组件治理。应用布局、恢复需求采集、产品埋点和供应商 SDK 由应用拥有，不进入框架待补齐清单。

现行能力与 Demo、自动化、真实平台的对应见[验证索引](validation/README.md)。自动化通过不等于 macOS/Android/iOS 所有手势和长期性能均重新验收；结论以每份报告日期、源码与环境为限。扩展触发见[后续工作](CCRouter-future-work-plan.md)，发布条件只看[Release Readiness](CCRouter-release-readiness.md)。
