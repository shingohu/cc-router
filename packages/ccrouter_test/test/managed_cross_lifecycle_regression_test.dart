import 'dart:async';
import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'package:ccrouter_test/ccrouter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker/leak_tracker.dart' show forceGC;

final class Resource implements CCDisposable {
  int disposals = 0;
  @override
  Future<void> dispose() async {
    disposals++;
  }
}

final class Codec implements CCRouteCodec<String> {
  const Codec();
  @override
  String decode(CCRouteCodecValues input) => input.path['id'] ?? 'home';
  @override
  CCRouteCodecValues encode(String id) => id == 'home'
      ? CCRouteCodecValues()
      : CCRouteCodecValues(path: {'id': id});
}

CCRouteDefinition<String, String> definition(
  bool home, {
  CCRoutePresentation presentation = const CCPagePresentation(),
}) => CCRouteDefinition(
  presentation: presentation,
  routeId: home ? 'probe.home' : 'probe.detail',
  patterns: [CCPathPattern(home ? '/' : '/detail/:id', primary: true)],
  codec: const Codec(),
);

final class Registrar implements CCComponentRegistrar {
  const Registrar({
    this.includeShell = false,
    this.separateShells = false,
    this.presentation = const CCPagePresentation(),
  });
  final CCRoutePresentation presentation;
  final bool includeShell;
  final bool separateShells;

  @override
  void register(CCRegistry registry) {
    registry.registerRoute(definition(true));
    registry.registerRoute(definition(false, presentation: presentation));
    for (final side in ['left', 'right']) {
      registry.registerRoute(
        paneDefinition(
          side,
          shell: includeShell,
          separateShells: separateShells,
        ),
      );
      if (separateShells) {
        registry.registerShell(
          CCShellDefinition(
            shellId: 'probe.$side.shell',
            type: CCShellType.singleNavigator,
            outlets: [side],
            initialOutlet: side,
          ),
        );
      }
    }
    if (includeShell && !separateShells) {
      registry.registerShell(
        CCShellDefinition(
          shellId: 'probe.shell',
          type: CCShellType.statefulBranches,
          outlets: const ['left', 'right'],
          initialOutlet: 'left',
        ),
      );
    }
    registry.registerService<Resource>(
      CCServiceProvider(
        scope: CCServiceScope.route,
        factory: (_) => Resource(),
      ),
    );
  }
}

CCRouteDefinition<String, String> paneDefinition(
  String side, {
  bool shell = false,
  bool separateShells = false,
}) => CCRouteDefinition(
  routeId: 'probe.$side',
  patterns: [CCPathPattern('/$side/:id', primary: true)],
  codec: const Codec(),
  placement: CCRoutePlacement(
    shellId: separateShells
        ? 'probe.$side.shell'
        : shell
        ? 'probe.shell'
        : null,
    navigatorOutlet: side,
  ),
);

final class PaneIntent implements CCRouteIntent<String> {
  const PaneIntent(this.side, this.id);
  final String side;
  final String id;
  @override
  String get routeId => 'probe.$side';
  @override
  Object get arguments => id;
}

final class Guard implements CCPopGuard {
  bool locked = false;
  final seen = <String>[];
  @override
  CCPopGuardDecision evaluate(CCPopGuardContext context) {
    seen.add(context.entry.routeId);
    return locked || context.entry.routeId == 'probe.left'
        ? const CCPopDeny(code: 'left_locked')
        : const CCPopAllow();
  }
}

final class Intent implements CCRouteIntent<String> {
  const Intent(this.id);
  final String id;
  @override
  String get routeId => id == 'home' ? 'probe.home' : 'probe.detail';
  @override
  Object get arguments => id;
}

final class Harness {
  final contexts = <String, BuildContext>{};
  final resources = <String, Resource>{};
  final showPanes = ValueNotifier<bool>(true);
  final showRoot = ValueNotifier<bool>(true);
  final reversePanes = ValueNotifier<bool>(false);
  late final CCManagedRouterBackend backend;
  CCManagedShellScope? shellScope;
  int shellBuilds = 0;
}

