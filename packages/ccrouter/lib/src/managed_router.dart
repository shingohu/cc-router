part of 'facade.dart';

/// Builds an application-owned layout around managed Shell Outlet Navigators.
///
/// The callback may place one Outlet for a compact tab layout or multiple
/// Outlets for a split view. It must use [CCManagedShellScope.navigatorFor]
/// instead of creating another Navigator for the same Outlet.
typedef CCManagedShellBuilder =
    Widget Function(BuildContext context, CCManagedShellScope shell);

/// Materializes Shell bindings once and rejects duplicate structural identity.
Map<String, CCManagedShellBinding> _indexManagedShellBindings(
  Iterable<CCManagedShellBinding> bindings,
) {
  final indexed = <String, CCManagedShellBinding>{};
  for (final binding in bindings) {
    if (indexed.containsKey(binding.shellId)) {
      throw ArgumentError.value(
        bindings,
        'shellBindings',
        'Managed Shell bindings must have unique Shell IDs.',
      );
    }
    indexed[binding.shellId] = binding;
  }
  return Map.unmodifiable(indexed);
}

/// Host binding that supplies the visual container for one Shell contract.
///
/// Components continue to own only the adapter-neutral `CCShellDefinition`.
/// The application Host owns this Flutter builder and may change its layout
/// without exposing widgets or Navigator keys to feature packages.
final class CCManagedShellBinding {
  /// Creates a Flutter binding for [shellId].
  const CCManagedShellBinding({required this.shellId, required this.builder});

  /// Stable Shell identity matching one registered `CCShellDefinition`.
  final String shellId;

  /// Application-owned layout builder for this Shell.
  final CCManagedShellBuilder builder;
}

/// Immutable build-time view of one managed Shell.
///
/// Reused while layout inputs stay unchanged. It retains no BuildContext.
/// Host UI can activate a stateful branch explicitly; ordinary navigation from
/// a mounted page should pass its `BuildContext` to `CCRouter.navigator` so the
/// exact Host and Outlet are resolved without consulting focus.
final class CCManagedShellScope {
  /// Creates one Host-only Shell rendering snapshot.
  const CCManagedShellScope._({
    required this.shellId,
    required this.type,
    required this.outlets,
    required this.activeOutlet,
    required Map<String, Widget> navigators,
    required bool Function(String outlet) hasEntries,
    required void Function(String outlet) activateOutlet,
  }) : _navigators = navigators,
       _hasEntries = hasEntries,
       _activateOutlet = activateOutlet;

  /// Stable Shell identity.
  final String shellId;

  /// Contracted Shell navigation structure.
  final CCShellType type;

  /// Ordered Outlet identities declared by the Shell contract.
  final List<String> outlets;

  /// Foreground branch used by compact stateful layouts.
  final String activeOutlet;

  /// Prebuilt managed Navigators indexed by Outlet identity.
  final Map<String, Widget> _navigators;

  /// Adapter callback used to inspect lazy branch initialization.
  final bool Function(String outlet) _hasEntries;

  /// Adapter callback used to change a stateful foreground branch.
  final void Function(String outlet) _activateOutlet;

  /// Returns the managed Navigator for [outlet].
  ///
  /// Unknown or foreign Outlet identities fail closed with
  /// [CCNavigationAdapterError]. A builder must mount each returned Widget at
  /// most once in its output tree.
  Widget navigatorFor(String outlet) {
    final navigator = _navigators[outlet];
    if (navigator == null) {
      throw CCNavigationAdapterError(
        'Managed Shell "$shellId" does not declare Outlet "$outlet".',
      );
    }
    return navigator;
  }

  /// Whether [outlet] has managed content or a retained foreign Route anchor.
  ///
  /// Closing the last Entry beneath a popup releases its business resources
  /// immediately. While its empty anchor protects the popup, this stays true
  /// so a conditional Host keeps the same Navigator mounted.
  ///
  /// During the outer Shell's reverse transition its outgoing layout keeps
  /// the pre-exit occupancy so conditional Outlets stay mounted until disposal.
  ///
  /// Host Shell UI can use this to distinguish first branch selection from a
  /// return to an existing branch. On first selection, activate the branch and
  /// navigate to its initial Route. Returning to an initialized branch should
  /// only call [activateOutlet] so its stack and Widget State remain intact.
  /// Feature pages must not use this Host-only stack query. Unknown Outlet
  /// identities fail closed with [CCNavigationAdapterError].
  bool hasEntries(String outlet) => _hasEntries(outlet);

  /// Makes [outlet] the foreground branch of a stateful Shell.
  ///
  /// The operation preserves every branch stack. Reselecting the current
  /// branch updates the Back target without rebuilding the Shell when its
  /// visible Outlets stay the same. Calling this for a single-Navigator Shell
  /// or an unknown Outlet throws.
  void activateOutlet(String outlet) => _activateOutlet(outlet);
}

/// Renders one independently managed named Outlet of a backend.
///
/// Use this for adaptive panes that are not owned by a Shell. The Host must
/// register the same Outlet key on [CCNavigationHost]. Pointer and focus events
/// only select the fallback Back target; context-scoped navigation resolves the
/// Outlet directly and does not depend on those events.
/// Unmount releases rendering-only Routes, guards and foreign observations.
/// Remount rebuilds the logical Stack with the same managed identities, pending
/// results and Route Services; ordinary Widget State follows Flutter lifetime.
final class CCManagedOutlet extends StatefulWidget {
  /// Creates a renderer for [outlet] in [backend].
  const CCManagedOutlet({
    required this.backend,
    required this.outlet,
    this.baseBuilder,
    super.key,
  });

  /// Backend whose Store owns the Outlet stack.
  final CCManagedRouterBackend backend;

  /// Stable named Outlet registered by the backend Host.
  final String outlet;

  /// Optional Host-owned local surface retained below this Outlet's Entries.
  ///
  /// It creates no managed Entry, result channel or Route Scope. Use it for an
  /// adaptive pane's local list/detail UI; navigation from its Context still
  /// resolves this exact Host/Outlet. Managed pages pop back to this surface.
  /// Stack changes reuse this surface. A new Outlet instance refreshes the
  /// builder, and Flutter still rebuilds it when its own dependencies change.
  final WidgetBuilder? baseBuilder;

  @override
  /// Validates the Outlet before mounting its Navigator renderer.
  State<CCManagedOutlet> createState() => _CCManagedOutletState();
}

/// Flutter Router backend whose managed page stacks are owned by CCRouter.
///
/// Unlike compatibility adapters, this backend does not mirror another
/// router's match tree. Runtime-validated requests mutate one immutable stack
/// partition and [routerConfig] projects that state through `Navigator.pages`.
/// Application composition roots own this object and pass it to
/// `CCRouterApp.managed`; Runtime owns [navigationAdapter] after successful
/// attachment.
final class CCManagedRouterBackend implements CCRouterAppBackend {
  /// Creates a single-Host managed Router backend.
  ///
  /// [initialLocation] is a trusted fallback. A non-root platform startup URI
  /// takes precedence and passes external ingress policy unless
  /// [overridePlatformDefaultLocation] explicitly forces the Host value.
  /// Null consumes the platform URI, including `/`, as external input.
  CCManagedRouterBackend({
    required this.routeCatalog,
    CCNavigationHost? host,
    Iterable<CCManagedShellBinding> shellBindings = const [],
    String? initialLocation = '/',
    bool overridePlatformDefaultLocation = false,
    Iterable<NavigatorObserver> additionalObservers = const [],
    bool enablePredictiveBack = false,
    bool initializeFromRouteInformation = true,
  }) : host = host ?? CCNavigationHost(),
       _initialLocationIsExternal =
           initialLocation == null ||
           (!overridePlatformDefaultLocation &&
               WidgetsBinding.instance.platformDispatcher.defaultRouteName !=
                   '/'),
       _routeInformationProvider = PlatformRouteInformationProvider(
         initialRouteInformation: RouteInformation(
           uri: Uri.parse(
             initialLocation == null ||
                     (!overridePlatformDefaultLocation &&
                         WidgetsBinding
                                 .instance
                                 .platformDispatcher
                                 .defaultRouteName !=
                             '/')
                 ? WidgetsBinding.instance.platformDispatcher.defaultRouteName
                 : initialLocation,
           ),
         ),
       ) {
    navigationAdapter = CCManagedNavigationAdapter(
      catalog: routeCatalog,
      host: this.host,
      shellBindings: shellBindings,
      additionalObservers: additionalObservers,
      enablePredictiveBack: enablePredictiveBack,
    );
    _delegate = _CCManagedRouterDelegate(
      navigationAdapter,
      initialLocationIsExternal: _initialLocationIsExternal,
      initializeFromRouteInformation: initializeFromRouteInformation,
    );
    routerConfig = RouterConfig<CCManagedRouteConfiguration>(
      routeInformationProvider: _routeInformationProvider,
      routeInformationParser: _CCManagedRouteInformationParser(
        sessionId: navigationAdapter.routeInformationSessionId,
      ),
      routerDelegate: _delegate,
      backButtonDispatcher: RootBackButtonDispatcher(),
    );
  }

  @override
  /// Generated destination factories used to render managed Pages.
  final CCFlutterRouteCatalog routeCatalog;

  @override
  /// Stable Host whose root Navigator is rendered by [routerConfig].
  final CCNavigationHost host;

  /// Runtime-facing Adapter and managed navigation Store.
  @override
  late final CCManagedNavigationAdapter navigationAdapter;

  /// Managed Store exposed to Host composition and diagnostics code.
  ///
  /// Runtime lifecycle ownership still follows [navigationAdapter]; callers must
  /// not initialize or dispose this value directly after backend attachment.
  CCManagedNavigationAdapter get adapter => navigationAdapter;

  /// Router configuration passed to `MaterialApp.router` or `Router.withConfig`.
  late final RouterConfig<CCManagedRouteConfiguration> routerConfig;

  /// Provider owned by this backend for platform and browser route information.
  final PlatformRouteInformationProvider _routeInformationProvider;

  /// Delegate owned by this backend and detached after Runtime disposal.
  late final _CCManagedRouterDelegate _delegate;

  /// Whether the initial URI came from the platform rather than Host config.
  final bool _initialLocationIsExternal;

  /// Whether backend-owned Flutter resources were already released.
  bool _disposed = false;

  @override
  /// Releases Router listeners and the platform route-information provider.
  ///
  /// Runtime disposes [adapter] first. Repeated calls are harmless, and no
  /// application-owned Navigator or observer is disposed by this method.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _delegate.dispose();
    _routeInformationProvider.dispose();
  }
}

