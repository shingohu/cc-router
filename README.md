<p align="center">
  <img src="docs/brand/ccrouter-icon-v1/ccrouter-icon-dark.svg" alt="CCRouter" width="128" height="128">
</p>

# CCRouter

[简体中文](README.md) | [English](README.en.md) · [查看图标设计](docs/brand/ccrouter-icon-v1/README.md)

CCRouter 是一个面向 Flutter 大型应用的组件化运行时与类型安全路由框架。它把组件装配、路由契约、导航策略、生命周期、跨组件能力调用和诊断统一到稳定的 Core Contract。默认 Managed Backend 使用 Flutter `RouterDelegate + Navigator.pages`，不再依赖 GoRouter。

**术语约定**：本文中的 `CCRouter`、`ccrouter`、`cc` 和 `CC`（不区分大小写）都指当前
CCRouter 框架。代码包名、Dart 类型名、CLI 命令、环境变量和文件路径仍必须按实际拼写使用，
例如包名 `ccrouter`、类型 `CCRouter`、命令 `ccrouter generate`。

本文中的 **Managed** 指“由 CCRouter Runtime 统一管理的路由”：Runtime 负责路由解析、策略、Route Entry、Route Scope、结果和 Host/Outlet 栈，Managed Backend 将这份状态投影到 Flutter Navigator。Managed 描述的是路由所有权，不表示 CCRouter 会托管整个 App，也不改变 `CCRouterHost.initialize` 与 `CCRouterHost.shutdown` 由应用显式调用的 Runtime 生命周期。Flutter 或第三方 Navigator 创建的页面属于 Foreign Route，不能获得 Managed Route 的 Entry、Scope 和 typed result 语义。

第一次接入或验证真实业务时，先阅读[首次接入指南](skills/ccrouter-integration-development/references/first-integration.md)，
完成一个 typed Route 的生成、调用、失败与释放闭环，再按需要查阅下文的高级能力和工具维护规则。

