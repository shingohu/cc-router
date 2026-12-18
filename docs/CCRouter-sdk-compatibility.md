# CCRouter SDK 兼容性验证

## 文档状态

- 版本：v0.1
- 状态：持续验证记录，不是对所有 Flutter 平台和版本的永久承诺
- 范围：Dart/Flutter SDK、原生 Managed Backend、Generator 和 Demo 路由回归
- 2026-10-04 补充[Flutter / Dart 升级同步计划](CCRouter-sdk-upgrade-plan.md)：包含独立 Analyzer、
  工具身份/只读组件、Hook、DevTools 与最低消费者门禁；该计划不代表目标 SDK 已升级或通过。
- 最新源码回归与各日期的平台证据见[验证索引](validation/README.md)；下文 SDK 安装及较早
  smoke 记录不自动延续到当前源码，也不能替代最低 SDK 的独立消费者验证。

## 当前约束

标准 Flutter 最低支持 **3.44.9**。根 Workspace 及直接依赖 Flutter SDK 的包均声明
`environment.flutter: ">=3.44.9"`。纯 Dart 包保留独立的 Dart 约束。

| 适用范围 | Dart 声明 | Flutter 要求 |
| --- | --- | --- |
| `ccrouter`、`ccrouter_ui`、`ccrouter_devtools`、`ccrouter_test`、DevTools Extension | `^3.10.0` | `>=3.44.9` |
| `ccrouter_core`、`ccrouter_contracts`、`ccrouter_generator`、`ccrouter_devtools_protocol` | `^3.10.0` | 无 |
| Demo Host、Order Example | `^3.11.5` | `>=3.44.9` |

## 本机 SDK 矩阵

| 用途 | FVM 标识 | Flutter | 配套 Dart |
| --- | --- | --- | --- |
| 标准 Flutter CI 基线 | `3.44.9` | `3.44.9` | `3.12.2` |
| Demo OHOS | `ohos/oh-3.44.9-release` | `3.44.9+ohos-1.0.0` | `3.12.2` |

## 验证命令

每个 SDK 使用独立工作区和构建缓存。在仓库根目录显式选择标准 Flutter 基线。
验证 OHOS 时，将下列命令的 FVM 标识换成 `ohos/oh-3.44.9-release`。
根目录未提交 `.fvmrc`，Demo 的版本选择只在其目录树内生效。

```sh
fvm spawn 3.44.9 --version
CCROUTER_PUB_HOOK_DISABLE=1 fvm spawn 3.44.9 pub get
fvm spawn 3.44.9 test --no-pub --enable-vmservice packages/ccrouter_test/test
fvm spawn 3.44.9 test --no-pub demo
```

使用同一 Flutter SDK 配套的 Dart 运行静态分析、Generator 回归和实际 Host 生成检查。
若使用下列命令，先确认根目录 `fvm flutter --version` 与本次解析使用的版本一致。

```sh
fvm dart analyze packages
fvm dart test --concurrency=1 packages/ccrouter_test/generator_test
fvm dart run ccrouter_generator:ccrouter generate demo --no-cache --check
fvm dart run ccrouter_generator:ccrouter generate demo/modules/order/example --no-cache --check
```

根 Workspace 只负责聚合依赖。Generator 测试会修改真实 Demo 夹具，应与同一工作区内的
生成和分析任务串行执行。切换 SDK 后重新解析依赖，避免复用其他版本的
`.dart_tool/package_config.json` 或 `build/unit_test_assets`。

标准 Flutter 和 OHOS Fork 须分别验证。框架及 Demo 测试不能覆盖平台构建和真机行为。

## 已验证范围

- Core / Contracts 的纯 Dart 路由解析、拦截、并发和生命周期测试不依赖 Flutter UI。
- Flutter 测试覆盖原生 Managed Adapter、Page/Route Factory、Host/Outlet、Dialog/BottomSheet、
  Shell、StatefulShell、系统返回和资源销毁。
- Generator 测试覆盖 Analyzer、build_runner、Package Index、Catalog、源码定位和生成物校验。
- 2026-10-23 已移除 GoRouter 依赖；历史 SDK 结果只代表当时版本，当前回归见
  [退役记录](validation/go_router_retirement_20261023.md)。

### 2026-12-18 Navigator 行为与重建范围

在 `392c9a97eedd` 加本地待提交改动的两个独立工作副本中，分别使用标准 Flutter
`3.44.9` 和 OHOS Flutter `3.44.9+ohos-1.0.0`。两套 SDK 的框架测试各通过 1,889 项，
Demo 各通过 188 项，Workspace 静态分析均无问题。两份副本的框架、Core、Demo 源码和
相应 Flutter 测试与本轮工作区一致。

```sh
CCROUTER_PUB_HOOK_DISABLE=1 fvm flutter pub get --offline
fvm flutter test packages/ccrouter_test/test --no-pub --timeout 2m --concurrency=2 -r expanded
fvm flutter test demo --no-pub --timeout 2m --concurrency=2 -r expanded
fvm dart analyze
```

标准 Flutter 首轮 `component_test.dart` 中的 Service 超时测试未进入调用回调。
保持 10 毫秒阈值，单独复跑该文件 41 项通过，随后框架全套复跑通过。未确认首次失败原因。

