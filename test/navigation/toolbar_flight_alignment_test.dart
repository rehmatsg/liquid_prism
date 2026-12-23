import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

import '../support/view.dart';
import 'toolbar_flight_harness.dart';

final _actions = <PrismToolbarContent>[
  toolbarGroup([
    ('Save', CupertinoIcons.bookmark),
    ('More', CupertinoIcons.ellipsis),
  ]),
];

final Finder _flying = find.descendant(
  of: find.byWidgetPredicate(
    (widget) =>
        widget is PrismGroup &&
        widget.key == const ValueKey(PrismToolbarFlightSlot.trailing),
  ),
  matching: find.byIcon(CupertinoIcons.ellipsis),
);

Future<double> _restingHeight(WidgetTester tester) async {
  await tester.pumpWidget(MaterialApp(home: toolbarPage(_actions)));
  await tester.pumpAndSettle();
  final height = tester.getCenter(find.byIcon(CupertinoIcons.ellipsis)).dy;
  await tester.pumpWidget(const SizedBox());
  return height;
}

Future<GlobalKey<NavigatorState>> _open(
  WidgetTester tester,
  List<PrismToolbarContent> toolbar,
) async {
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(navigatorKey: navigator, home: toolbarPage(toolbar)),
  );
  await tester.pumpAndSettle();
  return navigator;
}

Future<void> _expectLevel(
  WidgetTester tester,
  double height, {
  int frames = 30,
}) async {
  await startFlight(tester);
  var seen = 0;
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    for (final element in _flying.evaluate()) {
      seen++;
      final center = tester.getCenter(
        find.byElementPredicate((candidate) => candidate == element),
      );
      expect(center.dy, moreOrLessEquals(height, epsilon: .01));
    }
  }
  expect(seen, greaterThan(0));
}

void main() {
  testWidgets('actions stay level when a push or pop brings them in', (
    tester,
  ) async {
    phone(tester);
    final height = await _restingHeight(tester);

    final pushing = await _open(tester, const []);
    pushPage(pushing, toolbarPage(_actions));
    await _expectLevel(tester, height);
    await tester.pumpAndSettle();

    final popping = await _open(tester, _actions);
    pushPage(popping, toolbarPage(const []));
    await _expectLevel(tester, height);
    await tester.pumpAndSettle();
    popping.currentState!.pop();
    await _expectLevel(tester, height);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('actions stay level when another transition interrupts', (
    tester,
  ) async {
    phone(tester);
    final height = await _restingHeight(tester);

    final reversed = await _open(tester, const []);
    pushPage(reversed, toolbarPage(_actions));
    await _expectLevel(tester, height, frames: 10);
    reversed.currentState!.pop();
    await _expectLevel(tester, height, frames: 8);
    await tester.pumpAndSettle();

    final stacked = await _open(tester, const []);
    pushPage(stacked, toolbarPage(_actions));
    await _expectLevel(tester, height, frames: 10);
    pushPage(stacked, toolbarPage(_actions));
    await _expectLevel(tester, height);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
