import 'dart:async';

import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'managed_cross_lifecycle_regression_test.dart' as fixture;

void main() {
  tearDown(CCRouterHost.shutdown);

  for (final operation in [
    'removeRoute',
    'removeRouteBelow',
    'replace',
    'pushReplacement',
    'pushAndRemoveUntil',
    'popUntil',
    'pop',
  ]) {
    testWidgets('Navigator.$operation reconciles the exact Managed entry', (
      tester,
    ) async {
      final h = await fixture.mount(tester);
      final results = <String?>[];
      unawaited(
        CCRouter.navigator.push(const fixture.Intent('A')).then(results.add),
      );
      await tester.pumpAndSettle();
      final route = ModalRoute.of(h.contexts['A']!)!;
      final nav = route.navigator!;
      final service = h.resources['A']!;
      final native = <Object?>[];
      unawaited(route.popped.then(native.add));
      final foreign = MaterialPageRoute<String>(
        builder: (_) => const Text('foreign'),
      );
      switch (operation) {
        case 'removeRoute':
          nav.removeRoute(route, 'native');
        case 'removeRouteBelow':
          fixture.ignore(nav.push(foreign));
          await tester.pumpAndSettle();
          nav.removeRouteBelow(foreign, 'native');
        case 'replace':
          nav.replace(oldRoute: route, newRoute: foreign);
        case 'pushReplacement':
          fixture.ignore(
            nav.pushReplacement<String, String>(foreign, result: 'native'),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));
          expect(service.disposals, 0);
          expect(tester.takeException(), isNull);
        case 'pushAndRemoveUntil':
          fixture.ignore(nav.pushAndRemoveUntil(foreign, (r) => r.isFirst));
        case 'popUntil':
          nav.popUntil((r) => r.isFirst);
        case 'pop':
          nav.pop('native');
      }
      await tester.pumpAndSettle();
      expect(native, [
        const {'popUntil', 'replace', 'pushAndRemoveUntil'}.contains(operation)
            ? null
            : 'native',
      ]);
      expect(results, native);
      expect(service.disposals, 1);
      expect(h.backend.adapter.requests.map((r) => r.arguments), ['home']);
      expect(CCRouter.activeRouteEntries, hasLength(1));
      if (!const {'removeRoute', 'pop', 'popUntil'}.contains(operation)) {
        expect(foreign.isCurrent, isTrue);
        nav.pop();
        await tester.pumpAndSettle();
      }
      fixture.ignore(CCRouter.navigator.push(const fixture.Intent('C')));
      await tester.pumpAndSettle();
      CCRouter.navigator.pop<String>(result: 'done');
      await tester.pumpAndSettle();
      expect(find.text('probe-A'), findsNothing);
      expect(find.text('probe-home'), findsOneWidget);
      expect(service.disposals, 1);
      expect(results, native);
    });
  }

  for (final action in ['first', 'allow', 'history', 'deny', 'confirm']) {
    testWidgets('maybePop preserves Flutter callbacks for $action', (
      tester,
    ) async {
      final calls = <(bool, Object?)>[];
      Widget page(String name) => Builder(
        builder: (ctx) => PopScope<Object?>(
          canPop: action != 'deny',
          onPopInvokedWithResult: (pop, value) {
            calls.add((pop, value));
            if (action == 'confirm' && !pop) {
              unawaited(
                showDialog<void>(
                  context: ctx,
                  builder: (_) => const AlertDialog(title: Text('confirm')),
                ),
              );
            }
          },
          child: Text(name),
        ),
      );
      Future<List<Object?>> attempt() async {
        await tester.pumpAndSettle();
        final ctx = tester.element(find.text(action == 'first' ? 'home' : 'A'));
        final route = ModalRoute.of(ctx)!;
        var removed = 0;
        if (action == 'history') {
          route.addLocalHistoryEntry(
            LocalHistoryEntry(onRemove: () => removed++),
          );
          await tester.pumpAndSettle();
        }
        calls.clear();
        final handled = await Navigator.of(ctx).maybePop('ret');
        await tester.pumpAndSettle();
        return [
          handled,
          [...calls],
          route.isActive,
          removed,
          find.text('confirm').evaluate().length,
        ];
      }

      await tester.pumpWidget(
        MaterialApp(
          home: page('home'),
          theme: ThemeData(platform: TargetPlatform.iOS),
        ),
      );
      if (action != 'first') {
        fixture.ignore(
          Navigator.of(
            tester.element(find.text('home')),
          ).push(MaterialPageRoute(builder: (_) => page('A'))),
        );
      }
      final control = await attempt();
      final guard = fixture.Guard();
      await fixture.mount(tester, guard: guard, buildDestination: page);
      if (action != 'first') {
        fixture.ignore(CCRouter.navigator.push(const fixture.Intent('A')));
      }
      expect(await attempt(), control);
      if (action == 'first' || action == 'history') expect(guard.seen, isEmpty);
      if (action == 'allow' || action == 'confirm')
        expect(guard.seen, ['probe.detail']);
    });
  }

  for (final (name, presentation) in const <(String, CCRoutePresentation)>[
    ('material', CCPagePresentation()),
    ('predictive', CCPagePresentation()),
    ('cupertino', CCPagePresentation(routeType: CCPageRouteType.cupertino)),
    ('custom', CCPagePresentation(transition: CCPageTransitionType.fade)),
    ('dialog', CCDialogPresentation()),
    (
      'cupertino dialog',
      CCDialogPresentation(routeType: CCDialogRouteType.cupertino),
    ),
    ('sheet', CCModalBottomSheetPresentation()),
  ]) {
    testWidgets('Guard allows a single Form notification on $name', (
      tester,
    ) async {
      final calls = <(bool, Object?)>[];
      final guard = fixture.Guard();
      await fixture.mount(
        tester,
        guard: guard,
        platform: TargetPlatform.android,
        enablePredictiveBack: name == 'predictive',
        presentation: presentation,
        buildDestination: (id) => Form(
          canPop: true,
          onPopInvokedWithResult: (ok, result) => calls.add((ok, result)),
          child: Text(id),
        ),
      );
      final result = CCRouter.navigator.push(const fixture.Intent('A'));
      await tester.pumpAndSettle();
      final nav = Navigator.of(tester.element(find.text('A')));
      expect(guard.seen, isEmpty);
      expect(await nav.maybePop('value'), isTrue);
      await tester.pumpAndSettle();
      expect(calls, [(true, 'value')]);
      expect(guard.seen, ['probe.detail']);
      expect(await result, 'value');
    });
  }

  testWidgets('Guard denial reports a single failure and keeps the page', (
    tester,
  ) async {
    final guard = fixture.Guard();
    final calls = <(bool, Object?)>[];
    await fixture.mount(
      tester,
      panes: true,
      guard: guard,
      buildDestination: (id) => PopScope<Object?>(
        onPopInvokedWithResult: (ok, result) => calls.add((ok, result)),
        child: Text(id),
      ),
    );
    for (final id in ['L', 'A']) {
      fixture.ignore(CCRouter.navigator.push(fixture.PaneIntent('left', id)));
      await tester.pumpAndSettle();
    }
    final nav = Navigator.of(tester.element(find.text('A')));
    expect(await nav.maybePop('deny'), isTrue);
    await tester.pumpAndSettle();
    expect(calls, [(false, 'deny')]);
    expect(guard.seen, ['probe.left']);
    expect(find.text('A'), findsOneWidget);
  });

  for (final clear in [false, true]) {
    testWidgets(
      'Native replacement retains the only foreign route (clear=$clear)',
      (tester) async {
        final h = await fixture.mount(tester);
        final nav = Navigator.of(h.contexts['home']!);
        final foreign = MaterialPageRoute<String>(
          builder: (_) => const Text('foreign'),
        );
        fixture.ignore(
          clear
              ? nav.pushAndRemoveUntil(foreign, (_) => false)
              : nav.pushReplacement(foreign),
        );
        await tester.pumpAndSettle();
        expect(h.backend.adapter.requests, isEmpty);
        expect(h.resources['home']!.disposals, 1);
        expect(foreign.isCurrent, isTrue);
        expect(find.text('foreign'), findsOneWidget);
        expect(nav.canPop(), isFalse);
        fixture.ignore(CCRouter.navigator.push(const fixture.Intent('C')));
        await tester.pumpAndSettle();
        expect(find.text('probe-C'), findsOneWidget);
        nav.pop('done');
        await tester.pumpAndSettle();
        expect(foreign.isCurrent, isTrue);
        expect(nav.canPop(), isFalse);
        expect(h.resources['C']!.disposals, 1);
      },
    );
  }

  for (final action in ['pop', 'maybePop', 'empty']) {
    testWidgets(
      'An exhausted inactive branch cannot exit its Shell via $action',
      (tester) async {
        final h = await fixture.mount(
          tester,
          shell: true,
          guard: fixture.Guard(),
        );
        if (action != 'empty') {
          fixture.ignore(
            CCRouter.navigator.push(const fixture.PaneIntent('right', 'R')),
          );
          await tester.pumpAndSettle();
        }
        fixture.ignore(
          CCRouter.navigator.push(const fixture.PaneIntent('left', 'L')),
        );
        await tester.pumpAndSettle();
        final right = h.backend.host.navigatorKeyFor('right').currentState!;
        expect(right.canPop(), isFalse);
        final canPop = h.backend.adapter.canPopAt(
          hostId: 'default',
          navigatorOutlet: 'right',
        );
        if (action == 'maybePop') {
          final outcome = await CCRouter.navigator.maybePopOutcome(
            context: h.contexts['R'],
          );
          expect(outcome.handled, isFalse);
          expect(outcome.navigatorOutlet, 'right');
        } else if (action == 'empty') {
          final outcome = h.backend.adapter.popOutcomeAt(
            hostId: 'default',
            navigatorOutlet: 'right',
          );
          expect(outcome.handled, isFalse);
          expect(outcome.navigatorOutlet, 'right');
        } else {
          CCRouter.navigator.pop(context: h.contexts['R'], result: 'wrong');
        }
        await tester.pumpAndSettle();
        expect(h.resources['L']!.disposals, 0);
        expect(find.text('probe-L'), findsOneWidget);
        expect(canPop, isFalse);
      },
    );
  }

  for (final side in ['left', 'right']) {
    testWidgets(
      'Shell rechecks $side Guard if local history disappears before bubbling',
      (tester) async {
        final guard = fixture.Guard();
        final h = await fixture.mount(tester, shell: true, guard: guard);
        fixture.ignore(CCRouter.navigator.push(fixture.PaneIntent(side, 'A')));
        await tester.pumpAndSettle();
        final ctx = h.contexts['A']!;
        final history = LocalHistoryEntry();
        ModalRoute.of(ctx)!.addLocalHistoryEntry(history);
        await tester.pumpAndSettle();
        guard.seen.clear();
        final pending = CCRouter.navigator.maybePopOutcome(context: ctx);
        history.remove();
        final outcome = await pending;
        await tester.pumpAndSettle();
        expect(guard.seen, ['probe.$side']);
        expect(outcome.guardDeniedCode, side == 'left' ? 'left_locked' : null);
        expect(h.resources['A']!.disposals, side == 'left' ? 0 : 1);
        expect(
          find.text(side == 'left' ? 'probe-A' : 'probe-home'),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets(
    'Foreign local history consumes Pop without a Route removal receipt',
    (tester) async {
      final h = await fixture.mount(tester);
      final native = MaterialPageRoute<String>(
        builder: (_) => const Text('native'),
      );
      final result = Navigator.of(h.contexts['home']!).push(native);
      await tester.pumpAndSettle();
      native.addLocalHistoryEntry(LocalHistoryEntry());
      await tester.pumpAndSettle();
      final local = h.backend.adapter.popOutcome(result: 'local');
      await tester.pumpAndSettle();
      expect(local.handled, isTrue);
      expect(native.isCurrent, isTrue);
      expect(native.willHandlePopInternally, isFalse);
      expect(local.removedEntryOwner, CCPopRemovedEntryOwner.none);
      final exit = h.backend.adapter.popOutcome(result: 'exit');
      await tester.pumpAndSettle();
      expect(exit.removedEntryOwner, CCPopRemovedEntryOwner.foreign);
      expect(await result, 'exit');
    },
  );

  for (final surface in ['root', 'outlet', 'shell']) {
    for (final covered in [false, true]) {
      testWidgets(
        'Closing the only Managed page reveals its native base ($surface, popup=$covered)',
        (tester) async {
          final h = await fixture.mount(
            tester,
            panes: surface == 'outlet',
            shell: surface == 'shell',
          );
          Future<String?> push(String id) => CCRouter.navigator.push(
            surface == 'root'
                ? fixture.Intent(id)
                : fixture.PaneIntent('left', id),
          );
          if (surface != 'root') {
            fixture.ignore(push('A'));
            await tester.pumpAndSettle();
          }
          final nav = Navigator.of(
            h.contexts[surface == 'root' ? 'home' : 'A']!,
          );
          final base = MaterialPageRoute<String>(
            builder: (_) => const Text('base'),
          );
          fixture.ignore(nav.pushReplacement(base));
          await tester.pumpAndSettle();
          final result = push('D');
          await tester.pumpAndSettle();
          final ctx = h.contexts['D']!;
          final handle = CCRouter.routeEntryHandleOf(ctx)!;
          final route = ModalRoute.of(ctx)!;
          if (covered) {
            unawaited(
              showDialog<void>(
                context: ctx,
                useRootNavigator: false,
                builder: (_) => const AlertDialog(title: Text('popup')),
              ),
            );
            await tester.pumpAndSettle();
          }
          await CCRouter.navigator.close(handle, result: 'closed');
          await tester.pumpAndSettle();
          expect(await result, 'closed');
          expect(h.resources['D']!.disposals, 1);
          if (covered) {
            expect(find.text('popup'), findsOneWidget);
            nav.pop();
            await tester.pumpAndSettle();
          }
          expect(find.text('base'), findsOneWidget);
          expect(base.isCurrent, isTrue);
          expect(nav.canPop(), isFalse);
          expect(await route.popped, 'closed');
        },
      );
    }
  }

  for (final replace in [false, true]) {
    testWidgets(
      'Native exit of a retired base stays final (replace=$replace)',
      (tester) async {
        Future<List<Object?>> run({required bool managed}) async {
          late BuildContext ctx;
          if (managed) {
            final h = await fixture.mount(tester);
            ctx = h.contexts['home']!;
          } else {
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(platform: TargetPlatform.iOS),
                home: const Text('base'),
              ),
            );
            await tester.pumpAndSettle();
            ctx = tester.element(find.text('base'));
          }
          final nav = Navigator.of(ctx);
          final original = ModalRoute.of(ctx)!;
          final b = MaterialPageRoute<String>(builder: (_) => const Text('B'));
          final above = MaterialPageRoute<String>(
            builder: (_) => const Text('above'),
          );
          fixture.ignore(nav.push(above));
          await tester.pumpAndSettle();
          if (managed) {
            await CCRouter.navigator.close(CCRouter.routeEntryHandleOf(ctx)!);
            await tester.pumpAndSettle();
          }
          if (replace) {
            nav.replace(oldRoute: original, newRoute: b);
          } else {
            nav.removeRouteBelow(above);
          }
          await tester.pumpAndSettle();
          final state = <Object?>[
            above.isCurrent,
            nav.canPop(),
            find.text('above').evaluate().length,
          ];
          if (managed) {
            fixture.ignore(CCRouter.navigator.push(const fixture.Intent('D')));
          } else {
            fixture.ignore(
              nav.push(
                MaterialPageRoute<String>(builder: (_) => const Text('D')),
              ),
            );
          }
          await tester.pumpAndSettle();
          nav.pop('return');
          await tester.pumpAndSettle();
          state.addAll([
            above.isCurrent,
            nav.canPop(),
            find.text('above').evaluate().length,
          ]);
          if (replace) {
            nav.pop('finish');
            await tester.pumpAndSettle();
            state.addAll([
              b.isCurrent,
              nav.canPop(),
              find.text('B').evaluate().length,
            ]);
          }
          return state;
        }

        final control = await run(managed: false);
        expect(await run(managed: true), control);
      },
    );
  }
}