/// Managed Flutter Adapter backed by immutable Host/Outlet page state.
///
/// This is Host SPI exposed for diagnostics and composition tests. Feature code
/// must navigate through `CCRouter.navigator`. The Adapter owns result channels,
/// stack listeners, and temporary Navigator observations. Guarded Routes remain
/// referenced only by live renderer topology and pending Pop operations;
/// renderer retirement releases both without closing the logical Stack. The
/// Adapter never retains a `BuildContext` or Widget.
final class CCManagedNavigationAdapter
    implements
        CCNavigationAdapter,
        CCNavigationDispatchAdapter,
        CCNavigationParentStackAdapter,
        CCNavigationTargetedCloseAdapter,
        CCNavigationActivateExistingAdapter,
        CCNavigationAdapterHostBinding,
        CCNavigationOutletVisibilityBinding,
        CCNavigationRouteExitBinding,
        CCNavigationAdapterCapabilitySource,
        CCNavigationBackendEventSource,
        CCNavigationBackendSnapshotSource,
        CCNavigationPopCoordinator,
        CCNavigationScopedPopCoordinator,
        CCNavigationPopTargetSource,
        CCNavigationScopedPopTargetSource,
        CCNavigationPopGuardBinding,
        CCNavigationScopedPopGuardBinding,
        CCNavigationPredictiveBackSourceProvider {
  /// Creates an unattached Store for one [host] and generated [catalog].
  CCManagedNavigationAdapter({
    required CCFlutterRouteCatalog catalog,
    required CCNavigationHost host,
    Iterable<CCManagedShellBinding> shellBindings = const [],
    Iterable<NavigatorObserver> additionalObservers = const [],
    bool enablePredictiveBack = false,
  }) : _catalog = catalog,
       _host = host,
       _shellBindings = _indexManagedShellBindings(shellBindings),
       _additionalObservers = List.unmodifiable(additionalObservers),
       routeInformationSessionId = Object().hashCode.toRadixString(16) {
    _observers['root'] = _CCManagedNavigatorObserver(this, 'root');
    foreignRouteBridge = CCForeignRouteBridge._(
      allocateBackendEntryId: () {
        _ensureAvailable();
        return 'managed-bridge-${host.id}-${++_foreignSequence}';
      },
      publish: (kind, handle, previous) => _recordBridgedSurface(
        kind: kind,
        backendEntryId: handle.backendEntryId,
        outlet: handle.navigatorOutlet,
        hostId: handle.hostId,
        location: handle.location,
        previousBackendEntryId: previous?.backendEntryId,
        owner: CCBackendEntryOwner.foreign,
      ),
      publishOpaque: (kind, handle) => _recordBridgedSurface(
        kind: kind,
        backendEntryId: handle.backendEntryId,
        outlet: handle.navigatorOutlet,
        hostId: handle.hostId,
        location: handle.location,
        owner: CCBackendEntryOwner.opaque,
      ),
    );
    if (enablePredictiveBack) {
      _predictiveBackBridge = CCManagedPredictiveBackBridge(
        hostId: host.id,
        activeOutlet: () => _popOutlet,
        navigatorForOutlet: _navigatorForOutlet,
        backendEntryIdForRoute: _backendEntryIdForRoute,
        hasLiveEntry: (backendEntryId) => _state.entries.any(
          (entry) => entry.backendEntryId == backendEntryId,
        ),
        recordFallback: _recordPredictiveBackFallback,
      );
      _predictiveBackBridge!.attach();
    } else {
      _predictiveBackBridge = null;
    }
  }

  /// Diagnostic-only reporting for third-party Navigators and non-Route UI.
  ///
  /// This bridge neither navigates nor creates a managed Entry, result or Scope.
  /// The Adapter owns it and invalidates all handles and callbacks on disposal.
  late final CCForeignRouteBridge foreignRouteBridge;

  /// Publishes an explicit foreign/opaque lifecycle without rendering a Page.
  void _recordBridgedSurface({
    required CCNavigationBackendEventKind kind,
    required String backendEntryId,
    required String outlet,
    required CCBackendEntryOwner owner,
    String? hostId,
    String? location,
    String? previousBackendEntryId,
  }) {
    _ensureAvailable();
    final sequence = ++_eventSequence;
    _emit(
      CCNavigationBackendEvent(
        kind: kind,
        timestamp: DateTime.now(),
        backendEntryId: backendEntryId,
        backendOperationId: '$_eventNamespace-$sequence',
        sequence: sequence,
        hostId: hostId ?? _host.id,
        navigatorOutlet: outlet,
        owner: owner,
        location: location,
        previousBackendEntryId: previousBackendEntryId,
        placement: CCRoutePlacement(
          hostId: hostId ?? _host.id,
          navigatorOutlet: outlet,
        ),
      ),
    );
  }

  /// Opaque process-local identity written to browser history state.
  final String routeInformationSessionId;

  /// Generated page factories indexed during Runtime initialization.
  final CCFlutterRouteCatalog _catalog;

  /// Host owning every stack partition rendered by this Adapter.
  final CCNavigationHost _host;

  /// Application observers appended after the internal ownership observer.
  final List<NavigatorObserver> _additionalObservers;

  /// Application-owned Shell renderers indexed by contract identity.
  final Map<String, CCManagedShellBinding> _shellBindings;

  /// Optional platform predictive-back bridge, allocated only when enabled.
  late final CCManagedPredictiveBackBridge? _predictiveBackBridge;

  /// Empty structural Pages retained only while foreign Routes need their base.
  final Map<String, ({int order, Page<Object?> page})> _foreignAnchors = {};

  /// Bounded Host diagnostics for declined predictive-back starts.
  final List<CCManagedPredictiveBackFallbackEvent> _predictiveBackFallbacks =
      [];

  /// Runtime Shell metadata indexed by stable Shell identity.
  final Map<String, CCNavigationShell> _shells = {};

  /// Observer topology indexed by Navigator Outlet.
  final Map<String, _CCManagedNavigatorObserver> _observers = {};

  /// Runtime route metadata indexed by stable route ID.
  final Map<String, CCNavigationRoute> _routes = {};

  /// Current immutable navigation state.
  _CCManagedNavigationState _state = const _CCManagedNavigationState.empty();

  /// Whether Host layout, rather than navigation defaults, owns visibility.
  bool _hasExplicitVisibleOutlets = false;

  /// Payload-free exit signals owned only until Flutter finishes rendering.
  final Map<String, _CCManagedRouteExit> _routeExits = {};

  /// Frozen child projections owned only by an actually outgoing Shell Route.
  final Map<Route<dynamic>, _CCManagedShellRenderExit> _shellRenderExits = {};

  /// Exact removals whose synchronous Page callbacks must not defer disposal.
  final Set<String> _immediateRemovals = {};

  /// Pending typed results keyed by Runtime navigation identity.
  final Map<String, Completer<Object?>> _results = {};

  /// Weak rendered Route references keyed by backend Entry identity.
  final Map<String, WeakReference<Route<dynamic>>> _renderedRoutes = {};

  /// Runtime-owned synchronous guard evaluator while the Adapter is attached.
  CCPopGuardEvaluator? _popGuardEvaluator;

  /// Exact native policy, preferred over the legacy focus-based binding.
  CCScopedPopGuardEvaluator? _scopedPopGuardEvaluator;

  /// Short-lived ownership prevents overlapping requests from claiming one Pop.
  final Map<Route<dynamic>, _CCManagedPopOperation> _pendingPops = {};

  /// Only the backend's own delegate reports the active location.
  VoidCallback? _onLocationChanged;

  /// Identity last reported to Router, independent of the rendered stack.
  int? _locationOrder;

  /// Mounted Navigator generations indexed by their exact Outlet.
  final _CCManagedSubscriptions _outletListeners = _CCManagedSubscriptions();

  /// Live and outgoing surfaces can briefly share one Shell identity.
  final _CCManagedSubscriptions _shellListeners = _CCManagedSubscriptions();

  /// Occupancy before the first change to each partition in a transaction.
  final Map<String, bool> _changedOutlets = {};

  /// Selection or exit ownership changes awaiting the same transaction.
  final Set<String> _changedShells = {};

  /// Only structural order is needed to detect changes to root Shell layers.
  Map<String, int> _publishedAnchors = const {};

  /// Runtime backend-event subscribers.
  final Set<CCNavigationBackendEventListener> _backendListeners = {};

  /// Adapter-supplied results awaiting exact Route removal confirmation.
  final Map<String, Object?> _pendingRemovalResults = {};

  /// Allocates process-local Adapter identities without retaining retired Hosts.
  static int _nextEventNamespace = 0;

  /// Disjoint event namespace even when a logical Host ID is reused.
  final String _eventNamespace = 'managed-${++_nextEventNamespace}';

  /// Monotonic backend event sequence scoped to this Adapter instance.
  int _eventSequence = 0;

  /// Monotonic structural order shared by root Entries and Shell anchors.
  int _entrySequence = 0;

  /// Monotonic identity source for live foreign Routes; never retains payloads.
  int _foreignSequence = 0;

  /// Whether Runtime initialization completed.
  bool _initialized = false;

  /// Whether Runtime permanently disposed this Adapter.
  bool _disposed = false;

  @override
  /// Concrete Host identity used for default route placement.
  String get hostId => _host.id;

  @override
  /// Capabilities guaranteed by the state-owned Flutter renderer.
  CCNavigationAdapterCapabilities get capabilities =>
      CCNavigationAdapterCapabilities(
        supportsBackendVisibilityObservation: true,
        supportsNestedNavigators: true,
        supportsStatefulShell: _shellBindings.isNotEmpty,
        supportsModalRoutes: true,
        supportsManagedPopObservation: true,
        supportsPredictiveBack: _predictiveBackBridge != null,
      );

  /// Optional Managed predictive-back bridge for Host integration.
  CCManagedPredictiveBackBridge? get predictiveBackBridge =>
      _predictiveBackBridge;

  /// Runtime predictive-back event source, when enabled.
  @override
  CCNavigationPredictiveBackSource? get predictiveBackSource =>
      _predictiveBackBridge;

  /// Bounded reasons why Flutter fallback was selected.
  List<CCManagedPredictiveBackFallbackEvent> get predictiveBackFallbacks =>
      List.unmodifiable(_predictiveBackFallbacks);

  /// Binds Runtime PopGuard evaluation to platform and Route-level gates.
  @override
  void bindPopGuardEvaluator(CCPopGuardEvaluator? evaluator) {
    _popGuardEvaluator = evaluator;
    _refreshPopGuardBinding();
  }

  @override
  /// Binds native Route policy without changing global Host or Outlet focus.
  void bindScopedPopGuardEvaluator(CCScopedPopGuardEvaluator? evaluator) {
    _scopedPopGuardEvaluator = evaluator;
    _refreshPopGuardBinding();
  }

  /// Updates predictive policy while Route gates read the current binding directly.
  void _refreshPopGuardBinding() {
    _predictiveBackBridge?.bindPopGuardEvaluator(
      _hasPopGuardEvaluator
          ? (trigger) => _evaluateNativePopGuard(trigger, activePopTarget)
          : null,
    );
  }

  /// Whether either supported Runtime policy binding remains attached.
  bool get _hasPopGuardEvaluator =>
      _scopedPopGuardEvaluator != null || _popGuardEvaluator != null;

  /// Uses the exact rendered identity; an unavailable guarded target fails closed.
  CCPopGuardDecision _evaluateNativePopGuard(
    CCPopTrigger trigger,
    CCNavigationPopTarget? target,
  ) {
    if (target?.handlesPopInternally == true) return const CCPopAllow();
    final scoped = _scopedPopGuardEvaluator;
    if (scoped != null) {
      return target == null
          ? const CCPopDeny(code: 'pop_target_unavailable')
          : scoped(trigger, target: target);
    }
    return _popGuardEvaluator?.call(trigger) ?? const CCPopAllow();
  }

  /// Captures the actual native Route, rather than a last-focused partition.
  CCNavigationPopTarget? _nativePopTarget(Route<dynamic> route) {
    final entry = _entryForRoute(route);
    if (entry == null) return null;
    return CCNavigationPopTarget(
      hostId: _host.id,
      navigatorOutlet: entry.request.placement.navigatorOutlet,
      backendEntryId: entry.backendEntryId,
      handlesPopInternally: route.willHandlePopInternally,
    );
  }

  /// Current logical navigation revision, including Back focus changes.
  int get revision => _state.revision;

  /// Current managed request order without exposing mutable Store entries.
  List<CCNavigationRequest> get requests =>
      List.unmodifiable(_state.entries.map((entry) => entry.request));

  /// Internal observers installed on the root Navigator.
  List<NavigatorObserver> get _rootObservers => [
    _observerFor('root'),
    ..._additionalObservers,
  ];

  /// Current URI projected to Flutter Router, or null before first navigation.
  Uri? get _currentUri => _locationEntry?.request.uri;

  /// Exact Entry reported to Router, including repeated openings of one URI.
  _CCManagedEntry? get _locationEntry {
    if (_state.entries.isEmpty) return null;
    final shellId = _state.activeShellId;
    final roots = _entriesForOutlet('root');
    if (shellId == null) return _state.entries.last;
    if (roots.isNotEmpty && roots.last.order > _state.shellAnchorOrder!) {
      return roots.last;
    }
    final outlet =
        _state.activeOutletsByShell[shellId] ?? _shells[shellId]!.initialOutlet;
    final branch = _entriesForOutlet(outlet);
    return branch.lastOrNull;
  }

  /// Whether a root surface masks the selected Shell and its child Outlets.
  bool get _rootCoversLayout {
    final roots = _entriesForOutlet('root');
    return _foreignRootTop != null ||
        (_state.activeShellId != null &&
            roots.isNotEmpty &&
            roots.last.order > _state.shellAnchorOrder!);
  }

  /// Visible stack partitions after root overlays mask the retained layout.
  Set<String> get _effectiveVisibleOutlets =>
      _rootCoversLayout ? const {'root'} : _state.visibleOutlets;

  /// Outlet currently used for context-free Back and Pop operations.
  String get focusedOutlet => _state.focusedOutlet;

  /// Outlets currently visible in the Host layout.
  Set<String> get visibleOutlets => Set.unmodifiable(_effectiveVisibleOutlets);

  /// Publishes the Outlets simultaneously visible in the current Host layout.
  ///
  /// Adaptive split-pane infrastructure calls this after layout selection. It
  /// does not push, remove, or focus a Page, and hidden branch stacks remain
  /// retained. The set must be non-empty and contain only registered Outlets.
  /// Once supplied, layout selection survives navigation, focus and Shell
  /// activation until the Host supplies another set. Covering root surfaces
  /// temporarily mask this retained selection. Invalid input leaves it intact.
  @override
  void updateVisibleOutlets(Iterable<String> outlets) {
    _ensureAvailable();
    final values = List<String>.of(outlets);
    final next = values.toSet();
    if (next.isEmpty ||
        next.length != values.length ||
        next.any((outlet) => !_host.containsOutlet(outlet))) {
      throw const CCNavigationAdapterError(
        'Visible Outlets must be a non-empty unique subset of the managed Host.',
      );
    }
    _hasExplicitVisibleOutlets = true;
    if (setEquals(next, _state.visibleOutlets)) return;
    _state = _copyState(entries: _state.entries, visibleOutlets: next);
    _predictiveBackBridge?.invalidateInactiveOutlets();
    _emitVisibleOutlets();
  }

  @override
  /// Returns no pre-Runtime entries; initial URI admission runs through Runtime.
  List<CCInitialBackendEntrySnapshot> readInitialBackendEntries() => const [];

  @override
  /// Validates the Runtime route table against generated Flutter destinations.
  void initialize(
    List<CCNavigationRoute> routes, {
    List<CCNavigationShell> shells = const [],
  }) {
    _ensureNotDisposed();
    if (_initialized) {
      throw const CCNavigationAdapterError(
        'The managed navigation adapter is already initialized.',
      );
    }
    final runtimeShellIds = shells.map((shell) => shell.shellId).toSet();
    final bindingShellIds = _shellBindings.keys.toSet();
    if (runtimeShellIds.length != shells.length ||
        !setEquals(runtimeShellIds, bindingShellIds)) {
      throw const CCNavigationAdapterError(
        'Managed Shell bindings must match Runtime Shell contracts exactly.',
      );
    }
    final claimedOutlets = <String>{'root'};
    for (final shell in shells) {
      final outlets = shell.outlets.toSet();
      if (outlets.length != shell.outlets.length ||
          !outlets.contains(shell.initialOutlet)) {
        throw CCNavigationAdapterError(
          'Managed Shell "${shell.shellId}" has an invalid Outlet contract.',
        );
      }
      for (final outlet in shell.outlets) {
        if (!claimedOutlets.add(outlet)) {
          throw CCNavigationAdapterError(
            'Managed Shell "${shell.shellId}" cannot own root or share '
            'Outlet "$outlet" with another Shell on Host "${_host.id}".',
          );
        }
        if (!_host.containsOutlet(outlet)) {
          throw CCNavigationAdapterError(
            'Managed Shell "${shell.shellId}" requires unregistered Outlet '
            '"$outlet" on Host "${_host.id}".',
          );
        }
        _observerFor(outlet);
      }
      _shells[shell.shellId] = shell;
    }
    final catalogIds = _catalog.destinations
        .map((destination) => destination.routeId)
        .toSet();
    for (final route in routes) {
      if (_routes.containsKey(route.routeId)) {
        throw CCNavigationAdapterError(
          'Duplicate managed route ID "${route.routeId}".',
        );
      }
      if (!catalogIds.contains(route.routeId)) {
        throw CCNavigationAdapterError(
          'Managed route "${route.routeId}" has no Flutter destination.',
        );
      }
      if (route.placement.hostId != 'default' &&
          route.placement.hostId != _host.id) {
        throw CCNavigationAdapterError(
          'Managed route "${route.routeId}" targets Host '
          '"${route.placement.hostId}", but this Backend serves "${_host.id}".',
        );
      }
      final shellId = route.placement.shellId;
      if (!_host.containsOutlet(route.placement.navigatorOutlet) ||
          (shellId != null &&
              (!_shells.containsKey(shellId) ||
                  !_shells[shellId]!.outlets.contains(
                    route.placement.navigatorOutlet,
                  )))) {
        throw CCNavigationAdapterError(
          'Managed route "${route.routeId}" targets an unconfigured Shell or '
          'Navigator Outlet.',
        );
      }
      _routes[route.routeId] = route;
    }
    _initialized = true;
  }

  @override
  /// Applies one validated request as an atomic immutable state transaction.
  Future<Object?> navigate(CCNavigationRequest request) {
    _ensureAvailable();
    _ensureRequest(request);
    for (final parent in request.parentStack) {
      _ensureRequest(parent);
      if (parent.hostId != request.hostId ||
          parent.placement.navigatorOutlet !=
              request.placement.navigatorOutlet ||
          parent.placement.shellId != request.placement.shellId ||
          parent.parentStack.isNotEmpty) {
        throw const CCNavigationAdapterError('Invalid managed parent plan.');
      }
    }
    switch (request.operation) {
      case CCNavigationOperation.push:
        return _push(request);
      case CCNavigationOperation.replace:
        return _push(request, replace: true);
      case CCNavigationOperation.go:
        _replaceAll(request, resetHost: false);
        return Future<Object?>.value();
      case CCNavigationOperation.reset:
        _replaceAll(request, resetHost: true);
        return Future<Object?>.value();
      case CCNavigationOperation.open:
        if (request.openMode == CCDeepLinkOpenMode.go) {
          _replaceAll(request, resetHost: false);
        } else {
          _append(request);
        }
        return Future<Object?>.value();
    }
  }

  @override
  /// Runtime constructs ancestors for this Backend's declarative transactions.
  bool supportsParentStack(CCNavigationRequest request) => true;

  @override
  /// Proves synchronous Store acceptance independently of the later Pop result.
  CCNavigationDispatch dispatchNavigation(CCNavigationRequest request) =>
      CCNavigationDispatch(result: navigate(request));

  @override
  /// Removes one exact managed Entry without selecting the active stack.
  Future<CCRouteCloseOutcome> closeNavigation({
    required String navigationId,
    required String hostId,
    required String navigatorOutlet,
    Object? result,
  }) async {
    _ensureAvailable();
    final entry = _entryForNavigation(navigationId);
    if (entry == null ||
        hostId != _host.id ||
        navigatorOutlet != entry.request.placement.navigatorOutlet) {
      return const CCRouteCloseOutcome(CCRouteCloseStatus.notFound);
    }
    final route = _renderedRoutes[entry.backendEntryId]?.target;
    final navigator = route?.navigator;
    // Only a bottom Page can be the required base of a foreign overlay.
    // A native Route below the target already provides that base.
    final keepForeignRoot =
        route != null &&
        route.isFirst &&
        _entriesForOutlet(navigatorOutlet).length == 1 &&
        (_observerFor(navigatorOutlet).foreignEntries.isNotEmpty ||
            _coveringForeignRootRoute(navigatorOutlet) != null);
    if (keepForeignRoot) {
      final settings = route.settings;
      Page<Object?>? anchor;
      if (settings is _CCManagedGuardedPage) {
        anchor = _CCManagedGuardedPage(
          child: const SizedBox.shrink(),
          presentation: settings.presentation,
          adapter: this,
          key: settings.key,
        );
      } else if (settings is _CCManagedPage) {
        anchor = _CCManagedPage(
          adapter: this,
          child: const SizedBox.shrink(),
          presentation: settings.presentation,
          key: settings.key,
        );
      }
      if (anchor != null) {
        _foreignAnchors[navigatorOutlet] = (order: entry.order, page: anchor);
      }
      if (route is _CCManagedPopGate<Object?>) route._owner = null;
    }
    if (!keepForeignRoot &&
        route != null &&
        route.isActive &&
        navigator != null) {
      _pendingRemovalResults[entry.backendEntryId] = result;
      _immediateRemovals.add(entry.backendEntryId);
      try {
        navigator.removeRoute<Object?>(route, result);
      } finally {
        _immediateRemovals.remove(entry.backendEntryId);
      }
    }
    if (_entryForNavigation(navigationId) != null) {
      _removeEntry(
        entry,
        result: result,
        eventKind: CCNavigationBackendEventKind.remove,
        preserveRenderLifetime: false,
      );
    }
    return const CCRouteCloseOutcome(CCRouteCloseStatus.closed);
  }

  @override
  /// Removes exact covering Entries while preserving the selected Page identity.
  Future<CCRouteActivationOutcome> activateExistingNavigation({
    required String targetNavigationId,
    required String hostId,
    required String navigatorOutlet,
    required List<String> expectedRemovalNavigationIds,
  }) async {
    _ensureAvailable();
    final target = _entryForNavigation(targetNavigationId);
    if (target == null ||
        target.request.hostId != hostId ||
        target.request.placement.navigatorOutlet != navigatorOutlet) {
      return const CCRouteActivationOutcome(CCRouteActivationStatus.notFound);
    }
    if (_coveringForeignRootRoute(navigatorOutlet) != null ||
        _observerFor(navigatorOutlet).foreignEntries.isNotEmpty) {
      return const CCRouteActivationOutcome(CCRouteActivationStatus.conflict);
    }
    final partition = _entriesForOutlet(
      navigatorOutlet,
    ).where((entry) => entry.request.hostId == hostId).toList(growable: false);
    final targetIndex = partition.indexOf(target);
    if (targetIndex == -1) {
      return const CCRouteActivationOutcome(CCRouteActivationStatus.notFound);
    }
    final actualRemovalIds = [
      for (final entry in partition.skip(targetIndex + 1))
        entry.request.navigationId,
    ];
    if (!_sameIds(actualRemovalIds, expectedRemovalNavigationIds)) {
      return const CCRouteActivationOutcome(CCRouteActivationStatus.conflict);
    }
    if (actualRemovalIds.isEmpty) {
      return const CCRouteActivationOutcome(CCRouteActivationStatus.activated);
    }

    final removalIds = actualRemovalIds.toSet();
    final removed = partition.skip(targetIndex + 1).toList(growable: false);
    for (final entry in removed.reversed) {
      _retainRouteExit(entry);
    }
    _markOutletChanged(navigatorOutlet);
    _state = _copyState(
      entries: _state.entries
          .where((entry) => !removalIds.contains(entry.request.navigationId))
          .toList(growable: false),
    );
    for (final entry in removed.reversed) {
      _renderedRoutes.remove(entry.backendEntryId);
      _pendingRemovalResults.remove(entry.backendEntryId);
      _completeResult(entry.request.navigationId, null);
      _emitEntryEvent(CCNavigationBackendEventKind.remove, entry);
    }
    _notifyStateListeners();
    return const CCRouteActivationOutcome(CCRouteActivationStatus.activated);
  }

  @override
  /// Asks the root Navigator to respect LocalHistory and Route pop disposition.
  Future<bool> maybePop({Object? result}) async =>
      (await maybePopOutcome(result: result)).handled;

  @override
  /// Coordinates one conditional Pop with exact managed or foreign ownership.
  Future<CCPopOutcome> maybePopOutcome({Object? result}) async {
    _ensureAvailable();
    return maybePopOutcomeAt(
      hostId: _host.id,
      navigatorOutlet: _popOutlet,
      result: result,
    );
  }

  @override
  /// Coordinates a conditional Pop in one exact Outlet partition.
  Future<CCPopOutcome> maybePopOutcomeAt({
    required String hostId,
    required String navigatorOutlet,
    Object? result,
  }) async {
    _ensureAvailable();
    if (hostId != _host.id || !_host.containsOutlet(navigatorOutlet)) {
      return const CCPopOutcome(handled: false);
    }
    final outlet = _coveringForeignRootRoute(navigatorOutlet) == null
        ? navigatorOutlet
        : 'root';
    final navigator = _host.navigatorKeyFor(outlet).currentState;
    if (navigator == null) return _unhandledPop(outlet);
    final top = _observerFor(outlet).topRoute;
    if (top == null) return _unhandledPop(outlet);
    if (_pendingPops.containsKey(top)) {
      return CCPopOutcome(
        handled: true,
        hostId: _host.id,
        navigatorOutlet: outlet,
      );
    }
    final shellRoute = top.settings is _CCManagedShellPage
        ? top
        : _canPopShell(outlet)
        ? _observers['root']?.topRoute
        : null;
    final operation = _CCManagedPopOperation(
      shellTarget: shellRoute == null ? null : _shellTarget(shellRoute),
      // Internal history may disappear during willPop. In that case the
      // actual exit must still pass its exact Managed Guard.
      approvedExit: !top.willHandlePopInternally,
    );
    _pendingPops[top] = operation;
    late final bool handled;
    try {
      handled = await Future.any([
        runZoned(
          () => navigator.maybePop<Object?>(result),
          zoneValues: {_CCManagedPopOperation.zoneKey: operation},
        ),
        operation.retired.future,
      ]);
    } finally {
      _pendingPops.remove(top);
    }
    if (!handled && shellRoute != null && !identical(shellRoute, top)) {
      // A child may have bubbled after a different branch gained focus.
      if (operation.shellTarget?.outlet != outlet ||
          !identical(_observers['root']?.topRoute, shellRoute) ||
          !_stillTargetsShell(shellRoute, operation)) {
        return CCPopOutcome(
          handled: true,
          hostId: _host.id,
          navigatorOutlet: outlet,
        );
      }
      // The original Guard was skipped for internal history. If that history
      // disappeared, the first child now bubbles instead of consuming Back.
      if (!operation.approvedExit && _entryForRoute(top) != null) {
        final decision = _evaluateNativePopGuard(
          CCPopTrigger.system,
          _nativePopTarget(top),
        );
        if (decision is CCPopDeny ||
            !_stillTargetsShell(shellRoute, operation)) {
          return CCPopOutcome(
            handled: true,
            guardDeniedCode: decision is CCPopDeny ? decision.code : null,
            hostId: _host.id,
            navigatorOutlet: outlet,
          );
        }
      }
      return maybePopOutcomeAt(
        hostId: hostId,
        navigatorOutlet: 'root',
        result: result,
      );
    }
    if (!handled) return _unhandledPop(outlet);
    if (operation.didPop && operation.removedBackendEntryId != null) {
      return CCPopOutcome(
        handled: true,
        removedBackendEntryId: operation.removedBackendEntryId,
        removedEntryOwner: CCPopRemovedEntryOwner.managed,
        hostId: _host.id,
        navigatorOutlet: outlet,
      );
    }
    return CCPopOutcome(
      handled: true,
      removedEntryOwner: operation.didPop
          ? CCPopRemovedEntryOwner.foreign
          : CCPopRemovedEntryOwner.none,
      hostId: _host.id,
      navigatorOutlet: outlet,
    );
  }

  @override
  /// Pops the root Navigator synchronously and reports its previous top owner.
  void pop({Object? result}) {
    final outcome = popOutcome(result: result);
    if (!outcome.handled) {
      throw const CCNavigationAdapterError(
        'The managed root Navigator has no removable route.',
      );
    }
  }

  @override
  /// Executes an approved business Pop without re-evaluating Runtime guards.
  CCPopOutcome popOutcome({Object? result}) {
    _ensureAvailable();
    return popOutcomeAt(
      hostId: _host.id,
      navigatorOutlet: _popOutlet,
      result: result,
    );
  }

  @override
  /// Executes an approved business Pop in one exact Outlet partition.
  CCPopOutcome popOutcomeAt({
    required String hostId,
    required String navigatorOutlet,
    Object? result,
  }) {
    _ensureAvailable();
    if (hostId != _host.id || !_host.containsOutlet(navigatorOutlet)) {
      return const CCPopOutcome(handled: false);
    }
    final outlet = _coveringForeignRootRoute(navigatorOutlet) == null
        ? navigatorOutlet
        : 'root';
    final navigator = _host.navigatorKeyFor(outlet).currentState;
    if (navigator == null) return _unhandledPop(outlet);
    if (!navigator.canPop()) {
      return _canPopShell(outlet)
          ? popOutcomeAt(
              hostId: hostId,
              navigatorOutlet: 'root',
              result: result,
            )
          : _unhandledPop(outlet);
    }
    final top = _observerFor(outlet).topRoute;
    final managed = _entryForRoute(top) ?? _topEntryForShellRoute(top);
    if (managed != null) {
      _pendingRemovalResults[managed.backendEntryId] = result;
    }
    navigator.pop<Object?>(result);
    final removed = top != null && !top.isCurrent;
    final removedManagedRoute = managed != null && removed;
    if (managed != null && !removedManagedRoute) {
      _pendingRemovalResults.remove(managed.backendEntryId);
    }
    return CCPopOutcome(
      handled: true,
      removedBackendEntryId: removedManagedRoute
          ? managed.backendEntryId
          : null,
      removedEntryOwner: !removed
          ? CCPopRemovedEntryOwner.none
          : managed == null
          ? CCPopRemovedEntryOwner.foreign
          : CCPopRemovedEntryOwner.managed,
      hostId: _host.id,
      navigatorOutlet: outlet,
    );
  }

  /// Reports the requested partition even if focus moved while Back waited.
  CCPopOutcome _unhandledPop(String outlet) =>
      CCPopOutcome(handled: false, hostId: _host.id, navigatorOutlet: outlet);

  @override
  /// Whether the rendered root Navigator currently accepts a Pop.
  bool canPop() {
    _ensureAvailable();
    return canPopAt(hostId: _host.id, navigatorOutlet: _popOutlet);
  }

  @override
  /// Reports Pop capability for one exact Outlet partition.
  bool canPopAt({required String hostId, required String navigatorOutlet}) {
    _ensureAvailable();
    if (hostId != _host.id || !_host.containsOutlet(navigatorOutlet)) {
      return false;
    }
    if (_coveringForeignRootRoute(navigatorOutlet) != null) {
      return _host.navigatorKey.currentState?.canPop() ?? false;
    }
    return (_host.navigatorKeyFor(navigatorOutlet).currentState?.canPop() ??
            false) ||
        _canPopShell(navigatorOutlet);
  }

  /// Whether an exhausted child can bubble Back to its current Shell anchor.
  bool _canPopShell(String outlet) {
    final shell = _shellForOutlet(outlet);
    final top = _observerFor('root').topRoute;
    return shell != null &&
        (_state.activeOutletsByShell[shell.shellId] ?? shell.initialOutlet) ==
            outlet &&
        top?.settings is _CCManagedShellPage &&
        (top!.settings as _CCManagedShellPage).shellId == shell.shellId &&
        (_host.navigatorKey.currentState?.canPop() ?? false);
  }

  /// Captures both the committed Entry and the rendered child before awaiting.
  _CCShellPopTarget? _shellTarget(Route<dynamic> route) {
    final settings = route.settings;
    if (settings is! _CCManagedShellPage) return null;
    final shell = _shells[settings.shellId];
    if (shell == null) return null;
    final outlet =
        _state.activeOutletsByShell[shell.shellId] ?? shell.initialOutlet;
    final child = _observers[outlet]?.topRoute;
    return (
      outlet: outlet,
      entryId: _topEntryForShellRoute(route)?.backendEntryId,
      child: child == null ? null : WeakReference(child),
    );
  }

  /// Shell identity alone survives branch changes, new children and popups.
  /// A stale Back must never carry its approval to any of those destinations.
  bool _stillTargetsShell(
    Route<dynamic> route,
    _CCManagedPopOperation operation,
  ) {
    final target = operation.shellTarget;
    if (target == null || _disposed || !route.isCurrent) return false;
    final current = _shellTarget(route);
    if (current == null ||
        current.outlet != target.outlet ||
        current.entryId != target.entryId)
      return false;
    final child = current.child?.target;
    if (child == null) return target.child == null;
    return identical(child, target.child?.target) &&
        child.isCurrent &&
        child.popDisposition == RoutePopDisposition.bubble;
  }

  /// Managed result/guard owner of a structural Shell Route's selected branch.
  _CCManagedEntry? _topEntryForShellRoute(Route<dynamic>? route) {
    final settings = route?.settings;
    if (settings is! _CCManagedShellPage) return null;
    final shell = _shells[settings.shellId];
    if (shell == null) return null;
    final outlet =
        _state.activeOutletsByShell[shell.shellId] ?? shell.initialOutlet;
    final entries = _entriesForOutlet(outlet);
    return entries.isEmpty ? null : entries.last;
  }

  @override
  /// Live managed or foreign target selected for context-free Back.
  CCNavigationPopTarget? get activePopTarget {
    return popTargetAt(hostId: _host.id, navigatorOutlet: _popOutlet);
  }

  @override
  /// Resolves actual ownership without changing Host focus or branch selection.
  CCNavigationPopTarget? popTargetAt({
    required String hostId,
    required String navigatorOutlet,
  }) {
    if (_disposed ||
        hostId != _host.id ||
        !_host.containsOutlet(navigatorOutlet))
      return null;
    final outlet = _coveringForeignRootRoute(navigatorOutlet) == null
        ? navigatorOutlet
        : 'root';
    final observer = _observerFor(outlet);
    final settings = observer.topRoute?.settings;
    if (settings is _CCManagedShellPage) {
      final shell = _shells[settings.shellId];
      if (shell != null) {
        return popTargetAt(
          hostId: hostId,
          navigatorOutlet:
              _state.activeOutletsByShell[shell.shellId] ?? shell.initialOutlet,
        );
      }
    }
    final foreignId = observer.foreignEntries[observer.topRoute];
    if (foreignId != null) {
      return CCNavigationPopTarget(
        hostId: _host.id,
        navigatorOutlet: outlet,
        backendEntryId: foreignId,
        owner: CCBackendEntryOwner.foreign,
      );
    }
    final entries = _entriesForOutlet(outlet);
    final entry =
        _entryForRoute(_observerFor(outlet).topRoute) ??
        (entries.isEmpty ? null : entries.last);
    if (entry == null) return null;
    return CCNavigationPopTarget(
      hostId: _host.id,
      navigatorOutlet: outlet,
      backendEntryId: entry.backendEntryId,
      handlesPopInternally: observer.topRoute?.willHandlePopInternally ?? false,
    );
  }

  /// Outlet selected for a navigation command without call-site Context.
  String get _popOutlet {
    final visible = _effectiveVisibleOutlets;
    final focused = _state.focusedOutlet;
    if (visible.contains(focused) &&
        _host.navigatorKeyFor(focused).currentState != null)
      return focused;
    final shellId = _state.activeShellId;
    final selected = _state.activeOutletsByShell[shellId];
    if (selected != null &&
        visible.contains(selected) &&
        _host.navigatorKeyFor(selected).currentState != null)
      return selected;
    final mounted = visible.where(
      (outlet) => _host.navigatorKeyFor(outlet).currentState != null,
    );
    if (mounted.length == 1) return mounted.single;
    return 'root';
  }

  /// Returns a foreign root Route visually covering one nested Outlet.
  ///
  /// RouterDelegate Back reaches the managed Adapter before Flutter can select
  /// a Navigator. A root Dialog or Popup must therefore be offered Pop before
  /// the focused child Navigator; structural Shell and placeholder Routes are
  /// not foreign surfaces.
  Route<dynamic>? _coveringForeignRootRoute(String outlet) {
    if (outlet == 'root') return null;
    return _foreignRootTop;
  }

  /// Real foreign root top, excluding implementation-owned structural Pages.
  Route<dynamic>? get _foreignRootTop {
    final route = _observerFor('root').topRoute;
    if (route == null ||
        !route.isCurrent ||
        _entryForRoute(route) != null ||
        route.settings is _CCManagedShellPage ||
        route.settings is _CCManagedPlaceholderPage) {
      return null;
    }
    return route;
  }

  @override
  /// Adds a Runtime observer and returns an idempotent removal callback.
  void Function() addBackendEventListener(
    CCNavigationBackendEventListener listener,
  ) {
    _backendListeners.add(listener);
    return () => _backendListeners.remove(listener);
  }

  /// Creates root Pages and retained Shell anchors in their shared Stack order.
  List<Page<Object?>> _buildRootPages(
    Page<Object?> Function(_CCManagedEntry) pageFor,
    Map<LocalKey, Page<Object?>> previousPages,
  ) {
    final layers = <({int order, Page<Object?> page})>[
      if (_foreignAnchors['root'] case final anchor?) anchor,
      for (final entry in _entriesForOutlet('root'))
        (order: entry.order, page: pageFor(entry)),
    ];
    for (final anchor in _state.shellAnchors.entries) {
      final shellId = anchor.key;
      final key = ValueKey<String>('ccrouter.managed.shell.$shellId');
      final previous = previousPages[key];
      layers.add((
        order: anchor.value,
        page:
            previous is _CCManagedShellPage &&
                identical(previous.adapter, this) &&
                previous.shellId == shellId
            ? previous
            : _CCManagedShellPage(key: key, shellId: shellId, adapter: this),
      ));
    }
    layers.sort((left, right) => left.order.compareTo(right.order));
    if (layers.isEmpty) {
      return const [
        _CCManagedPlaceholderPage(
          key: ValueKey<String>('ccrouter.managed.placeholder'),
        ),
      ];
    }
    return List.unmodifiable(layers.map((layer) => layer.page));
  }

  /// Creates Pages for one named Outlet partition.
  List<Page<Object?>> _buildOutletPages(
    String outlet,
    Page<Object?> Function(_CCManagedEntry) pageFor, {
    WidgetBuilder? baseBuilder,
    _CCManagedPlaceholderPage? previousBase,
  }) {
    final entries = _entriesForOutlet(outlet);
    final anchor = _foreignAnchors[outlet]?.page;
    if (baseBuilder != null) {
      return [
        previousBase ??
            _CCManagedPlaceholderPage(
              key: ValueKey<String>('ccrouter.managed.base.$outlet'),
              child: Builder(builder: baseBuilder),
            ),
        if (anchor != null) anchor,
        ...entries.map(pageFor),
      ];
    }
    if (entries.isEmpty) {
      if (anchor != null) return [anchor];
      return [
        _CCManagedPlaceholderPage(
          key: ValueKey<String>('ccrouter.managed.placeholder.$outlet'),
        ),
      ];
    }
    return List.unmodifiable([
      if (anchor != null) anchor,
      ...entries.map(pageFor),
    ]);
  }

  /// Returns the immutable bottom-to-top Entries of [outlet].
  List<_CCManagedEntry> _entriesForOutlet(String outlet) =>
      _state.byOutlet[outlet] ?? const [];

  /// Builds one generated destination and binds its exact Runtime RouteEntry.
  Page<Object?> _buildPage(_CCManagedEntry entry) {
    final request = entry.request;
    final destination = _catalog.destinationFor(request.routeId)!;
    final payload = CCRouterHostBinding.encodeNavigationPayload(request);
    final child = destination.build(
      CCRouteCodecValues(
        path: request.pathParameters,
        query: request.uri.queryParametersAll,
        extra: CCRouterHostBinding.decodeRouteExtra(payload),
      ),
    );
    final boundChild = CCRouterHostBinding.bindRouteEntry(
      payload: payload,
      child: child,
    );
    final presentation = request.presentation;
    if (_routeRequiresPopGuard(request.routeId) &&
        presentation is CCPagePresentation) {
      return _CCManagedGuardedPage(
        child: boundChild,
        presentation: presentation,
        adapter: this,
        key: entry.pageKey,
        name: request.routeId,
        arguments: request.extra,
        restorationId: entry.backendEntryId,
        predictiveBackHandler: _predictiveBackBridge,
      );
    }
    return _CCManagedPage(
      adapter: this,
      child: boundChild,
      presentation: presentation,
      key: entry.pageKey,
      name: request.routeId,
      arguments: request.extra,
      restorationId: entry.backendEntryId,
      predictiveBackHandler: _predictiveBackBridge,
    );
  }

  /// Resolves the Navigator used by one managed Outlet.
  NavigatorState? _navigatorForOutlet(String outlet) =>
      _host.navigatorKeyFor(outlet).currentState;

  /// Resolves a live backend identity from a concrete Flutter Route.
  String? _backendEntryIdForRoute(Route<dynamic> route) {
    for (final entry in _renderedRoutes.entries) {
      if (identical(entry.value.target, route)) return entry.key;
    }
    return null;
  }

  /// Records one sanitized predictive-back fallback without retaining Routes.
  void _recordPredictiveBackFallback(
    CCManagedPredictiveBackFallbackReason reason,
  ) {
    if (_predictiveBackBridge == null) return;
    if (_predictiveBackFallbacks.length >= 100) {
      _predictiveBackFallbacks.removeAt(0);
    }
    _predictiveBackFallbacks.add(
      CCManagedPredictiveBackFallbackEvent(
        reason: reason,
        hostId: _host.id,
        navigatorOutlet: _state.focusedOutlet,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Gives a pushed or replacement Entry its own result channel.
  Future<Object?> _push(CCNavigationRequest request, {bool replace = false}) {
    final result = Completer<Object?>();
    _results[request.navigationId] = result;
    _append(request, replace: replace);
    return result.future;
  }

  /// Replaces an Outlet top in a single commit. Removing the last child in a
  /// separate commit would discard its Shell's position below a root cover.
  void _append(CCNavigationRequest request, {bool replace = false}) {
    final entry = _CCManagedEntry(request, order: ++_entrySequence);
    final previous = _entriesForOutlet(
      request.placement.navigatorOutlet,
    ).lastOrNull;
    final next = [..._state.entries];
    if (replace && previous != null) {
      next.remove(previous);
      _retainRouteExit(previous);
      _finishRemoval(previous, CCNavigationBackendEventKind.remove);
    }
    next.add(entry);
    _commitForNavigation(next, entry, replacing: replace && previous != null);
    _emitEntryEvent(
      replace
          ? CCNavigationBackendEventKind.replace
          : CCNavigationBackendEventKind.push,
      entry,
      previousBackendEntryId: previous?.backendEntryId,
    );
  }

  /// Applies Go to one partition or Reset to every partition of this Host.
  void _replaceAll(CCNavigationRequest request, {required bool resetHost}) {
    final outlet = request.placement.navigatorOutlet;
    final removed = resetHost
        ? _state.entries
        : _state.entries
              .where(
                (entry) =>
                    entry.request.placement.navigatorOutlet == outlet ||
                    (outlet == 'root' &&
                        _shellForOutlet(
                              entry.request.placement.navigatorOutlet,
                            ) !=
                            null),
              )
              .toList(growable: false);
    final retained = _state.entries
        .where((entry) => !removed.contains(entry))
        .toList(growable: true);
    final parents = [
      for (final parent in request.parentStack)
        _CCManagedEntry(parent, order: ++_entrySequence),
    ];
    final entry = _CCManagedEntry(request, order: ++_entrySequence);
    retained.addAll([...parents, entry]);
    if (resetHost || outlet == 'root') {
      // Flutter reconciles the outer Pages on the next build. Freeze only
      // mounted Shells that this transaction actually removes, before clearing
      // their logical entries. A Reset into the same Shell keeps its owner.
      final retainedShell = _shellForOutlet(outlet)?.shellId;
      for (final route
          in _observers['root']?._liveRoutes ?? const <Route<dynamic>>{}) {
        final page = route.settings;
        if (page is _CCManagedShellPage &&
            page.shellId != retainedShell &&
            _state.shellAnchors.containsKey(page.shellId) &&
            route is TransitionRoute<Object?>) {
          _captureShellExit(route, _shells[page.shellId]!);
        }
      }
    }
    for (final affected in removed.followedBy(parents)) {
      _markOutletChanged(affected.request.placement.navigatorOutlet);
    }
    _commitForNavigation(
      retained,
      entry,
      clearActiveShell: resetHost || outlet == 'root',
    );
    for (final old in removed.reversed) {
      _retainRouteExit(old);
      _completeResult(old.request.navigationId, null);
      _renderedRoutes.remove(old.backendEntryId);
      _emitEntryEvent(CCNavigationBackendEventKind.remove, old);
    }
    for (final parent in parents) {
      _emitEntryEvent(CCNavigationBackendEventKind.push, parent);
    }
    _emitEntryEvent(
      removed.isEmpty
          ? CCNavigationBackendEventKind.push
          : CCNavigationBackendEventKind.replace,
      entry,
      previousBackendEntryId: removed.isEmpty
          ? null
          : removed.last.backendEntryId,
    );
  }

  /// Removes [entry], completes its channel once, and reveals its partition top.
  void _removeEntry(
    _CCManagedEntry entry, {
    Object? result,
    required CCNavigationBackendEventKind eventKind,
    bool notify = true,
    bool preserveRenderLifetime = true,
  }) {
    if (!_state.entries.contains(entry)) return;
    if (preserveRenderLifetime) _retainRouteExit(entry);
    _markOutletChanged(entry.request.placement.navigatorOutlet);
    final next = [..._state.entries]..remove(entry);
    _state = _copyState(entries: next);
    _finishRemoval(entry, eventKind, result: result);
    if (notify) _notifyStateListeners();
  }

  /// Ends the old result and observer correlation exactly once. Rendering
  /// remains owned by the outgoing Route until its transition completes.
  void _finishRemoval(
    _CCManagedEntry entry,
    CCNavigationBackendEventKind eventKind, {
    Object? result,
  }) {
    _renderedRoutes.remove(entry.backendEntryId);
    _pendingRemovalResults.remove(entry.backendEntryId);
    _completeResult(entry.request.navigationId, result);
    _emitEntryEvent(eventKind, entry);
  }

  /// Tracks only a live outgoing transition, never a retained empty anchor.
  void _retainRouteExit(
    _CCManagedEntry entry, {
    TransitionRoute<Object?>? outerRoute,
  }) {
    final navigationId = entry.request.navigationId;
    if (_routeExits.containsKey(navigationId)) return;
    final route = outerRoute ?? _renderedRoutes[entry.backendEntryId]?.target;
    if (_immediateRemovals.contains(entry.backendEntryId) ||
        route is! TransitionRoute<Object?> ||
        _foreignAnchors.values.any(
          (anchor) => anchor.page.key == entry.pageKey,
        )) {
      return;
    }
    final exit = _CCManagedRouteExit(
      outlet: outerRoute == null
          ? entry.request.placement.navigatorOutlet
          : 'root',
      onComplete: () => _routeExits.remove(navigationId),
    );
    _routeExits[navigationId] = exit;
    // The Future retains only this detachable signal, not Adapter or payload.
    unawaited(
      route.completed.then<void>(
        (_) => exit.complete(),
        onError: (Object _, StackTrace __) => exit.complete(),
      ),
    );
  }

  @override
  /// Keeps a removed page's Scope usable only through its pending render exit.
  void Function()? addRouteExitListener({
    required String navigationId,
    required String hostId,
    required void Function() onExited,
  }) {
    if (_disposed || hostId != _host.id) return null;
    return _routeExits[navigationId]?.addListener(onExited);
  }

  /// Commits one navigation transaction and updates structural Shell state.
  void _commitForNavigation(
    List<_CCManagedEntry> entries,
    _CCManagedEntry entry, {
    bool clearActiveShell = false,
    bool replacing = false,
  }) {
    final placement = entry.request.placement;
    _markOutletChanged(placement.navigatorOutlet);
    final shellId = _shellForOutlet(placement.navigatorOutlet)?.shellId;
    // A covered Shell keeps its root position and cannot claim Back focus.
    // Foreground split layouts still select their replacement's branch.
    if (replacing &&
        shellId != null &&
        _state.shellAnchors.containsKey(shellId) &&
        (_state.activeShellId != shellId || _rootCoversLayout)) {
      _state = _copyState(entries: entries);
      _notifyStateListeners();
      return;
    }
    if (shellId != null) {
      if (_state.activeOutletsByShell[shellId] != placement.navigatorOutlet) {
        _changedShells.add(shellId);
      }
      for (final item in _shellRenderExits.entries.toList()) {
        final exit = item.value;
        if (exit.shellId != shellId || exit.projectionRetired) continue;
        if (_observers['root']?._liveRoutes.contains(item.key) == true) {
          // Re-entry before Flutter saw the removal reuses the outer Route.
          // Replay updates skipped by the frozen children, including siblings.
          for (final outlet in _shells[shellId]!.outlets) {
            _markOutletChanged(outlet);
          }
          exit.complete();
        } else {
          exit.retireProjection();
        }
        _changedShells.add(shellId);
      }
    }
    final anchors = clearActiveShell
        ? <String, int>{}
        : {..._state.shellAnchors};
    final activeOutlets = {..._state.activeOutletsByShell};
    var visibleOutlets = {..._state.visibleOutlets};
    if (shellId != null) {
      if (_state.activeShellId != shellId || !anchors.containsKey(shellId)) {
        anchors[shellId] = entry.order;
      }
      activeOutlets[shellId] = placement.navigatorOutlet;
      visibleOutlets = {placement.navigatorOutlet};
    } else if (placement.navigatorOutlet == 'root') {
      if (anchors.isEmpty) visibleOutlets = {'root'};
    } else {
      visibleOutlets.add(placement.navigatorOutlet);
    }
    _state = _CCManagedNavigationState(
      revision: _state.revision + 1,
      entries: entries,
      shellAnchors: anchors,
      focusedOutlet: placement.navigatorOutlet,
      visibleOutlets: _hasExplicitVisibleOutlets
          ? _state.visibleOutlets
          : visibleOutlets,
      activeOutletsByShell: activeOutlets,
    );
    _notifyStateListeners();
  }

  /// A nested Navigator can outlive its last Managed Entry after native replacement.
  bool _hasShellContent(String shellId, List<_CCManagedEntry> entries) {
    final outlets = _shells[shellId]!.outlets;
    return entries.any(
          (entry) => outlets.contains(entry.request.placement.navigatorOutlet),
        ) ||
        outlets.any(
          (outlet) =>
              _foreignAnchors.containsKey(outlet) ||
              _observers[outlet]?.foreignEntries.isNotEmpty == true,
        );
  }

  /// Copies state, retiring empty Shell anchors and restoring the revealed one.
  _CCManagedNavigationState _copyState({
    required List<_CCManagedEntry> entries,
    bool clearActiveShell = false,
    String? focusedOutlet,
    String? exitingShellId,
    Set<String>? visibleOutlets,
    Map<String, String>? activeOutletsByShell,
  }) {
    final anchors = <String, int>{
      if (!clearActiveShell)
        for (final anchor in _state.shellAnchors.entries)
          if (anchor.key != exitingShellId &&
              _hasShellContent(anchor.key, entries))
            anchor.key: anchor.value,
    };
    final activeShell = _CCManagedNavigationState.topShell(anchors);
    final shellChanged = activeShell != _state.activeShellId;
    final revealedOutlet = activeShell == null
        ? 'root'
        : (_state.activeOutletsByShell[activeShell] ??
              _shells[activeShell]!.initialOutlet);
    return _CCManagedNavigationState(
      revision: _state.revision + 1,
      entries: entries,
      shellAnchors: anchors,
      focusedOutlet:
          focusedOutlet ??
          (shellChanged ? revealedOutlet : _state.focusedOutlet),
      visibleOutlets:
          visibleOutlets ??
          (shellChanged && !_hasExplicitVisibleOutlets
              ? {revealedOutlet}
              : _state.visibleOutlets),
      activeOutletsByShell: activeOutletsByShell ?? _state.activeOutletsByShell,
    );
  }

  /// The Shell must keep a protected Navigator mounted even after its last
  /// business Entry closes. The anchor itself owns no result or Route Scope.
  bool _outletOccupied(String outlet) =>
      _state.byOutlet.containsKey(outlet) ||
      _foreignAnchors.containsKey(outlet);

  /// Only the unretired Shell owns its child keys during the reverse transition.
  /// A same-frame re-entry retires that projection before publishing new Pages.
  List<Page<Object?>>? _frozenPagesFor(String outlet) {
    for (final exit in _shellRenderExits.values) {
      final pages = exit.pages?[outlet];
      if (pages != null) return pages;
    }
    return null;
  }

  /// Batches all removals and insertions belonging to one navigation commit.
  /// Only names and occupancy flags survive a deferred foreign-anchor release.
  void _markOutletChanged(String outlet) {
    _changedOutlets.putIfAbsent(outlet, () => _outletOccupied(outlet));
  }

  /// Only the relative position among root Pages and other Shells matters
  /// when a navigation transaction assigns fresh structural order tokens.
  bool _shellLayersChanged(Map<String, int> next) {
    final previous = _publishedAnchors;
    if (previous.length != next.length) return true;
    for (final anchor in next.entries) {
      final before = previous[anchor.key];
      if (before == null) return true;
      final after = anchor.value;
      if (before == after) continue;
      bool crossed(int order) => (order < before) != (order < after);
      if (_foreignAnchors['root'] case final root?) {
        if (crossed(root.order)) return true;
      }
      if (_entriesForOutlet('root').any((entry) => crossed(entry.order))) {
        return true;
      }
      for (final other in previous.entries) {
        final current = next[other.key];
        if (current == null || (other.value < before) != (current < after)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Resolves the affected subscribers once, before invoking external callbacks.
  /// A reentrant navigation starts with an independent, empty change set.
  void _notifyStateListeners() {
    if (!_changedOutlets.containsKey('root') &&
        _shellLayersChanged(_state.shellAnchors)) {
      _markOutletChanged('root');
    }
    _publishedAnchors = _state.shellAnchors;
    final listeners = <VoidCallback>[];
    final order = _locationEntry?.order;
    if (_locationOrder != order) {
      _locationOrder = order;
      if (_onLocationChanged case final listener?) listeners.add(listener);
    }
    for (final change in _changedOutlets.entries) {
      final outlet = change.key;
      if (change.value != _outletOccupied(outlet)) {
        final shell = _shellForOutlet(outlet);
        if (shell != null) _changedShells.add(shell.shellId);
      }
      if (_frozenPagesFor(outlet) == null) {
        _outletListeners.collect(outlet, listeners);
      }
    }
    for (final shell in _changedShells) {
      _shellListeners.collect(shell, listeners);
    }
    _changedOutlets.clear();
    _changedShells.clear();
    _emitVisibleOutlets();
    for (final listener in listeners) {
      listener();
    }
  }

  /// Compares expected backend identities without accepting reordered entries.
  bool _sameIds(List<String> actual, List<String> expected) {
    if (actual.length != expected.length) return false;
    for (var index = 0; index < actual.length; index++) {
      if (actual[index] != expected[index]) return false;
    }
    return true;
  }

  /// Resolves structural ownership independently of a page's declared metadata.
  CCNavigationShell? _shellForOutlet(String outlet) {
    for (final shell in _shells.values) {
      if (shell.outlets.contains(outlet)) return shell;
    }
    return null;
  }

  /// Publishes the same layout projection consumed by Flutter lifecycle hooks.
  void _emitVisibleOutlets() {
    CCPageLifecycleHostBridge.setActiveOutlets(
      hostId: _host.id,
      outlets: _disposed ? const <String>[] : _effectiveVisibleOutlets,
    );
    if (_disposed) return;
    _emit(
      CCNavigationBackendEvent(
        kind: CCNavigationBackendEventKind.outletsChanged,
        timestamp: DateTime.now(),
        backendOperationId: '$_eventNamespace-${++_eventSequence}',
        hostId: _host.id,
        sequence: _eventSequence,
        activeNavigatorOutlets: _effectiveVisibleOutlets,
      ),
    );
  }

  /// Returns the stable observer owned by one registered Outlet.
  _CCManagedNavigatorObserver _observerFor(String outlet) => _observers
      .putIfAbsent(outlet, () => _CCManagedNavigatorObserver(this, outlet));

  /// Starts a fresh renderer generation without altering the logical Stack.
  _CCManagedNavigatorObserver _attachRenderer(String outlet) {
    _observers[outlet]?.retire();
    final observer = _CCManagedNavigatorObserver(this, outlet);
    _observers[outlet] = observer;
    return observer;
  }

  /// Retires only this generation; an older disposal cannot clear a new mount.
  void _detachRenderer(_CCManagedNavigatorObserver observer) {
    observer.retire();
    if (identical(_observers[observer.outlet], observer)) {
      if (observer.outlet == 'root') {
        for (final exit in _shellRenderExits.values.toList()) {
          exit.complete();
        }
      }
      _observers.remove(observer.outlet);
    }
  }

  /// Selects [outlet] for context-free Back without changing Shell activation.
  void _focusOutlet(String outlet, {bool fromFocus = false}) {
    if (_disposed || _state.focusedOutlet == outlet) return;
    if (!_host.containsOutlet(outlet)) return;
    // A replacement Route may request focus inside a covered Navigator.
    // Explicit layouts can list Outlets from multiple retained Shells.
    if (fromFocus) {
      final shell = _shellForOutlet(outlet);
      if (shell != null &&
          (shell.shellId != _state.activeShellId ||
              !_effectiveVisibleOutlets.contains(outlet))) {
        return;
      }
    }
    _state = _CCManagedNavigationState.withFocus(_state, outlet);
    _predictiveBackBridge?.invalidateInactiveOutlets();
    _emitVisibleOutlets();
  }

  /// Activates one stateful Shell branch while preserving every branch Stack.
  void _activateOutlet(String shellId, String outlet) {
    _ensureAvailable();
    final shell = _shells[shellId];
    if (shell == null ||
        shell.type != CCShellType.statefulBranches ||
        !shell.outlets.contains(outlet)) {
      throw CCNavigationAdapterError(
        'Managed Shell "$shellId" cannot activate Outlet "$outlet".',
      );
    }
    final selectionChanged = _state.activeOutletsByShell[shellId] != outlet;
    if (selectionChanged) _changedShells.add(shellId);
    final layoutChanged =
        selectionChanged ||
        (!_hasExplicitVisibleOutlets &&
            (_state.visibleOutlets.length != 1 ||
                !_state.visibleOutlets.contains(outlet)));
    _state = layoutChanged
        ? _copyState(
            entries: _state.entries,
            focusedOutlet: outlet,
            visibleOutlets: _hasExplicitVisibleOutlets
                ? _state.visibleOutlets
                : {outlet},
            activeOutletsByShell: {
              ..._state.activeOutletsByShell,
              shellId: outlet,
            },
          )
        : _CCManagedNavigationState.withFocus(_state, outlet);
    _predictiveBackBridge?.invalidateInactiveOutlets();
    if (layoutChanged) {
      _notifyStateListeners();
    } else {
      _emitVisibleOutlets();
    }
    final entries = _entriesForOutlet(outlet);
    final top = entries.isEmpty ? null : entries.last;
    _emit(
      CCNavigationBackendEvent(
        kind: CCNavigationBackendEventKind.outletActivated,
        timestamp: DateTime.now(),
        backendEntryId: top?.backendEntryId,
        backendOperationId: '$_eventNamespace-${++_eventSequence}',
        hostId: _host.id,
        navigatorOutlet: outlet,
        sequence: _eventSequence,
        owner: top == null ? null : CCBackendEntryOwner.managed,
        navigationId: top?.request.navigationId,
        routeId: top?.request.routeId,
        placement:
            top?.request.placement ??
            CCRoutePlacement(
              hostId: _host.id,
              shellId: shellId,
              navigatorOutlet: outlet,
            ),
        activeNavigatorOutlets: _effectiveVisibleOutlets,
      ),
    );
    _emitVisibleOutlets();
  }

  /// Checks the live or exiting layout after validating Shell ownership.
  bool _shellHasEntries(
    String shellId,
    String outlet,
    Set<String>? exitingOutlets,
  ) {
    _ensureAvailable();
    final shell = _shells[shellId];
    if (shell == null || !shell.outlets.contains(outlet)) {
      throw CCNavigationAdapterError(
        'Managed Shell "$shellId" does not declare Outlet "$outlet".',
      );
    }
    return exitingOutlets?.contains(outlet) ?? _outletOccupied(outlet);
  }

  /// Falls back to Page removal when no observer claimed the exit.
  ///
  /// Flutter 3.44.9 calls onDidRemovePage before NavigatorObserver.didPop.
  /// Keep the Entry available through that synchronous notification so the
  /// observer can capture its receipt, exit lifetime and actual Route result.
  void _didRemovePage(Page<Object?> page) {
    if (page is! _CCManagedPage && page is! _CCManagedGuardedPage) return;
    final entry = _entryForPageKey(page.key);
    if (entry == null) return;
    scheduleMicrotask(() {
      if (_disposed) return;
      _removeEntry(
        entry,
        result: _pendingRemovalResults[entry.backendEntryId],
        eventKind: CCNavigationBackendEventKind.pop,
      );
    });
  }

  /// Keeps a mounted Shell visually intact until its structural Route exits.
  /// Declarative replacement can still be reversed before the next build.
  void _captureShellExit(
    TransitionRoute<Object?> route,
    CCNavigationShell shell,
  ) {
    if (_shellRenderExits.containsKey(route)) return;
    final exit = _CCManagedShellRenderExit(
      shellId: shell.shellId,
      occupiedOutlets: Set.unmodifiable(shell.outlets.where(_outletOccupied)),
      activeOutlet:
          _state.activeOutletsByShell[shell.shellId] ?? shell.initialOutlet,
      pages: {
        for (final outlet in shell.outlets)
          outlet:
              _host.navigatorKeyFor(outlet).currentState?.widget.pages ??
              [
                _CCManagedPlaceholderPage(
                  key: ValueKey('ccrouter.managed.placeholder.$outlet'),
                ),
              ],
      },
      onComplete: () => _shellRenderExits.remove(route),
    );
    _shellRenderExits[route] = exit;
    _changedShells.add(shell.shellId);
  }

  /// Starts the completion wait only after Flutter confirms the removal.
  /// A same-frame reversal never leaves a callback on the retained Route.
  void _watchShellExit(TransitionRoute<Object?> route) {
    final exit = _shellRenderExits[route];
    if (exit == null) return;
    unawaited(
      route.completed.then<void>(
        (_) => exit.complete(),
        onError: (Object _, StackTrace __) => exit.complete(),
      ),
    );
  }

  /// Records a native Pop, removal or replacement before its Route correlation is lost.
  void _didExitRoute(Route<dynamic> route, CCNavigationBackendEventKind kind) {
    final settings = route.settings;
    if (settings is _CCManagedShellPage) {
      final outlets = _shells[settings.shellId]?.outlets;
      if (outlets == null) return;
      final removed = _state.entries
          .where(
            (entry) =>
                outlets.contains(entry.request.placement.navigatorOutlet),
          )
          .toList();
      // A declarative removal only confirms an already committed transaction;
      // do not notify Router from Navigator.didUpdateWidget/build again.
      if (!_state.shellAnchors.containsKey(settings.shellId)) {
        if (route is TransitionRoute<Object?>) _watchShellExit(route);
        return;
      }
      final selected = _topEntryForShellRoute(route);
      // An explicit outer exit wins over any still-rendered foreign children.
      _state = _copyState(
        entries: _state.entries,
        exitingShellId: settings.shellId,
      );
      if (route is TransitionRoute<Object?>) {
        _captureShellExit(route, _shells[settings.shellId]!);
        _watchShellExit(route);
        for (final entry in removed) {
          if (_renderedRoutes[entry.backendEntryId]?.target != null) {
            _retainRouteExit(entry, outerRoute: route);
          }
        }
      }
      final result = selected == null ? null : _exitResult(selected, route);
      for (final entry in removed.reversed) {
        _removeEntry(
          entry,
          result: identical(entry, selected) ? result : null,
          eventKind: kind,
          notify: false,
        );
      }
      _notifyStateListeners();
      return;
    }
    final entry = _entryForRoute(route);
    if (entry == null) return;
    _removeEntry(entry, result: _exitResult(entry, route), eventKind: kind);
  }

  /// Adopts the exact Route result even if Flutter completes it after didReplace.
  /// A pending Runtime result (including null) already owns its exact channel.
  FutureOr<Object?> _exitResult(_CCManagedEntry entry, Route<dynamic> route) =>
      _pendingRemovalResults.containsKey(entry.backendEntryId)
      ? _pendingRemovalResults.remove(entry.backendEntryId)
      : route.popped;

  /// Retains a weak correlation while [route] belongs to a managed Page.
  void _didMountRoute(Route<dynamic> route) {
    final entry = _entryForRoute(route);
    if (entry != null) {
      _renderedRoutes[entry.backendEntryId] = WeakReference(route);
      if (route is _CCManagedPopGate<Object?>) route._owner = this;
    }
  }

  /// Drops a rendered correlation without mutating Store ownership.
  void _didUnmountRoute(Route<dynamic> route) {
    _pendingPops[route]?.retire();
    if (route is _CCManagedPopGate<Object?>) route._owner = null;
    final entry = _entryForRoute(route);
    if (entry != null) _renderedRoutes.remove(entry.backendEntryId);
  }

  /// Whether Runtime metadata marks [routeId] as requiring Pop policy.
  bool _routeRequiresPopGuard(String routeId) =>
      _routes[routeId]?.hasPopGuard ?? false;

  /// Retires empty Shells and releases popup anchors after their last cover leaves.
  void _releaseForeignAnchors({Route<dynamic>? exited}) {
    if (_disposed) return;
    final retireShell = _state.shellAnchors.keys.any(
      (id) => !_hasShellContent(id, _state.entries),
    );
    if (!retireShell && _foreignAnchors.isEmpty) return;
    final rootHasForeign =
        _observers['root']?.foreignEntries.isNotEmpty == true;
    // Native removal or replacement of the base is final, even when its
    // covering Route remains. Reject copied keys from application Pages.
    final exitedKey = switch (exited?.settings) {
      final _CCManagedPage page => page.key,
      final _CCManagedGuardedPage page => page.key,
      _ => null,
    };
    final removed = _foreignAnchors.keys.where((outlet) {
      if (exitedKey != null &&
          identical(_foreignAnchors[outlet]!.page.key, exitedKey)) {
        return true;
      }
      return !rootHasForeign &&
          _observers[outlet]?.foreignEntries.isNotEmpty != true;
    }).toList();
    if (!retireShell && removed.isEmpty) return;
    for (final outlet in removed) {
      _markOutletChanged(outlet);
      _foreignAnchors.remove(outlet);
    }
    _state = _copyState(entries: _state.entries);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _notifyStateListeners();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Returns only framework-created Pages; a copied key never conveys ownership.
  _CCManagedEntry? _entryForRoute(Route<dynamic>? route) {
    if (route == null ||
        (route.settings is! _CCManagedPage &&
            route.settings is! _CCManagedGuardedPage))
      return null;
    final settings = route.settings;
    final owner = settings is _CCManagedPage
        ? settings.adapter
        : (settings as _CCManagedGuardedPage).adapter;
    if (!identical(owner, this)) return null;
    final entry = _entryForPageKey((settings as Page<dynamic>).key);
    if (entry == null) return null;
    final rendered = _renderedRoutes[entry.backendEntryId]?.target;
    return rendered == null || identical(rendered, route) ? entry : null;
  }

  /// Returns the Entry with an exact stable Page key.
  _CCManagedEntry? _entryForPageKey(LocalKey? key) {
    if (key == null) return null;
    for (final entry in _state.entries) {
      if (entry.pageKey == key) return entry;
    }
    return null;
  }

  /// Returns the Entry with one Runtime navigation identity.
  _CCManagedEntry? _entryForNavigation(String navigationId) {
    for (final entry in _state.entries) {
      if (entry.request.navigationId == navigationId) return entry;
    }
    return null;
  }

  /// Completes and releases one optional typed result channel exactly once.
  void _completeResult(String navigationId, FutureOr<Object?> result) {
    final completer = _results.remove(navigationId);
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }

  /// Emits one raw event while isolating observational listener failures.
  void _emitEntryEvent(
    CCNavigationBackendEventKind kind,
    _CCManagedEntry entry, {
    String? previousBackendEntryId,
  }) {
    final request = entry.request;
    _emit(
      CCNavigationBackendEvent(
        kind: kind,
        timestamp: DateTime.now(),
        backendEntryId: entry.backendEntryId,
        backendOperationId: '$_eventNamespace-${++_eventSequence}',
        previousBackendEntryId: previousBackendEntryId,
        hostId: _host.id,
        navigatorOutlet: request.placement.navigatorOutlet,
        sequence: _eventSequence,
        owner: CCBackendEntryOwner.managed,
        navigationId: request.navigationId,
        routeId: request.routeId,
        uri: request.uri,
        placement: _concretePlacement(request.placement),
        location: request.uri.toString(),
        origin: request.origin,
        source: request.source,
      ),
    );
  }

  /// Resolves the Host alias for diagnostics without losing structural placement.
  CCRoutePlacement _concretePlacement(CCRoutePlacement placement) =>
      CCRoutePlacement(
        hostId: _host.id,
        shellId: placement.shellId,
        parentRouteId: placement.parentRouteId,
        navigatorOutlet: placement.navigatorOutlet,
      );

  /// Publishes a managed top only after the Navigator confirms that Route.
  void _emitTop(_CCManagedEntry entry, {_CCManagedEntry? previous}) {
    final request = entry.request;
    _emit(
      CCNavigationBackendEvent(
        kind: CCNavigationBackendEventKind.topChanged,
        timestamp: DateTime.now(),
        backendEntryId: entry.backendEntryId,
        backendOperationId: '$_eventNamespace-${++_eventSequence}',
        previousBackendEntryId: previous?.backendEntryId,
        hostId: _host.id,
        navigatorOutlet: request.placement.navigatorOutlet,
        sequence: _eventSequence,
        owner: CCBackendEntryOwner.managed,
        navigationId: request.navigationId,
        routeId: request.routeId,
        uri: request.uri,
        placement: _concretePlacement(request.placement),
        location: request.uri.toString(),
        origin: request.origin,
        source: request.source,
      ),
    );
  }

  /// Delivers [event] after Runtime commits the request identity.
  ///
  /// `CCNavigationAdapter.navigate` mutates the Store synchronously, while
  /// Runtime records its RouteEntry immediately after that method returns. A
  /// microtask keeps backend observation ordered behind that commit so the
  /// ledger never misclassifies a managed Page as foreign.
  void _emit(CCNavigationBackendEvent event) {
    scheduleMicrotask(() {
      if (_disposed) return;
      _predictiveBackBridge?.observeBackendEvent(event);
      for (final listener in _backendListeners.toList()) {
        try {
          listener(event);
        } catch (_) {
          // Observers cannot change navigation transaction success.
        }
      }
    });
  }

  /// Rejects unknown route, Host, or Outlet requests before mutation.
  void _ensureRequest(CCNavigationRequest request) {
    if (!_routes.containsKey(request.routeId)) {
      throw CCNavigationAdapterError(
        'Route "${request.routeId}" was not supplied to the managed Adapter.',
      );
    }
    final placement = request.placement;
    final shellId = placement.shellId;
    if (request.hostId != _host.id ||
        !_host.containsOutlet(placement.navigatorOutlet) ||
        (shellId != null &&
            (!_shells.containsKey(shellId) ||
                !_shells[shellId]!.outlets.contains(
                  placement.navigatorOutlet,
                )))) {
      throw CCNavigationAdapterError(
        'Navigation "${request.navigationId}" does not target the managed '
        'Host or a configured Outlet partition.',
      );
    }
  }

  /// Rejects work before initialization or after permanent disposal.
  void _ensureAvailable() {
    if (!_initialized || _disposed) {
      throw const CCNavigationAdapterError(
        'The managed navigation Adapter is not active.',
      );
    }
  }

  /// Rejects initialization work after disposal.
  void _ensureNotDisposed() {
    if (_disposed) {
      throw const CCNavigationAdapterError(
        'The managed navigation Adapter has been disposed.',
      );
    }
  }

  @override
  /// Fails pending results, releases listeners, and clears all retained state.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _initialized = false;
    final error = const CCNavigationAdapterError(
      'Managed navigation ended before the route result completed.',
    );
    final stackTrace = StackTrace.current;
    for (final completer in _results.values) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
    }
    _results.clear();
    foreignRouteBridge._dispose();
    _routes.clear();
    _popGuardEvaluator = null;
    _scopedPopGuardEvaluator = null;
    _renderedRoutes.clear();
    for (final exit in _routeExits.values.toList()) {
      exit.complete();
    }
    _routeExits.clear();
    for (final exit in _shellRenderExits.values.toList()) {
      exit.complete();
    }
    _shellRenderExits.clear();
    _immediateRemovals.clear();
    _foreignAnchors.clear();
    _pendingRemovalResults.clear();
    for (final operation in _pendingPops.values) {
      operation.retire();
    }
    _pendingPops.clear();
    for (final observer in _observers.values) {
      observer.clear();
    }
    _observers.clear();
    _shells.clear();
    _state = const _CCManagedNavigationState.empty();
    _changedOutlets.clear();
    _changedShells.clear();
    _publishedAnchors = const {};
    _emitVisibleOutlets();
    if (_locationOrder != null) _onLocationChanged?.call();
    _onLocationChanged = null;
    _outletListeners.retire();
    _shellListeners.retire();
    _backendListeners.clear();
    _predictiveBackBridge?.dispose();
    _predictiveBackFallbacks.clear();
  }
}

/// Indexes mounted projection listeners without retaining detached renderers.
final class _CCManagedSubscriptions {
  /// A generation being unmounted can overlap its successor.
  final Map<String, Set<VoidCallback>> _byId = {};

  /// Attaches a callback to the exact partition rendered by its owner.
  void add(String id, VoidCallback listener) =>
      (_byId[id] ??= {}).add(listener);

  /// An old generation may only detach its own callback.
  void remove(String id, VoidCallback listener) {
    final listeners = _byId[id];
    if (listeners == null) return;
    listeners.remove(listener);
    if (listeners.isEmpty) _byId.remove(id);
  }

  /// Copies only affected listeners so they can detach during dispatch.
  void collect(String id, List<VoidCallback> target) {
    if (_byId[id] case final listeners?) target.addAll(listeners);
  }

  /// Shutdown invalidates every projection, including frozen outgoing Routes.
  void retire() {
    final listeners = _byId.values.expand((group) => group).toList();
    _byId.clear();
    for (final listener in listeners) {
      listener();
    }
  }
}

/// Immutable root stack snapshot committed by one Adapter transaction.
final class _CCManagedNavigationState {
  /// Creates one snapshot with a monotonic [revision].
  _CCManagedNavigationState({
    required this.revision,
    required List<_CCManagedEntry> entries,
    required Map<String, int> shellAnchors,
    required this.focusedOutlet,
    required Set<String> visibleOutlets,
    required Map<String, String> activeOutletsByShell,
  }) : shellAnchors = Map.unmodifiable(shellAnchors),
       entries = List.unmodifiable(entries),
       byOutlet = _partition(entries),
       visibleOutlets = Set.unmodifiable(visibleOutlets),
       activeOutletsByShell = Map.unmodifiable(activeOutletsByShell);

  /// Advances the Back selection while sharing the immutable layout snapshot.
  _CCManagedNavigationState.withFocus(
    _CCManagedNavigationState previous,
    this.focusedOutlet,
  ) : revision = previous.revision + 1,
      entries = previous.entries,
      byOutlet = previous.byOutlet,
      shellAnchors = previous.shellAnchors,
      visibleOutlets = previous.visibleOutlets,
      activeOutletsByShell = previous.activeOutletsByShell;

  /// Creates the unattached empty state.
  const _CCManagedNavigationState.empty()
    : revision = 0,
      entries = const [],
      byOutlet = const {},
      shellAnchors = const {},
      focusedOutlet = 'root',
      visibleOutlets = const {'root'},
      activeOutletsByShell = const {};

  /// Monotonic version incremented for every committed mutation.
  final int revision;

  /// Groups Entries once per commit so renderers only inspect their own stack.
  static Map<String, List<_CCManagedEntry>> _partition(
    List<_CCManagedEntry> entries,
  ) {
    final groups = <String, List<_CCManagedEntry>>{};
    for (final entry in entries) {
      (groups[entry.request.placement.navigatorOutlet] ??= []).add(entry);
    }
    return Map.unmodifiable({
      for (final entry in groups.entries)
        entry.key: List<_CCManagedEntry>.unmodifiable(entry.value),
    });
  }

  /// Immutable partitions shared by Shell occupancy checks and Navigators.
  final Map<String, List<_CCManagedEntry>> byOutlet;

  /// Managed Entries in bottom-to-top order across Outlets.
  final List<_CCManagedEntry> entries;

  /// Retained structural root layers, each owned by its Shell's live Entries.
  final Map<String, int> shellAnchors;

  /// Uppermost retained Shell, independently of root overlay coverage.
  String? get activeShellId => topShell(shellAnchors);

  /// Selects the latest structural layer without relying on insertion order.
  static String? topShell(Map<String, int> anchors) {
    String? selected;
    var order = -1;
    for (final anchor in anchors.entries) {
      if (anchor.value > order) {
        selected = anchor.key;
        order = anchor.value;
      }
    }
    return selected;
  }

  /// Global order used to place the active Shell among root overlays.
  int? get shellAnchorOrder => shellAnchors[activeShellId];

  /// Outlet selected for operations that have no call-site Context.
  final String focusedOutlet;

  /// Simultaneously visible Outlets reported by the current Host layout.
  final Set<String> visibleOutlets;

  /// Foreground branch retained independently for every stateful Shell.
  final Map<String, String> activeOutletsByShell;
}

/// Immutable managed Stack entry with stable Flutter and backend identities.
final class _CCManagedEntry {
  /// Creates one Entry from a Runtime-validated [request].
  _CCManagedEntry(CCNavigationRequest request, {required this.order})
    : request = request.parentStack.isEmpty
          ? request
          : request.withParentStack(const []),
      backendEntryId = 'managed-${request.navigationId}',
      pageKey = ValueKey<String>('ccrouter.managed.${request.navigationId}');

  /// Monotonic Host-local structural order.
  final int order;

  /// Runtime request and typed arguments owned for this Entry lifetime.
  final CCNavigationRequest request;

  /// Stable identity exposed through backend events and Pop outcomes.
  final String backendEntryId;

  /// Flutter reconciles by value. The renderer compares by identity because
  /// only this immutable Entry owns this exact key and its bound Route Scope.
  final ValueKey<String> pageKey;
}

/// Route configuration exchanged between Flutter Router and CCRouter Runtime.
final class CCManagedRouteConfiguration {
  /// Creates one parsed location with its trust classification.
  const CCManagedRouteConfiguration({
    required this.uri,
    required this.trustedHistory,
  });

  /// Location entering Runtime matching and Codec validation.
  final Uri uri;

  /// Whether this location was emitted by the current backend session.
  final bool trustedHistory;
}

/// Parses platform route information without performing business matching.
final class _CCManagedRouteInformationParser
    extends RouteInformationParser<CCManagedRouteConfiguration> {
  /// Creates a parser recognizing browser history from [sessionId].
  const _CCManagedRouteInformationParser({required this.sessionId});

  /// Process-local marker preventing external locations from gaining trust.
  final String sessionId;

  @override
  /// Preserves the URI and validates only the opaque history marker.
  Future<CCManagedRouteConfiguration> parseRouteInformation(
    RouteInformation routeInformation,
  ) => SynchronousFuture(
    CCManagedRouteConfiguration(
      uri: routeInformation.uri,
      trustedHistory:
          routeInformation.state is Map<String, Object?> &&
          (routeInformation.state as Map<String, Object?>)['ccrouterSession'] ==
              sessionId,
    ),
  );

  @override
  /// Projects the current managed URI with non-sensitive session metadata.
  RouteInformation? restoreRouteInformation(
    CCManagedRouteConfiguration configuration,
  ) => RouteInformation(
    uri: configuration.uri,
    state: <String, Object?>{'ccrouterSession': sessionId},
  );
}

/// RouterDelegate that renders the Adapter Store through `Navigator.pages`.
final class _CCManagedRouterDelegate
    extends RouterDelegate<CCManagedRouteConfiguration>
    with ChangeNotifier {
  /// Binds one delegate to [adapter] for its complete lifecycle.
  _CCManagedRouterDelegate(
    this.adapter, {
    required this.initialLocationIsExternal,
    required this.initializeFromRouteInformation,
  }) {
    adapter._onLocationChanged = _onStateChanged;
  }

  /// Store and Runtime Adapter whose state this delegate renders.
  final CCManagedNavigationAdapter adapter;

  /// Whether initial Router configuration must pass external ingress policy.
  final bool initialLocationIsExternal;

  /// Whether this child Router admits its platform initial location.
  final bool initializeFromRouteInformation;

  /// Whether this delegate already released its Store listener.
  bool _disposed = false;

  /// Prevents a retained RouterConfig remount from replaying startup as a Go.
  bool _initialRoutePathApplied = false;

  /// Owns only the pending location; a newer location cancels it before dispatch.
  CCCancellationToken? _routeInformationCancellation;

  /// Root Navigator identity shared with Host context resolution.
  GlobalKey<NavigatorState> get navigatorKey => adapter._host.navigatorKey;

  @override
  /// Current URL projection, or null while initial navigation is unresolved.
  CCManagedRouteConfiguration? get currentConfiguration {
    final uri = adapter._currentUri;
    if (uri == null) return null;
    return CCManagedRouteConfiguration(uri: uri, trustedHistory: true);
  }

  @override
  /// Admits initial Host or platform location through Runtime policy.
  Future<void> setInitialRoutePath(
    CCManagedRouteConfiguration configuration,
  ) async {
    if (!initializeFromRouteInformation) return;
    if (_initialRoutePathApplied) return setNewRoutePath(configuration);
    await _applyRouteInformation(
      configuration,
      external: initialLocationIsExternal,
    );
    _initialRoutePathApplied = true;
  }

  @override
  /// Applies browser and platform locations through one Runtime Go transaction.
  Future<void> setNewRoutePath(CCManagedRouteConfiguration configuration) =>
      _applyRouteInformation(
        configuration,
        external: !configuration.trustedHistory,
      );

  /// Supersedes policy/defer waits even when the new URI is already current.
  Future<void> _applyRouteInformation(
    CCManagedRouteConfiguration configuration, {
    required bool external,
  }) async {
    _routeInformationCancellation?.cancel();
    _routeInformationCancellation = null;
    if (_disposed || adapter._disposed) return;
    if (adapter._currentUri == configuration.uri &&
        adapter.requests.isNotEmpty) {
      return;
    }
    final cancellation = CCCancellationToken();
    _routeInformationCancellation = cancellation;
    try {
      await CCRouterHostBinding.openRouteInformation(
        configuration.uri,
        external: external,
        placementOverride: CCRoutePlacement(hostId: adapter.hostId),
        cancellation: cancellation,
      );
    } on CCRouteCancelledError {
      if (!cancellation.isCancelled && !_disposed && CCRouter.isInitialized)
        rethrow;
    } finally {
      if (identical(_routeInformationCancellation, cancellation)) {
        _routeInformationCancellation = null;
      }
    }
  }

  @override
  /// Routes system Back through Runtime PopGuard and ownership coordination.
  Future<bool> popRoute() async => (await CCRouter.navigator.maybePopOutcome(
    trigger: CCPopTrigger.system,
  )).handled;

  /// Keeps Router URL notifications independent from root Page projection.
  late final _root = _CCManagedNavigatorRenderer(
    adapter: adapter,
    outlet: 'root',
  );

  @override
  /// The root renderer observes its own stack, including same-URI mutations.
  Widget build(BuildContext context) => _root;

  /// Reports each new location Entry, skipping mutations behind it.
  void _onStateChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  /// Detaches from Adapter state before releasing ChangeNotifier listeners.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _routeInformationCancellation?.cancel();
    _routeInformationCancellation = null;
    adapter._onLocationChanged = null;
    super.dispose();
  }
}

/// Structural Page that mounts one application-owned managed Shell.
final class _CCManagedShellPage extends Page<Object?> {
  /// Creates a stable anchor for [shellId].
  const _CCManagedShellPage({
    required this.shellId,
    required this.adapter,
    super.key,
  });

  /// Shell rendered by this structural layer.
  final String shellId;

  /// Store supplying the Shell's Outlet Navigators.
  final CCManagedNavigationAdapter adapter;

  @override
  /// Matches the Host route family so a covering Page does not insert and
  /// remove transition wrappers around the entire Shell Navigator subtree.
  Route<Object?> createRoute(BuildContext context) {
    late final PageRoute<Object?> route;
    late final surface = _CCManagedShellSurface(
      adapter: adapter,
      shellId: shellId,
      route: route,
    );
    Widget buildShell(BuildContext _) => surface;
    route = CCFlutterRouteFactory._usesCupertinoRouteFamily(context)
        ? _CCCupertinoShellRoute(settings: this, builder: buildShell)
        : _CCMaterialShellRoute(settings: this, builder: buildShell);
    return route;
  }
}

/// Keeps the structural Shell stationary on entry, with the same transition
/// wrapper at rest and while the next platform Page covers or reveals it.
mixin _CCShellTransition on PageRoute<Object?> {
  @override
  /// Revalidate the exact child after Flutter awaits the outer willPop.
  /// Unrelated native calls never inherit the pending Runtime operation.
  RoutePopDisposition get popDisposition {
    final adapter = (settings as _CCManagedShellPage).adapter;
    final operation = adapter._pendingPops[this];
    if (operation != null &&
        identical(Zone.current[_CCManagedPopOperation.zoneKey], operation) &&
        !adapter._stillTargetsShell(this, operation)) {
      return RoutePopDisposition.doNotPop;
    }
    return super.popDisposition;
  }

  @override
  /// A Shell has no primary transition and must not animate the prior Page.
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) => false;

  @override
  /// Only the secondary transition belongs to the structural surface.
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      delegatedTransition?.call(
        context,
        animation,
        secondaryAnimation,
        allowSnapshotting,
        child,
      ) ??
      child;
}

/// Structural route matching the Material Host's platform transition.
final class _CCMaterialShellRoute extends MaterialPageRoute<Object?>
    with _CCShellTransition {
  /// Builds the Shell once while keeping platform secondary transitions.
  _CCMaterialShellRoute({required super.settings, required super.builder});
}

/// Structural route matching a Cupertino Host's platform transition.
final class _CCCupertinoShellRoute extends CupertinoPageRoute<Object?>
    with _CCShellTransition {
  /// Builds the Shell once while keeping Cupertino secondary transitions.
  _CCCupertinoShellRoute({required super.settings, required super.builder});
}

/// Reactive Shell renderer retained by the structural Route.
final class _CCManagedShellSurface extends StatefulWidget {
  /// Creates a surface bound to one Store and Shell.
  const _CCManagedShellSurface({
    required this.adapter,
    required this.shellId,
    required this.route,
  });

  /// Exact outer Route used to locate its exit without observing ModalRoute.
  final PageRoute<Object?> route;

  /// Store whose revision drives child Navigator Pages.
  final CCManagedNavigationAdapter adapter;

  /// Shell contract and Host binding identity.
  final String shellId;

  @override
  /// Creates the Store listener for this structural Route.
  State<_CCManagedShellSurface> createState() => _CCManagedShellSurfaceState();
}

/// Rebuilds subscribed surfaces and exposes delivery counts in Flutter Inspector.
mixin _CCManagedProjectionListener<T extends StatefulWidget> on State<T> {
  /// Counts incoming notifications only in debug mode.
  int _notifications = 0;

  /// Schedules the affected projection and records deliveries before Flutter
  /// coalesces multiple updates into one build.
  void _onStateChanged() {
    if (!mounted) return;
    assert(() {
      _notifications++;
      return true;
    }());
    setState(() {});
  }

  @override
  /// Helps distinguish Store invalidation from inherited and Host rebuilds.
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IntProperty('projectionNotifications', _notifications));
  }
}

/// Rebuilds a Shell for selection, branch occupancy and exit ownership changes.
final class _CCManagedShellSurfaceState extends State<_CCManagedShellSurface>
    with _CCManagedProjectionListener<_CCManagedShellSurface> {
  @override
  /// Subscribes after the State is ready to rebuild.
  void initState() {
    super.initState();
    widget.adapter._shellListeners.add(widget.shellId, _onStateChanged);
  }

  /// Last Host layout, invalidated by configuration and inherited changes.
  Widget? _layout;

  /// Selection and occupancy are the complete mutable inputs to the binding.
  String? _selection;

  /// Snapshot used for comparison even if an Outlet changes twice in a frame.
  Set<String>? _occupied;

  @override
  /// Never mask Flutter dependencies registered directly by the Host builder.
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layout = null;
  }

  @override
  /// A new Host configuration must always reach its builder.
  void didUpdateWidget(_CCManagedShellSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    _layout = null;
  }

  @override
  /// Re-evaluate the Host binding when hot reload changes its implementation.
  void reassemble() {
    super.reassemble();
    _layout = null;
  }

  /// Live child Widgets remain stable while the Host rearranges the Shell.
  late final _navigators = Map<String, Widget>.unmodifiable({
    for (final outlet in widget.adapter._shells[widget.shellId]!.outlets)
      outlet: _CCManagedOutletNavigator(
        adapter: widget.adapter,
        outlet: outlet,
      ),
  });

  @override
  /// Releases the Store callback before this Route leaves the tree.
  void dispose() {
    widget.adapter._shellListeners.remove(widget.shellId, _onStateChanged);
    super.dispose();
  }

  @override
  /// Invokes the application binding with managed Outlet Navigators.
  Widget build(BuildContext context) {
    // The structural Route may rebuild during its exit after Runtime shutdown.
    // Its Store has retired; never call a Host binding with cleared metadata.
    if (widget.adapter._disposed) return const SizedBox.shrink();
    final exit = widget.adapter._shellRenderExits[widget.route];
    // Re-entry transfers these Outlet keys to the new structural Route. Keep
    // this tombstone until the old outer Route completes so it cannot rebuild
    // the live Store and become a second Navigator owner.
    if (exit?.projectionRetired ?? false) {
      _layout = null;
      return const SizedBox.shrink();
    }
    final shell = widget.adapter._shells[widget.shellId]!;
    final binding = widget.adapter._shellBindings[widget.shellId]!;
    final activeOutlet =
        exit?.activeOutlet ??
        widget.adapter._state.activeOutletsByShell[widget.shellId] ??
        shell.initialOutlet;
    final occupied =
        exit?.occupiedOutlets ??
        shell.outlets.where(widget.adapter._outletOccupied).toSet();
    if (_layout != null &&
        _selection == activeOutlet &&
        setEquals(_occupied, occupied)) {
      return _layout!;
    }
    final adapter = widget.adapter;
    // A scope captured by the Host must see the frozen occupancy immediately
    // on Pop without retaining the structural Route after its transition.
    final route = WeakReference(widget.route);
    final layout = binding.builder(
      context,
      CCManagedShellScope._(
        shellId: shell.shellId,
        type: shell.type,
        outlets: shell.outlets,
        activeOutlet: activeOutlet,
        navigators: _navigators,
        hasEntries: (outlet) => adapter._shellHasEntries(
          shell.shellId,
          outlet,
          adapter._shellRenderExits[route.target]?.occupiedOutlets,
        ),
        activateOutlet: (outlet) =>
            adapter._activateOutlet(shell.shellId, outlet),
      ),
    );
    _selection = activeOutlet;
    _occupied = occupied;
    _layout = layout;
    return layout;
  }
}

/// Validates the Host configuration independently of Store notifications.
final class _CCManagedOutletState extends State<CCManagedOutlet> {
  /// Rejects unknown and root Outlet composition mistakes.
  void _validateOutlet() {
    if (widget.outlet == 'root' ||
        !widget.backend.host.containsOutlet(widget.outlet)) {
      throw FlutterError(
        'CCManagedOutlet requires a registered non-root Outlet on its Backend.',
      );
    }
  }

  @override
  /// Renders the exact named Outlet Navigator.
  Widget build(BuildContext context) {
    _validateOutlet();
    return _CCManagedOutletNavigator(
      adapter: widget.backend.adapter,
      outlet: widget.outlet,
      hostOutlet: widget,
    );
  }
}

/// Builds one Navigator while keeping focus separate from route placement.
final class _CCManagedOutletNavigator extends StatelessWidget {
  /// Creates a renderer for one exact [outlet].
  const _CCManagedOutletNavigator({
    required this.adapter,
    required this.outlet,
    this.hostOutlet,
  });

  /// Store projected by the child Navigator.
  final CCManagedNavigationAdapter adapter;

  /// Host-registered Outlet identity.
  final String outlet;

  /// Host configuration whose replacement requests fresh destinations.
  /// Shell-owned Navigators receive only the Store projection.
  final CCManagedOutlet? hostOutlet;

  @override
  /// Wraps interaction only to select context-free Back fallback.
  Widget build(BuildContext context) => Focus(
    onFocusChange: (focused) {
      if (focused) adapter._focusOutlet(outlet, fromFocus: true);
    },
    child: Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => adapter._focusOutlet(outlet),
      child: HeroControllerScope.none(
        child: _CCManagedNavigatorRenderer(
          adapter: adapter,
          outlet: outlet,
          hostOutlet: hostOutlet,
        ),
      ),
    ),
  );
}

