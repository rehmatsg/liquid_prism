import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'scaffold_slivers_test.dart' show phone;

class _Mark extends StatelessWidget {
  const new(this.shape, {super.key});

  final int shape;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return SizedBox.square(
      dimension: theme.size,
      child: ColoredBox(color: theme.color!),
    );
  }
}

Widget _page(Widget glyph, {String label = 'Mark'}) => PrismScaffold(
  title: const Text('Page'),
  toolbar: [
    PrismToolbarGroup(
      items: [PrismToolbarItem(label: label, icon: glyph, onPressed: () {})],
    ),
  ],
  body: const SizedBox.expand(),
);

Widget _plain({Widget? leading}) => PrismScaffold(
  title: const Text('Page'),
  leading: leading,
  body: const SizedBox.expand(),
);

Finder _flight(PrismToolbarFlightSlot slot) => find.byKey(ValueKey(slot));

Finder _flyingMarks(PrismToolbarFlightSlot slot) =>
    find.descendant(of: _flight(slot), matching: find.byType(_Mark));

Future<GlobalKey<NavigatorState>> _app(
  WidgetTester tester,
  Widget home, {
  PrismToolbarStyle? toolbar,
}) async {
  phone(tester);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(
      navigatorKey: navigator,
      builder: (context, child) => PrismTheme(
        data: PrismThemeData(toolbar: toolbar),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
  return navigator;
}

void _push(GlobalKey<NavigatorState> navigator, Widget page) => navigator
    .currentState!
    .push<void>(CupertinoPageRoute(builder: (_) => page));

typedef _Flight = ({int frames, Set<int> shapes, int most, double widest});

Future<_Flight> _fly(
  WidgetTester tester,
  PrismToolbarFlightSlot slot,
  void Function() start,
) async {
  start();
  await tester.pump();
  await tester.pump();
  var frames = 0;
  var most = 0;
  var widest = 0.0;
  final shapes = <int>{};
  for (var frame = 0; frame < 30; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    final marks = _flyingMarks(slot).evaluate().toList();
    if (marks.isEmpty) break;
    frames++;
    if (marks.length > most) most = marks.length;
    shapes.addAll([for (final mark in marks) (mark.widget as _Mark).shape]);
    final glass = find.descendant(
      of: _flight(slot),
      matching: find.byType(RawPrismSurface),
    );
    final width = tester.getSize(glass.first).width;
    if (width > widest) widest = width;
  }
  await tester.pumpAndSettle();
  return (frames: frames, shapes: shapes, most: most, widest: widest);
}

void main() {
  testWidgets('the same custom glyph type on a same-label item flies in '
      'place under the capsule icon theme', (tester) async {
    final navigator = await _app(tester, _page(const _Mark(1)));
    final resting = find.byType(_Mark);
    final rect = tester.getRect(resting);
    final color = IconTheme.of(tester.element(resting)).color;
    final glass = tester.getRect(find.byType(RawPrismSurface).last);

    _push(navigator, _page(const _Mark(1)));
    await tester.pump();
    await tester.pump();
    var frames = 0;
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final flying = _flyingMarks(PrismToolbarFlightSlot.trailing);
      if (flying.evaluate().isEmpty) break;
      frames++;
      expect(flying, findsOneWidget, reason: 'the same symbol at $frame');
      expect(tester.getRect(flying), rect);
      expect(IconTheme.of(tester.element(flying)).color, color);
      expect(
        tester.getRect(
          find.descendant(
            of: _flight(PrismToolbarFlightSlot.trailing),
            matching: find.byType(RawPrismSurface),
          ),
        ),
        glass,
      );
    }
    expect(frames, greaterThan(0), reason: 'the toolbar flies');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a glyph keyed by what it shows stays for the same key and '
      'swaps in a bulging capsule for another', (tester) async {
    Widget keyed(int shape) => _Mark(shape, key: ValueKey(shape));

    var navigator = await _app(tester, _page(keyed(1)));
    final same = await _fly(
      tester,
      PrismToolbarFlightSlot.trailing,
      () => _push(navigator, _page(keyed(1))),
    );
    expect(same.frames, greaterThan(0));
    expect(same.most, 1);

    navigator = await _app(tester, _page(keyed(1)));
    final rest = tester.getSize(find.byType(RawPrismSurface).last).width;
    final changed = await _fly(
      tester,
      PrismToolbarFlightSlot.trailing,
      () => _push(navigator, _page(keyed(2))),
    );
    expect(changed.frames, greaterThan(0));
    expect(changed.shapes, {1, 2});
    expect(changed.most, 2, reason: 'both glyphs cross inside the capsule');
    expect(changed.widest, greaterThan(rest + 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unkeyed glyph is a different symbol on an item with another '
      'label and switches in place on the same item', (tester) async {
    var navigator = await _app(tester, _page(const _Mark(1)));
    final other = await _fly(
      tester,
      PrismToolbarFlightSlot.trailing,
      () => _push(navigator, _page(const _Mark(1), label: 'Other')),
    );
    expect(other.frames, greaterThan(0));
    expect(other.most, 2);

    navigator = await _app(tester, _page(const _Mark(1)));
    final same = await _fly(
      tester,
      PrismToolbarFlightSlot.trailing,
      () => _push(navigator, _page(const _Mark(2))),
    );
    expect(same.frames, greaterThan(0));
    expect(same.shapes, {1, 2});
    expect(same.most, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a custom glyph widget as the theme back icon flies with '
      'the back button', (tester) async {
    final navigator = await _app(
      tester,
      _plain(),
      toolbar: const PrismToolbarStyle(backIcon: _Mark(3)),
    );
    _push(navigator, _plain());
    await tester.pumpAndSettle();
    final resting = tester.getCenter(find.byType(_Mark));

    final flight = await _fly(
      tester,
      PrismToolbarFlightSlot.leading,
      () => _push(navigator, _plain()),
    );
    expect(flight.frames, greaterThan(0));
    expect(flight.most, 1, reason: 'the chevron is the same symbol');
    expect(tester.getCenter(find.byType(_Mark).last), resting);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a close button flies its glyph', (tester) async {
    final navigator = await _app(
      tester,
      _plain(leading: const PrismBackButton(close: true)),
    );
    _push(navigator, _plain(leading: const PrismBackButton(close: true)));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(
        of: _flight(PrismToolbarFlightSlot.leading),
        matching: find.byIcon(CupertinoIcons.xmark),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
