# Capability Decisions

Use this guide before selecting an API. Start from the business semantics, not from which API is easiest to call.

## Before Selecting a Framework Capability

A capability can expose an ordinary narrow Client/interface when its Owner,
construction, lifetime and dependency direction are already explicit. A second
consumer or a native plugin does not itself require a CCRouter Service or a new
contracts Package. Use Service when framework Scope, asynchronous readiness,
resolution or generated cross-component dependency validation adds needed
semantics. Plain calls do not receive those checks, tracing or cancellation
semantics automatically; the component must own them where needed.

Likewise, a local operation can remain a method or injected callback. Choose
Command only when its single-owner dispatch/result semantics are needed, and
Event only for independent fact subscribers. Do not use ordinary APIs to bypass
an already selected managed Route, Service or message contract.

## Primary Capability Matrix

| Need | Use | Do not use |
| --- | --- | --- |
| Embed another component's local business UI | Optional typed UI Fragment | Widget-returning Service or fake Route |
| Show a page/modal and optionally return a result | Route | Service or Event as navigation |
| Repeated methods, state reads, owned resource | Narrow Client; Service when framework Scope/readiness/resolution is needed | Command per getter or unowned global state |
| Typed local data with explicit account/environment/device isolation | Owning storage API + namespace value object; Service if framework-managed | Unscoped global Map or EventBus |
| Ask one owner to perform work | Command | Event when success matters |
| Announce a fact after it happened | Event | Command fan-out |
| Run startup work once with dependencies | InitTask | Page lifecycle callback |
| Decide whether navigation may proceed | Interceptor | Aspect or page callback |
| Decide whether current route may leave | PopGuard/`PopScope` | Navigation Interceptor |
| Observe navigation timing/outcome | Aspect/diagnostic listener | Interceptor |
| Observe current PageRoute and app foreground | Page lifecycle | Service ownership |

## Route

Choose Route when the user enters a destination. Prefer a generated Intent because it statically owns arguments and result type.

Use an internal `@CCRoute` when only the owning component calls the route. Promote to `@CCRouteContract` when another component needs it. Preserve route ID, wire parameter names, result type, and URI semantics during promotion.

For independent process-local fields, declare multiple `@CCExtraParam` parameters.
Generator keeps their static types in a private route-specific envelope while
Runtime retains its single `extra` slot. A single Extra keeps its existing object
transport. Both preserve object identity and resource ownership; neither serializes
payloads into the URI. Use one public immutable DTO instead when those fields form
a stable shared model. Envelope absence uses constructor defaults/null, whereas an
explicit null inside an envelope remains null. Only all-null values with all-null
defaults encode as absent, so optional empty Extras can be reconstructed as parents.
Parents with non-null Extra defaults retain the existing reconstruction limitation.

Use a CCRouter Dialog or BottomSheet Route only when it needs one or more of:

- cross-component invocation;
- generated parameters or typed result;
- Interceptor or Deep Link policy;
- Trace/Aspect attribution;
- Route Scope and exact disposal.

When a managed BottomSheet needs a custom card or image surface, set
`CCModalBottomSheetPresentation(transparent: true)`. This changes only the
sheet surface, using zero elevation in Flutter to prevent theme tint and wrapper
shadows. The destination widget owns any desired shadow. With `transparent: false`,
the theme background and elevation defaults apply. The modal barrier and its
`isDismissible` behavior remain in force. Keep the surface widget-owned rather
than adding Flutter `Color` or
shape types to the Pure Dart route contract.

For local confirmation, menus, transient BottomSheet, `OverlayEntry`, `MenuAnchor`, or a third-party popup, use the native Flutter/package API. Treat it as foreign UI and do not register a fake route.

## Service

跨 Package 的 Route、Service、Command、Event、InitTask Contract 都要维护独立的 SemVer。
各类 Contract（包括独立 UI family）与 Component 版本统一通过 `CCSemVer` 解析，版本字符串
不接受首尾空白；版本范围仍保留外围空白和 whitespace 分隔比较器的语法。
生成 metadata 会携带确定性的 `shapeFingerprint`；公共形状改变时应升级 Contract 版本，破坏性
变更优先使用新 Contract ID，不要用组件版本或运行时字符串猜测兼容性。
生成的 Host Assembly 同时携带 Contract descriptor 和消费者的精确版本/指纹要求；Host 启动时
将完整 Assembly 通过 `CCRouterHost.initialize(hostAssembly: ...)` 传入，不单独传 `contractBundle`
或 components，由 Generator、Host 和 Runtime 分层拒绝缺失、
Owner 不匹配、版本范围不满足、指纹漂移、重复实现和陈旧生成物。业务不手写这些字符串。

