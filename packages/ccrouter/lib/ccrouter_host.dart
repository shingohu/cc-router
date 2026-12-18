/// Host-only Flutter composition APIs for CCRouter backends.
///
/// Application composition roots and generated host assembly import this
/// library when wiring component page factories to a concrete navigation
/// backend. Feature code should continue to import `ccrouter.dart` and navigate
/// only through `CCRouter.navigator`.
///
/// The normal Host path is `CCRouterHost.initialize` followed by
/// `CCManagedRouterApp`. `CCRouterApp.managed`, Backend, Catalog, Assembly,
/// Shell, and MultiHost declarations exported here are advanced assembly or
/// test APIs; they are not required in feature Packages.
library;

export 'package:ccrouter_contracts/ccrouter_contracts.dart'
    show
        CCContractBundleDescriptor,
        CCContractCompatibilityCode,
        CCContractCompatibilityError,
        CCContractCompatibilityIssue,
        CCContractDescriptor,
        CCContractKind,
        CCContractRequirement,
        CCNavigationAdapter,
        CCNavigationTargetedCloseAdapter,
        CCNavigationActivateExistingAdapter,
        CCNavigationDispatch,
        CCNavigationDispatchAdapter,
        CCNavigationParentStackAdapter,
        CCRouteCloseOutcome,
        CCRouteCloseStatus,
        CCRouteActivationOutcome,
        CCRouteActivationStatus,
        CCNavigationAdapterCapabilities,
        CCNavigationAdapterCapabilitySource,
        CCNavigationAdapterHostBinding,
        CCNavigationOutletVisibilityBinding,
        CCInitialBackendEntrySnapshot,
        CCNavigationBackendEvent,
        CCNavigationBackendEventListener,
        CCNavigationBackendEventSource,
        CCNavigationBackendSnapshotSource,
        CCNavigationHostCapabilitySource,
        CCNavigationManagedEntryReleaseSink,
        CCNavigationRouteExitBinding,
        CCNavigationPopCoordinator,
        CCNavigationScopedPopCoordinator,
        CCNavigationPopGuardBinding,
        CCNavigationScopedPopGuardBinding,
        CCNavigationPopTarget,
        CCNavigationPopTargetSource,
        CCNavigationScopedPopTargetSource,
        CCNavigationPredictiveBackSource,
        CCNavigationPredictiveBackSourceProvider,
        CCNavigationRoute,
        CCNavigationRequest,
        CCNavigationShell,
        CCPopGuardEvaluator,
        CCScopedPopGuardEvaluator,
        CCPredictiveBackEvent,
        CCPredictiveBackEventListener,
        CCPredictiveBackPhase;
export 'src/app.dart' show CCRouterAppBackend, CCPageLifecycleHostBridge;
export 'src/generated_package_bundle.dart';
export 'src/host_tool_integration.dart';
export 'src/host_lifecycle_binding.dart' show CCHostLifecycleBinding;
export 'src/multi_host.dart';
export 'src/facade.dart'
    show
        CCRouterHost,
        CCRouterHostBinding,
        CCFlutterBottomSheetPage,
        CCFlutterDialogPage,
        CCFlutterPage,
        CCFlutterPredictiveBackHandler,
        CCFlutterRouteFactory,
        CCForeignRouteBridge,
        CCForeignRouteHandle,
        CCManagedNavigationAdapter,
        CCManagedOutlet,
        CCManagedPredictiveBackBridge,
        CCManagedPredictiveBackFallbackEvent,
        CCManagedPredictiveBackFallbackReason,
        CCManagedRouteConfiguration,
        CCManagedRouterBackend,
        CCManagedShellBinding,
        CCManagedShellBuilder,
        CCManagedShellScope,
        CCOpaqueUiHandle,
        CCPredictiveBackCoordinator,
        CCPredictiveBackFallbackReason,
        CCPredictiveBackRouteIdentity;
export 'src/managed_multi_host.dart';
export 'src/managed_router_app.dart';
export 'src/route_catalog.dart';