/// Moves renderer ownership with its Navigator during same-frame reparenting.
///
/// A private key type prevents collisions with Host-created GlobalObjectKeys.
final class _CCManagedRendererKey
    extends GlobalObjectKey<_CCManagedNavigatorRendererState> {
  /// Uses the exact Host Navigator key as a stable, payload-free identity.
  const _CCManagedRendererKey(super.value);
}

/// Identifies the managed Page revealed for the rest of this frame.
final class _CCManagedPopupDismissal {
  /// Holds only a payload-free key, even if the frame is delayed.
  _CCManagedPopupDismissal(this.key);

  /// Exact Entry revealed in this Navigator generation.
  final LocalKey key;

  /// The post-frame callback closes the window without retaining the observer.
  bool active = true;
}

/// Owns one actual Navigator generation, independently of retained Entries.
final class _CCManagedNavigatorRenderer extends StatefulWidget {
  /// Projects one Outlet; root additionally supplies Host observers and Shells.
  _CCManagedNavigatorRenderer({
    required this.adapter,
    required this.outlet,
    this.hostOutlet,
  }) : super(key: _CCManagedRendererKey(adapter._host.navigatorKeyFor(outlet)));

  /// Logical Stack owner, which can outlive this mounted renderer.
  final CCManagedNavigationAdapter adapter;

