import 'dart:async';

import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'managed_cross_lifecycle_regression_test.dart' as fixture;

class _Handler implements CCFlutterPredictiveBackHandler {
  @override
  bool get isActive => true;
  int attached = 0;
  @override
  void onAttach(Route<dynamic> route) {
    attached++;
  }

  @override
  bool canCommit(Route<dynamic> route) => true;
  @override
  void onCancel(Route<dynamic> route) {}
  @override
  void onCommit(Route<dynamic> route) {}
  @override
  void onDispose(Route<dynamic> route) {}
  @override
  void onStart(Route<dynamic> route) {}
  @override
  void onUpdate(Route<dynamic> route, double progress) {}
}

class _Builds {
  final destinations = <String>[];
  final bodies = <String>[];
  final contexts = <String, BuildContext>{};

  Widget page(String id) {
    destinations.add(id);
    return Builder(
      builder: (context) {
        contexts[id] = context;
        bodies.add(id);
        return Text(id);
      },
    );
  }

  void clear() {
    destinations.clear();
    bodies.clear();
  }

  void expectOnly(List<String> ids) {
    expect(destinations, unorderedEquals(ids));
    expect(bodies, unorderedEquals(ids));
  }
}

Future<void> _push(WidgetTester tester, String id) async {
  fixture.ignore(
    CCRouter.navigator.push(switch (id[0]) {
      'L' => fixture.PaneIntent('left', id),
      'R' => fixture.PaneIntent('right', id),
      _ => fixture.Intent(id),
    }),
  );
  await tester.pumpAndSettle();
}

Future<void> _dialog(
  WidgetTester tester,
  BuildContext context, {
  bool root = false,
}) async {
  unawaited(
    showDialog<void>(
      context: context,
      useRootNavigator: root,
      builder: (_) => const AlertDialog(title: Text('popup')),
    ),
  );
  await tester.pumpAndSettle();
}

void _dismiss(WidgetTester tester) =>
    Navigator.of(tester.element(find.text('popup'))).pop();

// Inspector counters measure listener calls even when Flutter coalesces builds.
int _notifications(fixture.Harness h, String outlet, {bool shell = false}) {
  final context = h.backend.host.navigatorKeyFor(outlet).currentContext!;
  final counts = <int>[];
  context.visitAncestorElements((element) {
    if (element is StatefulElement) {
      final properties = element.state.toDiagnosticsNode().getProperties();
      for (final property in properties) {
        if (property.name == 'projectionNotifications') {
          counts.add(property.value! as int);
          return counts.length < (shell ? 2 : 1);
        }
      }
    }
    return true;
  });
  return counts[shell ? 1 : 0];
}