Choose Service for a durable capability that needs the framework semantics above. A repository, account facade, analytics client or page controller is not automatically a Service merely because of its name.

Scope selection:

- `app`: usable without authentication and valid until Runtime shutdown.
- `session`: account-bound state that must be recreated after logout/account switch.
- `route`: tied to one concrete managed RouteEntry, not merely a route ID or visible page.

When a framework-managed Service moves across Packages, declare `@CCServiceContract` in a Pure Dart contracts Package and let the implementation bind it automatically. Each consuming component adds an exact `CCServiceDependency<T>` and calls its generated `<Component>Services` Client; stable Token, caller identity and method ID plumbing belongs to generated code. Keep `CCRouter.service<T>()` for component-internal lookup. Use `CCServiceKey<T>` for multiple implementations and `serviceOrNull` only for a genuinely optional local capability.

Use a Contract alias when every consumer should see the same generated Client
member. Use a Dependency alias only for a keyed implementation or local naming
override. Effective Service/Command/Event/UI Client names reject Dart keywords and
Object members (`hashCode`, `runtimeType`, `toString`, `noSuchMethod`), including
type-inferred defaults. Supply an explicit valid alias when inference conflicts.
Do not create a global Service namespace that hides which component
made the call.

Do not use a Service as an event bus, a route registry, or a container for arbitrary global mutable state.

## Command

Choose `CCCommand<R>` when exactly one component owns an operation and the caller needs completion, failure, or a typed result. Examples: submit order, request payment, refresh cache, upload file.

Use `CCCommand<void>` when no value is returned. It still retains completion, timeout, cancellation, error, and Trace semantics.

Do not use Command for repeated state queries that belong on a Service. Do not register multiple handlers for one Command.

## Event

Choose `CCEvent` only after a fact is complete. Examples: order paid, account switched, cache invalidated. Publishers must not depend on subscriber count, order, return values, or success.

An Event may set optional `CCEventContract.alias` for its complete Owner publication
method name. Omit it to keep the established publish/type-name fallback. Use it
for a real naming collision or shared vocabulary; do not add an Event dependency
or grant Subscribers publication rights. Alias changes affect generated API and
Contract fingerprint, so review versioning and regenerate.

Subscribers have stable typed IDs (`CCEventSubscriberId<E>`) and Runtime lifetime. The ID identifies the subscriber, not the Event type, so multiple subscribers of one Event use different IDs. A subscriber failure is isolated. If the publisher needs one owner to succeed, use Command. Bridge framework observations to application logs with `CCDiagnosticsConfig` and a Host-owned `CCDiagnosticSink`; keep raw payloads out of the sink and use `traceBundle` only for bounded troubleshooting.

## InitTask

Choose `@CCInitTask` for one-time Runtime startup work that needs DAG ordering, a Gate, timeout, or explicit required/optional failure classification. Use a `CCInitTaskContract` when another task references it; keep handwritten `CCInitTaskDefinition` for unannotated migration or low-level registration. Examples: privacy-gated analytics startup, loading foundational config, preparing a native SDK. The declaration and `CCRouterHost.runInitTasks(gate: ...)` both require an explicit Gate; `appStarted` is a common value, not an API default. Task business failures are returned in `CCInitTaskRunResult`; only a Composition Root that cannot degrade should call `throwIfRequiredFailed()`.

Do not use InitTask for every Service's normal construction, repeatable refresh work, page entry work, or work that must rerun for each Session. Use Service initializer for lazy instance readiness and Command for repeatable operations.

## Policy and Observation

### Interceptor

Use for authorization and navigation policy before backend mutation. Allowed outcomes are proceed, cancel, redirect, and defer. Keep it deterministic, cancellable, bounded by timeout, and free of UI/navigation re-entry.

### PopGuard

Use for synchronous route exit rules. It may inspect current in-memory state. It must not display a Dialog or await I/O. Put asynchronous confirmation UI in `PopScope`, then explicitly call the navigator after confirmation.

Native `Navigator.maybePop` preserves Flutter first-route bubbling and LocalHistory.
A Guard allow produces no intermediate refusal. Use the final `didPop` value
in `PopScope` or `Form` without filtering duplicate attempts.