  /// Exact partition rendered by this Navigator.
  final String outlet;

  /// Supplies the optional base and distinguishes Host refreshes from Store
  /// notifications, even when Flutter coalesces both into one build.
  final CCManagedOutlet? hostOutlet;

  @override
  /// Creates deterministic attach/detach ownership for this renderer.
  State<_CCManagedNavigatorRenderer> createState() =>
      _CCManagedNavigatorRendererState();
}

/// Fences observer callbacks across unmount, replacement and same-frame remount.
final class _CCManagedNavigatorRendererState
    extends State<_CCManagedNavigatorRenderer>
    with _CCManagedProjectionListener<_CCManagedNavigatorRenderer> {
  /// Observer identity doubles as the generation token.
  late _CCManagedNavigatorObserver _observer;

  /// Only a live projection of the same Host configuration can be reused.
  bool _canReuse = false;

  @override
  /// Attaches before Flutter can mount any child Route.
  void initState() {
    super.initState();
    _observer = widget.adapter._attachRenderer(widget.outlet);
    widget.adapter._outletListeners.add(widget.outlet, _onStateChanged);
  }

  @override
  /// Moves ownership if a Host reuses this Widget position for another Outlet.
  void didUpdateWidget(covariant _CCManagedNavigatorRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.hostOutlet, widget.hostOutlet)) {
      _canReuse = false;
    }
    if (!identical(oldWidget.adapter, widget.adapter) ||
        oldWidget.outlet != widget.outlet) {
      _canReuse = false;
      oldWidget.adapter._outletListeners.remove(
        oldWidget.outlet,
        _onStateChanged,
      );
      oldWidget.adapter._detachRenderer(_observer);
      _observer = widget.adapter._attachRenderer(widget.outlet);
      widget.adapter._outletListeners.add(widget.outlet, _onStateChanged);
    }
  }

  @override
  /// Drops all rendering-only ownership, preserving business Entries/results.
  void dispose() {
    widget.adapter._outletListeners.remove(widget.outlet, _onStateChanged);
    widget.adapter._detachRenderer(_observer);
    super.dispose();
  }

  @override
  /// Notifies only retained Routes whose Page content actually changed.
  Widget build(BuildContext context) {
    final adapter = widget.adapter;
    final mountedNavigator = adapter._navigatorForOutlet(widget.outlet)?.widget;
    final previous = mountedNavigator?.observers.contains(_observer) == true
        ? mountedNavigator
        : null;
    final previousPages = <LocalKey, Page<Object?>>{};
    if (previous != null) {
      for (final page in previous.pages) {
        if (page.key case final key?) previousPages[key] = page;
      }
    }
    final pages = _projectPages(previousPages, previous?.pages);
    return _CCManagedPageChanges(
      disposed: adapter._disposed,
      changed: {
        for (final page in pages)
          if (page is! _CCManagedShellPage &&
              previousPages.containsKey(page.key) &&
              !identical(page, previousPages[page.key]))
            page.key!,
      },
      // Keep each Navigator's semantic geometry separate during pane moves.
      child: Semantics(
        container: true,
        child: previous != null && identical(previous.pages, pages)
            ? previous
            : Navigator(
                key: adapter._host.navigatorKeyFor(widget.outlet),
                pages: pages,
                observers: widget.outlet == 'root'
                    ? adapter._rootObservers
                    : [_observer],
                onDidRemovePage: adapter._didRemovePage,
              ),
      ),
    );
  }

  /// Retains exact Entry identities unless the Host supplied a new Outlet.
  /// A local Push during popup dismissal also refreshes the revealed Page.
  List<Page<Object?>> _projectPages(
    Map<LocalKey, Page<Object?>> previousPages,
    List<Page<Object?>>? previous,
  ) {
    if (widget.adapter._frozenPagesFor(widget.outlet) case final pages?) {
      _canReuse = false;
      return pages;
    }
    final adapter = widget.adapter;
    final dismissal = _observer._popupDismissal;
    final refreshKey =
        dismissal != null &&
            dismissal.active &&
            adapter
                ._entriesForOutlet(widget.outlet)
                .any((entry) => !previousPages.containsKey(entry.pageKey))
        ? dismissal.key
        : null;
    Page<Object?> pageFor(_CCManagedEntry entry) {
      if (_canReuse && !identical(entry.pageKey, refreshKey)) {
        final previous = previousPages[entry.pageKey];
        if (previous != null && identical(previous.key, entry.pageKey)) {
          return previous;
        }
      }
      return adapter._buildPage(entry);
    }

    final base = previousPages.values.firstOrNull;
    final pages = widget.outlet == 'root'
        ? adapter._buildRootPages(pageFor, previousPages)
        : adapter._buildOutletPages(
            widget.outlet,
            pageFor,
            baseBuilder: widget.hostOutlet?.baseBuilder,
            previousBase:
                _canReuse &&
                    base is _CCManagedPlaceholderPage &&
                    base.child != null
                ? base
                : null,
          );
    _canReuse = true;
    // Flutter requires non-empty pages. Diffing a new placeholder would push
    // it *above* the last remaining imperative Route. Keep this generation's
    // list identity until a real Page arrives, dropping every retired payload.
    if (pages.length == 1 &&
        pages.single is _CCManagedPlaceholderPage &&
        widget.hostOutlet?.baseBuilder == null &&
        _observer.foreignEntries.isNotEmpty &&
        _observer._liveRoutes.every(_observer.foreignEntries.containsKey)) {
      if (previous is _CCManagedProjection) {
        previous.retire(pages.single);
        return previous;
      }
    }
    // A temporary push can be removed again before Flutter builds. Require
    // ordered object identity so a Host refresh or replacement always wins.
    if (previous != null && previous.length == pages.length) {
      var index = 0;
      while (index < pages.length && identical(previous[index], pages[index])) {
        index++;
      }
      if (index == pages.length) return previous;
    }
    return _CCManagedProjection(pages);
  }
}