在[生命周期测试](../packages/ccrouter_test/test/page_lifecycle_test.dart)中，
原生 Page 被弹窗覆盖再露出时，Mixin 和 Listener 各自的额外重建从 2 次降到 0 次，
hide、show 各交付一次。[导航环境测试](../packages/ccrouter_test/test/navigation_environment_test.dart)
分别改变键盘、尺寸、亮度、CupertinoTheme 和语言，Material 与 Cupertino 弹窗调用方的
额外重建分别从 1 次、3 次降到 0 次。替换 Host 时，一次性查询的调用方从 1 次降到 0 次，
显式订阅仍能更新。计数只覆盖这些 Widget 测试场景。本轮未验证真机帧耗时、原生打包或
Generator 全套回归。

### 2026-12-17 Flutter 下限调整

将 Flutter 下限调至 `3.44.9`，在独立工作区验证本次 SDK 变更：

| SDK | 验证结果 |
| --- | --- |
| 标准 `3.44.9` | 框架 1,783 项、Demo 188 项通过。两个 Demo Host 的生成物检查通过 |
| OHOS `3.44.9+ohos-1.0.0` | 框架 1,783 项、Demo 188 项通过，未验证设备构建 |
| 标准 `3.41.9` | Workspace 和独立 Flutter 应用均在 Pub 解析时按预期拒绝低于下限的 SDK |

独立应用通过本地路径接入 `ccrouter`，使用标准 Flutter `3.44.9` 解析成功。
本次适配修复了 `onDidRemovePage` 先于 `didPop` 触发时页面返回值丢失的问题，
并让 Demo 在单双栏切换时保留列表 Navigator 的父级结构，避免语义树断言失败。

### 早期验证记录

2026-09-22 本机多 SDK 验证历史快照如下。表中的测试数量保留当次执行口径，用于证明这些
SDK 组合在当时通过，不代表当前测试套件总数：

| SDK | 验证结果 |
| --- | --- |
| OHOS `3.41.10-ohos-1.0.0` | 默认完整回归通过：Workspace analyze、Generator 130 项、Flutter 测试 244 项、Demo 22 项、生成 `--check` |
| 标准 `3.41.9` | 执行独立 `pub get` 后，`ccrouter_test` Flutter 测试 244 项通过 |
| 标准 `3.44.9` | 独立临时工作区执行 `pub get` 后，`ccrouter_test` Flutter 测试 244 项通过 |
| 标准 `3.47.2` | 独立临时工作区执行 `pub get` 后，`ccrouter_test` Flutter 测试 244 项通过 |

此前在同一工作区并行切换 SDK 时出现的 `ink_sparkle.frag` 失败发生在 Flutter Material
shader 资源加载，不是 CCRouter 断言失败；隔离每个 SDK 的 `.dart_tool` 和 `build` 后，
3.44.9 与 3.47.2 均通过完整 244 项测试。兼容性回归必须遵守独立构建缓存和串行执行规则。

2026-10-03 当时默认 OHOS SDK 已追加通过 Generator `272/272`、增量生成及
`--no-cache --check` 回归；该结果没有重新执行上述全部标准 Flutter SDK 组合，因此不覆盖或
伪装成新的多 SDK 矩阵。正式 RC 需要按本节命令重新建立同一提交上的完整兼容性快照。

2026-09-29 在当时的 FVM OHOS SDK 的 macOS 主机上追加平台构建 smoke：

| Target | 命令 | 结果 |
| --- | --- | --- |
| macOS | `fvm flutter build macos --debug` | 通过，生成 Debug `.app` |
| iOS Simulator | `fvm flutter build ios --simulator --no-codesign` | 通过，生成 Simulator `.app` |
| Android | `fvm flutter build apk --debug` | 通过，生成 debug APK |
| Web | `fvm flutter build web` | 通过，Wasm dry-run 和 Web 构建通过 |
| OHOS | `fvm flutter build hap --debug` | 通过，生成 signed `.hap` |

这些是当时 SDK/主机的编译 smoke，不等同于真机手势、Deep Link、原生窗口或长期 RSS 结论；
真机和多窗口仍需按目标设备单独运行 Demo 手工/自动用例。

## 不应过度宣称的范围

- OHOS Flutter Fork 与标准 Flutter 的平台实现不同；标准 Flutter 通过不代表 OHOS 平台窗口、
  Deep Link 或系统返回行为完全一致。
- 当前没有把 macOS、Windows、iPadOS 原生多窗口生命周期纳入兼容承诺。
- 当前没有用真实 RSS/Heap 数值证明长期无内存增长；资源释放以生命周期测试、活动 Entry、
  pending navigation 和 Adapter 栈清空为确定性证据，长期 RSS 需要在目标应用和平台单独采样。
- FVM 缓存中的版本可用于本机回归，但发布兼容范围仍由各 Package `environment.sdk`、依赖
  约束和实际测试结果共同决定。

## 维护规则

1. 修改 Core、Contracts、Generator、Managed Adapter 或生成器输出协议后，至少重跑默认 OHOS
   SDK 的完整命令集。
2. 修改 Flutter Page、Adapter、生命周期或 Demo Host 后，补跑标准 Flutter 3.44.9 的
   `ccrouter_test` Flutter 测试；若涉及平台插件或平台目录，再执行对应平台构建。
3. 升级 Dart、Flutter 或 Backend 后，记录版本、命令和失败阶段；不能只记录“能编译”。
4. 新增 API 的性能变化先运行两个现有 scaling benchmark 和并发回收 benchmark，再决定是否
   调整实现或门禁阈值。
