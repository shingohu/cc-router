import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'support/lifecycle_test_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Foreign subscribers keep popup events without implicit builds', (
    tester,
  ) async {
    final host = CCNavigationHost(id: 'lifecycle.foreign');
    final mixin = <String>[], listener = <String>[];
    final key = GlobalKey();
    final listenerKey = GlobalKey();
    var builds = 0;
    await tester.pumpWidget(
      CCRouterApp(
        host: host,
        child: MaterialApp(
          navigatorKey: host.navigatorKey,
          navigatorObservers: [
            LifecycleTestObserver(hostId: host.id, outlet: 'root'),
          ],
          home: _MixinLifecyclePage(
            key: key,
            label: 'native',
            events: mixin,
            onContext: (_) => builds++,
            child: CCPageLifecycleListener(
              key: listenerKey,
              onPageShow: () => listener.add('show'),
              onPageHide: () => listener.add('hide'),
              child: const SizedBox(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    builds = 0;
    var listenerBuilds = 0;
    final original = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      original?.call(element, builtOnce);
      if (identical(element, listenerKey.currentContext)) listenerBuilds++;
    };
    try {
      final popup = showDialog<void>(
        context: key.currentContext!,
        builder: (_) => const Text('popup'),
      );
      await tester.pumpAndSettle();
      host.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await popup;
    } finally {
      debugOnRebuildDirtyWidget = original;
    }
    expect(mixin, ['native:show', 'native:hide', 'native:show']);
    expect(listener, ['show', 'hide', 'show']);
    expect([builds, listenerBuilds], [0, 0]);
  });

  testWidgets(
    'bound subtree preserves State across a PageRoute and PopupRoute',
    (tester) async {
      addTearDown(CCRouterHost.shutdown);
      CCRouterHost.initialize(
        hostAssembly: CCHostAssembly.fromComponents(components: const []),
      );
      final host = CCNavigationHost(id: 'lifecycle.reparent');
      final inPopup = ValueNotifier(false);
      addTearDown(inPopup.dispose);
      final events = <String>[];
      final subtree = KeyedSubtree(
        key: GlobalKey(),
        child: CCRouterHostBinding.bindRouteEntry(
          payload: CCRouterHostBinding.encodeNavigationPayload(
            CCNavigationRequest(
              navigationId: 'bound-page',
              operation: CCNavigationOperation.push,
              routeId: 'lifecycle.bound',
              uri: Uri.parse('/bound'),
              arguments: Object(),
              presentation: const CCPagePresentation(),
              origin: CCNavigationOrigin.internal,
              openMode: null,
            ),
          ),
          child: _MixinLifecyclePage(
            label: 'bound',
            events: events,
            child: const SizedBox.shrink(),
          ),
        ),
      );
      Widget slot({required bool popup}) => ValueListenableBuilder<bool>(
        valueListenable: inPopup,
        child: subtree,
        builder: (_, selected, child) =>
            selected == popup ? child! : const SizedBox.shrink(),
      );

      await tester.pumpWidget(
        CCRouterApp(
          host: host,
          child: MaterialApp(
            navigatorKey: host.navigatorKey,
            navigatorObservers: [
              LifecycleTestObserver(hostId: host.id, outlet: 'root'),
            ],
            home: slot(popup: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = find.byType(_MixinLifecyclePage);
      final state = tester.state(page);
      expect(events, ['bound:show']);

      final dialog = showDialog<void>(
        context: state.context,
        builder: (_) => AlertDialog(content: slot(popup: true)),
      );
      await tester.pumpAndSettle();
      expect(events, ['bound:show', 'bound:hide']);

      inPopup.value = true;
      await tester.pumpAndSettle();
      expect(tester.state(page), same(state));
      expect(events, ['bound:show', 'bound:hide']);

      inPopup.value = false;
      await tester.pumpAndSettle();
      expect(tester.state(page), same(state));
      expect(events, ['bound:show', 'bound:hide']);

      host.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await dialog;
      expect(events, ['bound:show', 'bound:hide', 'bound:show']);
    },
  );

  testWidgets('dialog preserves managed lifecycle subscribers without builds', (
    tester,
  ) async {
    addTearDown(CCRouterHost.shutdown);
    final mixinEvents = <String>[];
    final listenerEvents = <String>[];
    final popupEvents = <String>[];
    final mixinKey = GlobalKey();
    final listenerKey = GlobalKey();
    const childKey = ValueKey('stable-page-child');
    final page = _MixinLifecyclePage(
      key: mixinKey,
      label: 'managed',
      events: mixinEvents,
      child: CCPageLifecycleListener(
        key: listenerKey,
        onPageShow: () => listenerEvents.add('show'),
        onPageHide: () => listenerEvents.add('hide'),
        child: const SizedBox(key: childKey),
      ),
    );
    await _mountManagedApp(tester, home: page);
    expect(mixinEvents, ['managed:show']);
    expect(listenerEvents, ['show']);

    final watched = {
      mixinKey.currentContext!: 'Mixin',
      listenerKey.currentContext!: 'Listener',
      tester.element(find.byKey(childKey)): 'child',
    };
    final rebuilds = <String>[];
    final originalOnRebuild = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      originalOnRebuild?.call(element, builtOnce);
      final watchedName = watched[element];
      if (watchedName != null) rebuilds.add(watchedName);
    };
    try {
      final dialog = showDialog<void>(
        context: mixinKey.currentContext!,
        builder: (_) => CCPageLifecycleListener(
          onPageShow: () => popupEvents.add('show'),
          onPageHide: () => popupEvents.add('hide'),
          child: const AlertDialog(title: Text('cover managed page')),
        ),
      );
      await tester.pumpAndSettle();
      expect(mixinEvents, ['managed:show', 'managed:hide']);
      expect(listenerEvents, ['show', 'hide']);
      final openingRebuilds = List.of(rebuilds);
      rebuilds.clear();

      Navigator.of(mixinKey.currentContext!).pop();
      await tester.pumpAndSettle();
      await dialog;
      expect(mixinEvents, ['managed:show', 'managed:hide', 'managed:show']);
      expect(listenerEvents, ['show', 'hide', 'show']);
      expect(popupEvents, isEmpty);
      expect(
        {'open': openingRebuilds, 'close': rebuilds},
        {'open': isEmpty, 'close': isEmpty},
      );
    } finally {
      debugOnRebuildDirtyWidget = originalOnRebuild;
    }
  });

  testWidgets('retained subscriber rebinds to a different managed PageRoute', (
    tester,
  ) async {
    addTearDown(CCRouterHost.shutdown);
    final inDetail = ValueNotifier(false);
    addTearDown(inDetail.dispose);
    final events = <String>[];
    final pageKey = GlobalKey();
    final subscriber = _MixinLifecyclePage(
      key: pageKey,
      label: 'moving',
      events: events,
    );
    Widget slot({required bool detail}) => ValueListenableBuilder<bool>(
      valueListenable: inDetail,
      child: subscriber,
      builder: (_, selected, child) =>
          selected == detail ? child! : const SizedBox.shrink(),
    );

    await _mountManagedApp(
      tester,
      home: slot(detail: false),
      detail: slot(detail: true),
    );
    final state = pageKey.currentState!;
    expect(events, ['moving:show']);

    final detailResult = CCRouter.navigator.push<void>(
      const _LifecycleDetailIntent(),
    );
    await tester.pumpAndSettle();
    expect(events, ['moving:show', 'moving:hide']);

    inDetail.value = true;
    await tester.pumpAndSettle();
    expect(pageKey.currentState, same(state));
    expect(events, ['moving:show', 'moving:hide', 'moving:show']);

    CCRouter.navigator.pop();
    await tester.pumpAndSettle();
    await detailResult;
    expect(events, [
      'moving:show',
      'moving:hide',
      'moving:show',
      'moving:hide',
    ]);
  });

  testWidgets('retained managed subscriber rebinds to a new Host scope', (
    tester,
  ) async {
    addTearDown(CCRouterHost.shutdown);
    final firstHost = CCNavigationHost(id: 'lifecycle.first');
    final secondHost = CCNavigationHost(id: 'lifecycle.second');
    final selectedHost = ValueNotifier(firstHost);
    addTearDown(selectedHost.dispose);
    final pageKey = GlobalKey();
    final events = <String>[];
    late Route<dynamic> route;
    await _mountManagedApp(
      tester,
      home: Builder(
        builder: (context) {
          route = ModalRoute.of(context)!;
          return ValueListenableBuilder<CCNavigationHost>(
            valueListenable: selectedHost,
            child: _MixinLifecyclePage(
              key: pageKey,
              label: 'managed',
              events: events,
            ),
            builder: (_, host, child) => CCRouterApp(host: host, child: child!),
          );
        },
      ),
    );

    final state = pageKey.currentState!;
    void reportTop(CCNavigationHost host) =>
        CCPageLifecycleHostBridge.didChangeTop(
          hostId: host.id,
          outlet: 'root',
          topRoute: route,
        );

    expect(events, isEmpty);
    reportTop(firstHost);
    expect(events, ['managed:show']);

    selectedHost.value = secondHost;
    await tester.pumpAndSettle();
    expect(pageKey.currentState, same(state));
    expect(events, ['managed:show', 'managed:hide']);

    reportTop(firstHost);
    expect(events, ['managed:show', 'managed:hide']);
    reportTop(secondHost);
    expect(events, ['managed:show', 'managed:hide', 'managed:show']);
  });

  testWidgets('nested Navigator subscribers use their own Route', (
    tester,
  ) async {
    addTearDown(CCRouterHost.shutdown);
    final host = CCNavigationHost(id: 'lifecycle.nested');
    final outerEvents = <String>[];
    final innerEvents = <String>[];
    final popupEvents = <String>[];
    final innerKey = GlobalKey();
    await _mountManagedApp(
      tester,
      host: host,
      home: CCPageLifecycleListener(
        onPageShow: () => outerEvents.add('show'),
        onPageHide: () => outerEvents.add('hide'),
        child: Navigator(
          observers: [LifecycleTestObserver(hostId: host.id, outlet: 'nested')],
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => CCPageLifecycleListener(
              key: innerKey,
              onPageShow: () => innerEvents.add('show'),
              onPageHide: () => innerEvents.add('hide'),
              child: const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    expect(outerEvents, ['show']);
    expect(innerEvents, isEmpty);
    CCPageLifecycleHostBridge.setActiveOutlets(
      hostId: host.id,
      outlets: const ['root', 'nested'],
    );
    expect(innerEvents, ['show']);

    final innerContext = innerKey.currentContext!;
    final dialog = showDialog<void>(
      context: innerContext,
      useRootNavigator: false,
      builder: (_) => CCPageLifecycleListener(
        onPageShow: () => popupEvents.add('show'),
        onPageHide: () => popupEvents.add('hide'),
        child: const AlertDialog(title: Text('nested dialog')),
      ),
    );
    await tester.pumpAndSettle();
    expect(outerEvents, ['show']);
    expect(innerEvents, ['show', 'hide']);

    Navigator.of(innerContext).pop();
    await tester.pumpAndSettle();
    await dialog;
    expect(outerEvents, ['show']);
    expect(innerEvents, ['show', 'hide', 'show']);
    expect(popupEvents, isEmpty);
  });

  testWidgets(
    'Mixin follows current PageRoute and application lifecycle transitions',
    (tester) async {
      final host = CCNavigationHost(id: 'window.mixin');
      final observer = LifecycleTestObserver(hostId: host.id, outlet: 'root');
      final rootEvents = <String>[];
      final detailEvents = <String>[];
      BuildContext? rootContext;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(
        CCRouterApp(
          host: host,
          child: MaterialApp(
            navigatorKey: host.navigatorKey,
            navigatorObservers: [observer],
            home: _MixinLifecyclePage(
              label: 'root',
              events: rootEvents,
              onContext: (context) => rootContext = context,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(rootEvents, ['root:show']);

      final overlay = OverlayEntry(
        builder: (_) =>
            const Positioned(left: 0, top: 0, child: Text('overlay-entry')),
      );
      Overlay.of(rootContext!).insert(overlay);
      await tester.pump();
      expect(rootEvents, ['root:show']);
      overlay.remove();
      overlay.dispose();
      await tester.pump();
      expect(rootEvents, ['root:show']);

      final detailResult = host.navigatorKey.currentState!.push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              _MixinLifecyclePage(label: 'detail', events: detailEvents),
        ),
      );
      await tester.pumpAndSettle();
      expect(rootEvents, ['root:show', 'root:hide']);
      expect(detailEvents, ['detail:show']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(rootEvents, ['root:show', 'root:hide']);
      expect(detailEvents, ['detail:show', 'detail:background']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(detailEvents, [
        'detail:show',
        'detail:background',
        'detail:foreground',
      ]);

      host.navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      await detailResult;
      expect(detailEvents.last, 'detail:hide');
      expect(rootEvents.last, 'root:show');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(
        detailEvents.where((event) => event == 'detail:background'),
        hasLength(1),
      );
      expect(rootEvents.last, 'root:background');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    },
  );

  testWidgets(
    'Listener tracks foreign PopupRoutes and ignores widget rebuilds',
    (tester) async {
      final host = CCNavigationHost(id: 'window.listener');
      final observer = LifecycleTestObserver(hostId: host.id, outlet: 'root');
      final events = <String>[];
      final rebuild = ValueNotifier(0);
      BuildContext? pageContext;

      await tester.pumpWidget(
        CCRouterApp(
          host: host,
          child: MaterialApp(
            navigatorKey: host.navigatorKey,
            navigatorObservers: [observer],
            home: CCPageLifecycleListener(
              onPageShow: () => events.add('show'),
              onPageHide: () => events.add('hide'),
              onForeground: () => events.add('foreground'),
              onBackground: () => events.add('background'),
              child: Builder(
                builder: (context) {
                  pageContext = context;
                  return ValueListenableBuilder<int>(
                    valueListenable: rebuild,
                    builder: (_, value, _) => Text('value:$value'),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(events, ['show']);

      rebuild.value++;
      await tester.pump();
      expect(events, ['show']);

      final dialog = showDialog<void>(
        context: pageContext!,
        builder: (context) => AlertDialog(
          content: const Text('foreign-dialog'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('close'),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(events, ['show', 'hide']);

      await tester.tap(find.text('close'));
      await tester.pumpAndSettle();
      await dialog;
      expect(events, ['show', 'hide', 'show']);

      CCPageLifecycleHostBridge.setActiveOutlets(
        hostId: host.id,
        outlets: const [],
      );
      expect(events, ['show', 'hide', 'show', 'hide']);
      CCPageLifecycleHostBridge.setActiveOutlets(
        hostId: host.id,
        outlets: const ['root'],
      );
      expect(events, ['show', 'hide', 'show', 'hide', 'show']);

      rebuild.dispose();
    },
  );

  testWidgets('page lifecycle APIs degrade to inert outside CCRouterApp', (
    tester,
  ) async {
    final listenerEvents = <String>[];
    final mixinEvents = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            CCPageLifecycleListener(
              onPageShow: () => listenerEvents.add('show'),
              child: const Text('standalone-listener'),
            ),
            Expanded(
              child: _MixinLifecyclePage(
                label: 'standalone',
                events: mixinEvents,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(listenerEvents, isEmpty);
    expect(mixinEvents, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detached Host releases Routes before the same ID is reused', (
    tester,
  ) async {
    final firstEvents = <String>[];
    final secondEvents = <String>[];

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final firstHost = CCNavigationHost(id: 'window.reused');
    await tester.pumpWidget(
      CCRouterApp(
        host: firstHost,
        child: MaterialApp(
          navigatorKey: firstHost.navigatorKey,
          navigatorObservers: [
            LifecycleTestObserver(hostId: firstHost.id, outlet: 'root'),
          ],
          home: CCPageLifecycleListener(
            onPageShow: () => firstEvents.add('show'),
            onBackground: () => firstEvents.add('background'),
            child: const Text('first-host'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(firstEvents, ['show']);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    final firstEventsAfterDetach = List<String>.of(firstEvents);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final secondHost = CCNavigationHost(id: 'window.reused');
    await tester.pumpWidget(
      CCRouterApp(
        host: secondHost,
        child: MaterialApp(
          navigatorKey: secondHost.navigatorKey,
          navigatorObservers: [
            LifecycleTestObserver(hostId: secondHost.id, outlet: 'root'),
          ],
          home: CCPageLifecycleListener(
            onPageShow: () => secondEvents.add('show'),
            onBackground: () => secondEvents.add('background'),
            child: const Text('second-host'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(secondEvents, ['show']);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(firstEvents, firstEventsAfterDetach);
    expect(secondEvents, ['show', 'background']);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  });
}

final class _MixinLifecyclePage extends StatefulWidget {
  const _MixinLifecyclePage({
    super.key,
    required this.label,
    required this.events,
    this.onContext,
    this.child,
  });

  final String label;
  final List<String> events;
  final ValueChanged<BuildContext>? onContext;
  final Widget? child;

  @override
  State<_MixinLifecyclePage> createState() => _MixinLifecyclePageState();
}

final class _MixinLifecyclePageState extends State<_MixinLifecyclePage>
    with CCPageLifecycleMixin<_MixinLifecyclePage> {
  @override
  void onPageShow() => widget.events.add('${widget.label}:show');

  @override
  void onPageHide() => widget.events.add('${widget.label}:hide');

  @override
  void onForeground() => widget.events.add('${widget.label}:foreground');

  @override
  void onBackground() => widget.events.add('${widget.label}:background');

  @override
  Widget build(BuildContext context) {
    widget.onContext?.call(context);
    return widget.child ?? Scaffold(body: Text(widget.label));
  }
}

Future<void> _mountManagedApp(
  WidgetTester tester, {
  required Widget home,
  Widget? detail,
  CCNavigationHost? host,
}) async {
  final destinations = {'/': home, if (detail != null) '/detail': detail};
  final definitions = {
    for (final path in destinations.keys)
      path: CCRouteDefinition<String, void>(
        routeId: path == '/' ? 'lifecycle.home' : 'lifecycle.detail',
        patterns: [CCPathPattern(path, primary: true)],
        codec: const _LifecycleCodec(),
      ),
  };
  CCRouterHost.initialize(
    hostAssembly: CCHostAssembly.fromComponents(
      components: [
        CCComponentManifest(
          id: 'lifecycle',
          version: '1.0.0',
          registrar: _LifecycleRegistrar(definitions.values),
        ),
      ],
      routeCatalog: CCFlutterRouteCatalog(
        [
          for (final MapEntry(:key, :value) in destinations.entries)
            CCFlutterRouteDestination.fromDefinition(
              definition: definitions[key]!,
              builder: (_) => value,
            ),
        ],
        componentVersions: const {'lifecycle': '1.0.0'},
      ),
    ),
  );
  await tester.pumpWidget(CCManagedRouterApp(host: host));
  await tester.pumpAndSettle();
}

final class _LifecycleDetailIntent implements CCRouteIntent<void> {
  const _LifecycleDetailIntent();

  @override
  String get routeId => 'lifecycle.detail';

  @override
  String get arguments => '';
}

final class _LifecycleRegistrar implements CCComponentRegistrar {
  const _LifecycleRegistrar(this.definitions);

  final Iterable<CCRouteDefinition<String, void>> definitions;

  @override
  void register(CCRegistry registry) {
    for (final definition in definitions) {
      registry.registerRoute(definition);
    }
  }
}

final class _LifecycleCodec implements CCRouteCodec<String> {
  const _LifecycleCodec();

  @override
  String decode(CCRouteCodecValues input) => '';

  @override
  CCRouteCodecValues encode(String arguments) => CCRouteCodecValues();
}