/// Read-only Navigator input that can relinquish a fully removed projection.
///
/// Only the Renderer retires this view, after the observer confirms every
/// Page has gone. Actual outgoing Routes keep their own settings until disposal.
final class _CCManagedProjection extends UnmodifiableListView<Page<Object?>> {
  /// Owns the snapshot shared with Flutter, including a frozen Shell exit.
  _CCManagedProjection(List<Page<Object?>> pages) : this._([...pages]);

  /// Exposes only the read-only view to Flutter.
  _CCManagedProjection._(this._pages) : super(_pages);

  /// Renderer-owned storage for one declarative update.
  final List<Page<Object?>> _pages;

  /// Releases Widgets and route arguments while a pageless Route owns the stack.
  void retire(Page<Object?> placeholder) {
    _pages
      ..clear()
      ..add(placeholder);
  }
}

/// Internal page displayed only while the first Runtime location is unresolved.
final class _CCManagedPlaceholderPage extends Page<Object?> {
  /// Creates the stable non-business placeholder Page.
  const _CCManagedPlaceholderPage({super.key, this.child});

  /// A stable Host subtree survives transition-driven dependency changes.
  final Widget? child;

  @override
  /// Creates a zero-duration Route with no managed Entry or payload.
  Route<Object?> createRoute(BuildContext context) => PageRouteBuilder<Object?>(
    settings: this,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, _, _) => const _CCManagedBaseContent(),
  );
}