接入中发现框架缺陷、能力不足或文档问题，可以到
[GitHub Issues](https://github.com/shingohu/cc-router/issues) 反馈。
请先搜索已有记录，附上版本、预期与实际行为、最小复现及脱敏诊断；已确认缺陷和能力建议
分别说明。详细模板见[接入反馈指引](skills/ccrouter-integration-development/references/production-scenarios.md#reporting-integration-feedback)。

当前版本为 `0.1.0`，适合在本仓库 Workspace、Demo 和受控业务试点中验证。所有 Package 目前均为 `publish_to: none`，尚未发布到 pub.dev 或私有 Hosted；接入外部工程前需要先完成正式发布，或使用受控 Git 依赖。不要把本仓库的 Workspace 依赖写法直接复制到另一个仓库。

团队可以不依赖 pub.dev，通过 Git tag 或完整 commit SHA 安装 CLI。Git 仓库根目录包含
`ccrouter_generator` 时，使用 `--git-path`：

```sh
dart pub global activate \
  --source git \
  https://github.com/shingohu/cc-router.git \
  --git-ref v0.1.0 \
  --git-path packages/ccrouter_generator
```

`v0.1.0` 仅为示例，必须替换为远端实际存在且已验证的 tag 或完整 SHA。
`--git-ref` 可以是 tag、branch 或 commit；开发者安装可使用固定 tag，CI 和团队锁定建议使用远端可解析的完整 SHA。
安装后执行的命令名仍是 `ccrouter`。当前仓库仍使用 Workspace 解析，且 Generator 依赖同仓库的
Contracts Package；上述命令说明 Git source 的语法，不代表当前开发期仓库已经具备独立 Git 消费条件。
全局安装不替代项目的 `ccrouter_generator` 开发依赖；CI 优先运行项目解析出的 CLI，避免全局版本漂移。
在本仓库尚未完成独立消费验证前，维护者优先使用完整仓库 checkout、固定 SDK 和
`fvm dart run ... ccrouter`。这只是本仓库开发约定，不要求外部集成项目安装 FVM；外部工程应使用
自己的 Flutter/Dart SDK wrapper。详见
[CLI 工作流](skills/ccrouter-cli-development/SKILL.md)和[首次接入指南](skills/ccrouter-integration-development/references/first-integration.md)。

当前仓库**尚未达到正式发布条件**。License、历史凭据治理、Package 发布集合、Package 级
README/CHANGELOG、Hosted 分发和干净消费者回归等阻塞项见
[`docs/CCRouter-release-readiness.md`](docs/CCRouter-release-readiness.md)。不要仅根据某份设计
文档中的“已完成”将当前 commit 当作 `1.0.0` 稳定发布。

本分支的生成工具链升级至 `build_runner 2.16.1`，修复上游 [#5079](https://github.com/dart-lang/build/issues/5079)
所涉“新增源码与已提交生成物一起合入”的增量构建问题。Generator 需要 Dart `>=3.11.0`、
Analyzer `^13.3.0`、`build ^4.0.9` 和 `dart_style ^3.1.14`；Host 应使用 `build_runner 2.16.1`，
Builder 测试配套 `build_test 3.5.20`。分支目标为官方标准 Flutter `3.47.9`；已在官方 `3.47.9 / Dart 3.13.7` 上完成门禁。
旧 OHOS `oh-3.41.9-release` 虽包含 Dart 3.11.5，但固定 `meta 1.17.0`，与 Analyzer 的
`meta ^1.18.3` 冲突，本分支不能用该 SDK 构建。Runtime/Contracts 的 Dart 约束和独立
Analyzer Plugin 的版本保持原边界；不使用 overrides 强压 SDK pin。
本次从 `main` 合入 `0.4.0` 的声明身份、参数默认值、兼容性与诊断修复；生成器保留
Analyzer 13 的 AST API，Plugin 继续使用隔离的 Analyzer 8.4。合并后的回归与分发结果见
[3.47 集成记录](docs/validation/20261120-main-to-flutter347/report.md)。
Demo 的 VS Code SDK 设置使用相对路径 `.fvm/flutter_sdk`，打开前先在 Demo 执行 `fvm use`；
本次已验证 3.47.9 / Dart 3.13.7 的真实诊断与还原，SDK 的 legacy Plugin 弃用警告仍存在。
升级后重新生成并分发 Portable State。验证范围见[本轮记录](docs/validation/build_runner_upgrade_20261104.md)。
同一 Workspace 内，Host prepare 的状态也可从对应组件或 contracts Package 执行
`portable publish` 验证；只读写入范围不改变本地依赖的内容身份，工具/源码变化仍须重新 prepare。

CCRouter watch 显式使用 `--keep-modified-outputs` 保持原输出策略，避免恢复非目标 Package
产物后反复触发 build_runner 修复；one-shot 仍使用新版默认修复行为。它不代替源码校验、
产物保护或最终 `--no-cache --check`。Profile 的 phase/totals 可包含 `fixedOutputs`，计入
`executedInputs`，表示修复了外部改动的生成物；该计数仅用于诊断。
Flutter 3.47 下两个原生 Pop 回调无论先后都以 `Route.popped` 的真实结果为准；每个 Managed
Navigator 使用独立的 Semantics container，支持自适应重挂载并保留可访问性内容与 Entry/Scope 身份。

Web Runtime 身份保留跨 VM／JavaScript 一致的安全随机范围，避免 Host 初始化时的位移溢出。
Chrome 回归从 `packages/ccrouter_test/` 执行，覆盖初始化、重启和既有 Entry 导航；
VM 全量仍从仓库根执行。适配范围与原生工程迁移证据见
[3.47.9 完整性记录](docs/validation/20261117-flutter-3479-readiness/report.md)。

## 为什么使用 CCRouter

- **组件边界明确**：组件只通过 Manifest、Route Contract、Service Contract、Command 和 Event 协作，不依赖其他组件页面实现。
- **导航类型安全**：生成的 Intent 编译期约束参数与返回值，避免散落的字符串 Path 和 `Map<String, dynamic>`。
- **后端可替换**：业务只调用 `CCRouter.navigator`；Host 可通过后端中立 SPI 接入自定义导航实现。
- **生命周期可控**：Runtime、Session、Route Entry、Service 与 Adapter 均有明确 Owner 和销毁顺序。
- **策略与观察分离**：Interceptor/PopGuard 负责决策，Aspect、Lifecycle 与诊断事件负责观察。
- **生成优先**：路由注册、Package Index、Host Catalog 和文档由统一命令生成，不使用运行时反射。
- **混合导航安全**：Foreign Route、Dialog、Popup、Overlay 不应误删 CCRouter 管理的 Route Scope。
- **可测试、可诊断**：Pure Dart Runtime 测试、Flutter Host 测试、有界 Trace 和稳定错误类型均有独立入口。

## Package 结构

| Package | 用途 | 业务是否直接依赖 |
| --- | --- | --- |
| `ccrouter_contracts` | Pure Dart Route、Service、Command、Event、错误与导航契约 | 仅独立 contracts Package |
| `ccrouter_core` | Runtime、Registry、Scope、调度和诊断实现 | 否 |
| `ccrouter` | Flutter 业务门面、`CCRouterApp`、页面生命周期 | 是 |
| `ccrouter_ui` | 可选的类型化 UI Fragment、Renderer 与静态 Host 装配 | 按需接入 |
| `ccrouter_generator` | 注解处理、Host 聚合、校验、查找与清理 CLI | 仅 dev dependency |
| `ccrouter_analyzer_plugin` | Analysis Server 实时边界与生成物诊断 | 仅 dev dependency，需显式启用 |
| `ccrouter_devtools` | 可嵌入的只读 Component/Route/Trace/Failure/InitTask 诊断面板 | 按需作为 Flutter dependency 接入 |
| `ccrouter_devtools_protocol` | Pure Dart、版本化的静态 Catalog/Runtime Snapshot/Trace Edge 协议 | 仅工具与 Host 适配层 |
| `devtools/ccrouter_extension` | 官方 Flutter/Dart DevTools 只读 Extension | 仅开发工具 |
| `ccrouter_test` | 面向集成者的测试 Host、Fake 与测试辅助能力 | 仅 test/dev dependency |
| `demo` | Android、iOS、macOS、Web、OHOS 平台 Host 和完整能力示例 | 示例 |
| `demo/modules/*` | 示例组件、独立 contracts Package 和应用层 Adapter 示例 | 示例 |

Firebase 等供应商 SDK 的初始化、Consent、身份和上传策略属于应用层。仓库中的
`demo/modules/analytics_firebase` 只演示如何把 provider-neutral 事件映射到应用拥有的
Firebase callback，不属于 CCRouter 框架 Package，也不构成框架对 Firebase 的依赖或兼容承诺。

业务与组件默认只导入：

```dart
import 'package:ccrouter/ccrouter.dart';
```

Composition Root 导入 `ccrouter_host.dart` 装配 Managed Backend；业务页面只导入 `ccrouter.dart`。

`CCRouterHost.initialize`、`CCRouterHost.shutdown` 和 `CCRouterHost.runInitTasks` 只从
`ccrouter_host.dart` 提供；装配类型 `CCHostAssembly` 也只属于 Host API。业务入口 `CCRouter`
不提供这三个方法，不保留旧入口或兼容转发。Session 的 `openSession/closeSession` 和只读
`initTasks` 仍属于业务 API。多个导航 Host 共享默认 Runtime，关闭某个导航 Host 不应关闭 Runtime。
可选 Analyzer Plugin 通过 `ccrouter_host_lifecycle_access` 拒绝组件导入／转导出生命周期入口，
并按框架声明身份检查经公共 barrel 使用的 `CCRouterHost`；Host 角色依据 `.metadata`、
`ccrouter.yaml` 和直接依赖判定。该诊断针对组件 Package 的 `lib/`，测试／工具及生成物除外；
同一个 Host Package 内无法自动区分装配文件与页面，仍需代码审查。Dart 导出边界独立于 Plugin 生效。

Host/UI SPI 来源还会通过当前 SDK 配置核对 URI 与符号链接别名；同名文件或类型不构成证明。
命名类型、typedef 引用和最终有效的 show 名字参与检查，hide 排除的名字不算使用。
独立 UI 类型／Renderer 文件同样进入语义检查，不要求同文件声明 Component。

### 跨组件局部 UI

A 需要 B 的订单摘要或推荐列表时，可显式接入 `ccrouter_ui`：B 在 Pure Dart contracts
Package 声明 `@CCUIFragmentContract<Props, Action>`，在实现 Package 提供
`@CCUIFragmentRenderer(Contract)`；A 在 `CCComponent.uiDependencies` 声明 required
依赖，并保持 Owner 在 `dependencies` 中。Contract 与 Service/Command 一样支持可选
`alias`、默认 `version: '0.1.0'` 和 `description`；Dependency 只提供可选 `alias`，
默认按 Dependency alias、Contract alias、类型名依次确定方法名（类型名去掉末尾
`FragmentContract`，首字母小写）。消费方不再填写 `versionRange`，生成器自动记录当前
Contract 精确版本与结构指纹。旧声明需移除 `versionRange` 并重新生成。A 只导入公开契约与自身
生成的 `<componentId>.ui.api.g.dart`，不导入 B 的 Widget 或 Renderer。

UI Fragment 不限于 Tab。它适合页面中的订单摘要、推荐列表、支付或会员面板，Dashboard/Feed
中的业务区块，List/Grid 中的多个独立卡片，平板或桌面的主从分栏，以及 Route、Dialog、
BottomSheet 或抽屉内部的一块业务内容。A 决定布局、尺寸、排列、Key 和 `active`，B 负责局部
Widget、State、异步工作和资源释放；Tab/IndexedStack/Offstage/KeepAlive 只是其中一类保活场景。
生成 Client 默认每次更新都重新调用 Renderer；需要减少宿主无关更新时，可对单个实例显式传入
`CCUIFragmentUpdatePolicy.reuseIdenticalProps`。该模式只复用 Props 实例和 `active` 均未变化
的 Renderer 结果，callback-only 更新仍会切换到最新 Action Sink；它不自动比较 DTO 值，也不
冻结隐藏页面的业务状态。

实际消费 UI 的 Host、消费组件和 Renderer Package 直接依赖 `ccrouter_ui` 后，现有 `generate <host>`
会校验并包装原 Host Assembly，启动仍只传一个 `ccrouterGeneratedHostAssembly`。
仅安装 Renderer 而无 UI 消费声明的旧 Host 不启用 UI 装配，也无需新增直接依赖。
旧组件无需迁移；未声明 UI 的组件不新增 Flutter import，原五类 Contract 和 Service
代理限制保持原语义。UI metadata 使用新的 opt-in schema，启用方必须同时使用本实现的
Generator、Contracts、CCRouter 和 UI Package，不能混用旧生成工具。

支持 final、const、无继承的 DTO Props（scalar、普通 enum、嵌套 DTO）；Action 可用普通 enum
或受限不可变 DTO，也支持根 Action 和载荷中的受限 sealed union。Props 仍只允许原有 DTO；
集合、函数型 Props、动态 Slot 和 Renderer 热替换仍不支持。
scalar 只能用于 DTO 字段，不能直接作为 Action 类型；每个 marker/Renderer 函数只允许一个对应 UI 注解。
普通 enum 不允许自定义成员、构造器、mixin 或 interface。DTO 通过 `this.field` 参数或字段
声明处的常量初始值构造，两处默认值均计入指纹；当前拒绝初始化列表赋值和重定向构造器。
DTO（含 Props）须为真正的数据叶子，同库/part 子类或实现也会拒绝；`Object` 按 SDK 身份校验。
旧 DTO 的展开校验限制为 16,384 节点 / 256 层，union 类型图仍为 512 节点 / 32 层，
默认常量也有 16,384 节点 / 256 层保护，超复杂图明确报错。正常旧模型的指纹与版本不变。
UI 层允许类型化 `onAction`，不放宽 Service 对 Widget、BuildContext、callback 的限制；Service 的方法级 `Stream<T>`
有独立的订阅所有权，不属于 UI Props/Action schema。实例身份、更新和释放遵循 Flutter Key/State；`active` 是宿主许可，不是自动曝光。
Host 的 Contract 版本快照须精确一致，SemVer 范围不替代过期检查。
Runtime 关闭立即使旧 Action 失效；重新初始化后 Host 必须显式重挂 UI 子树。
实例卸载、capability identity 或生成 schema/version/range 快照更新会撤销旧 Action，并解除其对消费方回调的引用；
仅保留失效 Action 不会继续保留 Fragment State/Props。B 仍须取消自己拥有的异步工作，
并释放自己保存的 render input、Props、controller 和 subscription。
`active` 只保护 Action 转发，无法撤销调用 `onAction` 前的业务副作用；旧点击回调应在执行时
读取当前 State 的 `mounted/active`，异步结果还须校验 Props/Session 请求版本。

Host 测试追加组件或修改路由目录时，使用 `CCHostAssembly.extend(generated, ...)` 保留
原来的 Package 来源、Contract、tooling 与 UI 生命周期绑定。该入口只追加组件，不支持替换
已有身份；新增生成能力仍需重新生成。`fromComponents` 用于全新手写装配，不是复制入口。
`runtimeUnavailable` 会提示检查完整 Assembly 和测试接线。

没有跨组件业务 Owner 的普通视觉复用仍用公共 Flutter Package；需要 URL、Deep Link、返回栈、
Route Scope、导航策略或 typed result 的完整目的地使用 Route；只共享数据和能力时使用 Service。
详见
[UI Fragment 设计与实施](docs/CCRouter-ui-fragment-design.md)。Demo 首页“展示”中的
“类型化 UI Fragment”演示多实例、Tab 保活、Props 更新、模拟账号重建和业务错误。

首次接入涉及 contracts、Renderer、消费者依赖及 Host 装配，完整步骤与错误修正见
[UI 接入指南](skills/ccrouter-integration-development/references/ui-fragments.md)。同一 Fragment
渲染多个实例只声明一次依赖，以 Key 区分实例。B 私有加载列表后，可通过 DTO Action
回传所选项 ID；enum 仍适合无 payload 通知。enum 改 DTO 是破坏性变更，需 major SemVer
并重生成 A/B/Host。DTO 使用 UI schema 2 / Package Index schema 4；sealed Action 使用
UI schema 3 / Package Index schema 5，旧工具明确拒绝。sealed 根直接继承 Object，同库/part
中的变体须为无后续子类型的 public final 数据类；支持基类 final 字段与 const `super.field`
转发，拒绝显式初始化列表、行为成员和有环类型图。所有变体及嵌套类型须公开导出。
迁移到 union、增删变体及破坏性载荷变化需要 major Contract 版本，并重生成 A/B/Host。
Demo `order.panel` 与原 enum/DTO 示例并存，消费者对动作及目标分别做穷尽 switch。
[UI Fragment 规范](docs/CCRouter-ui-fragment-design.md)统一维护已有能力、接入边界和待设计扩展。
可选 Analyzer Plugin 提供 UI alias（含默认名）、重复依赖、enum/DTO/sealed Action、
Renderer 签名及 Host/Generated SPI 越界检查；缺少 required Owner 可在公共常量已导入时
提供保守 Quick Fix。Host 完整性错误通过有效的 Generator 结构化快照进入 IDE；
完整 Props schema 和最终正确性仍以 `generate --check` 为准。
UI 依赖检查只接受真实框架构造器，返回同类型的普通函数不触发此类检查或修复。
Owner 按声明 Library 和符号区分；Renderer 必须声明在 Library 顶层，不能嵌套在函数或方法内。
已解析的 `CCComponent` / `CCUIFragmentDependency` typedef 构造器也支持 Owner 检查与修复。
契约在 `part` 中时，重新生成 metadata 以分别记录源码位置和所属 Library 身份。
首次接入可用 `create ui-fragment ... --dry-run` 预览契约、公共入口及可选 Renderer，
再按输出补齐显式依赖，并在 Consumer 组件定义中导入公共契约和 `package:ccrouter_ui/ccrouter_ui.dart`；
生成后用 `find <ui-id> <host-root> --usage <consumer-id>`
查询真实 Client 和接入步骤。旧索引缺少公共导出或 alias 证据时需重新生成。
脚手架默认生成 enum Action；动态选择结果可按[Action schema 与兼容](docs/CCRouter-ui-fragment-design.md#action-schema-与兼容)改为受限 DTO。
参与生成的 Contract、A、B 各包都需声明 `ccrouter_generator` 开发依赖，Host 还需 `build_runner`。
`ccrouter_ui` 属于框架依赖，无需业务组件的 Package Index 或 Portable State；
生成与 `find` 忽略框架依赖遗留的索引，分发业务组件的原有校验继续保留。

[独立接入验证](docs/validation/ui-fragment-adoption-20261020/README.md)提供 enum/DTO 两条路径的
可复现源码、日志与条件化成本记录。当前已完成本地技术闭环；未参与实现者的首次接入、
正式分发、真实平台矩阵和长期内存/性能仍待验证，公开 API 尚未最终冻结。

### IDE / Analysis Server 诊断

本分支 Plugin 源码的语义解析触发与注解身份表保持同步，UI Contract/Renderer 文件即使只引用
外部 Owner 常量，也会请求当前 Analysis Server session 的类型信息；拼写本身不构成框架身份。
Generator Analyzer 13 与独立 Plugin Analyzer 8.4 通过 metadata 交换事实，新增回归核对真实生成
索引、Owner、诊断位置和 Quick Fix。Demo manifest/lock 已固定到推送后的修复提交，
pin-check 与临时 loader smoke 通过；IDE 当前会话仍待实际诊断验收。后续发布继续遵循
先推送 Plugin、再单独更新 pin 的流程。

生成的 Route API 已经提供类型补全和自动导包。需要编辑时实时检查跨组件内部生成物引用、
同源 Route/Service/Command/Event/InitTask 生成物缺失和 required InitTask 声明时，可显式加入 `ccrouter_analyzer_plugin` 并在
`analysis_options.yaml` 中启用：

```yaml
analyzer:
  exclude:
    - tool/ccrouter_analyzer_host/tools/analyzer_plugin/**
  plugins:
    - ccrouter_analyzer_plugin
```

隔离 loader 不属于 Host 的应用依赖图。Host 的 `dart analyze` / `flutter analyze` 必须排除内层
`tools/analyzer_plugin/**` 源码；其依赖解析、analysis 与 loader compile 由
`ccrouter analyzer doctor <host-root>` 在隔离图中验证。Demo 的自定义目录使用对应的
`tools/ccrouter_analyzer_plugin_host/tools/analyzer_plugin/**` 路径。

插件只提供轻量诊断，不执行生成、不在后台修改源代码，也不替代 `ccrouter generate --check`。
它读取 Analysis Server 的当前 overlay，未保存的 `.dart` 编辑也会触发实时诊断；Plugin
初始化只扫描开发者编写的 Dart 源码，不遍历平台产物或 CCRouter 生成库。
当 `ccrouter generate` 或 `ccrouter clean` 新增、修改或删除同源生成物时，插件会重新检查
对应的声明源文件，避免生成成功后仍保留旧的“生成物缺失”提示。依赖跨文件 Catalog 的
Component API 聚合与 metadata-only Contract 继续由 `ccrouter generate --check` 校验，插件不做
不可靠的单文件猜测。
Plugin 使用与 Generator 一致的 `requestedRoot/resolutionRoot` 语义：Workspace member 只接受
有效 `workspace_ref.json` 或精确 membership，standalone 嵌套 Package 不继承父 Workspace graph。
保存的依赖与 resolved graph 不一致时，即使没有 active watch，IDE 也会按 Host、Flutter
package-local 或 Pure Dart package-local 提示对应的 `flutter pub get`/`dart pub get`；该提示只
暂停 Owner 推断，不执行 Pub 或生成。打开 Workspace 根目录时，Plugin 会从根 manifest 的
显式 member 列表建立有界索引，因此每个参与生成的 member 都会独立获得、清除该提示；
500ms polling 不递归扫描 Workspace。

插件还会在编辑期检查 Handler 的 public/top-level/non-generic 形态、显然不支持的参数数量和
void 返回形态、Route `pattern/patterns`、InitTask `contract/id`、字面量 ID/alias/Gate ID 与
可计算 timeout。它还从 Pub 已解析 Package 的精确 metadata 建立有界 Owner 索引，在
`serviceDependencies` 或 `commandDependencies` 缺少 required Owner 时实时报错。互斥参数可以
显式删除其中一个；Owner 唯一、公共 import 已暴露准确 `CCComponentId` 且 `dependencies` 是
直接 List 时，可以由开发者主动应用单 Owner Quick Fix；同一组件的全部缺失 Owner 都能被
唯一证明时，还会提供一次补齐全部 Owner 的 Quick Fix。插件不会创建 Contract、猜测标识符、
自动插入 import、改写复杂集合或运行 Generator。
涉及 Handler 类型、Owner 常量和 Service 继承时，插件按需复用 Analysis Server 的当前解析结果，
支持 `Future` 前缀、typedef、const alias 和导入遮蔽；无法证明的值暂缓判断，不按末尾名称猜测。
`@CCService` 已有兼容 `dispose()` 却未实现 `CCDisposable` 时会警告；接口已明确导入时可用
Quick Fix 补接口，保留原释放代码。直接自建并持有可释放资源却未接入 Scope 时提供所有权提示，
不生成空 `dispose()` 或自动释放借用资源。没有提示不代表已证明无泄漏，仍需生命周期测试。
当前仓库 Demo 已在 `demo/analysis_options.yaml` 启用它，并通过
`demo/tools/ccrouter_analyzer_plugin_host` 提供官方要求的 `tools/analyzer_plugin` bootstrap。
bootstrap 使用远端固定 Git commit 隔离 Analyzer 版本；Hosted 发布后优先在 Host 的普通
`dev_dependencies` 中声明 `ccrouter_analyzer_plugin`，可切换到同目录的
`pubspec.hosted.yaml` Hosted manifest。不能把本地 Workspace path 直接放进 bootstrap，因为
Analysis Server 会把 bootstrap 复制到临时目录。完整接入、固定 ref、Hosted fallback 和
Analyzer 版本边界见
[`docs/CCRouter-ide-analysis-server.md`](docs/CCRouter-ide-analysis-server.md)。

手工装配完成后可从 Workspace 根检查指定 Host；命令只读取配置，`doctor` 在临时副本中验证
锁定依赖、bootstrap 分析和 loader 编译，不运行 Generator，也不改写 Host 配置：

```bash
fvm dart run --verbosity=error ccrouter_generator:ccrouter analyzer status demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter analyzer doctor demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter analyzer pin-check demo
```

`status` 的 `healthy` 只代表 manifest、lockfile、固定来源和版本静态一致，不能证明 Analysis
Server 已经加载插件；`doctor` 通过只证明当前凭据和临时副本中的隔离 bootstrap 可解析、分析
并编译。它会分别报告 source pin、legacy cache artifact、restart 和 live verification 状态，
不会把 loader compile 写成 IDE live success。`pin-check` 是 maintainer/release 手动检查：验证
Demo 活动 manifest/lock/`resolved-ref`、远端完整 SHA，并以 advisory 报告 pin 之后 Plugin
`lib` 是否有生产变化；它不接入普通 Plugin PR 硬门禁。

`doctor` 对当前 bootstrap 对应的 Analysis Server 缓存只给 advisory；私有 `.plugin_manager`
不是跨 SDK 权威门禁。发现 stale/incomplete 条目时，它会尽可能报告候选 PID、PPID、elapsed、
command 和精确备份路径，但不会自动 kill、移动或删除。先从 IDE 停止 Analysis Server，确认
相关进程退出，再把列出的完整 hash entry 手工移到 `.plugin_manager` 外；不能只移动其中的
`analyzer_plugin` 子目录，也不能清空无关 cache。重启后仍需用真实 diagnostic/Quick Fix 验证。

`dart analyze` 不能证明当前 IDE 会话已经加载 CCRouter Plugin。Dart 3.11.5 在分析范围命中
Host bootstrap 配置时会初始化 Plugin manager，可能报告 Plugin 诊断，也可能暴露 Server/Plugin
启动或兼容性失败；它不能再被视为“只运行 Dart 内置规则”。该行为受 SDK、分析范围和
bootstrap 状态影响，不能替代 Android Studio、IntelliJ、VS Code 或真实 Language Server
会话验证。最终跨文件正确性仍以 `ccrouter generate --check` 为准。
仓库提供独立 Server 进程回归：在 `packages/ccrouter_analyzer_plugin/` 执行
`fvm dart test test/analysis_server_integration_test.dart`。测试覆盖 Legacy/LSP 修复往返、
未保存编辑、五类生成物磁盘变化及 Workspace Owner 元数据刷新；不替代当前 IDE 的
bootstrap/ref 加载验证。具体 SDK 和多根工程边界见 IDE 文档。

已存在隔离 bootstrap 的 Host 可用显式装配命令（`install`/`upgrade` 为 legacy
maintenance-only，并会输出弃用提示；Hosted 发布后优先普通 `dev_dependency`，下列 Hosted
版本必须已发布，Git 则使用已评审的远端完整 SHA）：

```bash
ccrouter analyzer install <host-root> --version <published-version> --dry-run
ccrouter analyzer install <host-root> --source git --url <remote-url> --ref <full-commit-sha>
ccrouter analyzer upgrade <host-root> --ref <full-commit-sha>
ccrouter analyzer uninstall <host-root> --dry-run
```

三种写命令均支持 `--dry-run`；正式操作先验证隔离 loader，再更新 Host 并运行禁用 Hook 的
Pub。CLI 会自动把内层 loader 路径加入 Host `analyzer.exclude`，并在 ownership marker 中记录
该列表项是否由 CLI 新增；卸载只删除自己新增的项，预先存在的相同项、其它 excludes、规则、
注释与未知文件都保留。冲突或手工 bootstrap 不自动接管。`status`/`doctor` 会把缺少 loader
exclude 报告为未完成配置。新安装统一写入现有 Dart 工具目录
`tool/ccrouter_analyzer_host`；旧版 CLI 已管理的 `tools/ccrouter_analyzer_host` 仍可原地升级和卸载，
命令不会隐式搬移用户目录。失败恢复受管配置与记录的解析文件；进程中断或并发编辑
保留事务恢复记录并停止后续写入。写事务按 canonical Workspace Pub owner 串行化；lock 与
恢复记录位于 project-isolated `CCROUTER_HOME/coordination/v2`，不会被 `flutter clean` 删除。
`CCROUTER_USE_LEGACY_DART_TOOL_LOCKS=1` 可把它们临时切回 Pub owner 的 `.dart_tool` 做 A/B；
新旧模式检测到对方仍持锁时会 fail-fast。Demo 仍保持手工 bootstrap 和现有远端 pin。
Analyzer 装配不得隐式挂入 `generate`、Pub Hook 或组件脚手架。详见
[IDE / Analysis Server 与 CLI 规范](docs/CCRouter-ide-analysis-server.md)。

### DevTools 只读面板

Host 直接依赖 `ccrouter_devtools` 并重新生成后，Host Assembly 会自动携带静态 Catalog 和
DevTools Tool Integration。Debug 默认启用，Profile 需要显式
`CCROUTER_DEVTOOLS=true`，Release 强制关闭。页面侧只需在 Debug Drawer 或内部诊断路由嵌入：

```dart
import 'package:ccrouter_devtools/ccrouter_devtools.dart';

const diagnosticsPage = CCRouterDevToolsPanel();
```

面板只读展示静态 Catalog 与 Runtime 的联动、源码位置、可搜索/聚焦的 Component Graph、
Managed/Backend Entries、Trace Timeline、Failure/Fallback、InitTask DAG 和能力调用链。
Overview 还显示历史 retained/capacity/omitted 和外部 Sink 队列、在途、成功、失败、丢弃计数。
默认 Provider 在订阅期间每 250ms 比较轻量状态，变化后才读取完整快照，覆盖非导航调用和
Runtime 重启；面板在 `TickerMode` 关闭或卸载时停止订阅。官方 Extension 手动刷新，
Diagnostics 页展示 Failure/Fallback/Pending/InitTask 和健康状态；旧 Producer 缺字段时标为未提供。
源码位置默认以可复制的 `package:` URI 展示；Host 可以通过 `onOpenSource` 映射到自己的 IDE
或源码浏览器。它不会初始化 Runtime、导航、Pop、重试任务、销毁 Scope 或控制 Adapter；
未初始化时显示空状态。当前 Demo 的“实时诊断”分区会读取生成式 Host Catalog，并同时验证
嵌入式面板和官方 Extension 的静态/运行时关联行为；业务组件不手工注册或清理 Extension。
完整数据边界和接入方式见
[`docs/CCRouter-devtools.md`](docs/CCRouter-devtools.md)。

## 当前能力

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 启动期组件装配 | 已支持 | 依赖排序、重复 ID、缺失依赖和循环依赖校验 |
| 注解路由与类型安全 Intent | 已支持 | Path、URI、custom scheme、Regex、多 Pattern、Query、一个或多个 typed Extra、typed result |
| 页面展示 | 已支持 | 平台默认、Material、Cupertino、fade、scale、bottom-up、透明全屏 |
| Modal Route | 已支持 | Dialog、modal bottom sheet（支持透明 sheet surface），可选择是否纳入 CCRouter 契约与生命周期 |
| 导航操作 | 已支持 | `push`、`replace`、`go`、`reset`、`open`、`pop`、`maybePop`、`canPop`、实例级 `close`、`activateExisting`、`activateExistingIntent`、`deliverToExisting` |
| Managed Router Backend | 已支持 | CCRouter Runtime 统一管理 Host/Outlet 分区 Stack、Entry/result/Scope，`RouterDelegate + Navigator.pages` 负责 Flutter 投影 |
| Shell / StatefulShell / Outlet | 已支持 | Managed Shell binding、分区 Stack、分支 lazy-init/状态保留、多 Outlet 与调用级 Context 定位 |
| Deep Link | 已支持 | Platform、Notification、QR 入口，Host allowlist 与 Route policy 双重校验 |
| Interceptor / Redirect / Defer | 已支持 | 全局与路由级策略、超时、取消、Pending 恢复 |
| Active Route Revalidation | 已支持 | 状态拥有者显式触发，按 Entry identity 执行 keep/close/replace/Host reset；不订阅任意 Listenable |
| PopGuard | 已支持 | 业务 Pop、系统返回、Cupertino 手势和预测返回进入统一判断 |
| Aspect / Trace / Telemetry | 已支持 | 有界、脱敏、观察异常隔离 |
| 产品 PV、点击/滑动/曝光采集 | 应用负责 | 框架提供导航观察；Demo 应用侧包演示埋点，不属于框架能力 |
| 页面生命周期 | 已支持 | `PageShow/PageHide` 与前后台，Mixin 和 Listener 两种形式 |
| Service | 已支持 | App/Session/Route Scope，singleton/newInstance，Key、稳定 Contract ID、lazy async readiness |
| Namespace-aware KV Storage Demo | 已支持（Demo） | 基本类型、JSON Map、全局/游客/用户/API 环境/硬件命名空间和可替换 Backend 抽象 |
| Command | 已支持 | 单 Handler、强类型结果、`void`、取消、超时与 Trace |
| Event | 已支持 | 零到多个订阅者、稳定顺序、失败隔离 |
| InitTask | 已支持 | 一次性 DAG、Gate、必需/可选失败策略 |
| 生成器增量缓存与门禁 | 已支持 | 内容校验 fast path、`--check`、`--no-cache`、`--profile`、并发锁、原子写入 |
| 生成索引和源码定位 | 已支持 | Package/Host Catalog、`ccrouter find` |
| DevTools 只读可视化 | 已支持 | 生成式 Host 自动装配、Catalog/Runtime 联动、源码定位、组件依赖聚焦、能力调用链、纯 Dart 协议和官方 Extension |
| Navigator 1.0 Backend | 暂不支持 | 2.0 阶段候选 |
| 接管任意已有 Router 的通用 attach | 暂不支持 | 原生 Managed 已使用 Navigator 2.0；自定义 Backend 由 Host SPI 接入 |
| 动态组件安装/卸载 | 暂不支持 | 当前组件集合在 `initialize` 时固定 |
| Action Pipeline | 暂不支持 | 等真实优先级、短路、白名单场景成熟后再设计 |
| 完整状态恢复 | 暂不支持 | 需求采集由应用实现，框架不保存恢复机会或可重放状态 |
| Service 注解生成 | 已支持 | `@CCService` 自动绑定唯一直接 Contract，并生成简单 Provider registration |
| Command 注解生成 | 已支持 | Contract、Handler、Owner/Consumer Client、稳定 ID、metadata 与 Catalog 自动生成 |
| Event 注解生成 | 已支持 | Contract、静态 Subscription、Owner Publication Client、稳定 ID、metadata 与 Catalog 自动生成 |
| InitTask 注解生成 | 已支持 | Task Contract、Handler、类型化依赖、自动注册、DAG/Catalog 与 Workspace 校验 |

CCRouter 不公开原始栈索引或 Flutter Route 移除 API。精确退出使用 `close(handle)`；已有 handle 时使用 `activateExisting(handle)`，外部入口可使用 `activateExistingIntent(intent)` 按同一 Host/Outlet 的 canonical URI 选择目标。重复实例返回 `ambiguous`，成功结果携带 `targetHandle`，不会按栈位置猜测。激活只清理目标上方的 Entry，不重建目标；调用方必须检查 `activated`、`notFound`、`unsupported`、`guardDenied`、`conflict` 或 `ambiguous` 结果。向已有页面交付新的类型化业务请求使用 `deliverToExisting(handle, request)`，页面通过自身的 `routeRequestReceiverOf<T>(context)` 注册 receiver；`accepted` 只表示 receiver 已接纳，不表示 Widget 或业务加载已经完成。跳转与策略撤销分别使用 typed navigation 和 `revalidateActiveRoutes`。

### 返回既有页面并交付新请求

这个能力适用于一个外部入口需要回到已经存在的业务页面的场景。例如页面栈是：

```text
Home(H1, 商城实例 M1) → Settings(S1) → Web(W1)
```

W1 中的 H5 或通知回传“打开商品 goods/42”，但 W1 没有逐层持有 Home 的回调。应用希望清理 S1/W1，复用原来的 H1、Route Scope、Widget State 和 M1，再把商品请求交给 H1。`go(HomeRoute.intent())` 或 `reset(HomeRoute.intent())` 会创建新的 Home Entry，普通 `pop` 只能逐层返回，直接操作 Flutter `Navigator` 又会绕过 Runtime 的 Entry 账本。

目标页面在自己的生命周期注册 typed receiver：

```dart
CCRouteEntryHandle? homeHandle;
void Function()? removeReceiver;

@override
void didChangeDependencies() {
  super.didChangeDependencies();
  homeHandle ??= CCRouter.routeEntryHandleOf(context);
  removeReceiver ??= CCRouter
      .routeRequestReceiverOf<MallDestination>(context)
      ?.listen((request) {
    mallController.loadProduct(request.goodsId);
  });
}

@override
void dispose() {
  removeReceiver?.call();
  super.dispose();
}
```

通知或 H5 回包由应用先完成来源、认证、授权和 callback 校验，再选择并激活已有 Entry：

```dart
final activation = await CCRouter.navigator.activateExistingIntent(
  HomeRoute.intent(),
);

if (activation.status == CCRouteActivationStatus.activated) {
  await CCRouter.navigator.deliverToExisting(
    activation.targetHandle!,
    const MallDestination(goodsId: '42'),
  );
}
```

`activated` 表示 Managed 栈已经复用目标并清理上层 Entry；`accepted` 表示 typed receiver 已接纳请求，不代表商品加载或 Widget 展示已经完成。`ambiguous`、`conflict`、`guardDenied`、`unsupported` 和 `notFound` 都必须由应用显式处理，不能退化为普通 Pop 或按位置猜测页面。完整边界、Foreign Popup 和 Adapter 规则见[生产场景参考](skills/ccrouter-integration-development/references/production-scenarios.md#activate-an-existing-entry)。

## 环境要求

- Runtime/Contracts 声明 Dart SDK `^3.10.0`，Generator 与聚合根声明 `^3.11.0`；Demo 声明 `^3.11.5`，
  因此完整 Workspace / Demo 需要 Dart `>=3.11.5 <4.0.0`。
- Flutter 包声明 `environment.flutter: ">=3.44.9"`。本分支的 Generator 另有依赖要求。
  Dart 3.10 最低版本的独立消费者尚未完成认证。
- 标准 Flutter 的 CI 配置固定为 `3.47.9` / Dart `3.13.7`；这表示 CI 基线配置，
  不表示当前提交的 CI 已通过。
- 根与 Demo 的 `.fvmrc` 统一固定官方 Flutter `3.47.9` / Dart `3.13.7`，
  运行前用 `fvm flutter --version --machine` 确认实际 SDK。旧 OHOS SDK 因 meta pin
  与新 Generator 不兼容；历史 Fork 版本与记录不代表本分支的 OHOS 构建已通过。

当前兼容性状态：

| Flutter SDK | 配套 Dart | 当前状态 |
| --- | --- | --- |
| 官方标准 **3.47.9** | **3.13.7** | 当前推荐与本地验证基线；框架、Demo、Chrome 回归及 Android/iOS/macOS/Web Release 构建通过（iOS 未签名） |
| OHOS `oh-3.47.9-dev` @ `a9e95461` | `3.13.5` | 开发快照条件兼容：框架、Demo、生成器与未签名 Debug/Release HAP 验证通过；需恢复 SDK 版本识别并单独重生成 Portable State |
| 旧 OHOS `oh-3.41.9-release` | `3.11.5` | 固定的 `meta 1.17.0` 与新 Generator 冲突，不兼容当前工具链 |

已验证版本不扩展为整个 `3.47.x` 或连续 Flutter 版本范围。上述 OHOS 开发分支实际自报
`3.47.7+ohos-0.0.1-canary`，不作为稳定 OHOS 3.47.9 认证；原生插件与真机边界见
[OHOS 验证记录](docs/validation/20261117-ohos-3479-dev/report.md)。真机交互仍需验收；
标准 SDK 历史平台范围见[适配与修复记录](docs/validation/20261117-flutter-3479-readiness/report.md#修复落地与复验)。

以下其他 SDK 仅保留 **2026-09-22 的历史快照，不代表当前源码兼容性承诺**：

| Flutter SDK | 配套 Dart | 当次验证范围 |
| --- | --- | --- |
| 标准 `3.41.9` | `3.11.5` | 框架 Flutter 测试通过 |
| 标准 `3.44.9` | `3.12.2` | 框架 Flutter 测试通过 |
| 标准 `3.47.2` | `3.13.2` | 框架 Flutter 测试通过 |
| OHOS `3.41.10-ohos-1.0.0` | `3.11.5` | 当时的 Workspace analyze、Generator、框架 / Demo 测试与生成检查通过 |

这些结果不构成连续版本区间或所有平台的兼容承诺；标准 Flutter 与 OHOS Fork 需要分别验证。
完整命令、日期及平台边界见 [SDK 兼容性验证](docs/CCRouter-sdk-compatibility.md)，
后续源码回归见[验证索引](docs/validation/README.md)。切换 SDK 时使用独立工作区与构建缓存，
并在目标 SDK 下重新解析依赖，不复用其他 SDK 的 `.dart_tool` 或 `build`。

以下命令是本仓库 Workspace 的维护者验证命令，必须从仓库根目录运行；外部集成工程不需要复制
这组 `fvm` 命令，应按首次接入指南使用自身 Host/Package 目录和 SDK wrapper。

首次运行：

```bash
CCROUTER_PUB_HOOK_DISABLE=1 fvm flutter pub get
fvm dart analyze packages
fvm dart analyze tool
fvm flutter test packages/ccrouter_test/test
fvm dart test --concurrency=1 packages/ccrouter_test/generator_test
fvm flutter test --no-pub demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --no-cache --check
```

仓库根目录是 Dart Workspace 聚合根，不是 CCRouter Host。根依赖解析必须禁用 Pub Hook，
静态分析应按 `packages` 与 `tool` 分层执行，再对 `demo/` 这个真实 Host 单独执行测试与生成
检查。根 `dart analyze` 会进入 Demo 的 legacy Plugin bootstrap，不是可靠的聚合门禁；不能把
Plugin 启动失败或根 Hook 的 Host 识别失败报告成 Pub 依赖解析失败。

运行 macOS Demo：

```bash
cd demo
fvm flutter run -d macos
```

## 最小接入

### 1. 声明组件

每个实现 Package 只定义一个顶层 `const CCComponent`。生成器会自动发现它，并生成
Registrar、Manifest、路由目录和简单 Service 注册：

```dart
import 'package:ccrouter/ccrouter.dart';

const orderComponentId = CCComponentId('order_component');

const orderComponent = CCComponent(
  id: orderComponentId,
  version: '1.0.0',
  dependencies: [accountComponentId],
);
```

不需要手写 Registrar。Shell、复杂 Service 或其它没有专用声明模型的扩展
可放进带 `@CCComponentContribution` 的顶层注册函数；生成器会把它并入同一个私有 Registrar。
组件定义、Contribution 和生成装配入口不要从业务 barrel 导出。组件间使用公开 contracts
Package 或明确的 public contract library。

### 2. 声明组件内路由

```dart
import 'package:ccrouter/ccrouter.dart';
import 'package:flutter/material.dart';

import 'ccrouter_generated/order_component.api.g.dart';

@CCRoute<String>(
  id: 'order.detail',
  pattern: CCPathPattern('/orders/:orderId'),
  description: '订单详情，确认后返回订单编号。',
)
final class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({
    required this.orderId,
    @CCQueryParam() this.tab = 'summary',
    super.key,
  });

  final int orderId;
  final String tab;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('订单 #$orderId')),
    body: FilledButton(
      onPressed: () => CCRouter.navigator.pop(result: 'confirmed:$orderId'),
      child: const Text('确认'),
    ),
  );
}
```

页面源码**不需要**添加 `.route.g.dart` 的 `part`。执行生成后，IDE 可从组件唯一的
`<componentId>.api.g.dart` 自动补全路由、Service Proxy、Command 和 Event API。

业务源码应优先导入稳定的组件 API 入口：

```dart
import 'ccrouter_generated/order_component.api.g.dart';
```

该文件由生成器按 `componentId` 维护，只通过受控 `export/show` 暴露允许业务使用的类型安全
API，不导出 Registrar、Binding、Host、Manifest、Metadata 或 Route Registration Bridge。底层
`component/*_api.g.dart` 仍是生成器和 Host 胶水的实现文件，业务源码不应直接依赖；没有可导出
能力的组件不会生成空的 `.api.g.dart`。

单一地址使用 `pattern`；兼容旧 Path 或多入口时使用 `patterns`。两者不能同时设置。多值中只有一个可逆 Pattern 时会自动成为 primary；多个可逆 Pattern 必须显式指定唯一 primary；只有 Regex 且无法反向构造 URI 时生成失败。

### 3. 生成代码

从 Workspace 根目录执行：

```bash
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo
```

统一命令会运行所需的 build_runner、生成 Package 内路由代码、组件索引、Host Bundle、Catalog 和文档。生成文件位于各 Package 的 `lib/src/ccrouter_generated/`，禁止手工编辑。

每个独立 Host 都需要单独生成并检查；主 Demo 的依赖闭包不包含组件内部可独立运行的
Example Host。仓库维护时分别验证：

```bash
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --no-cache --check
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo/modules/order/example --no-cache --check
```

### 4. 命名空间 KV Storage（Demo）

`demo/modules/kv_storage` 展示一个后端无关的 KV Storage Service。常规业务调用通过
`DemoScopedStorage` 从 Host 提供的上下文解析数据边界，不在每次读写时传入账号或环境 ID：

```dart
final storage = DemoScopedStorage(
  service: DemoNavigationLabServices.demoKeyValueStorage,
  contextProvider: contextProvider,
);

await storage.global.setBool('privacy.accepted', true);
await storage.currentUser.setJson('profile.preferences', {
  'theme': 'dark',
  'notifications': {'enabled': true},
});
```

底层 `DemoStorageNamespace` 和 `CCStorageClient` 仍保留给 Backend、迁移和测试使用。
支持 `String`、`int`、`double`、`bool` 和 JSON Object 的类型化读写。不同命名空间的
相同 Key 互不覆盖；JSON 在写入和读取时都会复制，避免调用方修改内部状态。
`CCStorageBackend` 是实现替换边界，Demo 默认使用内存 Backend，因此重启应用后数据会丢失。
生产环境应由应用 Composition Root 接入文件、数据库或 Secure Storage Backend，并根据数据
敏感度选择加密和清理策略；命名空间本身不是安全边界，也不会自动提供加密。
Scoped Facade、Session/Environment/Device 上下文绑定和 Backend Placement Policy 的设计与
边界见
[`demo/docs/kv-storage-demo-migration.md`](demo/docs/kv-storage-demo-migration.md)。该方案属于
Demo / 应用层，不是 CCRouter 框架的存储契约。

### 5. 初始化 Host

Host 使用生成的 Manifest 与 Catalog。新项目默认使用 Managed Router Backend。这里的
Managed 表示 CCRouter Runtime 拥有路由状态和 Route 生命周期；Managed Adapter 持有各
Host/Outlet 的 Stack，并投影到 Flutter `Navigator.pages`。Runtime 负责契约、Entry、结果与
Scope，后端同步导航事件，不维护 GoRouter match tree：

Host 自己的公共 barrel 只需转发生成的
`src/ccrouter_generated/ccrouter_host.api.g.dart`；不要直接导出 `host/` 下的内部聚合文件或
手写 `show` 列表。稳定入口只导出完整的 Host Assembly；初始化后 managed Host 会通过
Host-only Binding 使用其中的 Catalog，避免重复传参或混用不同代生成物。

`CCRouterHost.initialize` 只接受一个必填 `CCHostAssembly`。已有工程需要手写装配时使用
`CCHostAssembly.fromComponents(components: ...)`，不要把 Component、Contract、Catalog
和 Tool Integration 拆成多组初始化参数。手写 Host 自己提供页面目录时，也必须通过
`fromComponents(routeCatalog: ...)` 放入同一个 Assembly；`CCManagedRouterApp` 不提供 Catalog 覆盖入口。

```dart
import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CCRouterHost.initialize(
    hostAssembly: ccrouterGeneratedHostAssembly,
  );
  await CCRouterHost.runInitTasks(gate: CCInitTaskGate.appStarted);
  runApp(const CCManagedRouterApp());
}
```

`CCManagedRouterApp` 是新 Host 的便捷接入入口：它从 `CCRouterHost.initialize` 安装的同一份
Catalog 创建由 CCRouter Runtime 管理路由状态的 Managed Backend，并自动组装
`CCRouterApp.managed` 与 `MaterialApp.router`。它不会初始化或关闭进程 Runtime；
`CCRouterHost.initialize` 始终由
Composition Root 显式调用；全局拦截器、Deep Link 白名单、Aspect、Telemetry 等配置也放在
这里：

首次接入只需要记住三层入口：业务代码导入 `ccrouter.dart` 并使用 `CCRouter` 与生成的
typed API；Composition Root 导入 `ccrouter_host.dart` 并负责初始化/关闭；普通应用使用
`CCManagedRouterApp`。`CCRouterApp.managed`、`CCManagedRouterBackend`、
`CCManagedMultiHostBackend`、`CCFlutterRouteCatalog` 和 `CCHostAssembly` 属于高级 Host
装配或测试路径，不应被业务组件直接引用。它们保留用于自定义 Shell/Outlet、MultiHost 和
Backend SPI，不代表普通应用需要同时学习这些类型。

需要自定义主题、国际化或 Shell/Outlet 时仍可直接传入对应参数；复杂拓扑使用
`backendFactory`。底层显式创建 `CCManagedRouterBackend` 并组合
`CCRouterApp.managed` 的写法仍保留给高级 Host 和测试。

`ccrouter_go_router` 兼容包、旧 Host API 与 GoRouter Demo 入口已移除。业务 Intent、
`CCRouter.navigator`、结果通道和 Route Service 保持原有调用方式；Composition Root 迁移到
`CCManagedRouterApp` 或显式 Managed Backend。现有项目可先在局部功能区挂载
`CCManagedOutlet`，逐步迁移，不再提供接管外部 GoRouter 的 attach API。

Demo 的功能矩阵、精确关闭和返回手势回归均直接验证原生 Managed。

```dart
CCRouterHost.initialize(
  hostAssembly: ccrouterGeneratedHostAssembly,
  globalInterceptors: const [...],
  routeRevalidationPolicies: const [...],
);
final initResult = await CCRouterHost.runInitTasks(
  gate: CCInitTaskGate.appStarted,
);
// 仅无法降级的 Host 才显式选择 fail-fast：
// initResult.throwIfRequiredFailed();
runApp(const CCManagedRouterApp());
```

`CCManagedRouterApp` 直接提供 `MaterialApp.router` 的非路由配置，包括主题、高对比度主题、
国际化、`ScaffoldMessenger`、快捷键/Action、Restoration、滚动行为和调试开关。普通 Host
不需要为了设置 `locale` 再手写一层 `MaterialApp.router`：

```dart
runApp(
  CCManagedRouterApp(
    locale: const Locale('zh', 'CN'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: ThemeData.light(),
    darkTheme: ThemeData.dark(),
  ),
);
```

`routerConfig`、`routerDelegate`、`routeInformationProvider`、
`routeInformationParser` 和 `backButtonDispatcher` 不对外透传；它们由
`CCManagedRouterApp` 或对应 Backend 唯一管理。需要自定义 Shell/Outlet 拓扑时使用
`backendFactory`，不要在应用 Widget 和 Backend 两处重复配置路由所有权。

卸载 managed App 不会释放 Runtime 持有的 Backend。更换路由配置时，先卸载旧 App、
等待 `CCRouterHost.shutdown()`，再初始化 Runtime 并挂载新的 App／Backend；仅更换 Key
不能完成所有权切换。managed App 与 `CCRouterHostBinding` 共享同一装配所有权；
重复使用已被预留、绑定或仍在 shutdown／拒绝清理中的 Backend／Adapter 会被拒绝且不会销毁
原 Owner 的资源；Adapter getter 内重入接管也适用，装配仅采样一次该 Adapter 身份。
若另建了共享该 Adapter 的 wrapper，拒绝后该 wrapper 的资源仍由创建方负责清理，
清理时不能再次 dispose 共享 Adapter。
装配回调内同步触发 shutdown 时，该次 shutdown 接管临时 Adapter 和已登记的 Backend 清理；
装配抛错后不要重复释放，等待该次 shutdown 即可。普通装配失败时，managed 入口负责释放
被拒绝的独立 Backend／Adapter，包括 Host 挂载或页面生命周期桥接失败；已取得的挂载资源
会回滚，不影响另一棵树的 Host。直接 HostBinding 的失败资源仍由调用方释放。
TestHost overlay 内不允许 managed 装配：显式传入的 Backend 在接管前被拒绝，资源仍归调用方；
`CCManagedRouterApp` 在调用 Backend factory 前拒绝该场景，避免创建无人清理的内部资源。
Adapter 初始化回调中触发销毁会取消初始化，不能重新开放 Runtime 或创建 Session。
shutdown 会等待已移除页面的 Route Scope 和异步 Service 销毁；即使退出监听注册或清理
回调内重入 shutdown，也不会等待后续 UI 帧。Host detach 同样结束该实例退出中的 Scope 等待。
批量移除时，单个 Adapter release 回调抛错不会跳过其它 Entry、状态终结或 Scope 关闭；
Host detach 仍完成 Backend ledger 清理。shutdown 清理后报告首个原始错误与堆栈；
生命周期 Binding 解绑先失败时，后续 Runtime／Adapter／Backend 错误不会覆盖它；
`go/reset` 导航继续使用既有的脱敏 Adapter 错误语义。
导航已经失败时，后续 release 清理异常不会覆盖主错误，也不会跳过 `lost/after/failed` 终态。
同步移除错误与异步 Scope 关闭进入同一清理结果；重入 shutdown 等待 Scope 结束后收到首个清理错误。

Host 或只读调试面板可以读取 Runtime 健康摘要：

```dart
final health = CCRouter.runtimeHealth;
debugPrint(
  'routes=${health.activeRouteEntryCount} '
  'pending=${health.pendingNavigationCount} '
  'backend=${health.activeBackendEntryCount}/${health.backendEntryCount}',
);
```

该摘要只包含当前 Entry、挂起请求、Backend ledger、观察队列和生命周期计数，不包含
参数、结果、Widget、Navigator 或可变句柄。它不能用于导航，也不能单独证明存在内存泄漏；
`unattributedBackendEventCount` 包含 Foreign/opaque 转换，不等同于直接 `Navigator.pop`
次数。结构变更会在外部 Adapter／清理回调前使缓存失效，回调内采样反映当时已生效的计数；
稳定状态复用不可变快照。满载的终态观察采用同步背压，重入交付保持等待队列容量和各监听器的 FIFO。
Sink 投递健康和历史保留完整度继续通过 `CCRouter.diagnosticSnapshot` 查看。
`trackedNavigationHostCount` 统计 Runtime 经导航、Pop 或 scoped navigator 捕获且尚未
detach 的 Host 生命周期，按需创建；它不是 Adapter 注册的全部 Host 数，导航前可以为 0。
`inFlightNavigationCount` 仅统计 `singleFlight/rejectDuplicate` 的在途并发 gate，默认
`allow` 下可以为 0；它不是全部未完成导航数。`observerQueueDepth` 只统计等待交付的批次，
不包含正在交付的批次；容量为 `max(64, navigationDiagnosticCapacity)`，关闭历史保留不关闭观察交付。

复杂 Shell/Outlet 或自定义 Router 构造仍可复用同一个 Widget，通过一次性 Factory 消除
`StatefulWidget + late Backend + CCRouterApp.managed + MaterialApp.router` 样板：

```dart
runApp(
  CCManagedRouterApp(
    backendFactory: (configuration) => createApplicationBackend(
      catalog: configuration.catalog,
      initialLocation: configuration.initialLocation,
    ),
  ),
);
```

默认 `CCManagedRouterApp` 自动使用 `CCRouterHost.initialize` 安装的同一份 Catalog。只有直接使用
`CCManagedRouterBackend` 的高级 Host 或渐进式接入才显式传递 Catalog；业务代码
不能通过 `CCRouter` 读取路由表。

Managed 的 `initialLocation` 默认是可信 Host fallback `/`；平台提供非 `/` 的启动地址时，
默认优先消费平台地址，并按 external ingress 校验 Host allowlist、目标 Deep Link 和拦截策略。
明确要忽略平台启动链接时设置 `overridePlatformDefaultLocation: true`；显式传入
`initialLocation: null` 则始终将平台地址视为外部输入。自定义 `backendFactory` 需同时转交
configuration 的 `initialLocation` 和 `overridePlatformDefaultLocation`，不能把平台链接改成内部导航。
该 fallback 地址必须能解析到当前 Host 已注册的 Route，并满足其参数与策略要求；默认 `/`
不会创建首页。首次接入前应注册该首页，或将 fallback 改为实际入口地址。

同一个 Flutter View 确实需要多个独立 Router Host 时，优先使用
`CCManagedMultiHostBackend.managed` 聚合原生 Managed Host。它复用初始化时的 Catalog、
校验 Host ID、聚合 `CCMultiHostNavigationAdapter`，在 Runtime shutdown 后释放各子 Router。
手动构造聚合 Adapter 时，每个 Host 必须使用不同的 Adapter 实例；构造器在接管前完整
校验输入，重复实例或无效 Host 配置被拒绝时不会初始化或销毁任何传入的 Adapter。
子 Adapter 的 backend Entry ID 只需在自身生命周期内唯一（包括其所有 Outlet）；聚合器按
注册轮次统一转换事件、快照、Pop/Guard target 和预测返回回执的 ID。同名 Host 重开使用
新的身份域。Host 诊断应将聚合 ID 视为不透明标识，不与子 Adapter 的原始 ID 混用；
预测返回的某个 observer 抛错不会阻断其他 observer。
Pop 在执行 Guard 前即建立具体 Host 的生命周期身份，包括只有初始栈、尚未发生 Runtime
导航的场景；同步 Guard 间接触发同名 Host 重建也不会将旧 Back 交给 replacement。
Host 或 Runtime 退役会及时结束外部 Adapter 的 Pop 等待，以 `handled: true` 消费原返回请求、
不移除任何 Entry，也不把 Back 转交同名新 Host。`close` 的原 Entry、Host 或 Runtime 结束时，
挂起等待返回 `notFound`；已在完成的精确关闭事务仍保留其实际回执。迟到成功或失败被消费，
不能修改 replacement 的状态或失同步诊断。框架不负责停止 Adapter 自己的外部任务。
Pop/close producer 在 Runtime 创建时的 Host Zone 调用和观察，错误在各调用者自己的 error
Zone 交付；自定义 Adapter 的外部错误 Future 也必须遵守 Dart 的 producer error Zone 规则。
Route/Session Scope、Host token、缓存 readiness 记录及 Scope-owned factory / singleton
initializer 使用 Host 上下文，不保留首次调用者的任意 Zone 值。Trace、依赖链、Scope 准入和
框架回调的导航重入限制仍有效；`newInstance` 初始化继续保留其调用者的取消链。业务上下文
应显式传递，不能依赖首次调用者的 Zone 来配置共享 Service。
Widget 测试应在 `testWidgets` 回调内创建 Runtime，让 Host-owned 工作使用测试虚拟时钟；
包含 Timer 的启动任务要推进虚拟时钟等待完成，不能在真实 Zone 的 `setUp` 创建后只依赖 `pumpAndSettle`。
各 Host 独立维护 Stack 与 `RouterConfig`，应用负责
Router surface 的布局和 active Host 选择：

```dart
final backend = CCManagedMultiHostBackend.managed(
  defaultHostId: 'workspace.primary',
  hostFactories: {
    'workspace.primary': (configuration) => createWorkspaceBackend(
      catalog: configuration.catalog,
      hostId: configuration.hostId,
    ),
    'workspace.secondary': (configuration) => createWorkspaceBackend(
      catalog: configuration.catalog,
      hostId: configuration.hostId,
    ),
  },
);
```

当多个 Host 同时可交互时，Composition Root 可以在 Pointer 或 Focus 进入某个 Router surface
时调用 `backend.adapter.activateHost(hostId)`，作为无显式 Context 的 Pop、系统返回和默认
placement 导航 fallback。业务页面不应自行选择 Host；需要精确定位 Host/Outlet 的
`push`、`replace`、`go`、`reset`、`open`、`maybePop`、`pop` 或 `canPop` 应传入调用点
`BuildContext`，Managed Adapter 会把 Context 同步解析为稳定 Host/Outlet ID，不保存 Context。

一次导航固定其默认 Host：有 Context 时使用调用点归属，无 Context 时快照开始时的 active
Host；初始目标显式声明 Host 时以该目标为准。异步 Interceptor redirect、Failure Policy
recovery 和 defer/resume 不会因为之后切换焦点而改投另一个 Host。后续目标显式声明的
Host 仍有效，默认目标继续使用本次操作的归属，Shell/Outlet/parent 拓扑不会被强制改为 root。
初始 URI 解析失败时，recovery 使用调用开始时的 Host；Host 已注销则失败，不自动改投其它 Host。

这不是大屏分栏、Bottom Tab 或 Shell 的默认方案；这些场景通常使用一个 Host 下的多个
Outlet。聚合器也不代表平台 Window，不负责 macOS、Windows 或 iPadOS 原生窗口生命周期。

#### Runtime 生命周期

`CCRouterHost.initialize` 同步完成全局配置和启动组件注册；`CCManagedRouterApp` 不会在卸载时隐式 shutdown Runtime。应用 Composition Root 结束默认 Runtime
时执行（包括使用生产装配入口的集成测试）：

```dart
await CCRouterHost.shutdown();
```

如果 Runtime 已创建，但 `initialize` 在配置校验等后续步骤失败，Host 会自动释放这个未发布的
Runtime，原始启动异常和 StackTrace 仍同步抛出。重试前可 `await CCRouterHost.shutdown()`
等待回滚；清理完成前的新初始化会被拒绝。加入回滚的 shutdown 会报告结构性清理错误，
没有调用方加入时，回滚错误也会被内部处理。构造本身或更早的绑定 attach 失败仍支持立即重试。
直接创建低层 Runtime 的调用方继续自行负责 dispose。

回滚或正常关闭期间，不同 error Zone 的调用方可各自调用 `shutdown()` 加入同一轮清理；
清理错误按原始实例和 StackTrace 在各调用方 Zone 抛出。应在发起调用的 Zone 内 await/处理
该 Future 后再传递结果；直接把可能失败的 Future 跨 error Zone 传递仍受 Dart 规则约束。
门禁在任一等待者返回前解除，该等待者可以初始化新 Host；旧轮次的返回不会改动新轮次门禁。
已移出活动栈的 Route 关闭任务同样支持跨 error Zone 汇合；即使退出监听解绑时重入
shutdown 后抛错，也会继续释放 Adapter、App Scope 和 Backend，再向各 shutdown 调用方
交付原始错误与堆栈。

不要在页面 Pop、组件页面销毁、App 后台或 Session 关闭时 shutdown。Runtime 会先销毁它拥有的 Adapter，再释放 Managed Backend 的 RouterDelegate 和 RouteInformationProvider。Backend 销毁、动态 Host 注销或 Backend 初始化失败时采用 best-effort 结构化清理：某个 listener remover、PopGuard 解绑或子 Adapter 抛错不会跳过其它资源，清理调用方最终收到首个失败。Runtime 启动回滚仍保留上文的原始启动异常。

取消 Listener 抛错也不会截断其余通知和资源释放。Token 通知结束后重抛首个错误；Scope 将
取消错误与 Service dispose 错误一起留在内部清理记录中，继续逆序释放。Runtime 在早期
App 取消通知失败时继续完成全部清理，再向 shutdown 调用方报告失败。关闭操作在调用
Listener 之前建立门禁，重复调用只等待同一轮清理；即使回调同步重入，也不能提前 initialize。

这里的命名按所有权层级区分：`CCRouterHost.initialize()` 创建并原子初始化进程默认 Runtime，
`CCRouterHost.shutdown()` 由应用 Composition Root 停止该 Runtime；它们不是某个 Widget 或对象实例
的 `init/dispose`。Runtime、Adapter、Scope、Service 等具体实例仍由各自 Owner 调用内部
`dispose`。`CCRouterHost.runInitTasks(gate: ...)` 打开一个 `CCInitTaskGate` 并等待零到多个新就绪
任务，它不会再次初始化或替换 Runtime，也不会重试已完成或失败的任务。调用方应 await 或显式
处理 `shutdown()` 返回的 Future；需要重新初始化时，先等待该轮清理完成。
同步重入打开 Gate 也加入已发布的同一轮 DAG drain，每个任务只执行一次，新开的 Gate
工作结束后才完成等待；不要在 InitTask 内 await 自己所属的 drain。不同 error Zone 的
Gate 调用者各自得到取消结果，shutdown 可以跨 error Zone 等待任务清理。

自定义 `MaterialApp.router` 接入时，创建 `CCManagedRouterBackend`，使用
`CCRouterApp.managed(backend: backend, child: MaterialApp.router(routerConfig: backend.routerConfig))`。
Managed Shell/Outlet 示例见 [`demo/lib/demo_managed_router_backend.dart`](demo/lib/demo_managed_router_backend.dart)。

Stateful Shell 的 Host 在分支点击时先读取 `shell.hasEntries(outlet)`：未初始化分支先
`activateOutlet` 再导航到分支根页；返回已有分支只执行 `activateOutlet`，以保留该分支的
Stack 和 Widget State；重选当前分支时可再 `go` 到根页。`hasEntries` 是 Host Shell
lazy-init/reselect 策略，不是业务页面查询导航栈的接口。

当根页面或另一层 Shell 覆盖当前 Shell 时，`replace` 替换已有分支栈顶会保留前台页面、URL 和返回目标。跨 Shell 的 `push` 仍会将目标 Shell 带到前台。

局部弹窗覆盖分支最后一页时，精确关闭该页会按原时机交付结果并释放资源。在保护弹窗的空锚点回收前，`shell.hasEntries(outlet)` 暂时保持 `true`，让按需挂载的 Navigator 继续承载弹窗。Shell 退出动画期间，退场布局中的 `hasEntries` 保留退出前的分支状态，按需挂载的 Navigator 可以持续显示到动画结束。

仅切换返回焦点，或在可见 Outlet 不变时重选当前分支，会直接更新返回目标。需要在重选时
更新 UI 的 Host 可以在点击回调里更新自己的状态。

自定义 Host Adapter 构建页面时必须直接消费 `CCNavigationRequest.pathParameters`。该不可变
快照由 Runtime 的实际命中 Pattern 或 typed Codec 产生，能保留 URI alias、Regex 与约束语义；
Adapter 不应基于 primary pattern 再次解析 `request.uri`。

### 应用布局与恢复需求

产品布局断点、单双栏选择和折叠屏策略由应用决定。多 Host 的 Composition Root 调用
`CCMultiHostNavigationAdapter.setActiveOutlets(hostId: ..., outlets: ...)` 同步已决定的
可见 Outlet；框架保留 Stack identity、可见性和生命周期，不自动选用 600/840 断点。
原生 Managed 将该选择同步到所属 Host 的 Store，后续 push、焦点或 Shell 分支切换不会
自行展开隐藏的 Outlet；根级覆盖层只临时遮蔽该选择。自定义 Adapter 可实现 Host-only
`CCNavigationOutletVisibilityBinding`，未实现时保留生命周期与事件转发。
Demo 的 `DemoAdaptive…` 类型位于 `demo/lib/adaptive_layout.dart`，不属于框架 API。

单双栏切换时，建议保留共享 Outlet 的父级结构和所在位置，只在旁边增减分隔线与详情栏。
这样可保留列表 Navigator 和无障碍语义树的连接。参见 [Demo 多栏布局](demo/lib/multi_host_demo.dart)。

完整路由状态恢复尚未支持。可选需求收集参考 `demo/lib/restoration_demand.dart`，
由应用 Host 自行创建、记录真实平台信号并 dispose；Runtime 和 DevTools 不参与统计。

### 分析事件与页面埋点

产品埋点属于应用基础设施。CCRouter 只提供 `CCNavigationAspect`、页面生命周期和稳定的
Route/Host/Outlet 关联信息；应用自行决定 PV、停留时长、点击、滚动和曝光口径，以及
Consent、采样、队列、持久化和上传。Core/Host 不接收访客或埋点 Session ID。
Demo 埋点桥通过应用 `identityProvider` 在首个异步观察交付时快照身份；这不是导航调用瞬间的
身份。Consent 或账号切换前调用 `resetTracking()`；失败或 Entry 移除时释放快照，
bridge.dispose 兜底清空并阻止旧回调。框架诊断 `CCDiagnosticSink` 不代替产品埋点。

Host 可把应用自己的观察器注册到 `navigationAspects`，通过 Arrival/Show/Hide 等事实
对接已有埋点服务。应用负责观察器、前后台计时和发送端的生命周期，埋点失败不得改变导航结果。
PageShow/PageHide 表示导航状态，不代表像素可见性，也不直接等于 PV/曝光。

Demo 提供两个不发布的应用侧参考包：
[`demo_analytics`](demo/modules/analytics/README.md) 和
[`demo_analytics_flutter`](demo/modules/analytics_flutter/README.md)，另有
[Firebase callback 映射](demo/modules/analytics_firebase/README.md)。
它们不是框架 API，应用可采用自己的实现，无需引入这些包。
迁移边界见 [应用侧埋点设计](docs/CCRouter-analytics-and-auto-track-design.md)。
身份、恢复需求与布局策略的本轮变更见
[框架与应用职责收口](docs/validation/20261023-framework-boundaries/README.md)。

## 类型安全导航

业务导航统一经过 `CCRouter.navigator`：

```dart
final result = await CCRouter.navigator.push<String>(
  OrderComponentRoutes.detail(orderId: 42, tab: 'payment'),
  source: const CCNavigationSource.feature('checkout'),
);

await CCRouter.navigator.replace<void>(AccountRoutes.login());
await CCRouter.navigator.go<void>(HomeRoutes.home());
await CCRouter.navigator.reset<void>(HomeRoutes.home());

final handled = await CCRouter.navigator.maybePop();
CCRouter.navigator.pop(result: 'confirmed');
```

语义：

- `push`：在当前栈上新增 Entry，并在该 Entry 被移除时返回强类型结果。
- `replace`：替换当前 CCRouter 管理的 Entry。
- `go`：按目标 location 重建当前 Managed Host 的声明式栈，包含声明的父路由链；跨 Shell 本身不要求使用 `go`，需要保留访问前返回历史时使用 `push`。
- `reset`：明确把目标设置为新的根位置。
- `open`：匹配应用内部动态 URI，默认以 push 方式打开，不提供 typed Pop result。
- `maybePop`：尊重 PopGuard、Flutter `PopScope`、LocalHistory 与 foreign popup，返回后端是否处理。
- `pop`：业务主动返回；返回值必须与 Route 的结果类型一致，否则抛出标准导航错误且页面不会被错误移除。

原生 Managed 对同一个实际 Route 的并发 `maybePop` 只接受一项未完成操作；重复请求被消费，
不会排队弹出下一页，也不会覆盖结果。只有实际触发移除的操作获得 managed/foreign 移除回执；
不同 Outlet 可独立返回。等待期间发生 push、close 或 renderer 卸载时，不能把其它操作的移除
归给原请求；卸载和 shutdown 会结束框架等待，不依赖应用的 `willPop` Future 完成。
MultiHost 的 Pop 回执保留发起操作的 Host 和子后端实际处理的 Outlet，等待中的焦点切换、
Host 注销或 shutdown 不会重写归属；named Outlet 上方的 root Popup 被关闭时，回执为 root。

Host 可通过 `CCRouterHost.initialize(navigationConcurrencyPolicy: ...)` 配置重叠导航：
默认 `allow` 独立执行；`singleFlight` 共享同类未完成请求；`rejectDuplicate` 拒绝同类重复请求。
同类判断包含精确 origin、Host/Outlet、operation、Open mode、routeId 和 URI；内部、平台、
通知和扫码来源互不合并，仍分别运行其 Interceptor。`CCNavigationSource` 仅供产品归因，
不是信任来源；携带 Extra 的请求不参与去重，完成或失败后的调用也不受抑制。
共享执行以内部 outcome 传递，`singleFlight` 的调用者即使处于不同 error Zone，
也能收到同一原始失败对象与堆栈；各调用者应在自己的 Zone 中处理返回 Future。
共享调用各有独立导航观察身份；原请求被取消时，它们的 Aspect 终态同样为 cancelled。

动态 Host 注销会以 `CCRouteCancelledError('host_detached')` 结束该实例尚未提交的
策略等待、Failure Policy 和 deferred continuation，并释放相关并发 gate。相同 Host ID
重新注册代表新实例，旧操作不会迁入，新请求独立准入；取消不再触发 Failure Policy 恢复。
Host Composition Root 应先卸载旧 `CCRouterApp`，再挂载相同 ID 的新实例，避免两个
Widget 同时占用同一逻辑 Host。多 Host Demo 的“Host 生命周期”提供关闭/重开与晚到策略验收。
辅助 Host 若需要固定首页，应保留初始路由初始化，并明确设置可信 `initialLocation`
和 `overridePlatformDefaultLocation: true`，避免重复消费主 Host 的平台启动链接。
验收需覆盖连续多次重建及离开后再进入：旧请求保持取消、新页面身份不变、退出后无活动残留。

自定义 Adapter 的同步调用和旧 Scope 清理回调也是生命周期边界：若回调结束原 Host
或 Runtime，返回后不能继续提交新 Entry；晚到的 Backend Future 错误会被消费。
动态 `registerHost` 在参数/生命周期校验后接管尚未被持有的 Adapter，重复 ID、初始化或绑定
失败都会释放该次接管的资源，并撤销 Runtime 已观察到的该次 Host 生命周期与活动 Backend
状态；旧 scoped navigator 不会因同名 Host 重开而复活。重用已被接管的同一 Adapter 会被拒绝，
但不会销毁原 Owner。同 ID 初始化重入被拒绝，绑定期间注销后建立的新注册不会被旧事务回滚删除。绑定完成前
不能将该 Host 激活为默认目标；初始化前加入的 Adapter 只在正式初始化时绑定一次。
聚合初始化事务执行期间拒绝再次初始化或注册 Host，避免改变正在配置的集合。
注销先完成旧实例的 detach 通知，再调用外部解绑/销毁回调；detach 投递期间拒绝同 ID
注册，投递结束后的清理回调可使用新的 Adapter 建立替代实例，旧清理不会取消替代实例的新导航。
旧 Adapter 的所有权保留到解绑与 dispose 返回，期间不能将它注册到同名或其他 Host。
Backend、predictive 和聚合 Outlet 事件在每次向监听者投递前复核原注册；前一个监听者注销／
替换 Host 后，旧事件停止向后续监听者传播，显式 detach 通知仍完成投递。
MultiHost 按每次子 Host 注册校验可选事件 sequence：丢弃重复或倒退序列，保留跳号以报告
Backend desync；聚合器自己的 Outlet／detach 事件不改变子序列基线，同名新注册独立计数。
普通 Backend／Outlet 事件在监听者同步重入时按 FIFO 投递，显式 detach 仍同步完成。
operation 去重与 sequence 接收独立：重复 operation 不再次应用，但有效的新序号仍推进基线；
过期事件不占用 operation ID，真实缺口即使出现在重复 operation 上也会更新健康诊断。
初始 Backend 快照表示读取开始时的一致活动栈；读取期间的事件在导入后按 FIFO 重放。
快照 Entry sequence 只提供拒绝旧报告的下界，不作为实时事件连续性基线，避免虚假 gap；
MultiHost 先在子序号域判旧，再映射到聚合读取边界。缺少 sequence 时按交付顺序处理，无法可靠识别延迟旧报告。

禁止业务代码直接调用 `Navigator.push/pop`、`GoRouter.push/go` 或 Adapter 来操作 CCRouter 管理的页面。临时、局部且不需要组件契约的 Flutter Dialog/BottomSheet 可以继续使用原生 API；它们属于 foreign/overlay，不应改变 Managed Route Scope。

在 Managed Navigator 上直接使用 Flutter 的 `pop`、`popUntil`、`removeRoute`、`removeRouteBelow`、`replace`、`pushReplacement` 或 `pushAndRemoveUntil` 时，框架按实际退出的 Route 同步页面栈和返回值。原生操作清空 Managed 页面后，新压入的原生页面仍可见。直接移除和替换不会补做离开检查。需要提前执行离开策略时使用 `CCRouter.navigator.maybePop()`，业务确认后可调用 `CCRouter.navigator.pop(result: ...)`。

### 精确关闭被覆盖的页面

异步流程结束时，当前栈顶可能已经是另一页或局部弹窗。页面在初始化阶段（例如
`didChangeDependencies`）捕获自己的身份，再关闭该实例：

```dart
final handle = CCRouter.routeEntryHandleOf(context); // unmanaged 页返回 null
// 保存 handle，等待业务流程结束；不要届时重新从 active/top 推断目标。
if (handle != null) {
  final outcome = await CCRouter.navigator.close<String>(handle, result: 'done');
  if (outcome.status == CCRouteCloseStatus.unsupported) {
    // 由业务选择后续交互，不可改成 pop 关闭其它页面。
  }
}
```

`close` 对选定 Entry 执行全局和本地 PopGuard，先验证原 push 的结果类型，再移除页面；
它是显式业务退出，不消费 foreign Popup、LocalHistory，也不以当前页的 `PopScope` 代替目标
策略。结果为 `closed`、`notFound`、`unsupported` 或 `guardDenied`，拒绝时不改栈。
重复、伪造和跨 Runtime 的句柄不能关闭同路由的新实例。句柄不持有 Context、Route、Scope
或参数；关闭只完成目标结果并启动一次 Scope 释放，不等待异步 Service disposal。

`CCRouter.activeRouteEntries`、生命周期及可见性快照仅供诊断，不携带关闭句柄。
句柄从所属页面的 `BuildContext` 捕获，不按 routeId、快照索引或当前栈位置选择目标。
Route Service 的四个查询入口同样校验页面的 Runtime generation，旧页面或外来 payload
即使复用 `navigationId` 也不能读取当前 Runtime 的资源；有效的退出动画 Scope 不受影响。

原生 Managed 支持 push/replace、声明式 go/reset、保留分支与 Shell 中的精确关闭。
关闭最后一个页面时，覆盖它的 foreign Popup 仍保持存活，目标结果和 Scope 只结束一次。
自定义 Adapter 可选择实现 Host-only `CCNavigationTargetedCloseAdapter`。

### BuildContext 与 Outlet

单 Host 的普通导航可沿用全局入口。需要按调用位置选择 Shell、Pane 或嵌套 Navigator 时，
使用 `context:` 或先获取绑定对象：

| 场景 | 推荐入口 | 默认目标 |
| --- | --- | --- |
| 使用应用当前导航目标 | `CCRouter.navigator` | 调用开始时的 active Host，结合后端当前 Outlet 选择 |
| 单次按调用位置导航 | `CCRouter.navigator.push(intent, context: context)` 等 | 本次 Context 解析的 Host/Outlet |
| 同一区域多次导航 | `CCRouter.navigatorOf(context)` 返回的 `CCNavigator` | 获取时绑定的 Host/Outlet，不随焦点切换 |

三种方式均遵循目标路由的显式 placement；无 Context 的全局入口不能自动推断调用组件所在区域。

单次导航示例：

```dart
await CCRouter.navigator.push<void>(
  DetailRoutes.detail(id: 1),
  context: context,
);
```

Pop 也支持同一作用域解析：

```dart
await CCRouter.navigator.maybePop(context: context);
CCRouter.navigator.pop(context: context, result: result);
final canPop = CCRouter.navigator.canPop(context: context);
```

Context 只用于严格解析最近的 Host/Outlet，不会被全局保存。解析失败会报错，不会猜测另一个 Host 或 Outlet。

同一个页面或组件需要多次导航时，可以先绑定一次，后续不再重复传 Context：

```dart
final navigator = CCRouter.navigatorOf(context);
await loadData();
final result = await navigator.push(DetailRoutes.detail(id: 1));
```

`navigatorOf` 返回相同的 `CCNavigator` 接口，支持 push/replace/go/reset/open、
pop/maybePop/maybePopOutcome/canPop 和按句柄 close。它与 `context:` 调用使用相同管线，
路由显式 placement 继续优先；焦点、active Host 切换不会改变绑定目标。
真实 Host 的 ID 为 `default` 时也按具体目标处理，不会因 active Host 改变而转投。
从目标 Navigator 内部的 Context 获取，可在 build、didChangeDependencies 或交互回调中调用，
不要在 initState 解析。组件移动到其他 Host/Outlet 时应重新获取。
对象不保存 Context、Navigator、Runtime，也不注册监听，无须 dispose。
它绑定导航 Host 的原注册代次：Host 注销或 Runtime 关闭后，调用同步抛出
`CCRouteCancelledError('host_detached')`，同 ID 重建不会使其复活。
单独卸载页面或 Outlet 渲染器不等于注销 Host；它不是页面级异步任务取消器。
如每次调用仍传 `context:`，必须属于同一 Host/Outlet，否则抛出
`CCNavigationOutletResolutionError`；跨区域调用应另取对应对象。
`close` 始终按句柄确定目标，不改为关闭绑定区域栈顶。
原有 `CCRouter.navigator` 及其 `context:` 调用方式保持不变。Demo 自适应详情区演示此入口。

### 动态 URI

应用内部运行时地址使用：

```dart
await CCRouter.navigator.open(Uri.parse('/orders/42?tab=payment'));
await CCRouter.navigator.open(Uri.parse('myapp://order/42'));
await CCRouter.navigator.open(
  Uri.parse('https://example.com/web?url=https%3A%2F%2Fflutter.dev'),
);
```

匹配在 URI 结构层完成，Path segment 与 Query 按 Codec 解码；不要先对完整 URI 做字符串级 `decodeComponent`。需要传递标准网页 URL 时，把它作为 Query 参数或 typed argument，不要把未转义 URL 拼进另一个 Query。

### Path、URI 与参数

路由支持：

- 标准 Path：`/orders/:orderId`
- 完整 URL：`https://example.com/orders/:orderId`
- custom scheme：`myapp://order/:orderId`
- Regex：用于只匹配、不反向生成的兼容入口
- 多 Pattern 指向同一页面
- Path 参数自动转换
- `@CCQueryParam` 标量、enum、`List<T>`、`Set<T>` 与自定义 Codec
- `@CCExtraParam` 一个或多个强类型进程内参数；生成的 binding 保留字段静态类型，并在 decode 边界校验传输类型

外部可分享数据应进入 Path/Query；Token、Controller、大对象和不可序列化状态不得放入 URL。`Extra` 只适合进程内短生命周期数据，不写入 URI、生成文档或诊断；错误类型会抛出不包含原始值的 `CCRouteParameterError`。不能依赖 `Extra` 做 Deep Link、状态恢复或跨进程传递。

多个 `@CCExtraParam` 由 Generator 放入每条 Route 私有的 typed envelope，Runtime 仍只有
一个 `extra` 槽。字段保留原对象 identity，不复制嵌套 DTO，也不改变资源所有权。单 Extra
沿用原有编码，现有调用无需迁移；升级 Generator 后首次生成会重新校验缓存，在相同 SDK
和配置下既有单 Extra 的生成内容保持一致。

缺失整个 envelope 时按字段默认值或 null 解码；缺失必需的非空值时失败。提供 envelope 后，
显式 null 不会被非空默认值覆盖。仅当所有字段值及其缺省值都为 null 时省略 envelope，
从而保留 `go` / `reset` 的父链重建能力；非空 Extra 默认值仍受既有父链限制。不要以
`??` 把显式 null 替换成业务默认值。若字段共同构成稳定的跨组件模型，继续优先使用一个
公共 immutable DTO。Demo 的“打开 Typed Extra”展示 DTO 与可选来源字段同时传递。

## 跨组件 Route Contract

组件内路由默认保持内部。只有另一个组件确实需要调用时，才把契约提升到独立 Pure Dart contracts Package：

```dart
// order_contracts
@CCRouteContract<String>(
  componentId: orderComponentId,
  id: 'order.detail',
  pattern: CCPathPattern('/orders/:orderId'),
)
abstract class OrderDetailRouteContract {
  const OrderDetailRouteContract({
    required this.orderId,
    @CCQueryParam() this.tab = 'summary',
  });

  final int orderId;
  final String tab;
}
```

页面组件只绑定实现：

```dart
@CCRouteImplementation(OrderDetailRouteContract)
final class OrderDetailPage extends StatelessWidget {
  const OrderDetailPage({required this.orderId, this.tab = 'summary', super.key});
  // ...
}
```

消费者依赖 `order_contracts`，不依赖 `order` 页面 Package。保持原 route ID、wire name 和结果类型，可以把既有 `@CCRoute` 平滑提升为 `@CCRouteContract`。契约可见性由 Package 依赖和 barrel export 决定，不再额外维护 `visibility`、`visibleTo` 或 `contractMode`。

Contracts Package 的 authored public barrel 一次性转发生成器维护的稳定入口，不直接绑定
`contract/*.route.contract.g.dart` 的物理文件名：

```dart
export 'src/ccrouter_generated/order_contracts.contracts.api.g.dart'
    show OrderDetailRoute;
```

实现组件需要的手写 `OrderDetailRouteContract` 由独立组件作者入口显式导出，例如
`order_contracts_owner.dart`：

```dart
export 'order_contracts.dart'; // 按需保留业务 Consumer API
export 'src/order_detail_route_contract.dart' show OrderDetailRouteContract;
```

页面实现从该 Owner 入口取得 schema，用于 `@CCRouteImplementation`。生成的 Consumer 入口
不包含该手写声明，不能用它替代；也不应为此导出 generated Arguments、Definition 或 Codec。
若 schema 名称无法解析，Dart analyzer 会提前报告 `undefined_identifier`，并可能伴随
`const_with_non_constant_argument`；先检查名称、Owner 入口 import 和依赖。Generator 也会
在页面声明处提示契约类型无法解析，而非抛出 `FormatException: Not an instance of Type`。
这类类型解析错误可以在不包含 DTO 的页面重现，不能归因于 Extra 内部的嵌套集合。

该稳定入口只聚合公开 Route Consumer 的生成类型；`RouteArguments`、Definition 和 Codec 属于
generated Owner SPI，不从业务 barrel 导出。authored Service、Command、Event 和 InitTask
契约仍由 public barrel 使用独立 `export/show` 明确暴露。`show` 是 Package 的公开 API 边界，
生成器会验证每一层转发都保留完整符号。执行 `clean` 后，下一次 `generate` 会在 Builder 前临时
补齐缺失入口并在同一轮替换为正式内容，开发者不需要创建空文件。

### Contracts 的目录、选型与装配边界

多领域 Contracts package 可将手写声明按 `lib/src/<domain>/` 归类；小型单领域包可继续平铺。
当前 Generator 只认可 `lib/` 根目录的公开入口，内部领域分组不意味着可以把公开入口直接搬到
`lib/<domain>/`。保留 Consumer、组件作者与值对象的窄入口和显式 `show`；目录重排不改变
Owner、公开 URI、能力 ID、wire name 或契约版本，也不单凭文件数量拆 package。
源位置与生成文件路径会变化，须重新生成并检查旧产物、消费者和项目自有路径门禁；契约
`shapeFingerprint` 与包含路径的索引/生成摘要分开比较。流程及适用边界见
[Contracts layout and relocation](skills/ccrouter-integration-development/references/contracts-layout.md)。

跨包复用能力不自动要求注册 Service 或拆 Contracts。普通窄 Client 已能明确依赖和生命周期时
可直接使用；需要框架 Scope/readiness、解析或生成依赖校验时再采用 Service。普通调用不会自动
获得 CCRouter 的校验、Trace 或取消语义；已有框架托管契约也不能以此绕过。
Host 装配应用级基础设施与平台绑定，组件装配自己的内部对象图；借用依赖不转移初始化或销毁权。
进程内 Extra 若携带能力对象，调用方须明确 Owner、关闭后失效及在途操作语义，类型校验不代替
生命周期管理。详见集成 Skill 的能力选择和装配模式。

## 页面展示与动画

默认页面根据宿主选择路由：MaterialApp 使用 MaterialPageRoute，由主题适配 Android 系统返回、
iOS 滑动返回和其它平台转场；CupertinoApp 使用 CupertinoPageRoute。MaterialApp 自动提供的
CupertinoTheme 不代表 Cupertino 宿主，不应导致 Android 页面额外挂载 iOS 边缘返回手势。
默认 Dialog 使用相同的宿主判定及对应 barrier 默认值。没有 MaterialApp/CupertinoApp 祖先的
自定义 Host 可通过显式 CupertinoTheme 保留 Cupertino 默认策略。显式
`CCPageRouteType.material` / `cupertino` 和 `CCDialogRouteType.material` / `cupertino` 仍优先于
宿主默认值。

显式 Cupertino 路由只选择转场，不为页面正文注入字体。MaterialApp 中的
`CupertinoPageScaffold` 正文应通过 `DefaultTextStyle` 使用
`CupertinoTheme.of(context).textTheme.textStyle`；使用 Cupertino 图标时由应用组件声明
`cupertino_icons` 依赖。Demo 的 Cupertino 场景包含该接入与小屏回归。

`CCRoute.presentation` 是后端中立描述。当前支持：

- 平台默认 PageRoute
- Material / Cupertino
- fade / scale / 从底部滑入
- 透明全屏 Page
- Dialog Route
- Modal Bottom Sheet Route（可通过 `transparent: true` 让 sheet surface 透明）

透明 BottomSheet 同时使用零 elevation，避免主题 surface tint 和默认阴影影响透明效果；
卡片阴影由页面内容提供。`transparent: false` 保留背景与 elevation 的主题默认值。

普通页面可以使用从底部滑入与透明背景，例如海报分享页。需要拖拽关闭、遮罩或底部高度约束时，可以使用 `CCModalBottomSheetPresentation(transparent: true)`，并由页面内容提供自己的卡片或图片 surface；透明只影响 sheet surface，modal barrier 仍按 `isDismissible` 参与交互。Dialog/BottomSheet 只有在需要跨组件类型安全契约、Interceptor、Trace、Route Scope 或统一返回值时才应建模为 CCRouter Route；单页面局部提示继续用 Flutter API，避免把所有 Overlay 都升级成全局路由。

## Deep Link

内部动态地址与外部不可信输入必须分开：

```dart
// 内部
await CCRouter.navigator.open(Uri.parse('/orders/42'));

// Universal Link / App Link / custom scheme
final receipt = await CCDeepLinkIngress.fromPlatform(uri);

// 通知
await CCDeepLinkIngress.fromNotification(uri);

// 二维码
await CCDeepLinkIngress.fromQrCode(uri);
```

三个外部入口直接返回只读 `CCDeepLinkAcceptanceReceipt`，原有忽略返回值的 `await`
调用可以继续使用。Host 可将分享、通知业务 ID 与 `receipt.navigationId` / `routeEntryId`
关联，不必匹配最新 Entry；业务 ID、映射保存与清理由 Host 拥有，不进入框架诊断。
`navigationId` 对应本次调用的导航事件，`entryNavigationId` 对应实际创建目标 Entry 的导航；
singleFlight 跟随调用有自己的前者，共享后者和 `routeEntryId`。`routeId` 是 redirect 或
Failure Policy recovery 后实际接受的目标，接受 fallback 不表示原始业务目标成功。
receipt 在原有 Backend acceptance 边界返回，defer 等待 resume，拒绝、取消仍抛错；
它不代表页面可见、业务完成或 Entry 仍存活，也不提供关闭权限。观察事件可能先于 receipt
到达，需要关联时由 Host 有界暂存并在映射完成后归并。普通 `CCNavigator` 的返回值与
Adapter 接口不变。

返回类型升级有一项错误处理迁移要求：旧的 `catchError` 若通过返回 void/null 消化错误，
需要先显式转换为真正的 `Future<void>`。仅将变量或转发函数声明为 `Future<void>` 不会
转换底层 Future；在拒绝或取消时，旧处理器可能新增抛出 `ArgumentError`。
无需 receipt 的错误处理链可改为：

```dart
await CCDeepLinkIngress.fromPlatform(uri)
    .then<void>((_) {})
    .catchError((Object error, StackTrace stackTrace) {
      // Host 在这里处理入口错误。
    });
```

使用普通 `await` 或 `async/await + try/catch` 的调用无需这项转换。需要 receipt 的调用
应使用 `try/catch` 处理失败；错误时没有可返回的 acceptance receipt。

外部 URI 必须同时通过：

1. Host 的 `CCDeepLinkIngressPolicy` allowlist。
2. 目标 Route 的 `CCDeepLinkPolicy.enabled`。

默认 Host policy 为 `denyAll`，默认 Route policy 为 disabled。`CCNavigationSource.deepLink` 只记录来源，不能把内部请求伪装成受信任外部入口。

外部入口默认使用 push，保留固定首页或主 Tab 的返回路径；Host 可显式选择 `CCDeepLinkOpenMode.go` 来重建 declarative Shell location。选择栈行为不会绕过安全策略。

Managed 的平台/浏览器 location 采用每 Host 的新请求取代旧请求：即使新 URI 已经是当前
location，也会取消该 Host 尚未提交的旧请求。取消贯穿异步策略、redirect、defer/resume 和
Failure Policy recovery；晚到结果不能重新提交。此规则不改变普通业务 push 的并发策略，
也不取消其它 Host 的入口请求。

平台模拟和手工验证入口见 [`demo/README.md`](demo/README.md)。

## Interceptor、Defer 与失败恢复

Interceptor 是**导航前决策**，适合：

- 登录与账号状态
- 权限或合规同意
- 维护模式、强制升级、Feature Flag
- 安全风控
- redirect 到登录/说明页
- defer 原请求，外部条件满足后恢复

全局 Interceptor 在 `CCRouterHost.initialize` 注入；路由级 Interceptor 通过组件
`@CCComponentContribution` 注册，并由注解中的稳定 ID 引用。它们可以返回
proceed、cancel、redirect 或 defer。

不要在 Interceptor 中调用 `CCRouter.navigator` 或 Adapter，也不要用它做 PV/UV、页面到达回调或业务数据加载。异步 Interceptor 必须有明确超时和取消语义。
Runtime shutdown 会取消正在等待的 Interceptor 和 Failure Policy，以 `CCRouteCancelledError`
结束导航；不会再执行失败恢复或接受晚到的 proceed/redirect/defer。Interceptor 应观察
`context.cancellation` 主动停止业务工作，框架无法强制终止 Dart Future。

`CCNavigationDefer` 会把原请求保存为 Pending Navigation。登录、授权或设备解锁成功后由 Host 调用 `resumePendingNavigation`；放弃流程时调用 `cancelPendingNavigation`。Failure Policy 仅处理稳定的解析、Codec、Adapter 等失败，默认传播错误；它不应吞掉编程错误或把未知地址静默送往错误页面。
恢复会重新校验并执行拦截链：Typed 请求保留 arguments/Extra 对象，动态 URI 重新匹配和解码；
保留原具体 Host、调用级 Outlet、操作和返回类型，切换 active Host 不会把待恢复页面送往新 Host。
重定向目标显式声明的 Host/Outlet 仍优先；待恢复数据只在进程内保留，应配置超时或主动取消。
原导航和每次 Resume 的 Future 都应在各自调用的 Zone 中处理。即使 error Zone 不同，
重复 defer、超时或 Owner 取消也会分别交付结果/错误，不再等待另一个 Zone 的错误 Future。
Failure Policy 恢复属于原导航流水线；原调用可以恢复成功，Resume 调用仍收到本次重放的
错误，两者需要分别处理。

## 已打开页面的策略重校验

Interceptor 只决定一次新导航能否开始；登录、权限或 Feature Flag 在页面打开后变化时，由状态
拥有者提交新状态后显式调用：

```dart
final report = await CCRouter.revalidateActiveRoutes(
  reason: 'authentication_changed',
);
```

Host 在 `CCRouterHost.initialize` 注册 `CCGlobalRouteRevalidationPolicy`。Policy 只读取应用状态和
脱敏的 immutable Entry snapshot，返回 `CCRouteRevalidationKeep`、`Close`、`Replace` 或
`Reset`；不得导航、操作 UI、写日志/Analytics、保留 Context，异步实现应配置 timeout 并观察
`context.cancellation`。Runtime 不订阅 `ChangeNotifier`、Stream 或状态管理框架，避免隐式刷新、
重复触发和生命周期泄漏。

每次触发串行执行，并使用新的 Entry 快照。所有 policy 成功后才开始应用变更；policy 抛错或
超时不会改变任何页面。并发导航通过 Entry object identity fence 处理，失效目标报告 `stale`，
不会按索引或 routeId 猜测替代项。`close` 是 Host 安全策略撤销，精确移除目标并绕过
PopGuard/`PopScope`；Backend 不支持 targeted close 时报告 `unsupported`，绝不退化为普通 Pop。
`replace` 只作用于仍是原 Host/Outlet 栈顶的 Entry；每个 Host 最上层的 `reset` 决策会覆盖该
Host 的其它决策，即使该 reset 最终为 `stale/unsupported` 也不会降级执行较低优先级动作；它
不会切换或清空其它 Host。目标 Intent、Interceptor redirect 和 Failure
Policy recovery 的最终请求都受同一 operation/placement fence 约束，改变决策操作或越过原分区时
报告 `unsupported`。默认 placement 也固定到 Entry 被接收时解析出的 concrete Host，不随之后的
焦点或 active Host 变化。Revalidation mutation 不与普通业务导航共享 `singleFlight`；replace 在
新 Entry 实际 commit 后返回报告，不等待该页面最终 Pop result。
该提前返回需要 Host-only `CCNavigationDispatchAdapter` 提供同步事务提交凭据；原生 Managed 和
Memory Adapter 已实现，MultiHost 按所选子 Host 转发。旧 Adapter 缺少凭据时，重校验 replace
在导航前返回 `unsupported`，普通 `push/replace/go` 仍沿原接口执行。不要将表示异步接纳的
Future 包装成提交凭据。默认 Host 的固定独立于 Shell/Parent/命名 Outlet，显式 Host 与结构声明
始终保留。shutdown 也会中断 Backend close/reset 等待并消费迟到结果；Backend 仍负责停止自身
异步工作，Runtime 不会因此等待无法结束的 Future。
Backend close 的非框架异常统一包装为脱敏 `CCNavigationAdapterError`，不透传原始 message。
跨 Backend 的应用阶段不是可回滚事务，调用方应
检查 `CCRouteRevalidationReport`，并在后续状态变化时再次触发。

完整契约和失败/并发边界见
[`docs/CCRouter-route-revalidation-design.md`](docs/CCRouter-route-revalidation-design.md)。

## PopGuard

PopGuard 用于页面离开前可同步判断的规则，例如内存中的未保存编辑状态、不可中断步骤或受控流程。它必须同步且快速。需要弹确认框、网络请求或异步保存时使用 Flutter `PopScope` 管理 UI，再在确认后调用 `CCRouter.navigator.pop`。不要从 Guard 内再次发起导航。

原生 `Navigator.maybePop(result)` 遇到首屏时保留 Flutter 的返回冒泡，存在 LocalHistory 时优先消费页内历史。页面允许离开且 Guard 放行时，`PopScope` / `Form` 只收到一次成功通知和原始结果。页面或 Guard 拒绝时只收到一次失败通知。

系统返回、普通 Pop、Cupertino 手势和 Android predictive back 进入统一协调；foreign Popup 或 `LocalHistoryEntry` 消费返回时不会关闭底层 Managed Route Scope。

`LocalHistoryEntry` 只消费页内历史时，不执行 Managed 离页 Guard；历史耗尽后的真正离页才
执行 Guard。如果历史在异步返回等待中被移除，后续离页仍须重新检查实际目标的 Guard。
Flutter 本地 `PopScope` / `Form` 的拒绝语义保持有效。

系统返回或 `maybePop` 中，框架 Guard 返回 allow 只表示通过框架策略，页面自身的
`PopScope(canPop: false)` / `Form(canPop: false)` 仍可拒绝退出。页面和结果 Future 会保持
存活，本地拒绝回调可负责确认 UI。确认后主动调用 `pop` 仍是显式返回操作。原生 Managed
Backend 的默认不透明 iOS 页面会在边缘手势开始前同步执行 Guard：deny 时不启动动画，allow
时由 Flutter 保持跟手并只提交一次 Pop。手势放行只对本次手势资格检查生效，同一帧的原生
`maybePop` 仍会单独检查 Guard；本地 `PopScope` / `Form` 仍可拒绝手势。自定义转场、Modal 和无法精确关联
Route 的场景继续 fail closed。

原生 AppBar/语义返回、iOS 手势和预测返回按实际 Route 的 Host、Outlet、backend identity
评估 Guard，不依赖另一侧面板的焦点或全局 active Host。自定义 Backend 可实现 Host-only
`CCNavigationScopedPopGuardBinding`；旧的一参数 Guard binding 仍兼容。

### Android 预测返回（可选自动桥）

Host 使用 `CCManagedRouterApp(enablePredictiveBack: true)` 或
`CCManagedRouterBackend(enablePredictiveBack: true)` 开启观察；默认关闭，不改变 Flutter
原有 Route 类型与预测动画。Android Host 还需在有效 `<application>` 设置
`android:enableOnBackInvokedCallback="true"`。

默认 Android Material 页面自动接线，Flutter 唯一驱动动画与 Pop。Host-only
`CCPredictiveBackCoordinator` 按精确 Entry/Outlet 协调阶段，Feature 不导入或手动转发。
取消不结束结果或 Scope，重复终态、导航打断、覆盖弹窗、Theme 切换及已退役手势均有回归。
手势被本地门禁拒绝时不会自动弹业务确认框。自建 Route 可通过
`CCFlutterRouteFactory` 的 `predictiveBackHandler` 显式接入，不能重复接线。

支持 Flutter 的 `PredictiveBackPageTransitionsBuilder` 和
`PredictiveBackFullscreenPageTransitionsBuilder`。Android Guard、Modal、LocalHistory、
自定义转场及非预测 Theme 保留相应 fallback。iOS 默认不透明页面在 Guard 允许时使用
Flutter 跟手返回；取消与提交不得重复移除页面。

`adapter.predictiveBackFallbacks` 最多保留 100 条 reason、Host、Outlet、timestamp，
不含 URI、参数、Context 或结果，关闭后为空。通用导航诊断使用
`CCRouter.recentBackendNavigationEvents`，不再提供旧 Adapter 的 `lifecycleEvents`。
Adapter 销毁释放观察者、Timer、Routes、listener 和 backend callback。

从 Demo 执行 `fvm flutter run -t lib/main_predictive_back.dart`；Managed 别名
`main_managed_predictive_back.dart` 仍可用。Android/iOS 手势需要在目标设备单独验收，
不能以 Widget 或 macOS 测试替代。详见 [预测返回说明](docs/CCRouter-predictive-back.md)。

## Aspect、Trace、Telemetry 与生命周期

Host 诊断容量按容器分别计算：`traceCapacity` 默认 1000，分别约束 Trace 和订阅者错误；
`navigationDiagnosticCapacity` 默认 1000，分别约束七份导航历史及已移除 Backend Entry 的保留，
不是所有历史共用的 1000 条总预算。设为 0 关闭对应历史，但不会关闭 live listener、活动路由、
去重或运行队列。该值还关联最小 64 的观察队列和去重窗口；Sink 未单独配置 `queueCapacity` 时也沿用该容量，调整前应验证突发负载。
导航历史统一读取脱敏 Runtime 快照，不能保留 Route、Widget、Context、参数或业务结果。
`CCRouter.diagnosticSnapshot` 提供 Runtime identity、revision、七类事件历史的
retained/capacity/omitted 和独立 Sink 投递计数，不复制历史内容。revision 是变更提示，
Sink 完成计数可独立变化；历史 omitted 表示容量关闭或轮转造成的未保留，与外部采样及丢弃无关。
该列表不包含订阅者错误和已移除 Backend ledger 等其他存储；空历史不能证明从未发生失败。
Failure Context 增加具体 Host/Outlet：目标未解析时 Host 保留调用入口归属，未知 Outlet 为 null。
Sink 同步提供 `failureReason`、`failureAttempt`、`recoveryDepth`；正常导航取消以 warning 记录，
最终 status 为 `cancelled`，生命周期 phase 仍为 `failed`。`recovered` 仅表示已选择恢复，
不保证后续恢复成功。任意业务取消 code 不会导出。
Host 如需同步原生 Route 回调，可配置 `additionalObservers`，但不应保存回调对象。

`CCNavigationAspect` 只观察导航阶段，不做决策。它适合 PV/UV 与来源归因、route found/arrival/completion/failure 观察、耗时、跨 Host/Outlet 链路追踪和脱敏日志。Aspect 回调异常会被隔离；回调中不得同步重入导航。请求参数、完整 URI、Extra、Token 和业务返回对象不会进入默认诊断记录。

导航 Lifecycle、Entry、Visibility、Failure、Backend 和 Capability 的 Listener remover
可重复调用，只取消原订阅及其未开始的投递。取消后重新订阅同一函数，不会收到旧队列
事件，也不会被旧 remover 删除；同时重复 add 同一函数仍去重，任一对应 remover 可取消它。

Runtime 还可以把 Command、Event、Service、InitTask、导航失败和后端降级统一投递到 Host 注入的 `CCDiagnosticSink`：

```dart
// 此示例假定 logger.write 是同步写入；异步 Logger 必须返回实际写入 Future。
final class AppDiagnosticSink implements CCDiagnosticSink {
  const AppDiagnosticSink(this.logger);

  final AppLogger logger;

  @override
  void record(CCDiagnosticEvent event) {
    logger.write(
      category: event.category.name,
      level: event.level.name,
      operation: event.operation,
      status: event.status,
      traceId: event.traceId,
      target: event.target,
    );
  }
}

CCRouterHost.initialize(
  hostAssembly: ccrouterGeneratedHostAssembly,
  diagnostics: CCDiagnosticsConfig(
    sink: AppDiagnosticSink(appLogger),
    policies: const [
      CCDiagnosticCategoryPolicy(
        category: CCDiagnosticCategory.navigation,
        minimumLevel: CCDiagnosticLevel.info,
      ),
      CCDiagnosticCategoryPolicy(
        category: CCDiagnosticCategory.event,
        sampleRate: .25,
      ),
    ],
  ),
);
```

Sink 每个 Runtime 最多有 **1 个未完成的 `record` Future**，存活事件按 FIFO 顺序启动；
`record` 返回的 Future 必须代表实际写入完成。等待队列可通过
`CCDiagnosticsConfig(queueCapacity: 128, sink: ...)` 独立设置正整数容量；省略时保留
`max(64, navigationDiagnosticCapacity)` 的兼容行为。队列满时丢最旧等待事件（包括错误级别），
不阻塞业务。可读取 `CCRouter.diagnosticDeliverySnapshot` 的等待数、在途数、峰值、
成功/失败/丢弃数进行容量与采样调优；这些计数不包含 Sink 自己启动的后台缓存。

投递及完成回调使用 Runtime 创建时的 Host Zone，保留 Host 日志上下文，不继承后续调用的
invocation Zone。每批预算为启动时的等待数量，异步完成也沿用剩余预算；重入产生的新诊断
在预算耗尽后通过 Timer 继续，让出事件循环，不为同批每条事件增加 Timer。

Runtime 关闭时，若写入槽空闲会尝试最后一次投递，保留同步 Sink 的关闭日志；遇到首个未完成的
Future 就停止并清空余量，不等待或取消写入，也不关闭 Host 所有的 Sink。
Runtime 构造失败、未返回可供 dispose 的实例时，私有投递器会在下一轮事件循环执行同样的
尽力投递和清理：同步失败日志仍可交付，异步写入未完成时余量会丢弃，原始构造异常立即抛出。
Host 创建 Runtime 后的初始化失败会自动触发回滚，重试与跨 Zone 等待规则见
[Runtime 生命周期](#runtime-生命周期)。失败诊断受容量与尽力投递规则约束，不保证全部送达。
永不完成的 Future 会占住这个 Runtime 的唯一槽位；框架不会超时后继续启动不可取消的工作。
Host 负责网络取消、Sink 自有队列限制和最终 flush，尤其是复用同一 Sink 或反复重建 Runtime 时。
异步投递仍在当前 isolate，Sink 应避免耗时同步计算。
实现边界与验证数据见 [Sink 背压修复](docs/validation/diagnostic-sink-backpressure-20261019.md)。

Sink 是异步、有界、观察型边界：Sink 抛错、缓慢或关闭都不会改变业务结果；高负载下允许丢弃非关键诊断，但 Runtime 的有限 Trace 历史仍独立保留。类别策略只控制外部 Sink，不会关闭 Runtime 的错误与生命周期状态。应用可以把 `CCDiagnosticEvent` 映射到现有 Logger、Sentry、Crashlytics 或 OpenTelemetry，但必须继续遵守脱敏边界：不要自行追加完整 URI、参数、Extra、Token、Widget、Navigator、异常原文或业务返回对象。

组件装配和 Runtime 启动同样通过 `initialization` category 投递：`componentGraph`
记录清单校验与依赖拓扑结果，`componentRegistration` 按实际依赖顺序记录每个 Registrar，
`runtimeInitialize` 记录 Runtime 配置校验与 Adapter/Backend 启动。每个 operation 都会产生
`started` 以及 `succeeded` 或 `failed` 状态；失败只携带稳定 component ID、
`failureStage` 和 `errorType`，不携带异常原文。需要观察完整开始阶段时，将
`defaultMinimumLevel` 或对应 category policy 设为 `CCDiagnosticLevel.debug`。

需要排查一次跨组件调用时，可用 `CCRouter.traceBundle(traceId)` 按稳定 `traceId` 聚合有限的 `CCTraceRecord`。它可能因有界容量而不完整，不能作为业务审计、事件总线或请求回放数据源。

页面需要当前 Route 与 App 前后台回调时，可以选择 Mixin：

```dart
final class DetailState extends State<DetailPage>
    with CCPageLifecycleMixin<DetailPage> {
  @override
  void onPageShow() {}

  @override
  void onPageHide() {}

  @override
  void onForeground() {}

  @override
  void onBackground() {}
}
```

或组合式 Listener：

```dart
CCPageLifecycleListener(
  onPageShow: () {},
  onPageHide: () {},
  child: const DetailBody(),
)
```

`PageShow/PageHide` 表示 PageRoute 是否为其 active Outlet 的当前主 Route，不代表物理像素是否仍可见。Widget 创建与销毁仍使用 Flutter `initState/dispose`。资源所有权不要交给曝光回调；页面实例资源应使用 Route Service。

弹窗覆盖受观察的 Managed 页面或原生 `PageRoute` 时触发 `onPageHide`，关闭弹窗后触发 `onPageShow`。生命周期订阅本身不会在这两个时点安排 Mixin 或 Listener 重建。业务主动订阅的 Flutter 依赖照常更新。

`CCRouter.navigatorOf(context)`、带 `context:` 的导航操作和 `resolveOutlet` 只读取调用位置的 Host。需要随 Host 替换更新的布局可使用 `CCRouterApp.of(context)` 或 `maybeOf(context)`。通过 `CCFlutterRouteFactory` 创建弹窗时，框架读取当前遮罩文案和色值，调用页面不会因此订阅主题、亮度或语言变化。
自定义 Host 使用 Flutter `GlobalKey` 将 `bindRouteEntry` 包裹的同一子树移入弹窗或移回页面时，子树保留原有 State，并随实际所在路由重新绑定生命周期订阅。

Managed 普通 `push` / `pop` 时，只有栈结构变化的 Navigator 更新 Pages。仍在栈内的 Entry 复用原有 Page 和正文，根 Navigator 和 Shell 互相覆盖时也适用。新入栈或 `replace` 创建的 Entry 会执行目标 builder，即使路由相同。

单独调用 `updateVisibleOutlets` 仍会更新可见性和返回目标判定，显隐回调照常触发。框架不会因此重建各个 Navigator。Shell 会在选中分支变化或分支从空变为非空、从非空变为空时更新布局。

同一帧内切换分支又切回，或打开临时页面再激活原页面时，框架会复用最终输入未变的 Shell 布局和 Navigator，各次激活和地址变化仍正常通知。预测返回取消后再开关根弹窗，或通过 Pop、根级 `go`、`reset` 移除整个 Shell 时，框架会保留未变化的分支 Navigator，避免连带重建其中的原生页面。

Host 使用 `CCFlutterRouteFactory` 接入预测返回时，创建 Route 不会让调用方订阅 Theme，查询手势资格也不会让自建 Navigator 订阅父 Route 状态。Host 和页面主动订阅的 Flutter 依赖照常更新。

外部弹窗关闭的同一帧，如果在同一 Navigator 执行 `push`，框架会额外刷新刚露出的 Managed 页面，保留更深的页面和其他分支。根弹窗露出 Shell 时不会逐个刷新子 Outlet。Host 重新传入 `CCManagedOutlet` 实例会刷新该 Outlet 的目标 builder 和 `baseBuilder`，即使与导航发生在同一帧。

需要刷新数据时，在正文中订阅变化，例如使用 `ValueListenableBuilder`。不要依赖进退栈让目标 builder 重新读取闭包变量。订阅 `Theme.of` 或 `ModalRoute.isCurrentOf` 的 Widget 仍会随依赖变化重建。

Flutter 通过 `didPop`、`didRemove` 或 `didReplace` 确认退出后，Adapter 同步移除对应 Entry，后续 `close` 或 `replace` 不会覆盖本次退出的结果。返回值由 `Route.popped` 异步交付。正文与 Route Scope
保留到 Flutter 退场结束，支持动画期间的 Widget 重建。精确 `close` 和 foreign Popup 下的
空锚点及时关闭业务 Scope；空锚点不保留业务正文，最后一个 Popup 经 Pop、remove 或 replace
离开后回收。Host shutdown 会取消退场等待并关闭 Scope，不等待下一帧。
如果目标下方已有原生页面，精确 `close` 后会直接露出该页面。上方仍有弹窗时，关闭弹窗后再露出原生页面。
原生 Navigator 已移除或替换的空锚点不会在后续进退栈时重建。
自定义 Backend 可通过 Host-only `CCNavigationRouteExitBinding` 接入渲染结束通知；
业务页面不直接使用这些 SPI，也不应在退场期间启动新的业务工作。

自适应布局卸载 Navigator 与关闭逻辑 Entry 是不同操作：卸载清理该渲染实例的 Route、
Guard、foreign Popup 记录及 PageLifecycle top，保留 Managed identity、待返回结果和 Route
Service；重挂载重新投影栈。Widget State 随 Flutter 生命周期结束，已销毁的 foreign 弹窗
不会恢复。复用 RouterConfig 重挂载不会重放已处理的初始 Go。焦点 Outlet 被隐藏后，无 Context
的 Back 可落到唯一可见且已挂载的 Outlet；多侧同时可用时仍由 Host 明确选择，根弹层优先。

## Host、Shell 与 Outlet

`CCNavigationHost` 是框架对一个独立 Flutter navigation tree / Flutter View 的映射，不等同于平台 Window：

- 手机横竖屏、桌面窗口缩放：通常仍是同一个 Host，只更新 metrics。
- 折叠屏展开或折痕变化：通常仍是一个 Host，调整布局和 Outlet。
- 大屏左列表右详情：一个 Host，两个 Outlet。
- Bottom Tab、`ShellRoute`、`StatefulShellRoute`：一个 Host，多个 Shell/Outlet。
- Dialog、BottomSheet、Popup：属于当前 Host 的 Route 或 Overlay，不是新 Window。

真实 macOS/Windows/iPadOS 多窗口可以映射为多个 Host；当前提供
`CCManagedMultiHostBackend` 聚合、底层隔离和接入能力，
但不宣称已经完成所有平台多窗口生命周期集成。

Shell 与 nested route 是 Host 拓扑，生成器不会猜测。Managed Backend 使用
`CCManagedShellBinding` 和 `CCManagedOutlet` 显式装配，由
Runtime 保存 Host/Outlet 分区 Stack，业务页面仍只使用 `CCRouter.navigator`。

Managed 的 `go`、`reset`、`open` 的 Go 模式以及启动/浏览器地址重建会按 `parentRouteId`
构建完整父链。Runtime 用子路由的 Path/Query 经过父路由自身 Codec 重建参数，按祖先到目标
执行拦截策略，再一次性提交；父参数缺失、必须依赖 Extra 或策略取消时，原栈不变。
父页具有独立 Entry identity 和 Route Scope，没有调用方等待它的 Pop 结果。普通 push/replace
保留原栈，不自动补入祖先。外部入口仍只开放显式允许 Deep Link 的目标，结构父页不是额外
开放的外部入口，但其拦截器和 Entry 保留原始外部 origin。自定义 Backend 通过 Host-only
`CCNavigationParentStackAdapter` 选择接受此计划。

Shell 会保留仍有 Managed Entry 或原生 Route 的 Outlet。用 `pushReplacement`、
`pushAndRemoveUntil` 或 `removeRouteBelow` 移除最后一个 Managed 页面后，原生页面仍能显示。
退出原 Shell 后，框架会释放子 Navigator。直接业务导航与 Tab 激活使用同一可见性投影；保留分支切回时 URL 跟随
选中的分支，独立 pane 的指针焦点仅改变默认 Back 目标。普通 Flutter Dialog/BottomSheet
以 foreign identity 观察，返回先处理真正的顶部 Route，不让底下页面的 PopGuard 拦截弹窗；
foreign Route 不创建 Managed Scope，也不把 Flutter Route 或业务参数留在诊断历史中。

Managed 跨不同 Shell 的 push 保留原 Shell 的分支栈与 Widget State；子 Outlet 无可弹出页面时，
返回可退出当前 Shell 并揭示原 Shell 或调用首页。Root Context 的返回也解析到当前 Shell 的
选中 Outlet，先检查真正目标的 PopGuard。每个 Shell ID 对应一个保留容器，重复进入同一
Shell 使用其已有分区栈，不创建第二套相同 Outlet Navigator。
只有选中分支可以在退到栈底后继续退出 Shell。指定未选中分支的 Context 时，`canPop`、`pop` 和
`maybePop` 只处理该分支自己的栈。根 Navigator 上的覆盖弹窗仍优先处理。
LocalHistory 消费返回时，回执的 `removedEntryOwner` 为 `none`。如果这段历史在等待期间消失，
冒泡退出 Shell 前仍会检查当前页面的 Guard。
Shell 返回等待期间，如果选中分支或子栈顶改变、出现弹窗或页内返回记录，旧请求会结束，
`maybePopOutcome` 返回 `handled: true` 和 `removedEntryOwner: none`。用户再次返回时会按新目标检查。
若其他操作先移除 Shell，选中页面收到该操作实际交付的结果。
Shell 返回时，业务 Entry 和结果先结束，实际已渲染的分支内容与 Scope 保持到外层转场完成。
退出途中重新进入同一 Shell 会把 Outlet 渲染权交给新容器，旧容器停止投影，避免争用同一
Navigator Key；退出等待也会在 renderer 卸载或 shutdown 时释放。
同一 Host 的各 Shell 必须独占各自的命名 Outlet，且不能使用保留的 `root`；不合法的配置
在 Managed Adapter 初始化时拒绝，避免挂载后出现重复 Navigator Key 或返回目标递归。

独立自适应 pane 可用 Host-only `CCManagedOutlet(baseBuilder: ...)` 承载本地列表或详情作为
底层 surface；该 surface 不创建 Managed Entry、结果通道或 Route Scope。从其 Context
push 的页面仍由同一个 Outlet 的 Managed Stack 渲染，pop 后回到本地 surface。不要为同一
Outlet 再创建手写 Navigator；需要 Route Service 的页面应注册为 Managed Route。

当前能力与 Demo 入口、自动化和 macOS 实窗结果的逐项对应见
[2026-10-22 全量能力审查](docs/validation/managed_full_review_20261022.md)；后续修复、
最新源码回归与真实平台记录统一从[验证索引](docs/validation/README.md)查阅。
2026-10-24 源码回归包含 Flutter 1537 项、Dart 55 项与 Generator API 隔离专项 4 项通过，
不表示重跑 Generator 全量、独立 Analyzer Plugin、真机手势或长期性能/heap 验收。
历史平台结论只适用于各报告注明的源码与环境，不将测试通过等同于所有平台全面更优。

## Service

Service 表达可重复调用、可能持有状态或资源的长期能力。选择最窄 Scope：

| Scope | 创建与销毁 | 适合场景 |
| --- | --- | --- |
| `app` | 首次解析到 Runtime shutdown | 配置、网络门面、全局缓存 |
| `session` | 登录 Session 内首次解析到 logout/account switch | 用户资料、账号缓存、鉴权能力 |
| `route` | 某个 Managed RouteEntry 内首次解析到 Entry 永久移除 | 页面 Controller、草稿、页面订阅 |

自定义 factory 成功返回 `CCDisposable` 后，框架负责接管或回收。若所属 Scope 在构造期间
被同步重入关闭，解析抛 `CCScopeClosedError`，关闭过程仍等待返回资源的有界销毁，并按
依赖的逆序清理；清理异常不跳过其它资源。认证生命周期应在 factory 外管理，被销毁
对象不能反过来等待拥有它的关闭流程，以免自等待。

同步 `service`、`serviceOrNull` 和 `services` 同样检查当前 Invocation 的取消/deadline
及 Service 构造 Owner 的生命周期，缓存命中和 Key 查找也不例外。旧 Session 的方法或
initializer 在账号切换后恢复，不能重新解析新账号的资源；独立的新调用仍正常工作。
方法成功返回后遗留的异步回调仍继承原调用链的 Scope 生命周期，包括经 App Service
嵌套的调用。原 Session/Route Scope 关闭后，即使目标仍可用，这些回调发起的 Service
解析、代理调用、Command 和 Event 也以 `CCInvocationCancelledError` 拒绝；
在原 Scope 活跃时仍正常工作。
这不撤销业务已持有的对象，也不会强制停止已进入的 Dart 代码。共享 singleton initializer
使用自己的 Scope 生命周期，首个等待者取消/超时不会禁止它继续解析合法依赖。
App Service factory 和 singleton initializer 使用其实际所属 Scope；`newInstance`
initializer 同时保留调用链生命周期。若同步 factory 内重入 Runtime shutdown，根级
同步解析同样拒绝交付，成功构造的 disposable 仍由原 Scope 清理一次。

初始化所属的实际 Scope 关闭时，readiness 立即终结；已进入的等待调用统一以
`CCInvocationCancelledError` 结束，包括不同 error Zone 的等待者。即使业务 initializer
或 Event Subscriber 返回的 Future 一直不完成，框架也会释放已结束的 Runtime／Route
等待上下文，并消费其迟到错误，不重复记录终态。业务闭包直接捕获的对象、已进入的
副作用及第三方资源仍由业务负责取消和释放；单个等待者取消不终结共享 singleton 初始化。
共享初始化仍运行时，单个等待者的取消、超时或原 Session/Route 关闭也会注销其内部等待，
释放框架所保留的调用者 Zone，不必等共享任务完成。其他活跃及后加入的调用者仍共享原结果。

零参数同步构造的简单 Service 使用注解，由生成器自动注册：

```dart
@CCService(
  id: 'order.repository',
  scope: CCServiceScope.session,
)
final class OrderRepository {
  OrderRepository();
}
```

跨组件 Service 在 Pure Dart contracts Package 声明接口和 Owner：

```dart
const orderComponentId = CCComponentId('order_component');

@CCServiceContract(
  componentId: orderComponentId,
  id: 'order.summary',
  version: '0.1.0',
  description: 'Formats one order identity for cross-component display.',
)
abstract interface class OrderSummaryService {
  String summaryFor(int orderId);
}
```

contracts barrel 只导出接口。实现类直接实现唯一 Contract，生成器会自动绑定稳定 ID：

```dart
@CCService()
final class OrderSummaryServiceImpl implements OrderSummaryService {
  const OrderSummaryServiceImpl();

  @override
  String summaryFor(int orderId) => 'Order #$orderId';
}
```

消费组件显式声明它实际调用的跨组件 Contract：

```dart
const paymentComponent = CCComponent(
  id: paymentComponentId,
  version: '1.0.0',
  dependencies: [orderComponentId],
  serviceDependencies: [
    CCServiceDependency<OrderSummaryService>(),
  ],
);
```

若遗漏 `orderComponentId`，可选 Analyzer Plugin 会在编辑期依据已生成 Package metadata
报告 `ccrouter_component_owner_dependency_missing`。只有当前公共 barrel 已导出准确 Owner 常量，
且 `dependencies` 缺失或是无 spread/条件元素的直接 List 时，IDE 才提供安全 Quick Fix；同一
组件的全部缺失 Owner 都可唯一证明时可一次补齐，否则只修当前 Owner。最终正确性仍由
Generator/Workspace Validator 校验。

重新生成后，通过组件专属 Client 调用；不要手写 Token、method ID、caller ID 或 Proxy：

```dart
final summary = DemoPaymentServices.orderSummary.summaryFor(orderId);
final loaded = await DemoPaymentServices.orderSummary.loadSummary(orderId);
```

生成 Proxy 不持有 Service，每次方法调用都解析当前 Scope。同步方法保持同步且不会启动 async
initializer；`Future<T>` 方法会等待 readiness。`Stream<T>` 方法首次 listen 才等待 readiness
并调用实现。生成器支持普通实例方法、getter、同步/Future 返回值、直接返回非空 `Stream<T>`
的方法、方法级泛型和常用参数形态。泛型方法的类型参数、公共 Pure Dart bound、nullable
结果和显式类型实参会完整保留；Contract 类本身仍必须非泛型。setter/operator、Stream getter、可空/嵌套/自定义 Stream、
FutureOr、callback、Flutter 类型、Contract 继承和未从公共 barrel 暴露的 `src` 类型会在生成期
失败。生成器会避开业务参数和泛型名称，为内部回调和导入分配不冲突的名字；业务无需回避
`service` 等名称。组件内部 Service 仍直接使用 `CCRouter.service<T>()`，不需要声明或生成 Proxy。

Service Stream 每次方法调用返回一个 **single-subscription** 流，即使实现返回 broadcast 源也只
订阅一次；第二次 listen 抛 `StateError`，需要重新调用方法获取独立流。方法调用时验证依赖并固定
确切 Owner Scope、可证明的调用方 invocation 所有权及继承 deadline；延迟 listen 不会绑定新 Session。
首次 listen 前不创建 Service、不执行方法、不订阅上游，也不记录已完成 Trace。
Scope 以弱引用登记未订阅调用：丢弃流即可回收；原 Owner/consumer 关闭时释放其捕获的启动状态，
随后 listen 明确报取消，不保留已关闭 Runtime、Scope 或调用方 Zone。

```dart
final cancellation = CCCancellationToken();
final subscription = DemoPaymentServices.orderSummary
    .watchSummary(orderId, cancellation: cancellation)
    .listen(renderSummary, onError: reportError);
// 页面退出或请求换代时：
await subscription.cancel(); // 等待上游异步 cancel 完成
```

Stream Contract 可带至多一个 `CCCancellationToken` 参数（名称不限，可选/可空均可）。Proxy 将调用方
信号与 Runtime、Owner、继承的 consumer Scope 信号合并，把 **context token** 传给实现；实现不得依赖
与原 token 的对象同一性。UI 中没有隐式 consumer Scope 推断：页面需持有 subscription/token，在 dispose
或请求换代时取消；不要把 App Service 生命周期当作页面生命周期。

数据顺序、原始 error/stack、done、pause/resume、handler 更新、`asFuture` 和 `cancelOnError`
沿用 Dart Stream 语义。首次进入业务方法仍为异步；之后事件可以同步交付，包括 resume 钩子，
但消费回调不会彼此重叠。私有订阅拥有可清空的 FIFO，而不是把业务对象交给不可清理的
Controller/Transformer 队列；中断立即清除未交付的值、业务错误及其 Zone。pause 同时传给上游。
已经进入消费回调或 cancelOnError 交付流程的错误遵循 Dart 语义，不被后续 Scope 关闭撤销；
消费者再次显式 cancel 可以抑制仍在等待清理的错误交付。
显式 `subscription.cancel()` 沿用取消发起方的 error Zone，并注入原 invocation 身份；自动
Scope/token/deadline 取消在源 invocation Zone 执行。取消信号和源 cancel 使用同一个选定 Zone，
结果作为数据传给 Host 等待方。源实现仍须遵守 Dart 外部错误 Future 的原生 error Zone 约束，
不能把其他错误区的裸 Future 当作已经归一化的清理结果。
显式 cancel 的 Future 等待源清理并保留原始 error/stack；多次 cancel 在各调用方 Zone 加入同一结果。
清理失败独立发出 `serviceStreamCleanup` 生命周期错误诊断，仅含 errorType 和稳定 ID，不替换主取消/
源错误。即使 token 取消先结束、之后才关闭 Scope，清理失败也不会因 barrier 移除而静默消失。
调用方 token、Owner/继承的 consumer Scope 关闭或 Runtime shutdown 会立即屏蔽迟到/积压数据与错误，
通知实现取消，等源 cleanup 后发出 `CCInvocationCancelledError` 再 done；deadline 覆盖整个流存续期，
超时以 `CCInvocationTimeoutError` 结束。暂停不暂停 deadline，消费者需 resume 才收到终止通知。
取消 token 的同步 `cancel()` 只发出信号；需要等待 cleanup 时 await subscription.cancel 或 Scope 关闭。

Scope 关闭在销毁 Service 前等待每个活动流的 cancel，沿用 Scope disposal 的逐项超时与错误收集机制；
超时后继续 teardown，框架无法强制结束不合作的源；源自身的订阅/Zone 可能保留至 cancel 完成。不要在源 `onCancel` 内 await 自己所属 Scope 的关闭。
源清理完成即释放 Scope barrier 和 Provider 引用；自然交付结束或取消清理完成只记一次脱敏 Trace，
释放 timer 和取消监听。未交付的终态错误仍由消费者拥有，需 resume 或显式 cancel 才能交付或丢弃。
源必须在 listen 后取得资源，并在异步 onCancel 中完成释放；Service 实例仍由原 Provider Scope 拥有，
订阅取消不会销毁共享 Service。账号代次、HTTP、fallback、重试和业务快照内容由实现管理。

异步 Proxy 在 readiness 返回后、进入业务方法前重新检查取消、所属 Scope 和 deadline。
即使没有 initializer 或已完成初始化，调用方取消、Session 关闭或 Runtime shutdown 也不能
启动尚未进入的方法。已经进入的应用工作仍需协作取消，框架不会强制中断 Dart 代码；一个
调用方取消不会终止其他调用方共享的 singleton 初始化。
Route 与 Service Proxy 的集合默认值保留实际 List/Set/Map 类型及泛型参数，包括 `Object`
参数下的空集合和嵌套集合；默认值涉及的枚举和类型也必须能被生成库公开导入。
描述中的 `$`、引号和换行按普通文本保留；生成的 Host DevTools Catalog 不会将描述当作 Dart 插值。
依赖预检按实际 Library、import/export 与 show/hide 查找 Owner；同 Package 的未导入声明
不参与判断。条件导入、part 或不完整的外部命名空间交由 Builder 最终校验，不猜测 Owner。
Analyzer 的注解诊断和 Quick Fix 核对声明所属框架 Library；业务同名注解不会因名称相同被
识别为 CCRouter 注解。解析不完整且无法证明导入来源时，保守等待后续解析或生成校验。

Service、Command、Event、UI 的生成静态 Client 入口名统一拒绝 Dart 关键字和 Object 保留成员
`hashCode`、`runtimeType`、`toString`、`noSuchMethod`；显式 alias、Contract 默认名和类型推导
都适用。有效入口名按 ASCII 字母/数字的 lowerCamelCase 校验；此前未校验的 Owner
推导名如含 `_` 或 `$`，需要显式设置合规 alias，不会自动重命名类型或入口。
遇到保留名时修改 alias，Generator 会在声明处报错，外部 metadata 也执行同样校验。
Command 的 Owner Client 始终生成；类型推导名冲突时应设置 `CCCommandContract.alias`，
仅覆盖消费方 alias 不能修复 Owner 的方法名。
Route/Service/Command Contract 类型各自只能有一个对应注解；本地声明、导入的 Handler/实现及
消费组件依赖生成都会拒绝重复注解。可选 Analyzer 对直接列表中的 Service/Command
Dependency 字面量 alias 报 `ccrouter_alias_invalid`；UI 保留 `ccrouter_ui_alias_invalid`。
计算型 alias、非直接列表和无法证明构造器来源的表达式交由 Generator 最终校验。
每个 InitTask Handler 也只能有一个 `CCInitTask` 注解；重复的 Gate、failurePolicy 不会按顺序覆盖。
Service/Command/UI 的 Owner 诊断统一核对框架构造器身份，支持解析后的 prefix/typedef。
语义解析后的 Contract 注解缺失、重复、被同名业务注解替代，或 Owner 与 metadata 不符时暂缓诊断与
Quick Fix，等待重新生成。未解析且导入来源不明确时同样暂缓，完整校验仍由 Generator 完成。
可证明 Contract 的 Owner 就是当前组件时，不提供补依赖诊断或添加自身的 Quick Fix；
应移除该跨组件依赖；Service 使用内部 lookup，Command 使用 Owner Client，UI 直接组合内部 Widget。
Parser-only 的 `cc.CCComponent(...)` 与显式 `const` 写法共用构造器来源校验和 Quick Fix。
Provider、普通 Route/RouteImplementation、CommandHandler、EventSubscription 和
ComponentContribution 同样拒绝重复的同类注解，源码与 metadata 生成使用相同校验。
解析后的 Component ID 支持构造器 typedef、prefix 和 const 字符串参数；无法证明组件身份时
暂缓补依赖诊断和 Quick Fix。相邻字符串字面量按拼接后的实际 ID/alias 校验。
CLI 依赖预检也核对框架声明来源；业务同名符号、未知命名空间和自消费交由 Builder 最终校验。
Route/Route Contract 按实际值判断互斥：只有非空 `pattern` 与非空列表 `patterns` 同时生效才冲突；
`pattern: null` 和 `patterns: []` 属于默认/省略状态。InitTask 的 `contract`/`id` 也按非空值
恰好选一项；显式或可解析常量 `null` 不算已配置，无法证明的可空引用暂缓 IDE 冲突判断。
两项均空时仍报缺少身份，但不提供无法补全身份的删除 Quick Fix。非空 Contract 和 dependsOn
仍须引用顶层 const；源码生成与 metadata 均校验。可空 Component/InitTask Contract 常量值为
`null` 时表示不存在，不发布组件或任务声明。
超时检查核对 SDK `Duration` 身份；业务同名 holder 不会被当成 `Duration.zero`。Gate 的解析后
构造器 typedef 与 prefix 使用相同身份校验；不明确的 parser-only 绑定暂缓判断。

Contract 和 Component 的版本使用同一个 `CCSemVer` 解析规则，版本字符串不接受首尾空白，
例如应写 `'1.0.0'`，不能写 `' 1.0.0 '`。版本范围表达式仍允许外围和比较器之间的空白。

Route、Service、Command、Event、InitTask Contract 都有独立的 Contract SemVer。生成器会同时
写入不包含源码路径和实现类名的 `shapeFingerprint`，消费者 metadata 和 Host Bundle 会携带
精确的版本范围与指纹。Workspace、Host 组装和 Runtime 会使用稳定的兼容错误码拒绝缺失
Contract、Owner 不匹配、版本范围不满足、指纹漂移、重复实现和陈旧生成物；不会在运行时
下载、协商或静默降级旧 Contract。当前 `0.x` 阶段仍不承诺跨版本自动兼容；修改公共形状时
应显式升级版本，破坏性变更使用新的 Contract ID。
版本范围支持 exact、`*`、caret、tilde，以及单个或 whitespace 分隔的
`>=`/`>`/`<=`/`<` 比较器（包括 Tab/换行）；解析后的 SemVer prerelease 标识只读。
预发布标识只有纯十进制数字才按数值比较；`0x10`、`-0` 等属于非数字标识，不等于 `16`、`0`。
数字预发布标识按位数和字典序比较，不受机器整数位数限制；major/minor/patch 仍使用 Dart int。
caret/tilde 上界不通过整数自增构造，避免已接受的大版本值溢出。范围继续使用原有字面比较器
语义（包括下一 core 的 prerelease 边界），不额外引入 Pub/npm 的预发布过滤策略。
兼容错误按输入归因：Owner 的安装版本损坏只归到 Owner，合法消费者范围不会被追加“范围无效”。
若两侧输入都损坏则分别报告；合法但超出范围仍报 `versionOutOfRange`。
UI Host 对损坏的版本/范围统一抛出脱敏 `CCUIFragmentError('staleGeneratedOutput', id)`，
不会向调用方泄漏包含原始版本字符串的 `FormatException`；合法范围不匹配的错误码保持不变。
五类 Core ContractBundle 的最终门禁也核对已安装 descriptor 与消费者 requirement 的身份：
能力 ID 最长 128 字符，Owner 最长 128 字符且使用 lowercase component 规则。
即使两侧填写一致，空值、非法或超长身份仍报 `staleGeneratedOutput`；格式损坏的消费者
fingerprint 同样报生成物无效。合法但不同的 SHA-256 继续报 `fingerprintChanged`，
不会把损坏输入误当成真实公共形状变更。Host/Runtime 在启动前执行同一检查。
Host 合并 ContractBundle 时保留同一消费身份的所有不同范围约束；范围和 fingerprint 也纳入
完整 requirement 的去重条件。仅完整字段相同才去重，不按输入顺序选择一个范围，也不自动
计算或重写范围交集；合并快照的再校验结果应与原始约束一致。
CLI 输出 Package ContractBundle 时同样保留消费者 metadata 已有的范围和指纹快照；
只在旧 metadata 缺少字段时按既有规则补齐精确版本/指纹，不把已有范围重写为 Owner 当前版本。
InitTask 的依赖快照也遵守此规则；已有 Owner 与当前 Contract 不符时在 Workspace 提前报
`ownerMismatch`，不同范围不被按身份静默去重。源码 API 不新增 `versionRange` 参数。
IDE 的 Contract Owner 身份还包括定义它的 Library：同一 Package 中同名且同 Owner 的
Contract 不会互相覆盖；共享 named part 的不同 Library 也分别识别。Service/Command 的 part
metadata 保留原源码 `packageUri`/行列，并补充可选 `libraryUri`，catalog 往返不丢失该字段。
旧 metadata 仅缺该证据时可被一致的新记录补全；明确冲突、带 query/fragment 或非便携 URI
不会回退猜测，IDE 暂缓该 Owner 诊断/Quick Fix。旧 part metadata 需重新生成以补齐身份。
Parser-only Owner Quick Fix 必须证明导出命名空间完整且名字未被本地声明遮蔽；命名 extension
也参与阴影判断。可能暴露目标符号的条件 import/export、缺失、无法解析或含 `part` 的
命名空间会暂缓编辑，不能当成“另一个来源不存在”；隐藏目标符号的条件分支不影响已有正例。
Parser-only Contract 匹配同样遵守 `show/hide`、本地遮蔽和条件导入；metadata 带 Library
身份时，还必须沿真实 import/export 证明定义来源，不能按同 Package 的同名类型猜测 Owner。
URI 解码错误、NUL、query/fragment、非规范 `package:/...` 或越界位置不会使 IDE 扫描/诊断桥
抛异常或发布错误路径；合法编码文件名中的 `#`、字面 `%` 等仍按真实文件名定位。
CLI 预检遇到无效 import/export URI 会交给 Builder 报源错误，暂缓并不表示输入合法。
Catalog 的源码、实现和生成物位置在读取时统一校验便携 Package URI；非法记录报格式错误。
旧 metadata 的原始文件路径会按 URI 路径编码一次。UI 诊断也拒绝非法位置；CLI 内部 API
检查识别百分号与 Dart 字符串转义后的 generated 目录名。
源码 import/export 按 Dart 的目标文件语义检查，包括有效的 `file:`、query、编码分隔符等
写法；导入目标的符号链接也参与路径判定，CLI 不再按目录名原文筛选源码。IDE 复用当前
SDK 的 URI 映射核对 Package 别名，不为路径检查额外请求完整类型分析；条件分支分别映射。
metadata 中的源码位置继续要求便携 Package URI。

UI Contract 的能力 ID 和 Owner ID 在 Generator、Workspace 与 Host 都限制为 128 字符；
Owner 使用 lowercase component 规则，能力 ID 保留既有大小写 segment 规则。
Workspace 对 Contract、Renderer、Requirement 的字段类型、版本和 SHA-256 fingerprint 分别校验，
即使三份 metadata 内容一致也不接受损坏字段。package-local 阶段同样检查 requirement 范围，
非法范围只报来源错误，不追加 Host 比较阶段的重复故障。

生成的 Host Assembly 暴露只读 `contractBundle`。标准启动代码将它和组件 Manifest 一起交给
`CCRouterHost.initialize`，因此业务不需要手写版本字符串：

```dart
CCRouterHost.initialize(
  hostAssembly: ccrouterGeneratedHostAssembly,
);
```

生成器会先校验 Service Owner、Consumer 和 Package exposure；Runtime 还会根据本次实际安装的
Manifest 依赖图再次验证生成 Proxy 携带的 caller identity。旧生成物、手工调用 generated bridge、
缺失组件或未声明 required dependency 会抛出 `CCResolutionError`，不会以伪造归属进入 Trace。

需要构造参数、依赖注入、自定义 Factory 或 async initializer 时，使用
`@CCComponentContribution` 显式注册，不把复杂生命周期隐藏在注解里：

```dart
@CCComponentContribution(id: 'order.services')
void registerOrderServices(CCRegistry registry) {
  registry.registerService<OrderRepository>(
    CCServiceProvider(
      scope: CCServiceScope.session,
      factory: (_) => OrderRepositoryImpl(database),
      initializer: (service, context) => service.open(context.cancellation),
    ),
  );
}
```

复杂的跨组件 Provider 仍需稳定 Contract ID。此时只在实现组件专用的 owner barrel 中
导出生成 Token，并在 `CCServiceProvider(contractToken: ...)` 中使用；业务 contracts barrel 和
消费方不得导出、传递或构造 Token。简单 `@CCService` 不需要这一步。

解析：

```dart
final repository = CCRouter.service<OrderRepository>();
final optional = CCRouter.serviceOrNull<OptionalCapability>();
final readyService = await CCRouter.serviceAsync<RemoteConfigService>();
final controller = CCRouter.routeService<OrderDraftController>(context);
```

- 默认 `singleton` 是每个 Scope 一个懒实例。
- `newInstance` 每次解析创建新实例，但需要销毁的实例仍由 Scope 统一拥有；不要用它模拟手工 dispose 的临时对象。
- `initializer` 只用于实例无法在同步构造后立即工作的异步 readiness；调用方必须使用 `serviceAsync`。
- 同一 Singleton 的并发调用共享初始化；跨独立调用根的 A→B→A 等等待环也会报
  `CCCircularServiceDependencyError`。调用者超时/取消会撤销自己的等待关系，不破坏共享初始化；
  初始化本身失败在当前 Scope 内保持失败，不隐式重试。
  不同 error Zone 的等待者同样收到共享 readiness 的同一失败对象与堆栈，
  既有 `CCServiceInitializationError` 包装规则不变，取消单个等待不重启初始化。
- `CCServiceKey<T>` 按精确泛型类型和名称判等，协变可赋值不代表 Key 相等。
- 多实现使用 `CCServiceKey<T>`；跨组件调用使用生成 Client。统一名称配置在
  `CCServiceContract.alias`，单个消费者或 Key 的覆盖配置在 `CCServiceDependency.alias`；组件内部
  解析仍使用 `CCRouter.service<T>()`。
- 实现 `CCDisposable` 的实例由 Scope 按逆构造顺序自动销毁，业务不得自行 dispose。
- `serviceOrNull` 只把“未注册”转换为 null，不吞掉创建策略、Scope 或初始化错误。

Session 由认证流程显式管理：

```dart
CCRouter.openSession(accountId: account.id);
await CCRouter.closeSession();
```

App 后台、页面切换和普通 Pop 都不会关闭 Session。退出登录、Token 失效、账号切换或强制下线才关闭。

## Command

Command 表达“由唯一 Owner 执行的一次性动作”，可返回强类型结果，也可使用 `void`。组件内 Contract 可省略 Owner，由 Package 的唯一 `CCComponent` 推导：

```dart
@CCCommandContract(
  id: 'order.submit',
  alias: 'submit',
  description: '提交订单并返回支付单号。',
)
final class SubmitOrderCommand implements CCCommand<String> {
  const SubmitOrderCommand(this.orderId);
  final int orderId;
}

@CCCommandHandler()
Future<String> handleSubmitOrder(
  SubmitOrderCommand command,
  CCInvocationContext context,
) async {
  if (context.cancellation.isCancelled) {
    throw const CCInvocationCancelledError();
  }
  return 'receipt:${command.orderId}';
}

final receipt = await OrderCommands.submitOrder(
  const SubmitOrderCommand(42),
  timeout: const Duration(seconds: 10),
);
```

跨组件 Command 在 contracts Package 中显式填写 `componentId`，消费组件把 Owner 放入 `dependencies`，并在 `commandDependencies` 中只声明实际调用的 Contract。生成器会产生消费组件专属 Client，业务不传 `commandId` 或 caller identity。复杂、迁移期或未注解的内部 Command 仍可通过 `CCComponentContribution` 手写注册并使用 `CCRouter.command`；已注解 Command 应统一走生成 Client。

Runtime 会再次确认生成 Client 的 caller 已安装、Command ID 与已注册 Handler 一致，并且 caller
对 Handler Owner 声明了 required dependency；校验失败会在 Handler 执行前抛出
`CCResolutionError`，且不会记录伪造的组件调用归属。

适合创建订单、提交支付、刷新远端数据等一对一操作。状态读取或多次方法调用使用 Service；“已经发生”的广播使用 Event。取消是协作式的，框架可以结束等待并发出 cancellation，但不能强制停止同步 Dart 代码或回滚已发生的副作用。

Runtime 超时仍向调用方返回原始 `CCInvocationTimeoutError`；取消监听器抛出的清理异常
只进入脱敏诊断，不替换超时结果。显式调用 `CCCancellationToken.cancel()` 仍会在通知
所有监听器后抛出首个异常，Owner 必须保证后续清理继续执行。

## Event

Event 表达已经发生的事实，Publisher 不依赖订阅者结果。组件内 Event 可以省略
`componentId`，由 Package 的唯一 `CCComponent` 推导 Owner：

```dart
@CCEventContract(
  id: 'order.paid',
  description: '订单支付已经完成。',
)
final class OrderPaidEvent implements CCEvent {
  const OrderPaidEvent(this.orderId);
  final String orderId;
}

@CCEventSubscription(id: 'analytics.order-paid')
Future<void> trackOrderPaid(
  OrderPaidEvent event,
  CCInvocationContext context,
) => analytics.track(event.orderId);

await OrderEvents.publishOrderPaid(
  const OrderPaidEvent('42'),
  timeout: const Duration(seconds: 3),
);
```

每个 Event 类型只允许一个 `CCEventContract` 注解。`alias` 可显式指定完整的 Owner Publication Client 方法名，例如
`alias: 'publishPaid'` 对应 `OrderEvents.publishPaid(...)`，不会再自动追加 `publish`。
省略时保留既有 `publish<TypeWithoutEvent>` 命名；两个 Event 推导撞名时可为其中一个设置
alias。alias 必须是非关键字、非 Object 保留成员的公开 lowerCamelCase 名称。更改 alias
会改变生成 API 和 Contract 指纹，应评审 Contract 版本并重生成 Owner/Subscriber/Host；
Event ID、发布权限、Subscriber ID 和 payload 均不因此改变。

同一 Event 可以没有 Subscriber 或有多个 Subscriber。订阅按稳定 ID 确定启动顺序，单个 Subscriber 失败不会阻止其他 Subscriber；调用 Future 在本次分发完成后结束。同一组件只有一个对应 Subscriber 时可省略 `CCEventSubscription.id`，生成器使用 `<subscriberComponentId>.<eventId>`；存在多个时必须全部显式设置。跨组件 Contract 显式填写 `componentId`，订阅组件把 Owner 放入 required 或 optional dependencies。生成器只为 Owner 生成 Publication Client，不增加 `eventDependencies` 或任意发布权。

发布的整体 deadline 到期时，Future 以 `CCInvocationTimeoutError` 结束，并向 Subscriber
传播协作取消；共享 deadline 的超时不会计入 Subscriber 失败诊断。Subscriber 内部更短的
子调用超时仍按单个 Subscriber 失败隔离。timeout 不提供微秒级定时精度保证。

Runtime 会确认生成 Publication Client 声明的 Publisher 已安装，并逐一复核 Subscriber 对
Publisher Owner 的 required/optional dependency。缺失 Publisher、Event ID 不一致或 Subscriber
依赖缺失会在分发前以 `CCResolutionError` 失败；无 Subscriber 的合法 Event 仍是成功 no-op。

`CCEventSubscriberId<E>`、`CCEventSubscriber<E>` 和旧的 `registerEvent` 仅用于未注解迁移能力、底层注册和测试。已注解 Event 必须使用生成 Owner Client，不能调用裸 `CCRouter.event` 绕过稳定 Event ID 与 publisher identity。Subscriber 在 Runtime 生命周期内静态注册，不提供页面级动态 subscribe/unsubscribe、Sticky、历史重放或持久化；页面内状态同步继续使用状态管理或 Route Service。

## InitTask

InitTask 是 Runtime 生命周期内只执行一次的启动任务 DAG，适合 SDK 初始化、基础配置加载和具有明确依赖关系的启动工作：

```dart
const foundationInitTask = CCInitTaskContract(
  id: 'foundation.initialize',
  description: '准备 Analytics 依赖的基础设施。',
);

@CCInitTask(
  contract: foundationInitTask,
  gate: CCInitTaskGate.appStarted,
  failurePolicy: CCInitTaskFailurePolicy.required,
  timeout: Duration(seconds: 3),
)
Future<void> initializeFoundation() async {}

@CCInitTask(
  id: 'analytics.initialize',
  dependsOn: [foundationInitTask],
  gate: CCInitTaskGate.privacyGranted,
  failurePolicy: CCInitTaskFailurePolicy.optional,
  timeout: Duration(seconds: 3),
)
Future<void> initializeAnalytics(CCInvocationContext context) =>
    analytics.initialize(context.cancellation);
```

生成器自动把 Handler 注册到所属组件，并在 Workspace 阶段校验 Owner、Contract exposure、
缺失/重复依赖和完整 DAG。被其它任务依赖的任务必须声明 `CCInitTaskContract`；跨组件 Contract
放在公共 contracts Package，消费组件必须 required-depend on Owner。独立内部任务可以只填写
`id`，`contract` 与 `id` 不能同时设置。

Host 在 `CCRouterHost.initialize` 后调用 `CCRouterHost.runInitTasks(gate: ...)`。调用方必须显式选择 Gate；普通启动使用 `CCInitTaskGate.appStarted`，它不是 API 默认值。Runtime 仍保留重复 ID、缺失依赖、循环依赖以及 required 依赖 optional 的最终校验。并发打开 Gate 共享 single-flight drain；执行期间新打开 Gate 时，Runtime 会继续运行新就绪的 DAG 层直至稳定，不会遗留永久 `pending` 的任务。

`runInitTasks(gate: ...)` 返回 `CCInitTaskRunResult`。required 与 optional 业务失败都进入 Result、Snapshot、Trace 和 Diagnostics，仅依赖失败节点的分支会 `skipped`，无关分支和后续 Gate 仍可继续。默认不把业务失败作为未捕获异常抛给启动流程，因此现有“先 `await` InitTask、再 `runApp`”的顺序仍然支持；确实无法降级的 Host 可显式调用 `result.throwIfRequiredFailed()`。Runtime shutdown、取消和非法状态等框架错误仍直接抛出。`@CCInitTask` 同样要求显式 `gate`；CLI Scaffold 会生成 `gate: CCInitTaskGate.appStarted`，开发者可按真实条件修改。单个 Service 的异步准备应放在 `CCServiceProvider.initializer`，不要创建 InitTask 预热所有 Service。

## 生成器

FlutterGen 等工具与 CCRouter 共用 build_runner 图时，资源窄过滤生成成功不代表 CCRouter
产物仍完整。资源迁移后先执行正式 Host `generate` 恢复/更新，再分析、测试及
`--no-cache --check`；操作期间停止同图 watch，避免并发写入。适用条件及恢复步骤见
[共用生成图指引](skills/ccrouter-integration-development/references/implementation-patterns.md#sharing-build_runner-with-other-generators)。

常用命令：

```bash
# 创建组件 Package（第二个参数是父目录，默认当前目录）
fvm dart run --verbosity=error ccrouter_generator:ccrouter create component demo_inventory demo/modules

# 可选：同时用 Flutter 官方 app template 创建独立 example Host
fvm dart run --verbosity=error ccrouter_generator:ccrouter create component demo_inventory demo/modules --with-example

# 在已有组件中创建内部页面（第二个参数是组件根目录，默认当前目录）
fvm dart run --verbosity=error ccrouter_generator:ccrouter create page InventoryPage demo/modules/demo_inventory

# 在已有组件中创建能力模板（默认是组件内部能力）
fvm dart run --verbosity=error ccrouter_generator:ccrouter create service OrderSummary demo/modules/demo_order
fvm dart run --verbosity=error ccrouter_generator:ccrouter create command ReserveOrder demo/modules/demo_order
fvm dart run --verbosity=error ccrouter_generator:ccrouter create event OrderPaid demo/modules/demo_order
fvm dart run --verbosity=error ccrouter_generator:ccrouter create event OrderPaid demo/modules/demo_order --with-subscriber
fvm dart run --verbosity=error ccrouter_generator:ccrouter create init-task WarmCache demo/modules/demo_order
fvm dart run --verbosity=error ccrouter_generator:ccrouter create init-task WarmCache demo/modules/demo_order --with-contract

# 生成/增量更新
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo

# CI 只读一致性门禁；发现变化后恢复现场并返回非零
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --check

# 禁用 metadata 缓存，验证参考全量路径
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --no-cache

# 耗时过长时再输出阶段耗时、Builder 目标、缓存命中率和 dirty 传播原因
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --profile

# 本地/AI 开发：常驻 build_runner watch；stdout 为 NDJSON 事件
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --watch=auto --machine

# 人工确认 Hook/后台 watch 状态，或持续查看简洁状态变化
fvm dart run --verbosity=error ccrouter_generator:ccrouter watch status demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter watch follow demo

# Runtime/Service/生成器性能与资源回收基准
fvm dart run packages/ccrouter_test/benchmark/performance_regression.dart
fvm dart run packages/ccrouter_test/benchmark/performance_regression.dart --full

# 应用侧 Demo 埋点队列基准，独立于框架性能门禁
fvm dart run demo/modules/analytics/benchmark/analytics_dispatcher.dart

# 按能力 ID 查找 Route/Service/Command/Event/InitTask，Route 也支持 Pattern
fvm dart run --verbosity=error ccrouter_generator:ccrouter find order.detail demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter find '/orders/:orderId' demo
fvm dart run --verbosity=error ccrouter_generator:ccrouter find demo.startup.foundation demo

# 为已有消费组件输出只读接入建议
fvm dart run --verbosity=error ccrouter_generator:ccrouter find demo_order.summary demo --usage demo_payment_component

# 只清理 CCRouter 标记的生成源码
fvm dart run --verbosity=error ccrouter_generator:ccrouter clean demo

# 可选：给当前 Flutter SDK 安装可回滚的 Flutter/Dart Pub 成功后生成 hook
fvm dart run --verbosity=error ccrouter_generator:ccrouter pub-hook install
fvm dart run --verbosity=error ccrouter_generator:ccrouter pub-hook status
fvm dart run --verbosity=error ccrouter_generator:ccrouter pub-hook uninstall
```

这里的 `--verbosity=error` 是 `dart run` 的启动参数，只隐藏 Dart/Pub 冷启动时重复的依赖解析与
executable 构建信息；CCRouter 自己的阶段、耗时、跳过原因和错误仍会输出。

生成命令会把调用者选中的最近 Package 记为 `requestedRoot`，把实际拥有 Pub
`.dart_tool`、build_runner cache 和 generation lock 的 Package/Workspace 记为
`resolutionRoot`。声明 `resolution: workspace` 的成员优先使用 Pub 写入的
`.dart_tool/pub/workspace_ref.json` 并验证 Workspace membership；普通嵌套 Package 不会因为
物理目录位于 Workspace 下而被误判为成员。reference 缺失时才向上验证 Workspace，reference
损坏或过期则 fail-closed 并要求重新执行 Pub get。

`generate` 随后按 requested Package 的显式角色执行：直接依赖 `ccrouter` 的 Flutter
`project_type: app` 默认是 Host；`ccrouter.yaml` 的 `host.enabled` 可显式覆盖；其它直接依赖
`ccrouter` 或 `ccrouter_contracts` 的 Flutter/Pure Dart Package 走 package-local。Host 拥有其
可写 dependency closure 的 Package 生成、跨 Package 校验、Host assembly 和 Host catalog；
package-local 只运行并发布 requested Package 的 Builder、API、Bundle、Package index 与本地
catalog，不生成 Host facade，也不会用某个 Host 的完整性规则拒绝独立 Contracts Package。
没有直接参与 CCRouter 的 Workspace aggregator 会明确 skip。package-local 暂不接受 Host 专属
`--output-dir` 和 watch；最终 `--no-cache --check` 应在实际 Host 上执行。

### 生成入口一致性

手动 `generate`、Host watch 和 Pub Hook 共享同一个 generation kernel，但“结果一致”不表示
“执行过程或耗时相同”。在 requested root、resolution root 和输入 epoch 相同时，Host 路径使用
相同的 Builder 输出、Workspace Validator、聚合、输入屏障、快照恢复和原子写入语义：无活动
watch 的 Pub Hook 直接启动默认 `generate <requested-root>`；活动 watch 已覆盖当前请求时，Hook
等待与当前 Pub resolution 精确匹配的 `aggregationSucceeded`，不并发启动第二个 one-shot。
package-local Hook 也只有在 stable Builder session 发布的 requested Package Pub resolution、
authored input 和 managed output 指纹全部匹配时才复用，否则 fail closed。
`flutter build` preflight 走普通 `generate`，因此 active watch 存在时也会验证并复用同一份
精确证据，而不是因为 generation lock 被长期持有就拒绝 Android、iOS 或 `flutter build hap`；
成功摘要会保留 `reused active watch cycle` 以便确认该路径。

DevEco Studio/Hvigor 直接构建不会经过 Flutter wrapper。OHOS Host 应像 `demo/ohos` 一样把
`CCRouterPreflight` 注册为 Flutter Hvigor `FlutterTask` 的前置 task，并通过
`ohos/local.properties` 所解析 Flutter SDK 的 Dart 执行同一个
`pub-hook run --project-root <host> --pub-command build`。没有 watch 时它正常 one-shot 生成；
有 watch 时普通生成会等待并复用精确 cycle，只有真实生成/校验失败才阻止 Hvigor 编译。
不要在这个 task 中使用 `--no-cache`，该参考路径在 active watch 下仍按设计 fail-fast。

各入口的性能不能直接互换：watch 复用常驻 build_runner AOT entrypoint 和 Analyzer graph，并增加
in-process cycle/evidence reuse；普通 one-shot 可命中 fast path；`--no-cache --check` 则强制权威
参考路径。package-local 只拥有 requested Package 生成物，不执行 Host assembly 和跨 Package
完整性校验。Analyzer Plugin 更不是另一条生成路径，它只提供保守、fail-open 的编辑期诊断并消费
已验证的 Generator snapshot；最终正确性始终以实际 Host 的 `--no-cache --check` 为准。Generator
图算法、planning snapshot 和 Analyzer alias graph 默认启用；Analyzer tiered polling 仍仅通过
`CCROUTER_ENABLE_ANALYZER_TIERED_POLL=1` 供 maintainer A/B，修改 Analyzer 环境开关后必须重启
Analysis Server。完整入口矩阵和 A/B 结果见
[`docs/CCRouter-generator-performance-report.md`](docs/CCRouter-generator-performance-report.md)。

同一 Workspace 中未被本次 package-local 命令授予写权限的 sibling Package 只作为现有
Package index 输入，不会被写入或清理，也不会仅因本次只读而被误判成外部分发依赖。Hosted、
Git 或 Workspace 外 Path dependency 仍须提供可验证的预生成 index/Portable State。metadata
parse cache、Build Plan 和 aggregation state 继续只保存在 `resolutionRoot/.dart_tool`；一次
package-local 成功会合并自己的 cache entry，不会驱逐其它 Host/Package 的本地 entries。

`create component` 创建新的 Flutter library Package、`project_type: package` metadata、`lib/src` 下的
顶层 `CCComponent` Descriptor 和 Package barrel。`--with-example` 还会通过当前 Flutter SDK 的
官方 app template 创建 `example/`，显式依赖组件、`ccrouter` 与 `ccrouter_generator`；其
`project_type: app` 因而默认按独立 Host 生成与校验。Workspace 场景会提示同时登记组件和
example，非 Workspace 场景使用 `path: ..` 连接组件。Example 已装配
`CCRouterHost.initialize`、生成的 Host Assembly 和 `CCManagedRouterApp`，并声明自己的 `/`
首页；无需手写 Registrar 或导航 Backend。组件与 Example 都声明可证明来源的 `build_runner`
及同 SDK 的 Flutter 测试依赖。独立组件同时启用 Portable State：先从组件目录执行 Pub get 和
`ccrouter portable prepare .`，再从 Example 执行 Pub get、`ccrouter generate .`；以后修改组件
声明也按此顺序刷新。只读父组件不会由 Example 越权生成。若独立 lockfile 的生成工具链不同，
先对齐依赖解析再重新 prepare，不能跳过 Portable 校验。
组件与 Example 按同一份创建快照继承工具依赖；SDK 范围和 Git ref 按需引用，保留 YAML 字符串类型。
`create page` 只创建带 `@CCRoute` 的最小 Flutter Page；`create service`、`create command`、
`create event` 和 `create init-task` 分别创建真实注解的 Service/Command/Event/InitTask 起始模板。
内部 Service 默认是带稳定 ID 的 concrete `@CCService`，不会提前创建跨组件 Contract。Event
默认只声明已发生事实，只有 `--with-subscriber` 才增加同组件 Subscriber；独立内部 InitTask
默认直接使用 `id`，只有 `--with-contract` 才生成可被其它任务引用的 typed Contract。
这些能力模板默认属于当前组件，不会自动提升为跨组件 Contract，也不会修改 Host 依赖。
所有命令都会先检查全部目标文件，目标已存在或名称非法时返回非零并拒绝覆盖，不修改已有 Host
的 `pubspec.yaml`，也不写入生成目录。Component 与可选 example 会先在父目录的临时目录中
完整创建；Flutter template 或 manifest 配置失败时删除临时目录，只有全部成功后才通过同文件系统
rename 发布最终 Package，避免留下半成品。
创建成功后 CLI 会按模板类型输出确定性的 `Next steps`；它只提示需要补齐的源码、Workspace/
Host 依赖和生成命令，不会猜测 Host 或自动修改依赖。
Component 模板会优先继承目标目录最近 Package/Workspace 中明确声明的 `ccrouter`、
`ccrouter_generator` 依赖来源和 Dart SDK 约束，支持 Hosted、Git 和重算后的 Path 依赖；缺少
显式声明时才从 resolved Package identity 生成版本约束。无法证明任一框架依赖来源时，命令会
在写文件前失败，不回退到硬编码版本。
脚手架完成后仍需执行一次 `flutter pub get` 和 `ccrouter generate`，让 build_runner 生成 Registrar、
Route API 和 Package/Host metadata。跨组件 Route 不能直接由脚手架猜测，真实消费者出现后再
手动建立 contracts Package 和 Contract-first 声明。

普通 `generate` 会在持有生成锁后校验版本化 manifest。只有 authored Dart 源码、Pub graph、
生成器与 Dart SDK identity、外部 Package Index 及全部 CCRouter 受管输出的内容摘要完全一致时，
才跳过 build_runner 和聚合；任一缺失、损坏或变化都会自动回退完整生成。该路径不依赖 mtime
或文件大小。普通生成只额外输出最终总耗时；`--no-cache` 始终绕过 fast path，是生成正确性的
权威参考路径。需要诊断慢生成时再传 `--profile`，它会明确
报告 `fast-path=hit/miss`。miss 时还会输出 `build-targets` 和逐 Package 的
`dirty-packages` 原因；`dirty` 是 build_runner 完成后的聚合复用判断，不表示 Builder 只分析
这些 Package。

性能诊断还会输出 schema `1` 的 `CCRouter profile trace=<json>`，按单调时钟细分锁等待、
Workspace/指纹/Build Plan、preflight、快照、build_runner 子进程、Validator、聚合写入、
`--check` 恢复和 planning state 提交。最新 JSON 会原子写入
`.dart_tool/ccrouter/v1/profiles/<host-identity>/latest.json`；只包含阶段名、微秒耗时、状态和
有界计数，不包含绝对路径、源码或业务值，也不参与缓存和生成判断。Profile 模式会为
build_runner 启用官方 `--verbose-durations`，其 Builder phase 明细用于继续区分 Analyzer、
resolve、build、read/write 成本，但不属于 CCRouter trace schema。不带 `--profile` 不产生报告。
`aggregation-input-fingerprint` span 额外携带一个 SHA-256 `attributes.fingerprint`，覆盖 Builder
metadata、Package Index identity 与 Host graph 等聚合输入。它永远不能授权跳过 Builder；Builder
成功后，若该 identity、Tool identity 与入口 artifact snapshot 中全部 aggregation-owned bytes
同时匹配上次成功的本地证明，则可跳过重复的 aggregation rendering/writes。命中前仍执行只读
依赖校验、Package graph/index 构造、Workspace Validator 和前后 input barrier。状态缺失、损坏、
输出篡改、metadata cache 损坏或任一 identity 变化都会 fail closed；损坏 cache 会由该轮完整
路径重建。`CCROUTER_DISABLE_AGGREGATION_REUSE=1` 可恢复完整 aggregation 做 A/B，
`--no-cache --check` 始终强制权威参考路径。

`--watch=auto` 为一个 Host 解析单一 build root，并保持一套 `build_runner watch --workspace`
进程、AOT entrypoint 和 Analyzer graph。同一 resolved build root 下启动的不同 Host 会注册到
同一个 Builder owner；owner 以所有活动 Host dependency closure 的 target union 启动或扩容
build_runner，各 Host 仍分别执行聚合、Validator、原子发布，并维护自己的 lease、
`status.json`、diagnostics 与 `inputRevision`。状态中的 `pid` 是该 Host watch 进程，
`builderOwnerPid` 是共享 Builder owner，subscriber 场景下两者可以不同。owner 退出后，仍活动的
subscriber 会接管并重新到达 `ready`；同一 Host 的第二个 watch 会在写共享状态前快速失败。
这里的“第二个 watch”指手工或独立 CLI watch writer。Hook 管理的同一 Host 多个
`flutter run` 不会创建多个 writer：每个 run 持有独立 heartbeat lease，并通过当前 watch PID
绑定的 acknowledgement 接入同一个 Host watch；任一 run 退出只释放自己的 lease，最后一个
有效 lease 消失后 watch 才停止。并发启动时 registration 竞选失败的候选不会覆盖 active
`status.json`，而会等待接入或在旧 watch 正退出时重新竞选。
Flutter 子进程运行期间，supervisor 处理中断时先移除当前 run 的 lease，再将信号转发给
子进程；初始化 lease 的写入尚未完成时关闭它，也不会留下 heartbeat 定时器。
Watch 在新 child session 尚未到达 `ready` 时也可停止，不会因尚未读取内部信号队列而阻塞
清理和 generation lock 释放。首次快照或其它 session 初始化失败会报告 `failed`，
在释放 ownership/generation lock 前停止 build_runner 并清理已创建的监听器、订阅与 Timer。
该终态为 inactive `failed`，不会被覆盖成 `stopped`，状态镜像修复 Timer 也随之停止。
`CCROUTER_DISABLE_MULTI_HOST_WATCH=1` 可恢复一个 build root 只允许一个 watch 的旧语义做 A/B。
watch ownership、generation、aggregation、Host registration、Flutter-run lease、Analyzer CLI
写事务及最小 Host/Builder session authority 位于用户级
`CCROUTER_HOME`；macOS/Linux 默认是 `~/.ccrouter`，Windows 默认是
`%LOCALAPPDATA%\CCRouter`。每个 canonical build root 使用完整 SHA-256 项目目录，同一项目内再按
canonical Host SHA-256 隔离 registration，因此不同项目完全隔离、同一 build root 的多个 Host
共享 Builder 与 Analyzer operation lock，但不共享 Host 状态。锁文件只 unlock/close，不在
停止时删除，避免 unlink 后创建新 inode 导致双 owner。`.dart_tool` 继续保存 build_runner
graph、planning/cache、profile，并将
status/diagnostics 作为面向 IDE/Analyzer 的本地镜像；活动 watch 每秒检查并重建被删除的镜像。
Pub Hook 优先读取 stable session，因此 Host 本地 watch 状态被清理时不会误启 one-shot、卡满超时
或丢失 package-local 冲突诊断。`watch status` 也可在本地镜像缺失时读取 stable session，并显示
实际 coordination schema 和路径。
`CCROUTER_HOME` 不可写或不是目录时，CLI 会报告无法写入的目标路径并提示改到绝对可写目录，
不会输出内部 Dart 堆栈。
若启动时检测到仍持有 V1 `.dart_tool` owner lock 的旧 CLI/watch，新版会 fail-fast，要求停止旧进程
并重新安装 Pub Hook；不会尝试让两种协议静默并发。短期可设置
`CCROUTER_USE_LEGACY_DART_TOOL_LOCKS=1` 做 A/B；它也会把 Flutter-run lease 恢复到 Host
`.dart_tool`，并把 Analyzer operation lock/journal 恢复到 Pub owner `.dart_tool`，但不承诺
新旧进程互操作。
已安装的 Flutter wrapper 还会在真正的 top-level `flutter clean` 前检查该 build root：活动 watch
存在时直接阻止 clean，要求先停止 `flutter run/watch`，不会擅自终止开发会话。Help、未知全局
参数和业务参数中的 `clean` 不触发检查。`CCROUTER_DISABLE_FLUTTER_CLEAN_GUARD=1` 可单次绕过
做恢复或 A/B；`CCROUTER_PUB_HOOK_DISABLE=1` 仍可绕过整个 wrapper。两种 bypass 都不保证活动
watch 能跨越被删除的 Pub/build_runner 状态继续工作。
若 clean 通过未安装 wrapper、kill switch 或直接删除目录绕过 guard，watch 会对 build root 的
`package_config.json`、`package_graph.json` 和已建立的 build_runner Asset Graph 做 500ms
二次确认。持续缺失会发布 `invalidatedByClean`，有界停止 build_runner、保留最后完整生成物并
释放 stable locks；不会无限等待 `pub get` 或尝试在失效 Analyzer graph 上继续。重新执行 Pub get
后启动新的 watch。仅清理 Workspace member Host 自己的 `.dart_tool`、而共享 build root 状态仍
完整时，不会误判为 clean invalidation。
watch 在 lease 内持有 generation lock；每个成功 Builder
轮次后先执行 exact-content 一致性检查，未命中 fast path 时继续执行只读依赖校验、preflight、
输入屏障、快照恢复、Validator、聚合、原子写入和本地 planning state 提交。失败轮次不会发布
半成品。`--machine` 令 stdout 仅输出 schema `1` NDJSON 事件，适合
AI Agent 等待 `ready`、`aggregationSucceeded`、`failed` 和 `stopped`，build_runner 详情写入
stderr。默认事件保留 Builder 与聚合最终耗时；性能测试或慢任务诊断显式追加 `--profile` 后，
build_runner 才启用 `--verbose-durations`，且 `aggregationSucceeded.profile` 才包含完整 cycle
trace。默认 `build` 是 CCRouter 观测的端到端耗时，精细的 `build_runner` 上游耗时仅在 Profile
模式可用。`buildSucceeded.buildRunner` 使用结构化 `formatVersion: 2`：默认明确发布
`available: false, reason: profile-disabled`，不会把未采集的 Builder counters 伪装成零；仍保留
外层 CCRouter 实测耗时。`--profile` 下发布 `available: true`，并携带 Builder 报告的总耗时、
写入数以及每个 Builder phase
的 `durationMs`、`inputs`、`skipped`、`invalidatedInputs`、`executedInputs`、`outputs`、
`sameOutputs`、`noOp` 和达到 build_runner 报告阈值的 activity 耗时。它只解析上游正式
console 格式，不读取 private Asset Graph；无法识别的终态保留在有界 `unparsedFinalLines`，
不会改变生成结果。`CCROUTER_LEGACY_UNPROFILED_BUILD_RUNNER_REPORT=1` 可恢复旧的默认空 counters
做 A/B；`CCROUTER_DISABLE_BUILD_WATCH=1` 会执行一次 one-shot 后退出。watch 是开发加速路径，
CI 仍以 `generate <host> --no-cache --check` 为权威。一个活动 watch 会在 lease 生命周期内
持有该 root 的 generation lock；同 root 的普通 `generate` 与 `generate --check` 不会启动第二个
writer，而是等待并复用 active watch 对当前 Pub resolution、authored input 和 managed output 的
精确完成证据。watch 失败、退出、证据不匹配或五分钟超时仍 fail-closed。`--no-cache`、`--profile`、
自定义 `--output-dir`、portable prepare 与 `clean` 仍快速失败；设置
`CCROUTER_DISABLE_ONE_SHOT_WATCH_REUSE=1` 可恢复普通 one-shot 的旧 fail-fast 路径做 A/B。
反过来已有 one-shot 正在执行或排队时，新 watch 也会快速失败。先停止 watch 再执行最终
`--no-cache --check` 门禁。共享仅发生在同一个 resolved build root；嵌套且
拥有独立 Pub build root 的 Package Host 仍各自启动 watch，不做跨 root 合并。subscriber
离开时当前 child 可保留已加载的 target superset，避免无意义 restart；真实 Pub resolution
删除仍按精确 topology 重新启动 session。
watch 还监视 Host manifest 与 Pub resolution 的精确内容变化；普通版本/依赖边变化在当前
Builder target 集合仍可覆盖时发布 `resolutionStarted` 并直接执行完整聚合校验。Host closure
新增 Package、Builder target/`--build-filter` 集合变化，或 build_runner 因 resolution 更新自行
退出时，supervisor 会在同一 generation lock 和 lease 内发布 `sessionRestarting`、等待旧 child
完整退出并启动新 session。停止过程先给 build_runner 10 秒处理 SIGINT，再给 SIGTERM 5 秒；
仍未退出则发送 SIGKILL，并只再等待 5 秒，因此异常 child 不会无限持有 generation lock。
Pub Hook 只有在新 session 到达 `ready` 后才接受其
`aggregationSucceeded`。`CCROUTER_DISABLE_WATCH_SESSION_RESTART=1` 会让需要 restart 的变化
fail closed，并要求停止 watch 后运行 one-shot，供紧急回退和 A/B 使用。
后台 watch 会原子维护本地观察镜像
`.dart_tool/ccrouter/v1/watch/status.json`。`watch status <host>` 一次性显示活动状态、PID、
轮次和最近 Builder/聚合耗时；`watch follow <host>` 只打印简洁状态变化，完整 build_runner
输出继续保留在 `.dart_tool/ccrouter/v1/watch/flutter-run.log`，不会注入 Flutter Tool 的
`--machine` stdout。状态发布属于 fail-open 可观察性：写入失败只警告并停止更新状态文件，
不会改变 direct watch 的生成锁、Builder、Validator、原子发布或最终参考门禁；但 Hook 无法
取得 lease-bound readiness proof 时会拒绝启动 Flutter。若 watch 被强制终止而来不及
写入 `stopped`，只读命令会根据已释放的 owner lock 将遗留 `active` 记录显示为 `stale`，
但不会改写历史 `status.json`。
Pub Hook 启动 `flutter run` 时不会把后台进程已经 fork 当成 watch 可用：POSIX 与 Windows
wrapper 都把 stable lease heartbeat、readiness handshake、原 Flutter Tool 和退出清理交给
同一个 Dart supervisor，并由 detached coordinator 独立持有重定向后的 watch 输出。supervisor
先等待自己的 lease 成为新 watch 的主 lease，或收到当前 active watch 基于其 PID 的精确接入
acknowledgement，再确认 `sessionReady` 与 build root owner lock，随后才启动原 Flutter Tool。
同一 Host 的并行 run 因此共享一份 watch，生命周期延续到最后一个 run lease 释放。
Dart/AOT 入口 30 秒内未发布匹配状态、初始 Builder/aggregation 5 分钟内未到达 `ready`、
watch-lock 冲突、进程退出或结构化失败都会阻止 `flutter run`，并保留状态与日志路径。可用
`CCROUTER_DISABLE_WATCH_STARTUP_HANDSHAKE=1` 单独恢复旧的立即启动行为做 A/B；它不关闭
preflight、watch、generation lock 或 reload gate。
Hook 启动的 `flutter run --machine` 还会通过一个仅处理 stdin 的 reload gate 协调 IDE/AI
Hot Reload：watch 为 authored Dart/config 保存发布单调 `inputRevision`，成功 cycle 发布
`completedInputRevision`；只有状态稳定且相应 revision 已到达 `aggregationSucceeded` 后，
`app.restart` 才转发给原 Flutter Tool。生成失败会按 Flutter daemon 标准 error 返回并携带有界
诊断，不会让第一次 reload 消费旧生成物。Host topology 变化会发布
`hotRestartRequired: true`，普通 Hot Reload 被拒绝，须显式 Hot Restart；只有 daemon 确认
restart 成功后，当前 run session 才继续接受 reload。该 gate 不改写或缓冲 Flutter stdout，
仅透传解析与 Hot Restart 匹配的 daemon response；IDE/AI 关闭 machine stdin 时，gate 会同步
关闭原 Flutter Tool 的 stdin，使其按直接启动时相同的 EOF 生命周期退出。gate 不代理
普通交互式终端 `r`；后者仍应先通过 `watch follow` 确认成功。设置
`CCROUTER_DISABLE_HOT_RELOAD_GATE=1` 可只关闭 machine reload 协调，保留 preflight 和 watch。
交互式 `flutter run` 启动时会明确打印这一限制；该提示表示 watch 正常运行，但不应把普通
终端 `r/R` 误认为已经受 generation gate 保护。
Workspace Validator 失败时，watch 还会独立原子发布
`.dart_tool/ccrouter/v1/watch/diagnostics.json`。该文件只包含最多 100 条版本化结构诊断，并绑定
Host/build root、session、cycle、`eventRevision` 与 Pub resolution fingerprint；成功、新 cycle
或 session restart 会清空旧诊断。Analyzer Plugin 只消费与当前 `status.json` 完全匹配且
resolution 未在 cycle 中变化的失败证据，把同一缺失 Owner 引起的 Route/Service/Command/Event/
InitTask 级联折叠到 authored Dart 主位置。没有活动 watch 时，普通 Host generation 还会发布
`.dart_tool/ccrouter/v1/generation/diagnostics.json` 终态；Plugin 仅在其 Host/build root 和当前 Pub
resolution 逐字节 fingerprint 仍一致时消费，成功终态或任一输入变化都会清除旧错误。活动 watch
始终优先，不能回退并复活旧 one-shot 错误。`pubspec.yaml` 与 resolved Package graph 暂时不一致时，
IDE 使用当前未保存 overlay，并根据 `.metadata`、`ccrouter.yaml` 与直接依赖识别 Host/package-local，
提示相应的 Flutter 或 Dart Pub get，不猜测 Owner；恢复 overlay 后提示立即撤销，不要求保存、watch
active 或重启 Analysis Server。无效 YAML、非布尔 `host.enabled` 或缺少直接 `ccrouter` 依赖的 Host
声明会在 `ccrouter.yaml` 上发布 `ccrouter_project_configuration_invalid`，修复后立即清除。
Analysis Server 不可靠转发 `.dart_tool` 文件事件，因此插件每 500ms 比较 context root 和 Workspace
内各 Host 的 watch/one-shot snapshot；Package role/context 只在 authored identity 变化时重算，共享
Pub graph/config 每个 resolution root 只检查一次，不创建第二套 Analyzer graph。设置
`CCROUTER_DISABLE_ANALYZER_WATCH_BRIDGE=1` 可关闭整个 Generator diagnostics bridge。
框架维护者可在启动 Analysis Server 前设置
`CCROUTER_ENABLE_ANALYZER_TIERED_POLL=1` 做规模 A/B：文件事件与通过双文件校验的成功 generation
epoch 仍即时刷新，exact-path 丢事件兜底分为 10 个 500ms shard，最坏完整审计周期为 5 秒。
该实验开关默认关闭，不能作为业务项目的生成正确性保证。
诊断发布/消费均为 fail-open 可观察性，不改变生成成功与否；CI 仍以 `--no-cache --check` 为权威。
Builder 成功后的 watch cycle 会直接进入已完成 Builder 的聚合路径，避免重复执行普通 fast-path
inspection 与 Build Plan 推导，但仍保留 input fingerprint/barrier、preflight、快照、Validator、
聚合和状态写入。聚合 cycle 默认在 watch 进程内执行，避免再次启动 Dart、加载 generator AOT
entrypoint 和恢复 CLI library graph；`aggregationSucceeded.cycleMode` 为 `inProcess`。设置
`CCROUTER_DISABLE_WATCH_IN_PROCESS_CYCLE=1` 可恢复 subprocess reference（事件值为
`subprocessReference`）做逐字节与耗时 A/B；`CCROUTER_DISABLE_WATCH_CYCLE_OPTIMIZATION=1`
则只恢复旧 cycle planning 路径。两个 kill switch 均不关闭 watch，也不改变最终
`--no-cache --check` 的权威性。

源码 fingerprint、managed-output snapshot、Generator kernel fingerprint 和 dependency preflight
的批量文件读取共享每个 isolate 最多 4 个并发读取的预算；文件内容仍逐字节校验，结果保持确定顺序。
设置 `CCROUTER_DISABLE_PARALLEL_FILE_READS=1` 可回退串行读取做 A/B；活动 watch 需要重启后生效。
读取失败会先等待已启动的
读取结束，再进入失败/恢复流程；该开关不跳过 Builder、Validator 或任何 input barrier，也不缓存
跨 cycle 的文件内容。规模基准：
`fvm dart run packages/ccrouter_test/benchmark/generator_file_read_scaling.dart`；实际 Demo 交错 A/B
追加 `--demo`。文件读取基准的收益不能直接当作完整生成或 Analyzer 的收益。

单个 input snapshot 内进一步去重已经评估：当前 Demo 只有约 82.7KB 候选重复读取，真实 CLI
A/B 没有显示净收益，生产原型已撤回。局部研究清单与 benchmark 见
[性能报告 10.19](docs/CCRouter-generator-performance-report.md)；
该评估没有新增运行时开关，也不改变 watch、Pub Hook 或 Analyzer 行为。

流式 SHA-256 也已评估：它保持原有名称、排序、分隔符和完整文件字节，减少微基准中的
连续数组分配，但真实 Demo CLI 的耗时与峰值 RSS 没有一致净收益，因此生产原型同样撤回。
评估与验收边界见[性能报告 10.20](docs/CCRouter-generator-performance-report.md)；研究 benchmark：
`fvm dart run packages/ccrouter_test/benchmark/generator_digest_streaming.dart`。
该命令只运行局部 hash 对照，不启用生产优化，也不提供 CLI/watch A/B 开关。

成功 cycle 在发布本机 fast-path manifest 与 Build Plan state 前只捕获一次 exact-content
planning snapshot，并由两个状态文件复用；两者仍分别原子写入。设置
`CCROUTER_DISABLE_SHARED_PLANNING_SNAPSHOT=1` 可恢复各自独立扫描，用于逐字节和耗时 A/B；
该开关不改变 input barrier、Validator、artifact snapshot 或最终 `--no-cache --check`。
普通 one-shot 与 watch 还会把最终 input barrier、profile/check current-output scan 或
metadata-cache persist 已读取的 exact bytes 组合为 unified generation epoch，供 planning state
派生，避免在同一成功边界再次读盘。设置 `CCROUTER_DISABLE_UNIFIED_EPOCH_SNAPSHOT=1` 可恢复
完整 planning recapture；入口 artifact snapshot、Builder 前后 input barrier、restore 重扫和
逐字节比较仍保持独立，不能由 epoch evidence 替代。
同一个入口 snapshot 还会派生 build root 内 non-target Package 的 build_runner protection view，
避免在启动 Builder 前再次遍历相同 managed outputs；root 外 read-only Package 仍独立捕获和恢复。
设置 `CCROUTER_DISABLE_SHARED_BUILD_PROTECTION_SNAPSHOT=1` 可恢复完整二次扫描。
`build-runner-protection-snapshot.attributes.evidenceMode` 报告 `shared` 或 `recaptured`；两条路径
都在 Builder 后重新扫描当前文件并逐字节恢复，不能用 build filter 代替越界写保护。
同一入口 artifact snapshot 和 cycle-end planning snapshot 也分别提供 aggregation output proof，
不会为 reuse 额外扫描生成目录；证明只写入 `.dart_tool/ccrouter/v1/aggregation_reuse/`，不属于
Portable State 或可提交生成物。
watch 的最终 input barrier 会把刚验证的 exact-content snapshot 直接交给 planning state；当
aggregation reuse 命中时，planning capture 还会复用入口快照中已验证未变的
aggregation-owned bytes，同时重新读取当前 Builder-owned outputs。它不删除或合并 barrier。
`planning-snapshot-capture.attributes.evidenceMode` 还会报告
`input-and-current-output` 或 `input-and-persisted-output`；
`CCROUTER_DISABLE_WATCH_EVIDENCE_REUSE=1` 恢复 watch 完整 recapture，供逐字节和耗时 A/B。
watch 的 profile output-delta scan 还会把它刚读取的 current managed-output bytes 交给 planning
state，避免随后再次扫描相同输出；此路径报告 `input-and-current-output`。设置
`CCROUTER_DISABLE_WATCH_OUTPUT_EVIDENCE_REUSE=1` 只关闭本项并退回上述 aggregation/input evidence，
总开关仍关闭全部 watch evidence reuse。该复用发生在 Builder、aggregation 和最终 input barrier
成功之后，不会用 cycle 入口 bytes 代替本轮 Builder 输出。

`--profile` 的 `input-delta` 对比上次成功的本机 Build Plan：`authored` 是自身源码/配置变化，
`resolutionOnly` 是自身未变但解析身份变化，另列工具与 Host 图变化。它不证明具体依赖边或
生成语义；没有两侧源码摘要的 Package 单列 `authoredUnavailable`，不据此推断源码未变。
缺少可用基线、强制参考路径等情况报告 `unavailable`。`output-delta` 按 Dart、JSON
元数据、Markdown、Portable State 分别统计实际新增/删除/修改，`--check` 在恢复前统计。
状态文件变化不等于业务 API 变化，Dart 不变也不代表文档/定位不变。Package 名称最多显示
12 项，数量完整；不输出源码或业务值。不带 `--profile` 不做额外输出比较，缓存与生成决策不变。
输入归因与既有 Build Plan 一样只覆盖默认输出目录；自定义 `--output-dir` 不提供输入归因。
自定义 docs/build 输出目录的 Catalog 仍参与 `--check` 差异检测与恢复；同目录其它用户
文件不受影响，检查模式仍要求输出目录位于构建根目录内。

当前已完成 Build Plan 的 P1 诊断、P2“Host 依赖闭包删除组件”优化、P3 Portable
Generation State 的可信 Package 新增路径、P4 冷成本评估，以及 P5 3x/5x/10x 多组件个人与
团队拓扑回归。P4/P5 是正确性和性能验证阶段，不增加命令或公开 API；详细边界和样本见
[`docs/CCRouter-build-runner-optimization-plan.md`](docs/CCRouter-build-runner-optimization-plan.md)
与
[`docs/CCRouter-generator-performance-report.md`](docs/CCRouter-generator-performance-report.md)。
fast path miss 时，`--profile` 还会输出
`build-plan suggested=<unchanged|aggregateOnly|runBuilder> actual=<...> reasons=<...>`：
`suggested` 是根据 Tool、Package 和 Host 分层内容摘要得到的候选计划，`actual` 才是本轮
真实执行路径。只有 Package 集合发生纯删除、没有新增 Package，并且所有保留 Builder Package
的源码、解析身份、metadata 和受管输出都与上次成功状态完全一致时，`actual=aggregateOnly`
才会跳过 build_runner。纯新增 Package 也可以走该路径，但每个新增 Package 都必须携带
`lib/src/ccrouter_generated/metadata/ccrouter_generation_state.json`，且 CLI 重新计算的源码、
配置、解析依赖、metadata 和全部受管输出摘要必须逐项一致。生成仍会继续执行完整 Validator、
Host 聚合、旧产物清理和原子恢复。普通源码变化、缺少状态的本地新组件或任何无法证明的可写
状态仍为 `actual=runBuilder`；只读 Git/Pub/Workspace 外 Path Package 缺失或失配时明确失败，
Host 不会修改外部依赖。诊断基线保存在
`.dart_tool/ccrouter/v1/build_plans/`，可以随时删除；缺失、损坏或无法证明解析身份时会保守回退。
设置 `CCROUTER_DISABLE_AGGREGATE_ONLY=1` 可临时关闭该优化并恢复完整 Builder；
`--no-cache --profile` 会报告 `reasons=no-cache-reference` 并始终执行完整参考路径，
`--no-cache --check` 仍是 CI 权威门禁。Portable State 是可选的分发契约，而不是普通本地
生成的默认输出。Package 需要在 `ccrouter.yaml` 声明 `generation: { portable: true }`，然后
由作者显式运行 `ccrouter portable prepare <project-root>` 生成当前角色写作用域内声明为
portable 的状态，再用 `ccrouter portable publish <project-root>` 做发布前验证；普通
`ccrouter generate` 只维护
`.dart_tool` planning state。发布动作不会替代用户授权的 Pub/Git 发布，也不会连接外部系统。
只读消费端对已声明预生成 Package 的状态缺失或失配 fail closed，writable Package 则回退完整
Builder。

Portable State 按组件内容验证，不绑定该组件自身尚未产生的 Git commit 或归档哈希，也不要求
消费者安装作者的测试用 devDependencies；生成工具及实际运行依赖仍须匹配。只要依赖身份或
源码不同，就需要由作者重新生成并分发，Host 不会修改只读依赖。快速路径与完整验证共享外部
源码及解析依赖的内容证明，并重新读取全部外部受管输出；修改/删除生成文件或修改传递 Path
依赖的 DTO 都会使快速路径失效。注释目前仍属于源码摘要输入，尚未实施语义摘要优化。

fast path 未命中后，Generator 会先对 Host 依赖闭包执行保守的 Component Dependency
Preflight：仅当直接 List、Contract 与 Owner 都能唯一证明时，才在 build_runner 前按组件和
Owner 聚合报告缺失的 Service/Command required dependency；变量、spread、条件集合、歧义或
复杂表达式继续交给权威 Builder/Workspace Validator。进入正式生成后会先保存全部 CCRouter
受管生成源码的内容快照，Builder、聚合或校验失败都会恢复原生成物，避免失败运行留下可编译但
彼此不一致的半成品。

执行 `ccrouter clean` 后，如果 build cache 仍有效，下一次 `generate` 会在 build_runner 前
临时恢复源码已导入的 Route/Command/Event component API，避免 import graph 需要第二轮才能
收敛；当前轮仍会重新构建并完整校验最终生成物，bootstrap 失败不会保留半成品。
Package 的生成物 ownership 在遇到下一级 `pubspec.yaml` 时终止；因此组件目录中的独立
`example/` Host 不属于父组件的 clean、fingerprint 或 Builder 写入范围，必须由 example Host
自己的 generate/clean 管理。

`find` 会返回 Contract、实现与生成桥接的 Package URI 和源码坐标，只读取当前 Host 依赖闭包中
已有的 Package Index，不运行 Builder，也不扫描源码。增加
`--usage <consumer-component-id>` 时，会为一个已存在的消费组件报告已验证 public import、Pub/
Owner/能力依赖状态、稳定 Component API 和 typed 调用方式。该模式不会修改 `pubspec.yaml`、
`CCComponent`、import 或生成物；缺少 public exposure 时不会猜 barrel，也不会建议依赖实现 Package。
Service/Command 分别使用各自 dependency list，Event 使用 Subscription，InitTask 使用 `dependsOn`
DAG；不存在统一的万能依赖列表或 InitTask 业务 Client。源码或依赖声明变更后应先运行 `generate`。

`pub-hook` 是显式、按 Flutter SDK 版本安装的可回滚 wrapper；`status` 会打印实际 SDK
路径并校验 Flutter/Dart wrapper、备份和 marker，只有 `installed and verified` 才返回成功。
SDK 解析优先使用 `FLUTTER_ROOT` 和当前目录向上的 `.fvm/flutter_sdk`。它只在原始
`flutter pub` 或 `dart pub` 的 `get/upgrade/downgrade/add/remove` 成功后运行；`flutter run` 和
`flutter build` 会在调用原始 Flutter 入口前执行同一生成器作为 fail-closed preflight。当前
项目没有直接声明 `ccrouter`/`ccrouter_contracts`，或没有解析对应 Package 与
`ccrouter_generator` 时直接跳过。app-role Host 运行完整 Host generation；Flutter component 与
Pure Dart contracts Package 运行 package-local generation。因此 Workspace 聚合根不会被误判为
Host；Hook 不会猜测某个成员 Package 代替当前目录生成。
Hook 的 preflight、post-pub、supervisor 与 watch daemon 显式使用已解析的
`.dart_tool/package_config.json`；wrapper 同时把其所属 SDK 作为 `FLUTTER_ROOT` 传给
Hook 子进程，确保 Pub 需要重新解析时仍能识别 Flutter SDK。直接运行生成器时，若未设置
`FLUTTER_ROOT`，生成器为自己的 Dart 子进程从当前 Dart executable 推导配对 SDK；CLI 启动前
的 Pub 解析仍由调用方负责。失败时报告阶段、SDK 和 Dart 路径。
preflight 遇到 active watch 时由普通 `generate` 验证并复用精确 Host/Package cycle，成功后继续
原始平台构建；它不会仅因 watch 持有 generation lock 而拒绝构建。
wrapper 按已知 global option 的 arity 定位第一个真实 Flutter/Dart command，再只读取 `pub`
后的第一个真实 subcommand；option value、脚本参数或后续业务参数中的 `pub`/`run`/`build` 不会
误触发生成。无法判断 arity 的未知 global option 会安全跳过 Hook 并交给原 CLI；可用
`CCROUTER_PUB_HOOK_DISABLE=1` 做完整原路径对照。
在 macOS/Linux 上，安装器包装 Flutter SDK 的 inner Dart executable，因此 IDE 直接调用
`bin/cache/dart-sdk/bin/dart pub get` 也会触发 Hook；Windows 只包装 `bin/dart.bat`，IDE 若直接
执行 `cache/dart-sdk/bin/dart.exe` 则仍在边界之外，`status` 会明确显示该限制。它不监听
Flutter Tool 内部隐式 `pub get`。`flutter run` 在 preflight
成功后会持有一个后台 watch lease，原始 Flutter 进程退出时释放；`flutter build` 仍只执行
one-shot preflight。lease 位于 project/Host 隔离的 `CCROUTER_HOME` coordination 目录，不会因
`flutter clean` 删除 Host `.dart_tool` 而先于 clean invalidation 消失。同一 Host 的并行
`flutter run` 各自持有 lease，但复用一个 watch；任一 run 退出不会中断其它 run，最后一个
有效 lease 消失后 watch 才停止。wrapper 会先输出 `watch starting`，再以结构化状态、owner
lock 和 PID-bound lease acknowledgement 等待 `watch ready` 或 `watch reused`；只有后者成功
才启动 Flutter。正常提示都写入 stdout，避免 IDE
将正常状态渲染为红色错误；其中包含 PID、状态文件和完整日志路径。可用
`ccrouter watch status <host>` 或 `ccrouter watch follow <host>` 验证保存后的生成轮次。
POSIX 与 Windows wrapper 都用同一个 Dart supervisor 继承终端运行原 Flutter Tool，detached
coordinator 负责 watch 竞选与日志重定向，supervisor 持续刷新版本化 lease
heartbeat；正常退出、non-zero exit 和可处理的 Ctrl+C 都会释放 lease。即使 supervisor 被强制
终止、无法执行清理，watch 也会在 heartbeat 过期后停止，避免后台进程长期残留。可用
`CCROUTER_DISABLE_WINDOWS_RUN_SUPERVISOR=1` 临时恢复旧 batch 生命周期做 A/B；该回退不关闭
preflight、watch startup handshake 或 generation lock。
SDK 切换后 `status` 应显示 `run/build preflight: enabled`、`run watch: enabled`、
`watch startup handshake: enabled`、`run supervisor: enabled` 以及当前平台的
`dart pub post-hook: enabled`。旧 schema 4/5/6 安装需先 `uninstall` 再重新 `install`；schema 7
同时传递 SDK 上下文并绑定已解析的 package config。
`run/build` 成功时控制台使用 `CCRouter preflight`，Pub 后生成使用
`CCRouter post-pub generation`；成功只保留 fast-path、验证摘要与最终总耗时，失败则输出最近
200 行且最多 64 KiB 的 Generator 日志。若 Builder 已成功而后续 Workspace Validator 失败，
默认输出会删除正常的 Builder progress/skipped 行，只保留 Builder 汇总、structured root cause、
修复建议以及 requested Host/Package 和 resolution root；`--profile` 额外保留 raw validation errors。
Builder 自身失败时仍输出完整有界 tail，不会因精简呈现隐藏未知错误。
当同一 Host 的 watch 已活动时，post-pub 不会再启动一个必然与 generation lock 冲突的
one-shot；它等待 Pub 解析变更之后的 `aggregationSucceeded`。该轮失败时仍返回非零并转发
watch 的有界 Generator diagnostics。watch 状态使用 `sessionId`、`cycle` 和单调
`eventRevision` 区分历史事件；若 Pub 在 cycle 中途改写 resolution，新的 terminal failure 会
立即报告该轮不能作为成功证明并要求新 cycle/session，不再等待 5 分钟。成功仍必须匹配当前
resolution exact-content fingerprint；若 topology 需要新 build_runner graph，Hook 会继续等待
新 session 的 `ready`，不会接受该 session 尚未 ready 时的中间聚合成功。设置
`CCROUTER_DISABLE_PUB_HOOK_WATCH_FAILURE_FENCE=1` 可临时恢复旧的严格 fingerprint-only
失败等待路径；状态不可用、watch 退出或最终超时仍 fail-closed。
同一 build root 中从 component/contracts Package 触发 Pub 时，package-local Hook 不会只凭
Host watch 的 target 名称放行。成功 aggregation 会在 stable Builder session 中原子发布每个
target 的 Pub resolution、authored input 与 managed output 精确指纹；Hook 重新计算当前 Package
字节并全部匹配后复用该 cycle。build/resolution 开始时旧证据即失效；target 缺失、旧版 watch、
指纹不匹配、失败、退出或超时仍 fail-closed，且不会启动冲突 one-shot。设置
`CCROUTER_DISABLE_PACKAGE_WATCH_REUSE=1` 可恢复原有拒绝路径做 A/B。stale、损坏或 build-root
不匹配的 `builder-status.json` 不会被信任。
SDK 切换或升级后需要重新检查 `pub-hook status`。详细语义见
[`docs/CCRouter-cli-pub-hook.md`](docs/CCRouter-cli-pub-hook.md)。

生成目录统一为：

```text
lib/src/ccrouter_generated/
├── ccrouter_host.api.g.dart # Host 稳定聚合入口，仅 Host Package 生成
├── <package>.contracts.api.g.dart # Contracts Package 的稳定 Route Contract 入口
├── binding/     # Flutter 页面构造 bridge
├── command/     # Command Handler registration bridge
├── component/   # 自动 Registrar、Manifest、组件 Route/Service API
├── contract/    # 独立 Pure Dart Route/Service Contract
├── event/       # Event Subscription registration bridge
├── host/        # Package Bundle 与 Host 内部装配胶水
├── init_task/   # InitTask registration bridge
├── metadata/    # Package Index、Host routes、可读 Catalog
├── route/       # 组件内部 Route contract/registration bridge
└── service/     # 简单 Service Provider registration bridge
```

并非每个 Package 都会生成全部子目录；Package Bundle 与 Host 聚合代码按 Package 角色写入 `host/`。

页面或简单 Service 新增后只需添加注解并重新执行 `generate`；不要手写生成文件、逐项修改
Registrar 或添加 generated `part`。没有任何生成能力的 Package 不创建
`lib/src/ccrouter_generated/`；清理最后一项能力后，CLI 会移除仅含受管文件的空目录，但保留
任何未知或手写文件。

详细生成规则见 [`packages/ccrouter_generator/README.md`](packages/ccrouter_generator/README.md)。
生成性能、混合能力压力模型和优化前后数据见
[`docs/CCRouter-generator-performance-report.md`](docs/CCRouter-generator-performance-report.md)；
Package Graph 变化后的正确性优先调度和团队构建加速方案见
[`docs/CCRouter-build-runner-optimization-plan.md`](docs/CCRouter-build-runner-optimization-plan.md)。

## 测试

框架使用者的测试能力统一放在 `ccrouter_test`，生产代码不要访问 Runtime 私有构造器。测试至少覆盖 Route Intent、Interceptor、PopGuard、Scope 销毁、Command 取消/超时、Event 失败隔离、InitTask DAG 和 Host/Outlet 混合导航。

Fragment Widget 测试可从 `package:ccrouter_test/ccrouter_ui_test.dart` 导入
`CCUIFragmentTestHost`，在 `testWidgets` 内调用单次 `run(body, unmount: ...)`。
它复用完整生成 Assembly 和真实 Renderer，先等待卸载，再等待默认 Host shutdown；body、
卸载或关闭失败时继续清理，保留最早错误与堆栈。已有默认 Host、Zone overlay 或重叠运行会
被拒绝；普通 `CCRouterTestHost` 的 Zone overlay 仍不切换 UI catalog。
完整用例见 [UI 测试指引](skills/ccrouter-integration-development/references/ui-fragments.md#testing-with-the-real-host)。
调用前注册 `addTearDown(host.dispose)`：测试超时不会取消 Dart Future，独立的幂等清理
可以在 body 尚未结束时释放 Host。正常结束与 teardown 共用同一次清理，后续调用在自己的
Zone 中返回相同结果；旧 body 完成后不会重复卸载或关闭替换 Host。每次清理 Future 均须
处理，已断言清理错误的测试也需在 teardown 处理该错误；卸载回调须能自行结束。

`CCRouterTestHost.dispose()` 的并发、同步重入和后续调用都等待同一次清理，并在各调用者的 error Zone 中交付原始失败与堆栈。每个调用者都应处理自己返回的 Future；若测试已主动验证清理失败，后续 teardown 也应显式验证该失败。资源的 `dispose` 不得等待所属 Host 的清理，否则会等待自身。

框架遗留的调用、构造和导航 Zone 仅保留身份与生命周期信号，不通过其身份或构造所有者强持有已结束的 Runtime、Scope 或 RouteEntry。旧调用链的取消校验仍保留；业务自行捕获的对象、Timer 和订阅仍需业务管理。

完整回归：

```bash
fvm dart analyze
fvm flutter test packages/ccrouter_test/test
fvm dart test --concurrency=1 packages/ccrouter_test/generator_test
fvm flutter test demo
fvm dart test demo/modules/analytics/test demo/modules/analytics_firebase/test
fvm flutter test demo/modules/analytics_flutter/test
fvm dart run --verbosity=error ccrouter_generator:ccrouter generate demo --check
```

## API 边界

业务和组件代码应遵守：

- 只通过 `CCRouter.navigator` 导航 CCRouter 管理的页面。
- 只通过生成的 Intent 调用静态已知路由；动态地址使用 `open`。
- 不访问 `CCRouterRuntime`、`CCScope`、Registry 内部表、Adapter Controller 或销毁入口。
- 不从业务代码导入 `ccrouter_host.dart`、`ccrouter_core/src/*` 或生成 binding/package/host 文件。
- 不把 Registrar、Manifest、页面实现或组件 private 类型当作跨组件契约。
- 不手工 dispose 框架拥有的 Service、Adapter 或 Route Scope。
- 不在 Interceptor、Aspect、Lifecycle callback 中同步递归导航。
- 不把完整 URI、Token、Extra、参数或返回对象写入日志和 Telemetry。

生成器与 Analyzer 会尽量把 Route ID、Pattern、Codec、参数、跨 Package import 和内部 API 误用提前到构建期，但 `src` 目录本身不是 Dart 的强私有边界；CI 必须保留 analyze 与 `generate --check`。

Analyzer 对跨 Package generated 内部引用检查 import/export 的每个条件 URI；对能证明框架
身份的 Route/Contract，提前诊断直接字面量 placement ID、自引用父路由及重复/非法 policy ID。
计算常量、未知表达式、父链闭包与 Host/Shell/Outlet 装配仍由 Generator/Validator 判定。

## AI 集成开发 Skill

仓库提供两套互补的 Skill：

- [`skills/ccrouter-integration-development/SKILL.md`](skills/ccrouter-integration-development/SKILL.md)：业务组件与 Host 集成。
- [`skills/ccrouter-cli-development/SKILL.md`](skills/ccrouter-cli-development/SKILL.md)：生成、查找、清理、脚手架、校验，以及尚未实现 CLI 命令时的受控 AI 辅助流程。

集成 Skill 会强制 Agent：

- 先判断应使用 Route、Service、Command、Event 还是 InitTask。
- 页面导航统一走 `CCRouter.navigator`。
- 正确区分 Interceptor、PopGuard、Aspect 和页面生命周期。
- 遵守 Host SPI、组件实现与 contracts Package 的依赖边界。
- 不虚构当前尚未实现的 Action Pipeline 或动态组件；Command/Event/InitTask 生成能力与 Service Proxy 只使用当前支持的显式声明和方法矩阵。
- 生成后执行 analyze、针对性测试与 `generate --check`。

CLI Skill 覆盖已经实现的 `generate`、`find`、`clean`、七类 `create` 脚手架（含显式 UI Contract）、
`analyzer status/doctor/install/upgrade/uninstall` 和显式 `pub-hook` 管理。Contract
Scaffold/Promotion/Migration、alias 迁移和扩展生成失败诊断目前仍是 AI 辅助工作流，不是可直接
调用的 CLI 命令；五类 Contract 版本兼容核心门禁已经由生成器、Host 聚合和 Runtime 自动执行。
AI 辅助的迁移操作先说明影响和 dry-run；已有明确授权时继续实施，只有超出授权范围或仍有
关键选择时才询问，不反复确认已批准的修改。AI 开发可使用
`generate <host> --watch=auto --machine` 消费 NDJSON 状态；结束任务前仍运行
`generate <host> --no-cache --check`，不能把 watch 成功当作 CI 权威门禁。

将下面**两个完整目录作为一套安装包**，从同一框架版本复制或同步到集成工程的 `skills/` 下，
保留它们的相邻关系、`references/` 和 `agents/`，不要只复制单个 `SKILL.md`：

```text
skills/
├── ccrouter-integration-development/
│   ├── SKILL.md
│   ├── agents/
│   └── references/
└── ccrouter-cli-development/
    ├── SKILL.md
    └── agents/
```

必需的场景评估、能力选型、Analyzer 手工接入和 CLI 流程都在这套目录内；无需复制框架的
`docs/`、Demo 或生产源码。远端设计链接只是可选背景，离线不影响必需流程。SDK、API 或 CLI
版本不同时，以消费工程实际依赖和命令帮助为准，不因 Skill 示例自动升级依赖。
若客户端采用其他 Skill 搜索目录，将两个目录一起放入其同一个父目录。
然后在集成工程的 Agent 规则中加入：

```text
When implementing or reviewing Flutter features that use CCRouter, read and
follow skills/ccrouter-integration-development/SKILL.md.

When generating, validating, locating, cleaning, scaffolding, or planning a
Contract migration, also read and follow
skills/ccrouter-cli-development/SKILL.md.
```

支持显式 Skill 调用的客户端也可以直接使用：

```text
$ccrouter-integration-development 为订单组件新增详情页，并返回类型安全的确认结果。
$ccrouter-cli-development 检查并安全规划订单详情页的生成与跨组件 Contract 提升。
```

Skill 使用主文件和按需 reference，既适合日常编码，也可用于代码审查。框架公开 API、生命周期、错误语义、生成命令、支持状态或推荐 Demo 用法发生变化时，维护者必须同步审查本 README 的中英文版本、Integration/CLI Skill 及其 references。

维护者在框架仓库执行 `fvm dart run tool/skill_bundle_check.dart`：它只复制这两个目录到临时
消费目录，检查必需引用不越界，并对照真实 CLI 帮助校验命令和参数。该检查不会执行文档中的
清理、Hook 安装或迁移命令，也不能替代关键示例的编译验证和 AI 实际使用评估。
关键示例与安装故障边界通过 `fvm dart test tool/test/skill_bundle_check_test.dart` 回归：
测试直接提取文档代码，使用实际依赖分析，并确认旧初始化参数和缺失方法实现会被拒绝。

## 进一步阅读

- [`CHANGELOG.md`](CHANGELOG.md)：当前未发布变更
- [`SECURITY.md`](SECURITY.md)：安全问题报告边界
- [`docs/README.md`](docs/README.md)：当前能力状态与全部文档职责索引
- [`docs/CCRouter-release-readiness.md`](docs/CCRouter-release-readiness.md)：正式发布阻塞项、门禁与发布顺序
- [`demo/README.md`](demo/README.md)：可交互能力清单和真机验证方式
- [`docs/CCRouter-v0.1-architecture.md`](docs/CCRouter-v0.1-architecture.md)：总体架构
- [`docs/CCRouter-route-design.md`](docs/CCRouter-route-design.md)：路由设计
- [`docs/CCRouter-component-framework-comparison.md`](docs/CCRouter-component-framework-comparison.md)：与其他组件化框架的能力对比和后续缺口
- [`docs/CCRouter-service-lifecycle-design.md`](docs/CCRouter-service-lifecycle-design.md)：Service 生命周期设计
- [`docs/CCRouter-service-proxy-generation-design.md`](docs/CCRouter-service-proxy-generation-design.md)：跨组件 Service Proxy 生成设计
- [`docs/CCRouter-command-design.md`](docs/CCRouter-command-design.md)：Command 设计
- [`docs/CCRouter-event-design.md`](docs/CCRouter-event-design.md)：Event 设计
- [`docs/CCRouter-initialization-task-design.md`](docs/CCRouter-initialization-task-design.md)：InitTask 设计
- [`docs/CCRouter-core-principles-audit.md`](docs/CCRouter-core-principles-audit.md)：核心价值回归
- [Contract 版本与兼容规范](docs/CCRouter-contract-compatibility.md)：版本范围、指纹与三层兼容门禁
- [后续工作与触发条件](docs/CCRouter-future-work-plan.md)：未完成工作，不重复发布阻塞表
- [文档合并归档](docs/archive/20261024-consolidation/README.md)：历史计划、验收快照与现行映射

设计文档用于解释约束与演进方向；实际可用 API 以当前 public barrel、生成器校验和 Demo 回归为准。

### 第三方导航与非 Route UI 诊断

Host 可使用 `backend.adapter.foreignRouteBridge`（Host-only `CCForeignRouteBridge`）
上报独立第三方 Navigator 的 push/replace/pop/remove，或通过 pushOpaque/removeOpaque
上报 Overlay、菜单等非 Route UI。句柄只用于诊断，不导航，不创建 Route Entry、Scope 或结果；
重复、跨 Bridge 或销毁后的句柄会被拒绝。普通 Managed Navigator 上的 foreign Route 自动观察，
不应再手动重复上报。Adapter 销毁使句柄失效并释放所有 callback。
