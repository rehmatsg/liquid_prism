import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../benchmarks/stress_report.dart';
import '../benchmarks/stress_scenario.dart';

class _RouteLog extends NavigatorObserver {
  final events = <String>[];

  String _name(Route<dynamic>? route) => switch (route) {
    CupertinoSheetRoute() => 'sheet',
    _ when route?.isFirst ?? false => 'root',
    _ => 'page',
  };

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
  testWidgets('runs every phase in order and drives each scene', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 3
      ..physicalSize = const Size(1206, 2622)
      ..padding = const FakeViewPadding(top: 186, bottom: 102)
      ..viewPadding = const FakeViewPadding(top: 186, bottom: 102);
    addTearDown(tester.view.reset);
    final driver = StressDriver();
    addTearDown(driver.dispose);
    final routes = _RouteLog();
    await tester.pumpWidget(
      StressApp(driver: driver, navigatorObservers: [routes]),
    );

    final steps = <String>[];
    final phases = [
      for (final phase in stressPhases)
        StressPhase(
          name: phase.name,
          description: phase.description,
          scene: phase.scene,
          unsupportedReason: phase.unsupportedReason,
          script: (driver) async {
            steps.add('${phase.name} on ${driver.scene.value.name}');
            await phase.script(driver);
            if (driver.navigator.currentState!.canPop()) {
              steps.add('${phase.name} left a route open');
            }
          },
        ),
    ];
    final tabs = <int>{};
    driver.tab.addListener(() => tabs.add(driver.tab.value));
    var sliderMin = 1.0, sliderMax = 0.0;
    driver.slider.addListener(() {
      sliderMin = driver.slider.value < sliderMin
          ? driver.slider.value
          : sliderMin;
      sliderMax = driver.slider.value > sliderMax
          ? driver.slider.value
          : sliderMax;
    });
    var switchFlips = 0;
    for (final value in driver.switches) {
      value.addListener(() => switchFlips++);
    }
    var mergeMax = 0.0;
    driver.progress.addListener(() {
      if (driver.progress.value > mergeMax) mergeMax = driver.progress.value;
    });
    final composerHeights = <double>[];
    driver.composerText.addListener(() {
      final field = driver.composer.currentContext?.findRenderObject();
      if (field is RenderBox) composerHeights.add(field.size.height);
    });

    StressReport? report;
    unawaited(
      StressScenario(
        driver: driver,
        recorder: StressRecorder(thermalState: () async => 'nominal'),
        phases: phases,
      ).run(label: 'test').then((result) => report = result),
    );
    for (var frame = 0; report == null; frame++) {
      expect(frame, lessThan(8000), reason: 'the scenario never finished');
      await tester.pump(const Duration(milliseconds: 16));
    }

    final records = report!.phases;
    expect(records.map((p) => p.name), stressPhases.map((p) => p.name));
    expect(
      records.where((p) => p.ran).map((p) => p.name),
      isNot(contains('platform-view')),
    );
    expect(
      records.singleWhere((p) => p.name == 'platform-view').skipReason,
      contains(stressWebViewType),
    );
    for (final phase in records.where((p) => p.ran)) {
      expect(phase.duration, greaterThan(Duration.zero));
      expect(phase.thermalState, 'nominal');
      expect(phase.peakRssBytes, greaterThanOrEqualTo(phase.endRssBytes!));
    }
    expect(steps, [
      for (final phase in stressPhases.where((p) => p.name != 'platform-view'))
        '${phase.name} on ${phase.scene.name}',
    ]);

    expect(routes.events, [
      'push page',
      'gesture page',
      'gesture page',
      'pop page',
      'push page',
      'pop page',
      'push sheet',
      'gesture sheet',
      'gesture sheet',
      'pop sheet',
    ]);
    expect(driver.navigator.currentState!.canPop(), isFalse);

    expect(mergeMax, 1);
    expect(tabs, containsAll([0, 3]));
    expect(sliderMax, greaterThan(.85));
    expect(sliderMin, lessThan(.15));
    expect(switchFlips, 4);
    expect(
      composerHeights.reduce(math.max),
      greaterThan(composerHeights.first * 2.5),
    );
    expect(driver.composerText.text, isEmpty);

    final json = jsonDecode(report!.toJsonString()) as Map<String, Object?>;
    expect(json['schema'], stressSchema);
    expect(json['label'], 'test');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