/// Supplies stable Host content while Navigator rebuilds its page builders.
final class _CCManagedBaseContent extends StatelessWidget {
  /// Defers the Host builder until the base itself needs rebuilding.
  const _CCManagedBaseContent();

  @override
  /// The Host Builder tracks its own dependencies independently of this lookup.
  Widget build(BuildContext context) {
    final page =
        _CCManagedPageChanges.watch(context) as _CCManagedPlaceholderPage;
    return page.child ?? const SizedBox.shrink();
  }
}

/// Branch and child identity without retaining a detached child Navigator.
typedef _CCShellPopTarget = ({
  String outlet,
  String? entryId,
  WeakReference<Route<dynamic>>? child,
});

/// Correlates one maybePop continuation with the actual Navigator callback.
final class _CCManagedPopOperation {
  /// Creates an uncommitted claim for a single live Navigator Route.
  _CCManagedPopOperation({
    required this.shellTarget,
    required this.approvedExit,
  });

  /// Correlates Flutter's async maybePop continuation with its actual observer.
  static final Object zoneKey = Object();

  /// Child that received this operation's approval before Shell bubbling.
  final _CCShellPopTarget? shellTarget;

  /// True only when Runtime checked Page exit before calling maybePop.
  final bool approvedExit;

  /// True only when this operation's Zone produced the exact didPop callback.
  bool didPop = false;