void main() {
  tearDown(CCRouterHost.shutdown);
  for (final reset in [false, true]) {
    testWidgets(
      'Root replacement preserves outgoing mixed Shell (reset=$reset)',
      (tester) async {
        final builds = _Builds();
        final h = await fixture.mount(
          tester,
          shell: true,
          platform: TargetPlatform.android,
          buildDestination: builds.page,
        );
        for (final id in ['R1', 'L1']) {
          await _push(tester, id);
        }
        for (final side in ['left', 'right']) {
          final nav = h.backend.host.navigatorKeyFor(side).currentState!;
          for (var i = 0; i < 3; i++) {
            fixture.ignore(
              nav.push(
                MaterialPageRoute<String>(
                  builder: (_) => builds.page('$side-$i'),
                ),
              ),
            );
            await tester.pumpAndSettle();
          }
        }
        final before = h.shellBuilds;
        builds.clear();
        if (reset) {
          await CCRouter.navigator.reset(const fixture.Intent('next'));
        } else {
          await CCRouter.navigator.go(const fixture.Intent('next'));
        }
        await tester.pumpAndSettle();
        expect(find.text('next'), findsOneWidget);
        builds.expectOnly(['next']);
        expect(h.shellBuilds, before);
      },
    );
  }

  for (final sameFrame in [true, false]) {
    testWidgets(
      'Shell re-entry after root Go releases old children (same frame=$sameFrame)',
      (tester) async {
        final h = await fixture.mount(
          tester,
          shell: true,
          mountOccupiedOnly: true,
        );
        await _push(tester, 'R1');
        final old = CCRouter.navigator.push(
          const fixture.PaneIntent('left', 'L1'),
        );
        await tester.pumpAndSettle();
        final resource = h.resources['L1']!;
        await CCRouter.navigator.go(const fixture.Intent('next'));
        expect(await old, isNull);
        if (!sameFrame) {
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          expect(resource.disposals, 0);
          expect(
            CCRouter.routeService<fixture.Resource>(h.contexts['L1']!),
            same(resource),
          );
          expect(h.shellScope!.hasEntries('right'), isTrue);
        }
        await _push(tester, 'L2');
        expect(resource.disposals, 1);
        expect(h.resources['R1']!.disposals, 1);
        expect(h.resources['L2']!.disposals, 0);
        expect(find.text('probe-L2'), findsOneWidget);
        expect(find.text('probe-R1', skipOffstage: false), findsNothing);
        expect(h.shellScope!.hasEntries('right'), isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Unrendered push and activation keep identical Navigator input', (
    tester,
  ) async {
    final h = await fixture.mount(tester, shell: true);
    await _push(tester, 'L1');
    await _push(tester, 'L2');
    final nav = h.backend.host.navigatorKeyFor('left').currentState!;
    final original = nav.widget;
    final handle = CCRouter.routeEntryHandleOf(h.contexts['L2']!)!;
    await CCRouter.navigator.open(Uri.parse('/left/tmp'));
    final outcome = await CCRouter.navigator.activateExisting(handle);
    await tester.pumpAndSettle();
    expect(outcome.status, CCRouteActivationStatus.activated);
    expect(nav.widget, same(original));
    expect(find.text('probe-L2'), findsOneWidget);
    expect(h.resources.containsKey('tmp'), isFalse);
  });

  testWidgets(
    'Gesture eligibility in a Host Navigator observes coverage without rebuilding its stack',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      final builds = _Builds();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Navigator(
            key: key,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => builds.page('home')),
          ),
        ),
      );
      final nav = key.currentState!;
      for (var n = 0; n < 3; n++) {
        fixture.ignore(
          nav.push(
            MaterialPageRoute<String>(builder: (_) => builds.page('native-$n')),
          ),
        );
        await tester.pumpAndSettle();
      }
      final route =
          CCFlutterRouteFactory.createRoute<String>(
                context: nav.context,
                child: builds.page('detail'),
                presentation: const CCPagePresentation(),
                predictiveBackHandler: _Handler(),
              )
              as PageRoute<String>;
      final result = nav.push(route);
      await tester.pumpAndSettle();
      expect(route.popGestureEnabled, isTrue);
      builds.clear();
      await _dialog(tester, builds.contexts['detail']!, root: true);
      expect(route.popGestureEnabled, isFalse);
      _dismiss(tester);
      await tester.pumpAndSettle();
      expect(route.popGestureEnabled, isTrue);
      builds.expectOnly([]);
      nav.pop('ok');
      await tester.pumpAndSettle();
      expect(await result, 'ok');
    },
  );

  testWidgets(
    'Route creation reads caller platform without subscribing to Theme',
    (tester) async {
      final color = ValueNotifier(Colors.red);
      addTearDown(color.dispose);
      var calls = 0;
      late BuildContext caller;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: ValueListenableBuilder<MaterialColor>(
            valueListenable: color,
            child: Builder(
              builder: (c) {
                calls++;
                caller = c;
                return const Text('caller');
              },
            ),
            builder: (_, value, child) => Theme(
              data: ThemeData(
                platform: TargetPlatform.android,
                primaryColor: value,
              ),
              child: child!,
            ),
          ),
        ),
      );
      final handler = _Handler();
      final route = CCFlutterRouteFactory.createRoute<String>(
        context: caller,
        child: const Text('detail'),
        presentation: const CCPagePresentation(),
        predictiveBackHandler: handler,
      );
      final nav = Navigator.of(caller);
      fixture.ignore(nav.push(route));
      await tester.pumpAndSettle();
      expect(handler.attached, 1);
      nav.pop();
      await tester.pumpAndSettle();
      final before = calls;
      color.value = Colors.blue;
      await tester.pumpAndSettle();
      expect(calls, before);
    },
  );

  for (final predictive in [false, true]) {
    testWidgets(
      'Mixed stacks stay intact on root dialog and Shell exit (predictive=$predictive)',
      (tester) async {
        final builds = _Builds();
        final h = await fixture.mount(
          tester,
          shell: true,
          platform: TargetPlatform.android,
          enablePredictiveBack: predictive,
          buildDestination: builds.page,
        );
        for (final id in ['R1', 'R2', 'L1', 'L2']) {
          await _push(tester, id);
        }
        final host = h.backend.host;
        final branches = [
          for (final side in ['left', 'right'])
            host.navigatorKeyFor(side).currentState!,
        ];
        if (predictive) {
          for (final method in ['startBackGesture', 'cancelBackGesture']) {
            await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
              'flutter/backgesture',
              const StandardMethodCodec().encodeMethodCall(
                MethodCall(
                  method,
                  method == 'startBackGesture'
                      ? <String, Object>{
                          'touchOffset': <double>[5, 300],
                          'progress': 0.0,
                          'swipeEdge': 0,
                        }
                      : null,
                ),
              ),
              (_) {},
            );
            await tester.pump();
            if (method == 'startBackGesture') {
              expect(branches.first.userGestureInProgress, isTrue);
            }
          }
          await tester.pumpAndSettle();
        }
        for (final (index, nav) in branches.indexed) {
          for (var n = 0; n < 3; n++) {
            fixture.ignore(
              nav.push(
                MaterialPageRoute<String>(
                  builder: (_) => builds.page('native-$index-$n'),
                ),
              ),
            );
            await tester.pumpAndSettle();
          }
        }
        final shellBuilds = h.shellBuilds;
        final scope = h.shellScope!;
        final widgets = [for (final nav in branches) nav.widget];
        builds.clear();
        final rebuilt = <Widget>[];
        final original = debugOnRebuildDirtyWidget;
        debugOnRebuildDirtyWidget = (e, b) {
          original?.call(e, b);
          if (branches.any((nav) => nav.mounted && identical(nav.context, e))) {
            rebuilt.add(e.widget);
          }
        };
        try {
          await _dialog(tester, builds.contexts['native-0-2']!, root: true);
          _dismiss(tester);
          await tester.pumpAndSettle();
          builds.expectOnly([]);
          expect(rebuilt, isEmpty);
          host.navigatorKey.currentState!.pop();
          await tester.pump();
          final occupied = [
            scope.hasEntries('left'),
            scope.hasEntries('right'),
          ];
          final exiting = [for (final nav in branches) nav.widget];
          await tester.pumpAndSettle();
          expect(occupied, [true, true]);
          expect(exiting, widgets);
          builds.expectOnly([]);
          expect(rebuilt, isEmpty);
          expect(h.shellBuilds, shellBuilds);
          expect(find.text('home'), findsOneWidget);
        } finally {
          debugOnRebuildDirtyWidget = original;
        }
      },
    );
  }

  testWidgets(
    'Same-frame branch round trip preserves Shell layout and reports both locations',
    (tester) async {
      final h = await fixture.mount(tester, shell: true);
      await _push(tester, 'R1');
      await _push(tester, 'L1');
      final before = h.shellBuilds;
      final delegate = h.backend.routerConfig.routerDelegate;
      final reports = <Uri?>[];
      void record() => reports.add(delegate.currentConfiguration?.uri);
      delegate.addListener(record);
      try {
        h.shellScope!.activateOutlet('right');
        h.shellScope!.activateOutlet('left');
        expect(reports, [Uri.parse('/right/R1'), Uri.parse('/left/L1')]);
        await tester.pumpAndSettle();
        expect(h.shellBuilds, before);
      } finally {
        delegate.removeListener(record);
      }
    },
  );

  testWidgets(
    'Shell keeps explicit ModalRoute dependencies during branch round trips',
    (tester) async {
      final current = <bool?>[];
      final h = await fixture.mount(
        tester,
        shell: true,
        onShellBuild: (context) => current.add(ModalRoute.isCurrentOf(context)),
      );
      await _push(tester, 'R1');
      await _push(tester, 'L1');
      expect(current.last, isTrue);
      current.clear();
      h.shellScope!.activateOutlet('right');
      h.shellScope!.activateOutlet('left');
      await _dialog(tester, h.contexts['L1']!, root: true);
      expect(current, [false]);
      _dismiss(tester);
      await tester.pumpAndSettle();
      expect(current, [false, true]);
    },
  );

  testWidgets('Local popup skips unused lifecycle bindings', (tester) async {
    final builds = _Builds();
    await fixture.mount(tester, shell: true, buildDestination: builds.page);
    await _push(tester, 'L1');
    final ancestors = Set<Element>.identity();
    builds.contexts['L1']!.visitAncestorElements((e) {
      if (e.widget is Navigator) return false;
      if (e.widget.runtimeType.toString().startsWith('_CC')) ancestors.add(e);
      return true;
    });
    expect(ancestors, isNotEmpty);
    final original = debugOnRebuildDirtyWidget;
    final rebuilt = <Widget>[];
    debugOnRebuildDirtyWidget = (e, b) {
      original?.call(e, b);
      if (ancestors.contains(e)) rebuilt.add(e.widget);
    };
    try {
      await _dialog(tester, builds.contexts['L1']!);
      _dismiss(tester);
      await tester.pumpAndSettle();
      expect(rebuilt, isEmpty);
    } finally {
      debugOnRebuildDirtyWidget = original;
    }
  });

  testWidgets('Root covers preserve the exact Shell Page and Route', (
    tester,
  ) async {
    final h = await fixture.mount(tester, shell: true);
    await _push(tester, 'L1');
    final root = h.backend.host.navigatorKeyFor('root').currentState!;
    final shell = root.widget.pages.last;
    final child = h.backend.host.navigatorKeyFor('left').currentState!;
    final route = ModalRoute.of(child.context)!;
    expect(route.settings, same(shell));
    await _push(tester, 'A1');
    expect(root.widget.pages, contains(same(shell)));
    expect(route.settings, same(shell));
    root.pop();
    await tester.pumpAndSettle();
    expect(root.widget.pages.last, same(shell));
    expect(ModalRoute.of(child.context), same(route));
    expect(route.settings, same(shell));
  });

  for (final shell in [false, true]) {
    testWidgets(
      'Store dispatches only to affected projections (shell=$shell)',
      (tester) async {
        final h = await fixture.mount(tester, shell: shell, panes: !shell);
        await _push(tester, 'R1');
        await _push(tester, 'L1');
        List<int> counts() => [
          for (final id in ['root', 'left', 'right']) _notifications(h, id),
          if (shell) _notifications(h, 'left', shell: true),
        ];
        final initial = counts();
        void expectDelta(int root, int left, int right, int layout) {
          final now = counts();
          expect(
            [for (var i = 0; i < now.length; i++) now[i] - initial[i]],
            [root, left, right, if (shell) layout],
          );
        }

        await _push(tester, 'L2');
        expectDelta(0, 1, 0, 0);
        h.backend.adapter.updateVisibleOutlets(['left', 'right']);
        await tester.pumpAndSettle();
        expectDelta(0, 1, 0, 0);
        await _push(tester, 'A1');
        expectDelta(1, 1, 0, 0);
        h.backend.host.navigatorKeyFor('root').currentState!.pop();
        await tester.pumpAndSettle();
        expectDelta(2, 1, 0, 0);
        if (shell) {
          h.shellScope!.activateOutlet('right');
          await tester.pumpAndSettle();
          expectDelta(2, 1, 0, 1);
        }
        final handle = CCRouter.routeEntryHandleOf(h.contexts['L2']!)!;
        await CCRouter.navigator.close(handle);
        await tester.pumpAndSettle();
        expectDelta(2, 2, 0, 1);
        await CCRouter.navigator.close(
          CCRouter.routeEntryHandleOf(h.contexts['L1']!)!,
        );
        await tester.pumpAndSettle();
        expectDelta(2, 3, 0, 2);
      },
    );
  }

  testWidgets(
    'Replacing the sole branch Entry keeps the structural root intact',
    (tester) async {
      final h = await fixture.mount(tester, shell: true);
      await _push(tester, 'L1');
      final root = h.backend.host.navigatorKeyFor('root').currentState!;
      final original = root.widget;
      final rootCalls = _notifications(h, 'root');
      final shellCalls = _notifications(h, 'left', shell: true);
      final leftCalls = _notifications(h, 'left');
      fixture.ignore(
        CCRouter.navigator.replace(const fixture.PaneIntent('left', 'L2')),
      );
      await tester.pumpAndSettle();
      expect(find.text('probe-L2'), findsOneWidget);
      expect(_notifications(h, 'left'), leftCalls + 1);
      expect(_notifications(h, 'left', shell: true), shellCalls);
      expect(_notifications(h, 'root'), rootCalls);
      expect(root.widget, same(original));
    },
  );

  testWidgets(
    'Reset notifies each cleared partition once and preserves the new root',
    (tester) async {
      final h = await fixture.mount(tester, panes: true);
      for (final id in ['L1', 'L2', 'R1', 'R2']) {
        await _push(tester, id);
      }
      final calls = {
        for (final id in ['root', 'left', 'right']) id: _notifications(h, id),
      };
      await CCRouter.navigator.reset(const fixture.Intent('new-root'));
      await tester.pumpAndSettle();
      expect(find.text('probe-new-root'), findsOneWidget);
      for (final entry in calls.entries) {
        expect(
          _notifications(h, entry.key),
          entry.value + 1,
          reason: entry.key,
        );
      }
      await _push(tester, 'L3');
      expect(_notifications(h, 'right'), calls['right']! + 1);
      expect(find.text('probe-L3'), findsOneWidget);
    },
  );

  for (final cover in [false, true]) {
    testWidgets(
      'Background Shell replacement preserves foreground ownership (root cover=$cover)',
      (tester) async {
        final h = await fixture.mount(tester, separateShells: true);
        final reports = <String>[];
        void track(String id, Future<String?> result) {
          fixture.ignore(result.then((v) => reports.add('$id=$v')));
        }

        track(
          'L1',
          CCRouter.navigator.push(const fixture.PaneIntent('left', 'L1')),
        );
        await tester.pumpAndSettle();
        track(
          'R1',
          CCRouter.navigator.push(const fixture.PaneIntent('right', 'R1')),
        );
        await tester.pumpAndSettle();
        if (cover) {
          track('A', CCRouter.navigator.push(const fixture.Intent('A')));
          await tester.pumpAndSettle();
        }
        final adapter = h.backend.adapter;
        final root = h.backend.host.navigatorKey.currentState!;
        final before = root.widget;
        final focused = adapter.focusedOutlet;
        final active = adapter.activePopTarget!.backendEntryId;
        final uri =
            h.backend.routerConfig.routerDelegate.currentConfiguration!.uri;
        final rootCalls = _notifications(h, 'root');
        track(
          'L2',
          CCRouter.navigator.replace(const fixture.PaneIntent('left', 'L2')),
        );
        await tester.pumpAndSettle();
        expect(find.text(cover ? 'probe-A' : 'probe-R1'), findsOneWidget);
        expect(root.widget, same(before));
        expect(_notifications(h, 'root'), rootCalls);
        expect(adapter.focusedOutlet, focused);
        expect(adapter.visibleOutlets, {cover ? 'root' : 'right'});
        expect(adapter.activePopTarget!.backendEntryId, active);
        expect(
          h.backend.routerConfig.routerDelegate.currentConfiguration!.uri,
          uri,
        );
        expect(reports, ['L1=null']);
        for (final id in [if (cover) 'A', 'R1', 'L2']) {
          expect(find.text('probe-$id'), findsOneWidget);
          await CCRouter.navigator.maybePopOutcome(result: 'done');
          await tester.pumpAndSettle();
          expect(reports.last, '$id=done');
        }
        expect(reports, ['L1=null', if (cover) 'A=done', 'R1=done', 'L2=done']);
        expect(find.text('probe-home'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Replacing a covered Shell cannot take Back focus from an explicitly visible layout',
    (tester) async {
      final h = await fixture.mount(tester, separateShells: true);
      await _push(tester, 'L1');
      await _push(tester, 'R1');
      final adapter = h.backend.adapter;
      adapter.updateVisibleOutlets(['left', 'right']);
      await tester.pumpAndSettle();
      expect(adapter.activePopTarget?.navigatorOutlet, 'right');
      fixture.ignore(
        CCRouter.navigator.replace(const fixture.PaneIntent('left', 'L2')),
      );
      await tester.pumpAndSettle();
      expect(adapter.activePopTarget?.navigatorOutlet, 'right');
      expect(find.text('probe-R1'), findsOneWidget);
      await CCRouter.navigator.maybePopOutcome();
      await tester.pumpAndSettle();
      expect(find.text('probe-L2'), findsOneWidget);
    },
  );

  testWidgets('Explicit cross-Shell Push still promotes the destination', (
    tester,
  ) async {
    final h = await fixture.mount(tester, separateShells: true);
    for (final id in ['L1', 'R1', 'L2']) {
      await _push(tester, id);
      expect(find.text('probe-$id'), findsOneWidget);
    }
    expect(h.backend.adapter.activePopTarget?.navigatorOutlet, 'left');
    await CCRouter.navigator.maybePopOutcome();
    await tester.pumpAndSettle();
    expect(find.text('probe-L1'), findsOneWidget);
  });

  for (final depth in [1, 2]) {
    testWidgets(
      'Replacing a covered branch at depth $depth preserves the root and Back target',
      (tester) async {
        final h = await fixture.mount(tester, shell: true);
        if (depth == 2) await _push(tester, 'L0');
        final previous = CCRouter.navigator.push(
          const fixture.PaneIntent('left', 'L1'),
        );
        await tester.pumpAndSettle();
        final previousResource = h.resources['L1']!;
        final cover = CCRouter.navigator.push(const fixture.Intent('A'));
        await tester.pumpAndSettle();
        final root = h.backend.host.navigatorKey.currentState!;
        final before = root.widget;
        final calls = _notifications(h, 'root');
        final route = ModalRoute.of(h.contexts['A']!)!;
        final delegate = h.backend.routerConfig.routerDelegate;
        final replacement = CCRouter.navigator.replace(
          const fixture.PaneIntent('left', 'L2'),
        );
        await tester.pumpAndSettle();
        expect(await previous, isNull);
        expect(route.isCurrent, isTrue);
        expect(find.text('probe-A'), findsOneWidget);
        expect(root.widget, same(before));
        expect(_notifications(h, 'root'), calls);
        expect(delegate.currentConfiguration?.uri.path, '/detail/A');
        expect(h.backend.adapter.visibleOutlets, {'root'});
        expect(h.backend.adapter.activePopTarget?.navigatorOutlet, 'root');

        await CCRouter.navigator.maybePopOutcome(result: 'cover done');
        await tester.pumpAndSettle();
        expect(await cover, 'cover done');
        expect(previousResource.disposals, 1);
        expect(find.text('probe-L2'), findsOneWidget);
        expect(delegate.currentConfiguration?.uri.path, '/left/L2');
        expect(h.backend.adapter.activePopTarget?.navigatorOutlet, 'left');
        await CCRouter.navigator.maybePopOutcome(result: 'branch done');
        await tester.pumpAndSettle();
        expect(await replacement, 'branch done');
        expect(
          find.text(depth == 2 ? 'probe-L0' : 'probe-home'),
          findsOneWidget,
        );
      },
    );
  }

  for (final mode in ['root', 'shell', 'outlet']) {
    testWidgets(
      '$mode popup refreshes only the revealed destination on local Push',
      (tester) async {
        final builds = _Builds();
        await fixture.mount(
          tester,
          shell: mode == 'shell',
          panes: mode == 'outlet',
          buildDestination: builds.page,
        );
        final prefix = mode == 'root' ? 'A' : 'L';
        for (final n in [1, 2, 3]) {
          await _push(tester, '$prefix$n');
        }
        await _dialog(tester, builds.contexts['${prefix}3']!);
        builds.clear();
        _dismiss(tester);
        await _push(tester, '${prefix}4');
        builds.expectOnly(['${prefix}3', '${prefix}4']);
      },
    );
  }

  for (final shell in [false, true]) {
    for (final action in ['other', 'visibility', 'root']) {
      testWidgets(
        'Popup dismissal does not invalidate unrelated pages ($action, shell=$shell)',
        (tester) async {
          final builds = _Builds();
          final h = await fixture.mount(
            tester,
            panes: !shell,
            shell: shell,
            buildDestination: builds.page,
          );
          for (final id in ['R1', 'R2', 'L1', 'L2']) {
            await _push(tester, id);
          }
          await _dialog(tester, builds.contexts['L2']!, root: action == 'root');
          builds.clear();
          _dismiss(tester);
          if (action == 'visibility') {
            h.backend.adapter.updateVisibleOutlets(['right']);
            await tester.pumpAndSettle();
            builds.expectOnly([]);
          } else {
            await _push(tester, 'R3');
            builds.expectOnly(['R3']);
          }
        },
      );
    }

    testWidgets('Only the changed Navigator projects Pages (shell=$shell)', (
      tester,
    ) async {
      final builds = _Builds();
      final h = await fixture.mount(
        tester,
        panes: !shell,
        shell: shell,
        buildDestination: builds.page,
      );
      for (final id in ['R1', 'L1', 'L2']) {
        await _push(tester, id);
      }
      NavigatorState nav(String id) =>
          h.backend.host.navigatorKeyFor(id).currentState!;
      final root = nav('root').widget, right = nav('right').widget;
      final shellBuilds = h.shellBuilds;
      final before = debugOnRebuildDirtyWidget;
      final wrappers = tester.allElements
          .where(
            (e) => e.widget.runtimeType.toString() == '_CCManagedRouteContent',
          )
          .toSet();
      expect(wrappers, isNotEmpty);
      final rebuilt = <Element>{};
      debugOnRebuildDirtyWidget = (element, built) {
        before?.call(element, built);
        if (wrappers.contains(element)) rebuilt.add(element);
      };
      try {
        await _push(tester, 'L3');
        expect(nav('root').widget, same(root));
        expect(nav('right').widget, same(right));
        expect(h.shellBuilds, shellBuilds);
        expect(rebuilt, isEmpty);
        final left = nav('left').widget;
        h.backend.adapter.updateVisibleOutlets(['left', 'right']);
        await tester.pumpAndSettle();
        expect(nav('left').widget, same(left));
        expect(nav('root').widget, same(root));
        expect(nav('right').widget, same(right));
        expect(h.shellBuilds, shellBuilds);
        expect(rebuilt, isEmpty);
      } finally {
        debugOnRebuildDirtyWidget = before;
      }
    });
  }

  testWidgets(
    'Stable base builders ignore stack changes and honor Host refresh',
    (tester) async {
      final refresh = ValueNotifier(0);
      addTearDown(refresh.dispose);
      final calls = <String>[];
      final h = await fixture.mount(
        tester,
        panes: true,
        rebuildRightOutlet: refresh,
        leftBase: (_) {
          calls.add('L');
          return const Text('left base');
        },
        rightBase: (_) {
          calls.add('R');
          return Text('right ${refresh.value}');
        },
      );
      expect(find.text('right 0'), findsOneWidget);
      calls.clear();
      await _push(tester, 'L1');
      await _push(tester, 'L2');
      Navigator.of(h.contexts['L2']!).pop();
      await tester.pumpAndSettle();
      h.backend.adapter.updateVisibleOutlets(['left', 'right']);
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      refresh.value++;
      await tester.pumpAndSettle();
      expect(calls, ['R']);
      expect(find.text('right 1'), findsOneWidget);
    },
  );

  testWidgets('Base builder keeps explicit route dependencies', (tester) async {
    final h = await fixture.mount(
      tester,
      panes: true,
      leftBase: (context) => Text('current ${ModalRoute.isCurrentOf(context)}'),
    );
    expect(find.text('current true'), findsOneWidget);
    await _push(tester, 'L1');
    expect(find.text('current false', skipOffstage: false), findsOneWidget);
    Navigator.of(h.contexts['L1']!).pop();
    await tester.pumpAndSettle();
    expect(find.text('current true'), findsOneWidget);
  });

  testWidgets(
    'Inactive close updates occupancy without reporting a new location',
    (tester) async {
      final h = await fixture.mount(tester, shell: true);
      await _push(tester, 'L1');
      final handle = CCRouter.routeEntryHandleOf(h.contexts['L1']!)!;
      await _push(tester, 'R1');
      final delegate = h.backend.routerConfig.routerDelegate;
      final before = h.shellBuilds;
      final reports = <Uri?>[];
      void record() => reports.add(delegate.currentConfiguration?.uri);
      delegate.addListener(record);
      try {
        await CCRouter.navigator.close(handle);
        await tester.pumpAndSettle();
        expect(h.shellBuilds, before + 1);
        expect(h.shellScope!.hasEntries('left'), isFalse);
        expect(h.shellScope!.activeOutlet, 'right');
        expect(reports, isEmpty);
        await _push(tester, 'R1');
        expect(reports, [Uri.parse('/right/R1')]);
        expect(find.text('probe-R1', skipOffstage: false), findsNWidgets(2));
      } finally {
        delegate.removeListener(record);
      }
    },
  );

  testWidgets(
    'Shell layout ignores root popup while activation and occupancy remain reactive',
    (tester) async {
      final h = await fixture.mount(tester, shell: true);
      await _push(tester, 'L1');
      final before = h.shellBuilds;
      await _dialog(tester, h.contexts['L1']!, root: true);
      _dismiss(tester);
      await tester.pumpAndSettle();
      expect(h.shellBuilds, before);
      await _push(tester, 'R1');
      expect(h.shellBuilds, before + 1);
      expect(h.shellScope!.activeOutlet, 'right');
      expect(h.shellScope!.hasEntries('right'), isTrue);
      h.shellScope!.activateOutlet('left');
      await tester.pumpAndSettle();
      expect(h.shellBuilds, before + 2);
      expect(h.shellScope!.activeOutlet, 'left');
    },
  );
}
