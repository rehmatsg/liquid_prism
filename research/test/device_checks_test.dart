import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../benchmarks/device_checks_main.dart';
import '../benchmarks/stress_scenario.dart';
import 'support.dart';

void main() {
  testWidgets('the ancestors check shows two surfaces in every cell', (
    tester,
  ) async {
    usePhone(tester);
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
      usePhone(tester);
      final driver = StressDriver();
      addTearDown(driver.dispose);
      final routes = RouteLog();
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