  /// Managed identity observed at commit, including a Shell's selected child.
  String? removedBackendEntryId;

  /// Ends only the framework wait if Flutter's willPop outlives its renderer.
  final Completer<bool> retired = Completer<bool>();

  /// Consumes teardown as handled without claiming an unconfirmed removal.
  void retire() {
    if (!retired.isCompleted) retired.complete(true);
  }
}

/// Holds an outgoing Shell's Pages until its outer Route finishes rendering.
final class _CCManagedShellRenderExit {
  /// Captures existing Pages without allocating new Managed Entries or Scopes.
  _CCManagedShellRenderExit({
    required this.shellId,
    required this.activeOutlet,
    required this.occupiedOutlets,
    required this.pages,
    required VoidCallback onComplete,
  }) : _onComplete = onComplete;

  /// Identifies the Outlet owner whose keys must transfer on Shell re-entry.
  final String shellId;

  /// Suppresses an outgoing surface after a new instance claims its Outlets.
  bool projectionRetired = false;

  /// Keeps the selected branch stable while the active Store reveals its parent.
  final String activeOutlet;

  /// Branch names at exit, independent of empty placeholders and live re-entry.
  final Set<String> occupiedOutlets;

  /// Exact existing child Pages; cleared on Route completion or renderer detach.
  Map<String, List<Page<Object?>>>? pages;

  /// Detachable bookkeeping callback, never retained after teardown.
  VoidCallback? _onComplete;

  /// Drops old Pages while retaining the tombstone through outer completion.
  void retireProjection() {
    projectionRetired = true;
    pages = null;
  }

  /// Releases all payload-bearing Pages before dropping Adapter bookkeeping.
  void complete() {
    pages = null;
    final onComplete = _onComplete;
    _onComplete = null;
    onComplete?.call();
  }
}

/// Detachable render-exit signal that never retains a Flutter Route or payload.
final class _CCManagedRouteExit {
  /// Registers Adapter bookkeeping cleanup without retaining it after exit.
  _CCManagedRouteExit({required this.outlet, required VoidCallback onComplete})
    : _onComplete = onComplete;

  /// Renderer partition whose teardown must also finish this wait.
  final String outlet;

  /// Callback removed before any subscriber runs, including Adapter disposal.
  VoidCallback? _onComplete;

  /// Runtime callbacks explicitly detachable before a delayed Flutter exit.
  final Set<VoidCallback> _listeners = {};

