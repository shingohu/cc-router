import 'package:ccrouter/ccrouter.dart';
import 'package:ccrouter/ccrouter_host.dart';
import 'package:ccrouter_core/ccrouter_core.dart'
    show CCMemoryNavigationAdapter;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final family in [
    CCDialogRouteType.material,
    CCDialogRouteType.cupertino,
  ]) {
    testWidgets(
      '$family samples the current barrier without subscribing the caller',
      (tester) async {
        final step = ValueNotifier(0);
        addTearDown(step.dispose);
        late BuildContext caller;
        late BuildContext reference;
        var builds = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: ValueListenableBuilder<int>(
              valueListenable: step,
              child: Column(
                children: [
                  Builder(
                    builder: (context) {
                      caller = context;
                      builds++;
                      return const SizedBox();
                    },
                  ),
                  Builder(
                    builder: (context) {
                      reference = context;
                      return const SizedBox();
                    },
                  ),
                ],
              ),
              builder: (context, n, child) => Localizations.override(
                context: context,
                locale: n >= 5 ? const Locale('en', 'US') : const Locale('en'),
                child: MediaQuery(
                  data: MediaQueryData(
                    viewInsets: EdgeInsets.only(bottom: n >= 1 ? 80 : 0),
                    size: Size(n >= 2 ? 501 : 500, 400),
                    platformBrightness: n >= 3
                        ? Brightness.dark
                        : Brightness.light,
                  ),
                  child: CupertinoTheme(
                    data: CupertinoThemeData(
                      primaryColor: n >= 4 ? Colors.blue : Colors.red,
                    ),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final nav = Navigator.of(caller);
        Future<void> compare() async {
          final flutter = family == CCDialogRouteType.material
              ? DialogRoute<String>(
                  context: reference,
                  builder: (_) => const Text('ref'),
                )
              : CupertinoDialogRoute<String>(
                  barrierDismissible: false,
                  context: reference,
                  builder: (_) => const Text('ref'),
                );
          final actual =
              CCFlutterRouteFactory.createRoute<String>(
                    context: caller,
                    child: const Text('dialog'),
                    presentation: CCDialogPresentation(routeType: family),
                  )
                  as PopupRoute<String>;
          expect(
            actual.barrierColor!.toARGB32(),
            flutter.barrierColor!.toARGB32(),
          );
          expect(actual.barrierLabel, flutter.barrierLabel);
          expect(actual.barrierDismissible, flutter.barrierDismissible);
          final original = nav.push(flutter);
          await tester.pumpAndSettle();
          nav.pop('done');
          await tester.pumpAndSettle();
          final result = nav.push(actual);
          await tester.pumpAndSettle();
          expect(find.text('dialog'), findsOneWidget);
          nav.pop('done');
          await tester.pumpAndSettle();
          expect(await result, await original);
        }

        await compare();
        final deltas = <int>[];
        for (var n = 1; n <= 5; n++) {
          builds = 0;
          step.value = n;
          await tester.pumpAndSettle();
          deltas.add(builds);
        }
        await compare();
        expect(
          deltas,
          everyElement(0),
          reason: 'keyboard, size, brightness, CupertinoTheme, locale',
        );
      },
    );
  }

  testWidgets(
    'Host lookup is reactive only for explicit of and maybeOf subscribers',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      addTearDown(CCRouterHost.shutdown);
      CCRouterHost.initialize(
        hostAssembly: CCHostAssembly.fromComponents(components: const []),
      );
      CCRouterHostBinding.attachNavigationAdapter(CCMemoryNavigationAdapter());
      final first = CCNavigationHost(navigatorKey: key);
      final next = CCNavigationHost(id: 'second', navigatorKey: key);
      final selected = ValueNotifier(first);
      addTearDown(selected.dispose);
      late BuildContext caller;
      var builds = 0;
      await tester.pumpWidget(
        ValueListenableBuilder<CCNavigationHost>(
          valueListenable: selected,
          builder: (_, host, child) => CCRouterApp(host: host, child: child!),
          child: MaterialApp(
            navigatorKey: key,
            home: Column(
              children: [
                Builder(
                  builder: (c) {
                    caller = c;
                    builds++;
                    return const SizedBox();
                  },
                ),
                Builder(builder: (c) => Text('of-${CCRouterApp.of(c).id}')),
                Builder(
                  builder: (c) => Text('maybe-${CCRouterApp.maybeOf(c)?.id}'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(first.resolveOutlet(caller), 'root');
      expect(CCRouter.navigator.canPop(context: caller), isFalse);
      expect(CCRouter.navigatorOf(caller).canPop(), isFalse);
      builds = 0;
      selected.value = next;
      await tester.pumpAndSettle();
      expect(find.text('of-second'), findsOneWidget);
      expect(find.text('maybe-second'), findsOneWidget);
      expect(next.resolveOutlet(caller), 'root');
      expect(
        () => first.resolveOutlet(caller),
        throwsA(isA<CCNavigationOutletResolutionError>()),
      );
      expect(builds, 0);
    },
  );
}
