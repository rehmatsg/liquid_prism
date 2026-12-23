import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/view.dart';

PrismToolbarItem toolbarAction(
  String label,
  IconData symbol, {
  PrismToolbarPlacement placement = PrismToolbarPlacement.automatic,
}) => PrismToolbarItem(
  label: label,
  icon: Icon(symbol),
  placement: placement,
  onPressed: () {},
);

PrismToolbarGroup toolbarGroup(List<(String, IconData)> items) =>
    PrismToolbarGroup(
      items: [
        for (final (label, symbol) in items) toolbarAction(label, symbol),
      ],
    );

Widget toolbarPage(List<PrismToolbarContent> toolbar) => PrismScaffold(
  title: const Text('Page'),
  toolbar: toolbar,
  body: const SizedBox.expand(),
);

Finder flightAt(PrismToolbarFlightSlot slot) => find.byKey(ValueKey(slot));

Finder flightGlass(PrismToolbarFlightSlot slot) =>
    find.descendant(of: flightAt(slot), matching: find.byType(RawPrismSurface));

Finder flightIcon(PrismToolbarFlightSlot slot, IconData symbol) =>
    find.descendant(of: flightAt(slot), matching: find.byIcon(symbol));

/// Opens [home] on [device] and returns its navigator.
Future<GlobalKey<NavigatorState>> openApp(
  WidgetTester tester,
  Widget home, {
  TransitionBuilder? builder,
  TestDevice device = iPhone,
}) async {
  window(tester, device);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(navigatorKey: navigator, builder: builder, home: home),
  );
  await tester.pumpAndSettle();
  return navigator;
}

/// An [openApp] builder that turns reduced motion on.
Widget reduceMotion(BuildContext context, Widget? child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(disableAnimations: true),
  child: child!,
);

void pushPage(GlobalKey<NavigatorState> navigator, Widget page) => navigator
    .currentState!
    .push<void>(CupertinoPageRoute(builder: (_) => page));

/// Pumps the frames that lay out the new page and start its flight.
Future<void> startFlight(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}
