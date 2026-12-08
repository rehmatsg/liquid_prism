import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../benchmarks/device_checks_main.dart';
import '../benchmarks/stress_scenario.dart';

class _RouteLog extends NavigatorObserver {
  final events = <String>[];

  String _name(Route<dynamic> route) =>
      route is CupertinoSheetRoute ? 'sheet' : 'page';

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) events.add('push ${_name(route)}');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      events.add('pop ${_name(route)}');

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previous) =>
      events.add('gesture ${_name(route)}');
}

void main() {
  void phone(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(1206, 2622)
      ..padding = const FakeViewPadding(top: 186, bottom: 102)
      ..viewPadding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
  }

  testWidgets('the ancestors check shows two surfaces in every cell', (
    tester,
  ) async {
    phone(tester);
    final driver = StressDriver();
    addTearDown(driver.dispose);
    await tester.pumpWidget(
      DeviceCheckApp(
        check: DeviceCheck.ancestors,
        brightness: Brightness.dark,
        driver: driver,
      ),
    );
    expect(
      find.byType(PrismSurface),
      findsNWidgets(AncestorsCheckPage.cells.length * 2),
    );
    for (final (label, _) in AncestorsCheckPage.cells) {
      expect(find.text(' $label'), findsOneWidget);
    }
  });

  const held = {
    DeviceCheck.routeSwipe30: ['push page', 'gesture page'],
    DeviceCheck.routeSwipe70: ['push page', 'gesture page'],
    DeviceCheck.routeSlow: ['push page', 'gesture page'],
    DeviceCheck.routeCancelled: ['push page', 'gesture page'],
    DeviceCheck.routePopped: ['push page', 'gesture page', 'pop page'],
    DeviceCheck.sheetRest: ['push sheet'],
    DeviceCheck.sheetDrag: ['push sheet', 'gesture sheet'],
    DeviceCheck.sheetSlow: ['push sheet', 'gesture sheet'],
  };

  test('every scripted check has an expectation', () {
    expect(held.keys, DeviceCheck.values.where((c) => c.script != null));
  });

  for (final MapEntry(key: check, value: events) in held.entries) {
    testWidgets('${check.name} reaches its held state', (tester) async {
      phone(tester);
      final driver = StressDriver();
      addTearDown(driver.dispose);
      final routes = _RouteLog();
      await tester.pumpWidget(
        StressApp(driver: driver, navigatorObservers: [routes]),
      );
      var done = false;
      unawaited(
        check.script!(DeviceCheckDriver(driver)).then((_) => done = true),
      );
      for (var frame = 0; !done; frame++) {
        expect(frame, lessThan(3000), reason: 'the script never finished');
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(routes.events, events);
      expect(
        driver.navigator.currentState!.canPop(),
        check != DeviceCheck.routePopped,
      );
    });
  }
}
