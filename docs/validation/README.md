# CCRouter 验证证据索引

更新日期：2026-12-18。这里集中导航验证记录，不替代[当前能力矩阵](../README.md)或
[发布门禁](../CCRouter-release-readiness.md)。每份报告只证明其注明源码、命令、设备和范围；
旧失败由后续修复报告闭环，不删除失败证据，也不改写历史测试数字。

## 最新源码自动化证据

[2026-12-18 Navigator 行为与重建范围](../CCRouter-sdk-compatibility.md#2026-12-18-navigator-行为与重建范围)
记录 main 分支标准 Flutter 与 OHOS Flutter 的框架、Demo、静态分析、失败复跑及隐式依赖重建计数。

[2026-11-20 main 0.4.0 → Flutter 3.47.9 集成](20261120-main-to-flutter347/report.md)：
在独立集成分支保留现代工具链、平台/Web 修复并合入 main，重新生成 Portable State；
本次回归与 Plugin 两阶段 pin 分发单独记录。

[2026-11-19 Event Contract alias 与多轮 review（本地）](20261119-event-alias/report.md)：
补齐可选 alias，保留默认方法与指纹兼容；覆盖真实 Host 撞名/恢复、导入与重复注解、
外部 metadata、Plugin 和框架回归。[两阶段发布补充](20261119-event-alias/pin-release.md)
记录获授权后的远端来源、Demo pin 与真实 LSP 验证；GUI 会话未验证。

[2026-11-18 Client 名称与 Contract 版本校验收口（本地）](20261118-contract-validation/report.md)：
统一 Object 保留名约束与 SemVer 解析，保留 RED/GREEN、完整套件结果和运行边界。
Demo 的远端 Plugin pin 尚未同步；本地源码验证不代表 GUI IDE 或远端版本验证。

[2026-11-18 UI Fragment 参数统一与 Demo Plugin pin](20261118-ui-fragment-parameters/report.md)：
统一 Contract/Dependency 默认参数和 alias 推导，消费方自动记录精确版本；框架 1719 项、
Demo 118 项、Plugin 213 项、UI Generator 专项 139 项通过。保留 doctor 旧缓存 advisory、
两阶段 pin 来源与实际 Demo LSP 重启后的诊断/修复证据；GUI IDE 会话未验证，Generator
专项不代表完整 Generator 套件。

[2026-11-17 OHOS oh-3.47.9-dev 验证](20261117-ohos-3479-dev/report.md)：
固定官方开发分支修订 `a9e95461`，恢复浅克隆缺失的版本标签后，Pub、框架 1719、Demo 188、
生成检查、Plugin LSP 与未签名 Debug/Release HAP 通过。实际自报 3.47.7 canary / Dart 3.13.5，
独立 Portable State、原生插件缺口和真机待验单独列明，不能当作稳定版或完整应用认证。

[2026-11-17 Flutter 3.47.9 完整性评估](20261117-flutter-3479-readiness/report.md)：
干净副本补齐 Android/iOS/macOS/Web 编译与 DevTools 构建；Chrome 实测发现 Runtime
初始化的随机数上限阻断，保留临时最小修复的 RED/GREEN。原生工程自动迁移、旧 Plugin pin、
实际 SDK Hook 与 OHOS 分别列出，未把构建成功视为完整运行验收。

[2026-11-17 Generator / Plugin 语义补齐](20261117-generator-plugin-followup/report.md)：
真实 LSP 复现 UI-only 文件的解析触发缺口，验证未保存修复和 Analyzer 13 → 8.4 的真实
metadata/Owner/Quick Fix 边界；保留独立依赖图，Demo 远端 pin 与当前 IDE 加载另列发布待办。

[2026-11-04 build_runner 2.16.1 升级](build_runner_upgrade_20261104.md)：上游 #5079
stock A/B、Analyzer 13 / build 4 / formatter 迁移、watch 产物恢复与 Flutter 3.47 兼容回归。
原诊断报告与新分支验证分开保存，旧 OHOS SDK 的 meta pin 冲突和未覆盖的发布范围单独列明。

[2026-10-26 核心价值回归](20261026-core-value-regression/report.md)：13 项价值逐条核对，
区分本轮新执行和同源码全量证据；补齐 CLI schema 规则，恢复历史快照，并执行 API
反向分析、模块/应用、有界并发/长运行和诊断容量检查。

[2026-10-26 UI Action 扩大循环审查](20261026-ui-action-review/report.md)：数据闭包、
类型身份、默认值/导出、校验预算、metadata 版本、Runtime 快照及旧回调撤销；保留 RED/GREEN
和复审轮次，包含可观察的复杂度限制及 IDE 缓存边界。

[2026-10-25 至 26 sealed Action 与嵌套联合](20261025-ui-action-unions/report.md)：独立 schema 3、
旧 enum/DTO 对照、字段继承/const super、跨包/part/Portable 分发、真实 Server 与两阶段 pin。
首次失败、环境干扰和 GUI IDE 缓存边界单独保留。

[2026-10-25 Managed 装配与健康诊断循环审查](20261025-managed-health-review/report.md)：
统一推荐 Host 路径和只读健康摘要，修复装配重入、清理屏障／首错、快照顺序及观察背压。
框架 1599 项、Demo 114 项、DevTools／协议 24 项通过；保留红灯及旧超时夹具首次失败记录。

[2026-10-24 main 与 Managed 分支整合](20261024-main-integration/report.md)：保留历史与
`0.1.0` 标签，吸收 Route Service generation 隔离和快照只读边界；保留 Managed 导航与
退出 Scope 生命周期。包含 RED、首次命令失败、最终自动化与未覆盖范围。

[2026-10-24 诊断与 DevTools 修复](20261024-diagnostics/report.md)：失败 Host/Outlet 与恢复链归属、
取消告警、历史完整性、Sink 健康、非导航刷新及 optional 协议兼容；包含检查失败和复核边界。

[2026-10-24 遗留项收口](20261024-closure/report.md)：Demo Cupertino 正文、小屏标题、
遗留文案与图标资源修复，验收材料可逆脱敏，以及华为同引擎固定场景复测。

[2026-10-24 核心价值收口回归](20261024-core-value-final/report.md)：按 13 条约定复核框架、
生成、隔离 Plugin、Demo/独立 Host、工具、API 边界与压力场景。Generator 全量 668 项
通过、1 项远端 smoke 跳过；敏感信息门禁失败及真机遗留待办在报告中独立列明。

[2026-10-24 Host / Outlet 绑定导航与实现后 review](20261024-scoped-navigator/report.md)：
新增 `CCRouter.navigatorOf(context)`，修复真实 `default` Host 的归属歧义；
框架 1,411 项、Demo 113 项通过，包含旧对象换代拒绝和 Context / Runtime / Navigator GC 验证。

[2026-10-24 Managed 工具链接入修复](20261024-managed-tooling/report.md)记录 Generator 脚手架、
隔离 Analyzer、真实 LSP 和独立消费者验证；与下方 Runtime 回归的范围分别计数。
后续[两阶段推送与 Demo Plugin pin 验证](20261024-managed-tooling/pin-release.md)记录远端来源、
bootstrap 加载验证及现有 IDE 缓存边界。

[2026-10-24 外部导航等待与所有权修复](20261024-backend-wait-fixes/report.md)记录此前专项，
包含修复前失败、修复内容与原始日志：

| 项目 | 该轮结果与边界 |
| --- | --- |
| Flutter 框架、Demo 及报告所列模块 | 1537 项通过，包含 96 项新增边界回归 |
| 应用侧 analytics / analytics_firebase 与 tool Dart suite | 55 项通过；应用示例不是框架埋点能力 |
| Generator Contract/API 隔离专项 | 4 项通过；未重跑 Generator 全量或独立 Analyzer Plugin suite |
| 静态分析 | 无问题 |
| Demo Builder `--no-cache --check` | 6 组件、34 路由、11 Packages 一致；保留 build_runner 增量状态，不是冷构建基准 |
| Monkey / 返回组合 | 3 个固定 seed，每个 120 步；含重复/取消 iOS 侧滑等 Widget/桥接回归 |

该轮未重做 macOS 实窗、Android/iOS 真机手势、原生 heap 或长期性能。上述结果不证明当前
所有平台均无缺陷、不证明性能优于旧架构，也不自动关闭发布阻塞项。

## 真实平台与功能覆盖

[2026-10-24 Android Native 分配归因](20261024-native-attribution/report.md)：匹配 Engine
符号、完整随机负载 trace、诊断开关对照及不初始化 CCRouter 的纯 Flutter 字体复现。
原生字体分配、诊断开销和框架 Owner 分开归因；不延续旧 trace 的丢失数据。

[2026-10-24 华为 Android 真机 30 分钟 Monkey](20261024-huawei-monkey-30m/report.md)：
Profile 构建、内存/CPU/Flutter 帧、真实 UI 问题及系统录屏/温控干扰分段记录；
内存增长和长帧仍有待定位项，不能据此宣称零泄漏或全功能通过。

| 日期 | 记录 | 适用范围 |
| --- | --- | --- |
| 2026-10-23 | [Host 事件身份修复与 macOS 复验](20261023-host-event-identity-fixes/report.md) | 多轮同 ID 重开、旧请求、双 Host、自适应 Outlet；包含真实窗口通过记录 |
| 2026-10-23 | [macOS 生命周期原始失败](20261023-macos-host-lifecycle-acceptance/report.md) | 保留 P1/P2 复现及快照；修复和通过证据见上一行 |
| 2026-10-22 | [全量能力与 macOS 实窗矩阵](managed_full_review_20261022.md) | 能力、Demo 入口、当时自动化与桌面操作的逐项映射 |
| 2026-10-22 | [Managed 平台验收](managed_navigation_platform_acceptance_20261022.md) | macOS、Android（含三星）、iOS 真机/Simulator；各平台结论与未覆盖项分别列出 |
| 2026-10-22 | [重构功能对齐审查](managed_functional_parity_review_20261022.md) | 迁移期缺口与边界快照，不能独立代表当前缺口仍存在或均已关闭 |
| 2026-10-15 | [三星预测返回原始记录](android_predictive_back_samsung_20261015.md) | 旧 Backend/开关对照的历史证据；不是当前 Managed 真机验收入口 |

GoRouter 比较仅作历史证据，兼容包与入口已删除。当前运行方式见[Demo README](../../demo/README.md)。

## 2026-10-23—24 边界审查与修复记录

以下按主题归档，同一天内不从目录名称推断执行先后或源码身份。原始审查、修复与日志
分别保留；最终源码回归入口见上方 2026-10-24 报告。

| 主题 | 原始审查 | 修复/验证 |
| --- | --- | --- |
| Pop 等待、初始栈身份、Host Zone | [审查](20261024-pop-wait-review/report.md) | [修复及扩大回归](20261024-backend-wait-fixes/report.md) |
| 独立等待者、跨 Host Entry、预测返回观察 | [审查](20261023-independent-waiter-review/report.md) | [修复](20261023-independent-waiter-fixes/report.md) |
| 挂起工作、Host 聚合所有权 | [审查](20261023-pending-work-review/report.md) | [修复与 main 对照](20261023-pending-work-fixes/report.md) |
| Zone 保留与清理屏障 | [审查](20261023-construction-retention-review/report.md) | [修复](20261023-zone-retention-fixes/report.md) |
| 已结束调用与同步交付 | [审查](20261023-completed-invocation-review/report.md) | [修复](20261023-completed-invocation-fixes/report.md) |
| Session 准入、跨 Zone Resume | [审查](20261023-session-resume-review/report.md) | [修复](20261023-session-resume-fixes/report.md) |
| 同步重入与异步交接 | [审查](20261023-reentrant-boundary-review/report.md) | [修复](20261023-reentrant-boundary-fixes/report.md) |
| Host 换代与资源接管 | [扩大场景审查](20261023-expanded-scenario-review/report.md) | [修复](20261023-host-incarnation-fixes/report.md) |
| 来源隔离、异步 Host 归属 | [审查](20261023-partition-origin-review/report.md) | [修复](20261023-partition-origin-fixes/report.md) |
| 共享执行、订阅身份、UI/Contract 生命周期 | [启动与 Zone 审查](20261023-startup-zone-review/report.md)、[UI/观察者审查](20261023-ui-observer-contract-review/report.md) | [修复](20261023-shared-lifecycle-contract-fixes/report.md) |
| 返回、平台入口、渲染与可见性 | [交叉场景审查](20261023-cross-scenario-review/report.md) | [操作所有权](20261023-operation-ownership-fixes/report.md)、[Renderer/Back](20261023-renderer-back-fixes/report.md)、[导航生命周期](20261023-navigation-lifecycle-fixes/README.md) |

## 迁移、接入与较早专项

- [GoRouter 退役与原生 Managed 回归（2026-10-23）](go_router_retirement_20261023.md)。
- [框架与应用职责收口（2026-10-23）](20261023-framework-boundaries/README.md)。
- [应用侧埋点迁移（2026-10-23）](20261023-application-analytics/README.md)。
- [UI Fragment 独立接入技术验证（2026-10-20）](ui-fragment-adoption-20261020/README.md)。
- [消费者最小闭环（2026-10-19）](consumer-adoption-20261019/README.md)。
- [导航历史与容量（2026-10-19）](navigation-history-capacity-20261019.md)。
- [Diagnostic Sink 背压与 Host 清理（2026-10-19）](diagnostic-sink-backpressure-20261019.md)。
- [完整审查（2026-10-15）](20261015-full-review/REPORT.md)与[后续修复（2026-10-16）](20261015-full-review/FIXES-20261016.md)。

## 证据维护规则

- 新回归报告链接原始日志、失败与修复，注明实际覆盖的 suite；无效命令不算执行通过。
- 真实窗口、系统手势、构建 smoke、Widget 回归和性能/heap 分开记录，不能相互替代。
- 后续修复新增前向链接或索引，不重写旧报告的源码身份、失败事实、测试数和设备结果。
- README 与专项契约引用本索引或对应报告；完整日志保留在原目录，不复制成多份状态表。
- 保存日志前运行 `node tool/sanitize_validation_evidence.mjs` 检查本机路径；需要归一化时
  加 `--write`，工具先将所有原件备份到仓库外再修改，包含 tracked 和未追踪验收文件。
  仅做路径归一化，不能替代敏感信息扫描。提交前执行
  `fvm dart tool/release_sensitivity_check.dart --include-untracked`，暂存后仍执行原 tracked 门禁。