  /// Adds one subscriber while rendering remains pending.
  VoidCallback? addListener(VoidCallback listener) {
    if (_onComplete == null) return null;
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  /// Releases all ownership once and then signals waiting Scope closures.
  void complete() {
    final onComplete = _onComplete;
    if (onComplete == null) return;
    _onComplete = null;
    onComplete();
    final listeners = _listeners.toList();
    _listeners.clear();
    for (final listener in listeners) {
      listener();
    }
  }
}

/// Invalidates cached Route content only for a changed Page in this Navigator.
final class _CCManagedPageChanges extends InheritedModel<LocalKey> {
  /// Carries only keys so retired Pages and their payloads can be released.
  const _CCManagedPageChanges({
    required this.changed,
    required this.disposed,
    required super.child,
  });

  /// Existing Page keys whose content was replaced in the latest projection.
  final Set<LocalKey> changed;

  /// Shutting down the Store releases even outgoing Page content.
  final bool disposed;

  /// Flutter can retain the same Route while replacing its settings in place.
  /// Subscribe to the Page key independently of current/covered status.
  static Page<Object?> watch(BuildContext context) {
    final page = ModalRoute.settingsOf(context)! as Page<Object?>;
    InheritedModel.inheritFrom<_CCManagedPageChanges>(
      context,
      aspect: page.key,
    );
    return page;
  }

  @override
  /// Ordinary pushes and pops keep the content of all retained Pages.
  bool updateShouldNotify(_CCManagedPageChanges oldWidget) =>
      disposed != oldWidget.disposed || changed.isNotEmpty;

  @override
  /// Limits Host refreshes and anchor retirement to their affected keys.
  bool updateShouldNotifyDependent(
    _CCManagedPageChanges oldWidget,
    Set<LocalKey> dependencies,
  ) => disposed != oldWidget.disposed || dependencies.any(changed.contains);
}

/// Keeps outgoing content until Flutter finishes the reverse transition.
/// Empty foreign anchors and shutdown release content before Route disposal.
final class _CCManagedRouteContent extends StatelessWidget {
  /// Reads the live Page instead of retaining the original destination.
  const _CCManagedRouteContent();

  @override
  /// Reads the current content even while this Route is covered.
  Widget build(BuildContext context) {
    final settings = _CCManagedPageChanges.watch(context);
    return switch (settings) {
      final _CCManagedPage page when !page.adapter._disposed => page.child,
      final _CCManagedGuardedPage page when !page.adapter._disposed =>
        page.child,
      _ => const SizedBox.shrink(),
    };
  }
}

/// Private Page identity distinguishes owned entries from arbitrary copied keys.
final class _CCManagedPage extends Page<Object?> {
  /// Creates one immutable destination projection or empty foreign-route anchor.
  const _CCManagedPage({
    required this.adapter,
    required this.child,
    required this.presentation,
    this.predictiveBackHandler,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  /// Current content; empty anchors retain neither payload nor Route Scope.
  final Widget child;

  /// Owning Store distinguishing live/outgoing content from empty anchors.
  final CCManagedNavigationAdapter adapter;

  /// Backend-neutral rendering contract for this entry.
  final CCRoutePresentation presentation;

  /// Optional Host coordinator for default Android Material routes.
  final CCFlutterPredictiveBackHandler? predictiveBackHandler;

  @override
  /// Builds through shared presentation logic while reading updated Page content.
  Route<Object?> createRoute(BuildContext context) =>
      CCFlutterRouteFactory.createRoute<Object?>(
        context: context,
        child: const _CCManagedRouteContent(),
        presentation: presentation,
        settings: this,
        predictiveBackHandler: predictiveBackHandler,
      );
}

/// Managed Page that evaluates PopGuard immediately before an iOS edge swipe.
///
/// Android and non-interactive presentation paths continue through the shared
/// route factory so predictive-back and custom-transition behavior is unchanged.
final class _CCManagedGuardedPage extends CCFlutterPage<Object?> {
  /// Creates one guarded Page with Adapter-owned gesture coordination.
  const _CCManagedGuardedPage({
    required super.child,
    required super.presentation,
    required this.adapter,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    super.predictiveBackHandler,
  });

  /// Adapter that owns the corresponding managed Entry and gesture gate.
  final CCManagedNavigationAdapter adapter;

  @override
  /// Creates an iOS-aware guarded Route or preserves the shared fallback.
  Route<Object?> createRoute(BuildContext context) {
    final value = presentation;
    final useCupertino = switch (value.routeType) {
      CCPageRouteType.cupertino => true,
      CCPageRouteType.material => false,
      CCPageRouteType.platformDefault =>
        CCFlutterRouteFactory._usesCupertinoRouteFamily(context),
    };
    final usesInteractiveIosTransition =
        useCupertino ||
        Theme.of(_CCNavigationLookup(context)).platform == TargetPlatform.iOS;
    if (value.transition != CCPageTransitionType.platformDefault ||
        !value.opaque ||
        !usesInteractiveIosTransition) {
      return CCFlutterRouteFactory.createRoute<Object?>(
        context: context,
        child: const _CCManagedRouteContent(),
        presentation: presentation,
        settings: this,
        predictiveBackHandler: predictiveBackHandler,
      );
    }
    if (useCupertino) {
      return _CCManagedGuardedCupertinoPageRoute<Object?>(
        settings: this,
        fullscreenDialog: value.fullscreenDialog,
        builder: (_) => const _CCManagedRouteContent(),
      );
    }
    return _CCManagedGuardedMaterialPageRoute<Object?>(
      settings: this,
      fullscreenDialog: value.fullscreenDialog,
      builder: (_) => const _CCManagedRouteContent(),
    );
  }
}

/// Intercepts only a guarded Page exit before Flutter notifies PopScope/Form.
///
/// Reading popDisposition never runs application policy. Native local vetoes,
/// first-route bubbling and LocalHistory retain Flutter's own disposition.
mixin _CCManagedPopGate<T> on ModalRoute<T> {
  /// Attached only while the observer owns this exact rendered destination.
  CCManagedNavigationAdapter? _owner;

  /// True only during the synchronous Flutter swipe eligibility check.
  bool _checkingSwipe = false;

  /// The current Runtime operation owns its approval across asynchronous willPop.
  bool get _runtimeApproved {
    final operation = _owner?._pendingPops[this];
    return operation != null &&
        operation.approvedExit &&
        identical(Zone.current[_CCManagedPopOperation.zoneKey], operation);
  }

  /// A closed gate applies only to an actual exit from this concrete Route.
  bool get _gateClosed =>
      _owner?._hasPopGuardEvaluator == true &&
      !_checkingSwipe &&
      !_runtimeApproved &&
      !willHandlePopInternally;

  @override
  /// Preserves every native outcome other than an unapproved Page exit.
  RoutePopDisposition get popDisposition {
    final native = super.popDisposition;
    return native == RoutePopDisposition.pop && _gateClosed
        ? RoutePopDisposition.doNotPop
        : native;
  }

  /// Rechecks ownership after application policy, which can change the Stack.
  bool _allows(CCPopTrigger trigger) {
    final owner = _owner;
    final state = navigator;
    if (owner == null ||
        state == null ||
        !isCurrent ||
        super.popDisposition != RoutePopDisposition.pop)
      return false;
    final decision = owner._evaluateNativePopGuard(
      trigger,
      owner._nativePopTarget(this),
    );
    return decision is CCPopAllow &&
        identical(owner, _owner) &&
        identical(state, navigator) &&
        owner._hasPopGuardEvaluator &&
        isCurrent &&
        !willHandlePopInternally &&
        super.popDisposition == RoutePopDisposition.pop;
  }

  @override
  /// A successful native retry delivers its own single success notification.
  /// Forward genuine refusals unchanged, including the original result.
  void onPopInvokedWithResult(bool didPop, T? result) {
    if (!didPop && _gateClosed && _allows(CCPopTrigger.system)) {
      navigator!.pop<T>(result);
      return;
    }
    super.onPopInvokedWithResult(didPop, result);
  }
}

/// Opens only the interactive iOS gate, without evaluating policy during build.
mixin _CCManagedSwipe<T> on _CCManagedPopGate<T> {
  @override
  /// Flutter commits an accepted swipe via direct Pop. No other attempt
  /// needs permission beyond the synchronous platform eligibility query.
  bool get popGestureEnabled {
    if (!_gateClosed) return super.popGestureEnabled;
    if (!_allows(CCPopTrigger.gesture)) return false;
    _checkingSwipe = true;
    try {
      return super.popGestureEnabled;
    } finally {
      _checkingSwipe = false;
    }
  }
}

/// Material iOS transition with exact Route gesture approval.
final class _CCManagedGuardedMaterialPageRoute<T> = MaterialPageRoute<T>
    with _CCManagedPopGate<T>, _CCManagedSwipe<T>;

/// Native Cupertino transition with exact Route gesture approval.
final class _CCManagedGuardedCupertinoPageRoute<T> = CupertinoPageRoute<T>
    with _CCManagedPopGate<T>, _CCManagedSwipe<T>;

/// Android Material route retaining the predictive-back coordinator.
final class _CCGuardedPredictiveRoute<T> = _CCPredictiveMaterialPageRoute<T>
    with _CCManagedPopGate<T>;

/// Material page without an interactive swipe or predictive observer.
final class _CCGuardedMaterialRoute<T> = MaterialPageRoute<T>
    with _CCManagedPopGate<T>;

/// Explicit custom transitions retain the factory's builder and timing.
final class _CCGuardedBuilderRoute<T> = PageRouteBuilder<T>
    with _CCManagedPopGate<T>;

/// Material dialog preserving the native modal barrier.
final class _CCGuardedDialogRoute<T> = DialogRoute<T> with _CCManagedPopGate<T>;

/// Cupertino dialog preserving the native modal barrier.
final class _CCGuardedCupertinoDialogRoute<T> = CupertinoDialogRoute<T>
    with _CCManagedPopGate<T>;

/// Modal sheet preserving the native drag and dismissal policy.
final class _CCGuardedSheetRoute<T> = ModalBottomSheetRoute<T>
    with _CCManagedPopGate<T>;

/// Navigator observer retaining only live Route topology and weak correlations.
final class _CCManagedNavigatorObserver extends NavigatorObserver {
  /// Creates an observer owned by [adapter].
  _CCManagedNavigatorObserver(this.adapter, this.outlet);

  /// Adapter receiving live Route mount and unmount callbacks.
  final CCManagedNavigationAdapter adapter;

  /// Stable Outlet rendered by the observed Navigator.
  final String outlet;

  /// Current top Route used to distinguish managed and foreign Pop ownership.
  Route<dynamic>? topRoute;

  /// Page reuse for a foreign popup dismissed by this Navigator generation.
  _CCManagedPopupDismissal? _popupDismissal;

  /// Live foreign identities, released on exact Pop/Remove/Replace or disposal.
  final Map<Route<dynamic>, String> foreignEntries = {};

  /// Routes owned by this renderer, released even without didPop/didRemove.
  final Set<Route<dynamic>> _liveRoutes = {};

  /// Prevents delayed Flutter callbacks from republishing a retired generation.
  bool _retired = false;

  /// Whether a Route is an implementation-owned anchor rather than a popup.
  bool _isStructural(Route<dynamic> route) =>
      route.settings is _CCManagedShellPage ||
      route.settings is _CCManagedPlaceholderPage;

  /// Reports a foreign lifecycle transition without settings or payload data.
  void _emitForeign(CCNavigationBackendEventKind kind, Route<dynamic> route) {
    final id = foreignEntries[route];
    if (id == null || adapter._disposed) return;
    adapter._emit(
      CCNavigationBackendEvent(
        kind: kind,
        timestamp: DateTime.now(),
        backendEntryId: id,
        backendOperationId:
            '${adapter._eventNamespace}-${++adapter._eventSequence}',
        sequence: adapter._eventSequence,
        hostId: adapter.hostId,
        navigatorOutlet: outlet,
        owner: CCBackendEntryOwner.foreign,
        placement: CCRoutePlacement(
          hostId: adapter.hostId,
          navigatorOutlet: outlet,
        ),
      ),
    );
  }

  /// Mounts only real application Routes in the foreign ledger.
  void _mount(Route<dynamic> route) {
    adapter._didMountRoute(route);
    if (adapter._disposed ||
        adapter._entryForRoute(route) != null ||
        _isStructural(route))
      return;
    foreignEntries[route] =
        'managed-foreign-${adapter.hostId}-${++adapter._foreignSequence}';
  }

  @override
  /// Associates newly rendered managed Page Routes with their Entry identity.
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_retired) return;
    _liveRoutes.add(route);
    _mount(route);
    _emitForeign(CCNavigationBackendEventKind.push, route);
    topRoute = route;
  }

  @override
  /// Releases a popped Route correlation and remembers the revealed top.
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_retired) return;
    if (route is PopupRoute<dynamic> && foreignEntries.containsKey(route)) {
      final key = switch (previousRoute?.settings) {
        final _CCManagedPage page => page.key,
        final _CCManagedGuardedPage page => page.key,
        _ => null,
      };
      if (key != null) {
        final dismissal = _CCManagedPopupDismissal(key);
        _popupDismissal = dismissal;
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => dismissal.active = false,
        );
      }
    }
    final operation = adapter._pendingPops[route];
    if (operation != null &&
        identical(Zone.current[_CCManagedPopOperation.zoneKey], operation)) {
      operation.didPop = true;
      operation.removedBackendEntryId =
          (adapter._entryForRoute(route) ??
                  adapter._topEntryForShellRoute(route))
              ?.backendEntryId;
    }
    adapter._didExitRoute(route, CCNavigationBackendEventKind.pop);
    _emitForeign(CCNavigationBackendEventKind.pop, route);
    foreignEntries.remove(route);
    adapter._releaseForeignAnchors(exited: route);
    adapter._didUnmountRoute(route);
    _liveRoutes.remove(route);
    topRoute = previousRoute;
  }

  @override
  /// Releases an exactly removed Route correlation.
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_retired) return;
    adapter._didExitRoute(route, CCNavigationBackendEventKind.remove);
    _emitForeign(CCNavigationBackendEventKind.remove, route);
    foreignEntries.remove(route);
    adapter._releaseForeignAnchors(exited: route);
    adapter._didUnmountRoute(route);
    _liveRoutes.remove(route);
    if (identical(topRoute, route)) topRoute = previousRoute;
  }

  @override
  /// Rebinds a replacement Route while releasing its predecessor.
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (_retired) return;
    // Register the new owner before pruning the old Entry, but report the
    // ledger events in their original remove-then-push order.
    if (newRoute != null) {
      _liveRoutes.add(newRoute);
      _mount(newRoute);
    }
    if (oldRoute != null) {
      adapter._didExitRoute(oldRoute, CCNavigationBackendEventKind.remove);
      _emitForeign(CCNavigationBackendEventKind.remove, oldRoute);
      foreignEntries.remove(oldRoute);
      adapter._didUnmountRoute(oldRoute);
      _liveRoutes.remove(oldRoute);
    }
    if (newRoute != null) {
      _emitForeign(CCNavigationBackendEventKind.push, newRoute);
    }
    adapter._releaseForeignAnchors(exited: oldRoute);
    if (identical(topRoute, oldRoute)) topRoute = newRoute;
  }

  @override
  /// Tracks Flutter's confirmed current Route, including foreign Popups.
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    super.didChangeTop(topRoute, previousTopRoute);
    if (_retired) return;
    this.topRoute = topRoute;
    if (adapter._disposed) return;
    final entry = adapter._entryForRoute(topRoute);
    if (entry != null) {
      adapter._emitTop(
        entry,
        previous: adapter._entryForRoute(previousTopRoute),
      );
    }
    _emitForeign(CCNavigationBackendEventKind.topChanged, topRoute);
    adapter._emitVisibleOutlets();
    CCPageLifecycleHostBridge.didChangeTop(
      hostId: adapter.hostId,
      outlet: outlet,
      topRoute: topRoute,
      previousTopRoute: previousTopRoute,
    );
    if (outlet == 'root') {
      adapter._predictiveBackBridge?.observeNavigatorTopChange();
    }
  }

  /// Ends rendering ownership without completing any still-managed result.
  void retire() {
    if (_retired) return;
    _retired = true;
    final top = topRoute;
    if (top != null) {
      CCPageLifecycleHostBridge.didDetachOutlet(
        hostId: adapter.hostId,
        outlet: outlet,
        previousTopRoute: top,
      );
    }
    for (final route in _liveRoutes) {
      _emitForeign(CCNavigationBackendEventKind.remove, route);
      adapter._didUnmountRoute(route);
    }
    clear();
    for (final exit
        in adapter._routeExits.values
            .where((exit) => exit.outlet == outlet)
            .toList()) {
      exit.complete();
    }
    adapter._releaseForeignAnchors();
  }

  /// Clears any Route retained while the owning Navigator is tearing down.
  void clear() {
    topRoute = null;
    _popupDismissal?.active = false;
    _popupDismissal = null;
    foreignEntries.clear();
    _liveRoutes.clear();
  }
}