Future<Harness> mount(
  WidgetTester tester, {
  bool panes = false,
  bool mountOccupiedOnly = false,
  bool shell = false,
  bool separateShells = false,
  Guard? guard,
  CCRoutePresentation presentation = const CCPagePresentation(),
  TargetPlatform platform = TargetPlatform.iOS,
  bool enablePredictiveBack = false,
  Widget Function(String id)? buildDestination,
  void Function(BuildContext)? onShellBuild,
  Listenable? rebuildRightOutlet,
  WidgetBuilder? leftBase,
  WidgetBuilder? rightBase,
}) async {
  CCRouterHost.initialize(
    hostAssembly: CCHostAssembly.fromComponents(
      components: [
        CCComponentManifest(
          id: 'probe',
          version: '1.0.0',
          registrar: Registrar(
            includeShell: shell,
            separateShells: separateShells,
            presentation: presentation,
          ),
        ),
      ],
    ),
    globalPopGuards: guard == null
        ? []
        : [CCGlobalPopGuard(id: 'probe.guard', guard: guard)],
  );
  final h = Harness();
  addTearDown(h.showPanes.dispose);
  addTearDown(h.showRoot.dispose);
  addTearDown(h.reversePanes.dispose);
  h.backend = CCManagedRouterBackend(
    enablePredictiveBack: enablePredictiveBack,
    routeCatalog: CCFlutterRouteCatalog(
      [
        for (final def in [
          definition(true),
          definition(false, presentation: presentation),
          for (final side in ['left', 'right'])
            paneDefinition(side, shell: shell, separateShells: separateShells),
        ])
          CCFlutterRouteDestination.fromDefinition(
            definition: def,
            builder: (values) {
              final id = values.path['id'] ?? 'home';
              return buildDestination?.call(id) ??
                  Builder(
                    builder: (context) {
                      h.contexts[id] = context;
                      ModalRoute.of(context);
                      h.resources[id] = CCRouter.routeService<Resource>(
                        context,
                      );
                      return Scaffold(
                        appBar: AppBar(title: Text('title-$id')),
                        body: Text('probe-$id'),
                      );
                    },
                  );
            },
          ),
      ],
      componentVersions: const {'probe': '1.0.0'},
    ),
    host: CCNavigationHost(
      id: 'default',
      navigatorKeys: {
        'left': GlobalKey<NavigatorState>(),
        'right': GlobalKey<NavigatorState>(),
      },
    ),
    shellBindings: [
      if (separateShells)
        for (final side in ['left', 'right'])
          CCManagedShellBinding(
            shellId: 'probe.$side.shell',
            builder: (_, scope) => scope.navigatorFor(side),
          )
      else if (shell)
        CCManagedShellBinding(
          shellId: 'probe.shell',
          builder: (context, scope) {
            onShellBuild?.call(context);
            h.shellScope = scope;
            h.shellBuilds++;
            return ValueListenableBuilder<bool>(
              valueListenable: h.showPanes,
              builder: (_, show, _) => show
                  ? Row(
                      children: [
                        for (final side in ['left', 'right'])
                          Expanded(
                            child: !mountOccupiedOnly || scope.hasEntries(side)
                                ? scope.navigatorFor(side)
                                : const SizedBox.shrink(),
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            );
          },
        ),
    ],
  );
  Widget pane(String side) => CCManagedOutlet(
    backend: h.backend,
    outlet: side,
    baseBuilder: side == 'left' ? leftBase : rightBase,
  );
  await tester.pumpWidget(
    CCRouterApp.managed(
      backend: h.backend,
      child: MaterialApp.router(
        theme: ThemeData(platform: platform),
        routerConfig: h.backend.routerConfig,
        builder: panes
            ? (_, child) => ValueListenableBuilder<bool>(
                valueListenable: h.showPanes,
                builder: (_, show, _) => ValueListenableBuilder<bool>(
                  valueListenable: h.reversePanes,
                  builder: (_, reverse, _) => Row(
                    children: [
                      Expanded(child: child!),
                      if (show)
                        for (final side
                            in reverse ? ['right', 'left'] : ['left', 'right'])
                          Expanded(
                            child: side == 'right' && rebuildRightOutlet != null
                                ? ListenableBuilder(
                                    listenable: rebuildRightOutlet,
                                    builder: (_, _) => pane(side),
                                  )
                                : pane(side),
                          ),
                    ],
                  ),
                ),
              )
            : (_, child) => ValueListenableBuilder<bool>(
                valueListenable: h.showRoot,
                builder: (_, show, _) =>
                    show ? child! : const SizedBox.shrink(),
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

void ignore(Future<Object?> result) {
  unawaited(result.then<void>((_) {}, onError: (Object _, StackTrace __) {}));
}

final class _ProjectionProbe {
  final key = GlobalKey<_ProjectionPageState>();
  final events = <String>[];
  WidgetBuilder? body;
  int initializations = 0;
  int updates = 0;
  int destinationBuilds = 0;
  int bodyBuilds = 0;
}

final class _ProjectionPage extends StatefulWidget {
  _ProjectionPage(this.id, this.probe) : super(key: probe.key);

  final String id;
  final _ProjectionProbe probe;

  @override
  State<_ProjectionPage> createState() => _ProjectionPageState();
}

final class _ProjectionPageState extends State<_ProjectionPage>
    with CCPageLifecycleMixin<_ProjectionPage> {
  @override
  void initState() {
    super.initState();
    widget.probe.initializations++;
  }

  @override
  void didUpdateWidget(_ProjectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.probe.updates++;
  }

  @override
  void onPageShow() => widget.probe.events.add('show');

  @override
  void onPageHide() => widget.probe.events.add('hide');

  @override
  Widget build(BuildContext context) {
    widget.probe.bodyBuilds++;
    return widget.probe.body?.call(context) ?? Text(widget.id);
  }
}

WeakReference<Route<dynamic>> pushWeakPopup(BuildContext context) {
  final route = DialogRoute<void>(
    context: context,
    builder: (_) => const AlertDialog(content: Text('weak-popup')),
  );
  unawaited(Navigator.of(context).push(route));
  return WeakReference<Route<dynamic>>(route);
}

Future<WeakReference<Object>> showPageWithTrackedArguments(
  WidgetTester tester,
  CCManagedNavigationAdapter adapter,
) async {
  final arguments = Object();
  await adapter.navigate(
    CCNavigationRequest(
      navigationId: 'tracked-arguments',
      operation: CCNavigationOperation.go,
      routeId: 'probe.detail',
      uri: Uri.parse('/detail/tracked'),
      arguments: arguments,
      presentation: const CCPagePresentation(),
      origin: CCNavigationOrigin.internal,
      openMode: null,
      pathParameters: const {'id': 'tracked'},
    ),
  );
  await tester.pumpAndSettle();
  return WeakReference(arguments);
}

void main() {
  for (final target in ['root', 'shell-local', 'shell-root']) {
    final shell = target != 'root';
    final outlet = shell ? 'left' : 'root';
    testWidgets('retained $target Pages are reused when a dialog closes', (
      tester,
    ) async {
      final probes = <String, _ProjectionProbe>{};
      final h = await mount(
        tester,
        shell: shell,
        buildDestination: (id) {
          final probe = probes.putIfAbsent(id, _ProjectionProbe.new);
          probe.destinationBuilds++;
          return _ProjectionPage(id, probe);
        },
      );
      CCRouteIntent<String> intent(String id) =>
          shell ? PaneIntent(outlet, id) : Intent(id);

      final firstResult = CCRouter.navigator.push(intent('first'));
      await tester.pumpAndSettle();
      final secondResult = CCRouter.navigator.push(intent('second'));
      await tester.pumpAndSettle();
      if (target == 'shell-local') {
        ignore(CCRouter.navigator.push(const PaneIntent('right', 'other')));
        await tester.pumpAndSettle();
        h.backend.adapter.updateVisibleOutlets(['left', 'right']);
        await tester.pumpAndSettle();
        await tester.tap(find.text('second'));
        await tester.pumpAndSettle();
        expect(h.backend.adapter.focusedOutlet, 'left');
      }
      final retained = [probes['first']!, probes['second']!];
      final top = retained.last;
      final state = top.key.currentState!;
      final navigator = h.backend.host.navigatorKeyFor(outlet).currentState!;
      final entry = CCRouter.routeEntryHandleOf(state.context);
      expect(entry, isNotNull);

      for (final close in ['system', 'runtime', 'navigator']) {
        BuildContext? dialogContext;
        top.events.clear();
        final dialog = showDialog<void>(
          context: state.context,
          useRootNavigator: target != 'shell-local',
          builder: (context) {
            dialogContext = context;
            return const AlertDialog(title: Text('cover top page'));
          },
        );
        await tester.pumpAndSettle();
        final pages = List.of(navigator.widget.pages);
        expect(top.events, ['hide']);
        for (final probe in retained) {
          probe.destinationBuilds = 0;
          probe.bodyBuilds = 0;
        }

        switch (close) {
          case 'system':
            expect(await tester.binding.handlePopRoute(), isTrue);
          case 'runtime':
            final outcome = await CCRouter.navigator.maybePopOutcome(
              trigger: CCPopTrigger.system,
            );
            expect(outcome.removedEntryOwner, CCPopRemovedEntryOwner.foreign);
          case 'navigator':
            Navigator.of(dialogContext!).pop();
        }
        await tester.pump();
        for (final probe in retained) {
          expect(probe.destinationBuilds, 0, reason: '$close destination');
          expect(probe.bodyBuilds, 0, reason: '$close page body');
        }
        await tester.pumpAndSettle();
        await dialog;
        for (final probe in retained) {
          expect(probe.destinationBuilds, 0, reason: '$close after animation');
          expect(probe.bodyBuilds, 0, reason: '$close after animation');
        }
        expect(navigator.widget.pages, orderedEquals(pages.map(same)));
        expect(top.key.currentState, same(state));
        expect(CCRouter.routeEntryHandleOf(state.context), same(entry));
        expect(top.events, ['hide', 'show']);
      }

      final previousPage = navigator.widget.pages.last;
      final replacement = CCRouter.navigator.replace(intent('updated'));
      await tester.pumpAndSettle();
      expect(find.text('updated'), findsOneWidget);
      expect(probes['updated']!.destinationBuilds, 1);
      expect(navigator.widget.pages.last, isNot(same(previousPage)));
      expect(await secondResult, isNull);
      CCRouter.navigator.pop(
        context: probes['updated']!.key.currentContext!,
        result: 'updated',
      );
      await tester.pumpAndSettle();
      expect(await replacement, 'updated');
      CCRouter.navigator.pop(
        context: probes['first']!.key.currentContext!,
        result: 'first',
      );
      await tester.pumpAndSettle();
      expect(await firstResult, 'first');
    });
  }

  tearDown(CCRouterHost.shutdown);

  for (final action in ['focus', 'repeat', 'refocus', 'switch']) {
    testWidgets(
      'Shell $action rebuilds only when its selected branch changes',
      (tester) async {
        final probes = <String, _ProjectionProbe>{};
        final h = await mount(
          tester,
          shell: true,
          buildDestination: (id) {
            final probe = probes.putIfAbsent(id, _ProjectionProbe.new);
            probe.destinationBuilds++;
            return _ProjectionPage(id, probe);
          },
        );
        for (final intent in [
          const PaneIntent('left', 'L1'),
          const PaneIntent('left', 'L2'),
          const PaneIntent('right', 'R1'),
        ]) {
          ignore(CCRouter.navigator.push(intent));
          await tester.pumpAndSettle();
        }
        final adapter = h.backend.adapter;
        adapter.updateVisibleOutlets(['left', 'right']);
        await tester.pumpAndSettle();
        if (action == 'refocus') {
          await tester.tap(find.text('L2'));
          await tester.pumpAndSettle();
          expect(adapter.focusedOutlet, 'left');
        }
        expect(h.shellScope!.activeOutlet, 'right');
        for (final probe in probes.values) {
          probe.destinationBuilds = 0;
          probe.bodyBuilds = 0;
          probe.events.clear();
        }
        final previousShellBuilds = h.shellBuilds;
        final events = <CCNavigationBackendEventKind>[];
        final unsubscribe = adapter.addBackendEventListener(
          (event) => events.add(event.kind),
        );
        addTearDown(unsubscribe);
        final beforeBuild = debugOnRebuildDirtyWidget;
        var routerBuilds = 0;
        debugOnRebuildDirtyWidget = (element, builtOnce) {
          beforeBuild?.call(element, builtOnce);
          if (element.widget is Router) routerBuilds++;
        };
        try {
          if (action == 'focus') {
            await tester.tap(find.text('L2'));
          } else {
            h.shellScope!.activateOutlet(action == 'switch' ? 'left' : 'right');
          }
          await tester.pumpAndSettle();
        } finally {
          debugOnRebuildDirtyWidget = beforeBuild;
        }

        final switched = action == 'switch';
        final focused = action == 'focus' || switched ? 'left' : 'right';
        expect(adapter.focusedOutlet, focused);
        expect(adapter.activePopTarget?.navigatorOutlet, focused);
        expect(adapter.visibleOutlets, {'left', 'right'});
        expect(h.shellScope!.activeOutlet, switched ? 'left' : 'right');
        expect(
          h.backend.routerConfig.routerDelegate.currentConfiguration?.uri.path,
          switched ? '/left/L2' : '/right/R1',
        );
        expect(events, [
          CCNavigationBackendEventKind.outletsChanged,
          if (action != 'focus') ...[
            CCNavigationBackendEventKind.outletActivated,
            CCNavigationBackendEventKind.outletsChanged,
          ],
        ]);
        expect(probes.values.expand((probe) => probe.events), isEmpty);
        expect(h.shellBuilds - previousShellBuilds, switched ? 1 : 0);
        expect(routerBuilds, switched ? 1 : 0);
        if (!switched) {
          for (final probe in probes.values) {
            expect(probe.destinationBuilds, 0);
            expect(probe.bodyBuilds, 0);
          }
        }

        if (action == 'focus') {
          CCRouter.navigator.pop<String>(result: 'focused');
          await tester.pumpAndSettle();
          expect(find.text('L2'), findsNothing);
          expect(find.text('L1'), findsOneWidget);
          expect(find.text('R1'), findsOneWidget);
        }
      },
    );
  }

  testWidgets('left popup dismissal preserves an independent right update', (
    tester,
  ) async {
    final rightUpdate = ValueNotifier(0);
    addTearDown(rightUpdate.dispose);
    final rightRevisions = <int>[];
    final h = await mount(
      tester,
      panes: true,
      rebuildRightOutlet: rightUpdate,
      buildDestination: (id) {
        if (id != 'R1') return Text(id);
        rightRevisions.add(rightUpdate.value);
        return Text('right revision ${rightUpdate.value}');
      },
    );
    ignore(CCRouter.navigator.push(const PaneIntent('left', 'L1')));
    ignore(CCRouter.navigator.push(const PaneIntent('right', 'R1')));
    await tester.pumpAndSettle();

    rightRevisions.clear();
    rightUpdate.value++;
    await tester.pumpAndSettle();
    expect(rightRevisions, contains(1));

    final left = h.backend.host.navigatorKeyFor('left').currentState!;
    final dialog = showDialog<void>(
      context: tester.element(find.text('L1')),
      useRootNavigator: false,
      builder: (_) => const AlertDialog(title: Text('left dialog')),
    );
    await tester.pumpAndSettle();
    expect(find.text('left dialog'), findsOneWidget);
    final revision = h.backend.adapter.revision;
    rightRevisions.clear();

    left.pop();
    rightUpdate.value++;
    await tester.pump();
    expect(h.backend.adapter.revision, revision);
    expect(rightRevisions, contains(2));
    await tester.pumpAndSettle();
    await dialog;
    expect(find.text('left dialog'), findsNothing);
  });

  for (final action in ['push', 'pop']) {
    testWidgets('Host refresh survives a same-frame $action in its Outlet', (
      tester,
    ) async {
      final revision = ValueNotifier(0);
      addTearDown(revision.dispose);
      await mount(
        tester,
        panes: true,
        rebuildRightOutlet: revision,
        buildDestination: (id) =>
            Text(id == 'R1' ? 'right ${revision.value}' : id),
      );
      ignore(CCRouter.navigator.push(const PaneIntent('right', 'R1')));
      await tester.pumpAndSettle();
      expect(find.text('right 0'), findsOneWidget);

      if (action == 'push') revision.value++;
      final cover = CCRouter.navigator.push(const PaneIntent('right', 'R2'));
      await tester.pumpAndSettle();
      if (action == 'pop') revision.value++;
      CCRouter.navigator.pop<String>(
        context: tester.element(find.text('R2')),
        result: 'done',
      );
      await tester.pumpAndSettle();
      expect(await cover, 'done');
      expect(find.text('right 1'), findsOneWidget);
    });
  }

  for (final fromShell in [false, true]) {
    final source = fromShell ? 'shell' : 'root';
    testWidgets('cross-Navigator Push and Pop retain the $source body', (
      tester,
    ) async {
      final probe = _ProjectionProbe();
      final id = fromShell ? 'left' : 'home';
      await mount(
        tester,
        shell: true,
        buildDestination: (key) {
          if (key != id) return Text(key);
          probe.destinationBuilds++;
          return _ProjectionPage(id, probe);
        },
      );
      if (fromShell) {
        ignore(CCRouter.navigator.push(const PaneIntent('left', 'left')));
        await tester.pumpAndSettle();
      }
      final state = probe.key.currentState!;
      probe.destinationBuilds = probe.bodyBuilds = 0;
      probe.events.clear();
      final target = fromShell
          ? const Intent('cover')
          : const PaneIntent('left', 'cover');
      final result = CCRouter.navigator.push<String>(target);
      await tester.pumpAndSettle();
      expect(find.text('cover'), findsOneWidget);
      expect(probe.events, ['hide']);
      CCRouter.navigator.pop<String>(result: 'done');
      await tester.pumpAndSettle();
      expect(await result, 'done');
      expect(probe.key.currentState, same(state));
      expect(probe.events, ['hide', 'show']);
      expect(probe.destinationBuilds, 0);
      expect(probe.bodyBuilds, 0);
    });
  }

  testWidgets('ordinary Push and Pop preserve a mounted list and its rows', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var rows = 0;
    final probe = _ProjectionProbe()
      ..body = (_) => ListView(
        controller: controller,
        itemExtent: 60,
        children: [
          for (var i = 0; i < 12; i++)
            Builder(
              builder: (_) {
                rows++;
                return Text('row $i');
              },
            ),
        ],
      );
    await mount(
      tester,
      buildDestination: (id) {
        if (id != 'home') return Text(id);
        probe.destinationBuilds++;
        return _ProjectionPage(id, probe);
      },
    );
    controller.jumpTo(60);
    await tester.pumpAndSettle();
    expect(find.textContaining('row ', skipOffstage: false), findsNWidgets(12));
    final state = probe.key.currentState!;
    final handle = CCRouter.routeEntryHandleOf(state.context)!;
    final resource = CCRouter.routeService<Resource>(state.context);
    probe.events.clear();
    probe.destinationBuilds = 0;
    probe.updates = 0;
    probe.bodyBuilds = 0;
    rows = 0;

    void check(String event) {
      expect(probe.destinationBuilds, 0, reason: '$event destination');
      expect(probe.updates, 0, reason: '$event didUpdateWidget');
      expect(probe.bodyBuilds, 0, reason: '$event page body');
      expect(rows, 0, reason: '$event list rows');
      expect(probe.events, [event]);
      expect(probe.initializations, 1);
      expect(probe.key.currentState, same(state));
      expect(CCRouter.routeEntryHandleOf(state.context), same(handle));
      expect(CCRouter.routeService<Resource>(state.context), same(resource));
      expect(controller.offset, 60);
    }

    final result = CCRouter.navigator.push(const Intent('cover'));
    await tester.pumpAndSettle();
    expect(find.text('cover'), findsOneWidget);
    check('hide');

    probe.events.clear();
    CCRouter.navigator.pop<String>(result: 'closed');
    await tester.pumpAndSettle();
    expect(await result, 'closed');
    check('show');
  });

  testWidgets('retained Outlet content still observes ModalRoute changes', (
    tester,
  ) async {
    var builds = 0;
    await mount(
      tester,
      panes: true,
      buildDestination: (id) {
        if (id != 'first') return Text(id);
        builds++;
        return Builder(
          builder: (context) =>
              Text('current ${ModalRoute.isCurrentOf(context)}'),
        );
      },
    );
    ignore(CCRouter.navigator.push(const PaneIntent('left', 'first')));
    await tester.pumpAndSettle();
    expect(find.text('current true'), findsOneWidget);
    builds = 0;

    final second = CCRouter.navigator.push(const PaneIntent('left', 'second'));
    await tester.pumpAndSettle();
    expect(find.text('current false', skipOffstage: false), findsOneWidget);
    expect(builds, 0);

    CCRouter.navigator.pop<String>(
      context: tester.element(find.text('second')),
      result: 'second',
    );
    await tester.pumpAndSettle();
    expect(find.text('current true'), findsOneWidget);
    expect(builds, 0);
    expect(await second, 'second');
  });

  testWidgets(
    'retained destinations respond to data changes during Push and Pop',
    (tester) async {
      final homeTitle = ValueNotifier('before push');
      addTearDown(homeTitle.dispose);
      await mount(
        tester,
        buildDestination: (id) => id == 'home'
            ? ValueListenableBuilder<String>(
                valueListenable: homeTitle,
                builder: (_, title, _) => Text(title),
              )
            : Text(id),
      );
      expect(find.text('before push'), findsOneWidget);

      homeTitle.value = 'after push';
      final result = CCRouter.navigator.push(const Intent('cover'));
      await tester.pumpAndSettle();
      expect(find.text('after push', skipOffstage: false), findsOneWidget);

      homeTitle.value = 'after pop';
      CCRouter.navigator.pop<String>(result: 'cover closed');
      await tester.pumpAndSettle();
      expect(await result, 'cover closed');
      expect(find.text('after pop'), findsOneWidget);
    },
  );

  testWidgets('a managed Push takes effect in the popup dismissal frame', (
    tester,
  ) async {
    var homeTitle = 'before push';
    await mount(
      tester,
      buildDestination: (id) => Text(id == 'home' ? homeTitle : id),
    );
    final context = tester.element(find.text('before push'));
    final dialog = showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('cover home')),
    );
    await tester.pumpAndSettle();

    expect(await tester.binding.handlePopRoute(), isTrue);
    await dialog;
    homeTitle = 'after push';
    final result = CCRouter.navigator.push(const Intent('pushed'));
    await tester.pumpAndSettle();
    expect(find.text('pushed'), findsOneWidget);
    expect(find.text('after push', skipOffstage: false), findsOneWidget);

    CCRouter.navigator.pop<String>(result: 'closed');
    await tester.pumpAndSettle();
    expect(await result, 'closed');
  });

  testWidgets('shutdown releases route arguments without a renderer frame', (
    tester,
  ) async {
    final h = await mount(tester, buildDestination: Text.new);
    final arguments = await showPageWithTrackedArguments(
      tester,
      h.backend.adapter,
    );
    expect(arguments.target, isNotNull);
    await CCRouterHost.shutdown();
    await tester.runAsync(
      () => forceGC(fullGcCycles: 3, timeout: const Duration(seconds: 20)),
    );
    expect(arguments.target, isNull);
  });

  testWidgets(
    'same-frame pane reparent preserves live popup and native Guard',
    (tester) async {
      final h = await mount(tester, panes: true, guard: Guard());
      for (final intent in [
        const PaneIntent('left', 'L1'),
        const PaneIntent('left', 'L2'),
        const PaneIntent('right', 'R1'),
      ]) {
        ignore(CCRouter.navigator.push(intent));
        await tester.pumpAndSettle();
      }
      final route = ModalRoute.of(h.contexts['L2']!)! as PageRoute<Object?>;
      final handle = CCRouter.routeEntryHandleOf(h.contexts['L2']!)!;
      final popup = DialogRoute<void>(
        context: h.contexts['L2']!,
        builder: (_) => const AlertDialog(content: Text('moving-popup')),
      );
      unawaited(Navigator.of(h.contexts['L2']!).push(popup));
      await tester.pumpAndSettle();
      h.reversePanes.value = true;
      await tester.pumpAndSettle();
      expect(find.text('moving-popup'), findsOneWidget);
      expect(
        CCRouter.activeBackendEntries.where(
          (entry) => entry.owner == CCBackendEntryOwner.foreign,
        ),
        hasLength(1),
      );
      popup.navigator!.pop();
      await tester.pumpAndSettle();
      expect(ModalRoute.of(h.contexts['L2']!), same(route));
      expect(CCRouter.routeEntryHandleOf(h.contexts['L2']!), same(handle));
      expect(route.popGestureEnabled, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Shell renderer remount preserves both retained branch identities',
    (tester) async {
      final h = await mount(tester, shell: true, guard: Guard());
      final result = CCRouter.navigator.push(const PaneIntent('left', 'L1'));
      ignore(result);
      await tester.pumpAndSettle();
      final handle = CCRouter.routeEntryHandleOf(h.contexts['L1']!)!;
      final leftResource = h.resources['L1']!;
      ignore(CCRouter.navigator.push(const PaneIntent('right', 'R1')));
      await tester.pumpAndSettle();
      final rightHandle = CCRouter.routeEntryHandleOf(h.contexts['R1']!)!;
      final rightResource = h.resources['R1']!;
      pushWeakPopup(h.contexts['L1']!);
      await tester.pumpAndSettle();
      h.showPanes.value = false;
      await tester.pumpAndSettle();
      expect(leftResource.disposals, 0);
      expect(rightResource.disposals, 0);
      h.showPanes.value = true;
      await tester.pumpAndSettle();
      expect(CCRouter.routeEntryHandleOf(h.contexts['L1']!), same(handle));
      expect(CCRouter.routeEntryHandleOf(h.contexts['R1']!), same(rightHandle));
      expect(h.resources['L1'], same(leftResource));
      expect(h.resources['R1'], same(rightResource));
      expect(
        CCRouter.activeBackendEntries.where(
          (entry) => entry.owner == CCBackendEntryOwner.foreign,
        ),
        isEmpty,
      );
      Navigator.of(h.contexts['L1']!).pop('shell-done');
      await tester.pumpAndSettle();
      expect(await result, 'shell-done');
      expect(leftResource.disposals, 1);
      expect(rightResource.disposals, 0);
      expect(CCRouter.routeEntryHandleOf(h.contexts['R1']!), same(rightHandle));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('live Adapter releases old Routes after renderer remount', (
    tester,
  ) async {
    final h = await mount(tester, panes: true, guard: Guard());
    ignore(CCRouter.navigator.push(const PaneIntent('left', 'L1')));
    await tester.pumpAndSettle();
    final managed = WeakReference(ModalRoute.of(h.contexts['L1']!)!);
    final foreign = pushWeakPopup(h.contexts['L1']!);
    await tester.pumpAndSettle();
    h.showPanes.value = false;
    await tester.pumpAndSettle();
    h.showPanes.value = true;
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => forceGC(fullGcCycles: 3, timeout: const Duration(seconds: 20)),
    );
    expect(managed.target, isNull);
    expect(foreign.target, isNull);
    expect(
      h.backend.adapter.requests.where(
        (request) => request.routeId == 'probe.left',
      ),
      hasLength(1),
    );
  });

  testWidgets('native Back and predictive policy stay in an inactive Host', (
    tester,
  ) async {
    final contexts = <String, BuildContext>{};
    final guard = Guard();
    final catalog = CCFlutterRouteCatalog(
      [
        for (final def in [
          definition(true),
          definition(false),
          paneDefinition('left'),
          paneDefinition('right'),
        ])
          CCFlutterRouteDestination.fromDefinition(
            definition: def,
            builder: (values) => Builder(
              builder: (context) {
                final id = values.path['id'] ?? 'home';
                contexts[id] = context;
                return Scaffold(
                  appBar: AppBar(title: Text('multi-$id')),
                  body: Text('body-$id'),
                );
              },
            ),
          ),
      ],
      componentVersions: const {'probe': '1.0.0'},
    );
    CCRouterHost.initialize(
      hostAssembly: CCHostAssembly.fromComponents(
        components: [
          CCComponentManifest(
            id: 'probe',
            version: '1.0.0',
            registrar: Registrar(),
          ),
        ],
        routeCatalog: catalog,
      ),
      globalPopGuards: [CCGlobalPopGuard(id: 'probe.guard', guard: guard)],
    );
    final aggregate = CCManagedMultiHostBackend.managed(
      defaultHostId: 'primary',
      hostFactories: {
        for (final id in ['primary', 'secondary'])
          id: (config) => CCManagedRouterBackend(
            routeCatalog: config.catalog,
            host: CCNavigationHost(
              id: config.hostId,
              navigatorKeys: {
                'left': GlobalKey<NavigatorState>(),
                'right': GlobalKey<NavigatorState>(),
              },
            ),
            enablePredictiveBack: true,
            initializeFromRouteInformation: config.isDefaultHost,
          ),
      },
    );
    await tester.pumpWidget(
      CCRouterApp.managed(
        backend: aggregate,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              for (final id in ['primary', 'secondary'])
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final app = MaterialApp.router(
                        theme: ThemeData(platform: TargetPlatform.iOS),
                        routerConfig: aggregate.routerConfigFor(id),
                        builder: (_, root) => Row(
                          children: [
                            Expanded(child: root!),
                            for (final side in ['left', 'right'])
                              Expanded(
                                child: CCManagedOutlet(
                                  backend: aggregate.backendFor(id),
                                  outlet: side,
                                ),
                              ),
                          ],
                        ),
                      );
                      return id == 'primary'
                          ? app
                          : CCRouterApp(
                              host: aggregate.hostFor(id),
                              child: app,
                            );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final id in ['L1', 'L2']) {
      ignore(CCRouter.navigator.push(PaneIntent('left', id)));
      await tester.pumpAndSettle();
    }
    aggregate.adapter.activateHost('secondary');
    ignore(CCRouter.navigator.push(const PaneIntent('right', 'R1')));
    await tester.pumpAndSettle();
    aggregate.adapter.setActiveOutlets(hostId: 'primary', outlets: ['left']);
    aggregate.adapter.setActiveOutlets(hostId: 'secondary', outlets: ['right']);
    await tester.pumpAndSettle();
    guard.seen.clear();
    final route = ModalRoute.of(contexts['L2']!)! as PageRoute<Object?>;
    expect(route.popGestureEnabled, isFalse);
    expect(
      aggregate
          .backendFor('primary')
          .adapter
          .predictiveBackBridge!
          .evaluateStart(),
      isA<CCPopDeny>(),
    );
    final appBar = find.ancestor(
      of: find.text('multi-L2'),
      matching: find.byType(AppBar),
    );
    tester
        .widget<IconButton>(
          find.descendant(of: appBar, matching: find.byType(IconButton)),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    expect(guard.seen, isNotEmpty);
    expect(guard.seen, everyElement('probe.left'));
    expect(aggregate.adapter.activeHostId, 'secondary');
    expect(
      aggregate
          .backendFor('primary')
          .adapter
          .requests
          .where((entry) => entry.routeId == 'probe.left'),
      hasLength(2),
    );
    expect(aggregate.backendFor('secondary').adapter.requests, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'repeated pane remount preserves Scope, result and exact identity',
    (tester) async {
      final h = await mount(tester, panes: true, guard: Guard());
      ignore(CCRouter.navigator.push(const PaneIntent('right', 'R0')));
      await tester.pumpAndSettle();
      final result = CCRouter.navigator.push(const PaneIntent('right', 'R1'));
      ignore(result);
      await tester.pumpAndSettle();
      final handle = CCRouter.routeEntryHandleOf(h.contexts['R1']!)!;
      final resource = h.resources['R1']!;
      var completed = false;
      unawaited(result.then((_) => completed = true));
      for (var i = 0; i < 4; i++) {
        unawaited(
          Navigator.of(h.contexts['R1']!).push(
            DialogRoute<void>(
              context: h.contexts['R1']!,
              builder: (_) =>
                  const AlertDialog(content: Text('retiring-popup')),
            ),
          ),
        );
        await tester.pump();
        h.showPanes.value = false;
        await tester.pumpAndSettle();
        expect(resource.disposals, 0);
        expect(completed, isFalse);
        expect(
          CCRouter.activeBackendEntries.where(
            (entry) => entry.owner == CCBackendEntryOwner.foreign,
          ),
          isEmpty,
        );
        h.showPanes.value = true;
        await tester.pumpAndSettle();
        expect(CCRouter.routeEntryHandleOf(h.contexts['R1']!), same(handle));
        expect(h.resources['R1'], same(resource));
        expect(
          CCRouter.activeBackendEntries.where(
            (entry) => entry.owner == CCBackendEntryOwner.foreign,
          ),
          isEmpty,
        );
        expect(tester.takeException(), isNull);
      }
      final appBar = find.ancestor(
        of: find.text('title-R1'),
        matching: find.byType(AppBar),
      );
      tester
          .widget<IconButton>(
            find.descendant(of: appBar, matching: find.byType(IconButton)),
          )
          .onPressed!();
      await tester.pumpAndSettle();
      expect(await result, isNull);
      expect(resource.disposals, 1);
    },
  );

  testWidgets('root renderer remount also preserves its logical Entry', (
    tester,
  ) async {
    final h = await mount(tester);
    final result = CCRouter.navigator.push(const Intent('A'));
    ignore(result);
    await tester.pumpAndSettle();
    final handle = CCRouter.routeEntryHandleOf(h.contexts['A']!)!;
    final resource = h.resources['A']!;
    unawaited(
      Navigator.of(h.contexts['A']!).push(
        DialogRoute<void>(
          context: h.contexts['A']!,
          builder: (_) => const AlertDialog(content: Text('root-popup')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    h.showRoot.value = false;
    await tester.pumpAndSettle();
    expect(resource.disposals, 0);
    expect(
      CCRouter.activeBackendEntries.where(
        (entry) => entry.owner == CCBackendEntryOwner.foreign,
      ),
      isEmpty,
    );
    h.showRoot.value = true;
    await tester.pumpAndSettle();
    expect(CCRouter.routeEntryHandleOf(h.contexts['A']!), same(handle));
    expect(h.resources['A'], same(resource));
    Navigator.of(h.contexts['A']!).pop('remounted');
    await tester.pumpAndSettle();
    expect(await result, 'remounted');
    expect(resource.disposals, 1);
    expect(tester.takeException(), isNull);
  });

  for (final action in ['close', 'replace']) {
    testWidgets('native Pop commits before an immediate $action', (
      tester,
    ) async {
      final h = await mount(tester);
      ignore(CCRouter.navigator.push(const Intent('A')));
      await tester.pumpAndSettle();
      final result = CCRouter.navigator.push(const Intent('B'));
      await tester.pumpAndSettle();
      final context = h.contexts['B']!;
      final handle = CCRouter.routeEntryHandleOf(context)!;
      final service = h.resources['B']!;

      Navigator.of(context).pop('native');
      if (action == 'close') {
        final close = await CCRouter.navigator.close(handle, result: 'late');
        expect(close.status, CCRouteCloseStatus.notFound);
      } else {
        ignore(CCRouter.navigator.replace(const Intent('C')));
      }
      await tester.pump();
      expect(await result, 'native');
      expect(service.disposals, 0);
      await tester.pumpAndSettle();
      expect(h.backend.adapter.requests.map((request) => request.arguments), [
        'home',
        action == 'close' ? 'A' : 'C',
      ]);
      expect(service.disposals, 1);
    });
  }

  testWidgets('native Pop then shutdown closes Scope without another frame', (
    tester,
  ) async {
    final h = await mount(tester);
    final result = CCRouter.navigator.push(const Intent('A'));
    ignore(result);
    await tester.pumpAndSettle();
    final resource = h.resources['A']!;
    Navigator.of(h.contexts['A']!).pop('done');
    await tester.pump();
    expect(await result, 'done');
    expect(resource.disposals, 0);
    await CCRouterHost.shutdown();
    expect(resource.disposals, 1);
    await tester.pumpAndSettle();
    expect(resource.disposals, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Outlet unmount retires its foreign ledger before remount', (
    tester,
  ) async {
    final h = await mount(tester, panes: true);
    ignore(CCRouter.navigator.push(const PaneIntent('left', 'L1')));
    await tester.pumpAndSettle();
    final handle = CCRouter.routeEntryHandleOf(h.contexts['L1']!)!;
    final popup = DialogRoute<void>(
      context: h.contexts['L1']!,
      builder: (_) => const AlertDialog(content: Text('local-popup')),
    );
    unawaited(Navigator.of(h.contexts['L1']!).push(popup));
    await tester.pumpAndSettle();
    h.showPanes.value = false;
    await tester.pumpAndSettle();
    h.showPanes.value = true;
    await tester.pumpAndSettle();
    final staleForeign = CCRouter.activeBackendEntries
        .where((e) => e.owner == CCBackendEntryOwner.foreign)
        .length;
    expect(
      (await CCRouter.navigator.close(handle)).status,
      CCRouteCloseStatus.closed,
    );
    await tester.pumpAndSettle();
    ignore(CCRouter.navigator.push(const PaneIntent('left', 'L2')));
    await tester.pumpAndSettle();
    final navigator = h.backend.host.navigatorKeyFor('left').currentState!;
    expect(
      staleForeign,
      0,
      reason: 'disposed foreign popup must not stay active',
    );
    expect(navigator.widget.pages, hasLength(1));
    expect(navigator.canPop(), isFalse);
  });
  for (final capacity in [0, 1000]) {
    testWidgets(
      'maybePop keeps backend synchronized with history capacity $capacity',
      (tester) async {
        final backend = CCManagedRouterBackend(
          routeCatalog: CCFlutterRouteCatalog(
            [
              for (final def in [
                definition(true),
                definition(false),
                paneDefinition('left'),
                paneDefinition('right'),
              ])
                CCFlutterRouteDestination.fromDefinition(
                  definition: def,
                  builder: (_) => const Text('sync-probe'),
                ),
            ],
            componentVersions: const {'probe': '1.0.0'},
          ),
          host: CCNavigationHost(
            navigatorKeys: {
              'left': GlobalKey<NavigatorState>(),
              'right': GlobalKey<NavigatorState>(),
            },
          ),
        );
        final host = CCRouterTestHost(
          components: [
            CCComponentManifest(
              id: 'probe',
              version: '1.0.0',
              registrar: Registrar(),
            ),
          ],
          navigationAdapter: backend.adapter,
          navigationDiagnosticCapacity: capacity,
        );
        host.initialize();
        addTearDown(host.dispose);
        addTearDown(backend.dispose);
        await host.run(() async {
          await tester.pumpWidget(
            CCRouterApp(
              host: backend.host,
              child: MaterialApp.router(routerConfig: backend.routerConfig),
            ),
          );
          await tester.pumpAndSettle();
          ignore(CCRouter.navigator.push<String>(const Intent('A')));
          await tester.pumpAndSettle();
          final outcome = await CCRouter.navigator.maybePopOutcome();
          await tester.pumpAndSettle();
          expect(outcome.removedEntryOwner, CCPopRemovedEntryOwner.managed);
          expect(host.runtime.desynchronizedBackendHosts, isEmpty);
          expect(backend.adapter.requests, hasLength(1));
        });
      },
    );
  }

  testWidgets('Back follows the sole visible pane after folding', (
    tester,
  ) async {
    final h = await mount(tester, panes: true);
    for (final intent in [
      const PaneIntent('left', 'L1'),
      const PaneIntent('left', 'L2'),
      const PaneIntent('right', 'R1'),
    ]) {
      ignore(CCRouter.navigator.push(intent));
      await tester.pumpAndSettle();
    }
    h.backend.adapter.updateVisibleOutlets(['left']);
    await tester.pumpAndSettle();
    final outcome = await CCRouter.navigator.maybePopOutcome();
    await tester.pumpAndSettle();
    expect(outcome.removedEntryOwner, CCPopRemovedEntryOwner.managed);
    expect(
      h.backend.adapter.requests.where(
        (r) => r.placement.navigatorOutlet == 'left',
      ),
      hasLength(1),
    );
  });
  testWidgets(
    'iOS gesture checks its own pane guard rather than focused pane',
    (tester) async {
      final guard = Guard();
      final h = await mount(tester, panes: true, guard: guard);
      for (final intent in [
        const PaneIntent('left', 'L1'),
        const PaneIntent('left', 'L2'),
        const PaneIntent('right', 'R1'),
      ]) {
        ignore(CCRouter.navigator.push(intent));
        await tester.pumpAndSettle();
      }
      h.backend.adapter.updateVisibleOutlets(['left', 'right']);
      await tester.pumpAndSettle();
      guard.seen.clear();
      final left = ModalRoute.of(h.contexts['L2']!)! as PageRoute<Object?>;
      final enabled = left.popGestureEnabled;
      expect(
        enabled,
        isFalse,
        reason: 'left is guarded even while right is focused',
      );
      expect(guard.seen, everyElement('probe.left'));
    },
  );
  testWidgets('native local Back cannot bypass the non-focused pane guard', (
    tester,
  ) async {
    final guard = Guard();
    final h = await mount(tester, panes: true, guard: guard);
    for (final intent in [
      const PaneIntent('left', 'L1'),
      const PaneIntent('left', 'L2'),
      const PaneIntent('right', 'R1'),
    ]) {
      ignore(CCRouter.navigator.push(intent));
      await tester.pumpAndSettle();
    }
    h.backend.adapter.updateVisibleOutlets(['left', 'right']);
    await tester.pumpAndSettle();
    guard.seen.clear();
    final appBar = find.ancestor(
      of: find.text('title-L2'),
      matching: find.byType(AppBar),
    );
    tester
        .widget<IconButton>(
          find.descendant(of: appBar, matching: find.byType(IconButton)),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    final errors = <Object>[];
    Object? error;
    while ((error = tester.takeException()) != null) {
      errors.add(error!);
    }
    expect(
      h.backend.adapter.requests.where(
        (r) => r.placement.navigatorOutlet == 'left',
      ),
      hasLength(2),
      reason: 'left_locked must preserve its exact page',
    );
  });
  for (final followup in [
    'pop',
    'push',
    'replace',
    'go',
    'reset',
    'close',
    'popup',
  ]) {
    testWidgets('business Pop interrupted by $followup stays consistent', (
      tester,
    ) async {
      final h = await mount(tester);
      final a = CCRouter.navigator.push<String>(const Intent('A'));
      ignore(a);
      await tester.pumpAndSettle();
      final aHandle = CCRouter.routeEntryHandleOf(h.contexts['A']!)!;
      final b = CCRouter.navigator.push<String>(const Intent('B'));
      ignore(b);
      await tester.pumpAndSettle();
      final bResource = h.resources['B']!;
      CCRouter.navigator.pop(result: 'B-done');
      switch (followup) {
        case 'pop':
          CCRouter.navigator.pop(result: 'A-done');
        case 'push':
          ignore(CCRouter.navigator.push<String>(const Intent('C')));
        case 'replace':
          ignore(CCRouter.navigator.replace<String>(const Intent('C')));
        case 'go':
          await CCRouter.navigator.go(const Intent('C'));
        case 'reset':
          await CCRouter.navigator.reset(const Intent('C'));
        case 'close':
          await CCRouter.navigator.close(aHandle, result: 'A-done');
        case 'popup':
          unawaited(
            showDialog<void>(
              context: h.contexts['A']!,
              builder: (_) => const AlertDialog(content: Text('probe-popup')),
            ),
          );
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.takeException(), isNull);
      expect(bResource.disposals, 0);
      expect(await b, 'B-done');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(bResource.disposals, 1);
      expect(
        h.backend.adapter.requests.map((r) => r.navigationId),
        CCRouter.activeRouteEntries.map((r) => r.navigationId),
      );
    });
  }
  for (final action in [
    'business',
    'direct',
    'system',
    'gesture',
    'go',
    'reset',
    'replace',
  ]) {
    testWidgets('Scope remains live through $action outgoing animation', (
      tester,
    ) async {
      final h = await mount(tester);
      final result = CCRouter.navigator.push<String>(const Intent('A'));
      ignore(result);
      await tester.pumpAndSettle();
      final resource = h.resources['A']!;
      final route = ModalRoute.of(h.contexts['A']!)!;
      switch (action) {
        case 'business':
          CCRouter.navigator.pop(result: 'done');
        case 'direct':
          Navigator.of(h.contexts['A']!).pop('done');
        case 'system':
          await tester.binding.handlePopRoute();
        case 'gesture':
          await tester.flingFrom(
            const Offset(1, 300),
            const Offset(500, 0),
            1000,
          );
        case 'go':
          await CCRouter.navigator.go(const Intent('B'));
        case 'reset':
          await CCRouter.navigator.reset(const Intent('B'));
        case 'replace':
          ignore(CCRouter.navigator.replace<String>(const Intent('B')));
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(
        tester.takeException(),
        isNull,
        reason: 'outgoing rebuild must still resolve its Route Scope',
      );
      if (route.animation!.value > 0) expect(resource.disposals, 0);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(resource.disposals, 1);
    });
  }
}