### Existing native navigation

The Managed Adapter follows Flutter's `didPop`, `didRemove` and `didReplace`.
For `removeRoute`, `removeRouteBelow`, `replace`, `pushReplacement` and
`pushAndRemoveUntil`, let the Adapter consume the original Route result and
release its Scope after the exit transition. Do not issue a second close or Pop.
Use `maybePop` when exit policy must run before a page leaves.

When closing a Managed Page above a native Route, leave the underlying Route
and any covering dialog to Flutter. The Adapter retires an empty anchor if
Flutter removes or replaces it. Only the selected branch can bubble out of
its Shell. A local history entry consumed by a native page leaves
`removedEntryOwner` at `none`. If local history vanishes before bubbling,
the original child's exit Guard still applies.

An imperative Route in a Shell Outlet keeps its Navigator alive after native
replacement removes the last Managed Page. When a pending Shell Back loses
its target, `maybePopOutcome` reports handled with no removal. Do not retry
automatically against the new branch. If a concurrent native action exits
the Shell, its actual result goes to the selected page.

Replacing an existing branch top beneath another Shell or a root page keeps
the covering layers in place, including their URL, focus and Back target.
Back reveals the replacement after the covers leave. Cross-Shell Push still
activates the destination Shell. When an exact close removes the last Entry
under a local popup, `hasEntries` stays true until the empty anchor retires.
The closed Entry's result and Route Scope are released independently. An exiting Shell preserves
its selected branch, child Pages and `hasEntries` values together so a
conditional child Navigator remains mounted during the reverse animation.
The outgoing layout does not delay delivery of the navigation result.

### Aspect

Use for found/arrival/completion/failure observation, latency and sanitized attribution. Aspect exceptions must not change navigation. Never include full URI, arguments, Extra, tokens, or business result objects in telemetry.

### Page Lifecycle

Use `PageShow/PageHide` to observe whether a PageRoute is current in an active Outlet. It is not pixel visibility and not Widget creation/destruction. Use foreground/background only for app lifecycle observation. Do not own/dispose resources from these callbacks.

Covering an observed Managed or foreign PageRoute with a PopupRoute and then dismissing it delivers
`onPageHide` and `onPageShow` without rebuilding the subscriber through the
lifecycle binding. Explicit Flutter dependencies still update normally.
Subscribers inside the PopupRoute remain inert.
When a custom Host reparents a `bindRouteEntry` subtree with a `GlobalKey`,
its State is retained as the subtree moves into a PopupRoute and back out.

Ordinary Managed Push and Pop update only the affected Navigator stacks.
Retained Entries reuse their Pages and content even between root and Shell.
A Push in the same Navigator and frame as a foreign PopupRoute dismissal
also refreshes the Managed page just revealed. Deeper pages and sibling
Outlets keep their content. Revealing a Shell under a root popup does not
refresh its children. A new `CCManagedOutlet` instance refreshes that
Outlet's destinations and `baseBuilder` even during navigation.

Visibility-only changes preserve Navigator projections. The Shell layout
responds to branch selection and to branches gaining their first Entry or
losing their last one. Closing an inactive branch's page preserves the
current Router location. Opening the same URI as a new current Entry still
reports a location change.

After native `didPop`, the Adapter removes the Entry synchronously and delivers
the result through `Route.popped`. A later close or replace cannot overwrite it.
Visibility callbacks still fire. A new or replacement Entry
builds its own destination even for the same route. Use a page-local subscription
such as `ValueListenableBuilder` for changing data. Reading a captured variable
in a destination builder does not subscribe the page to changes. Flutter still
rebuilds dependents of `Theme.of` or `ModalRoute.isCurrentOf` when those values
change. Keep such subscriptions close to the Widgets that need them.

### Development Diagnostics

Use `CCRouterDevToolsPanel` from `ccrouter_devtools` only in an application-owned
debug page, drawer, or local overlay. It consumes immutable, bounded snapshots and
must remain observational: do not add buttons that navigate, retry, activate a
component, dispose a Scope, or control an Adapter through the panel.

Use `ccrouter_analyzer_plugin` for editor-time boundary and generated-output
diagnostics. Its Analysis Server bootstrap is resolved in an isolated dependency
environment; keep Analyzer versions separate from the Workspace generator and
use `generate --check` as the authoritative build gate. The plugin never writes
generated files or replaces a Contract/Generator validation.
