import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/view.dart';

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

class _StatefulBell extends StatefulWidget {
  const new({required this.on, this.onMount, this.onUpdate});

  final bool on;
  final VoidCallback? onMount;
  final VoidCallback? onUpdate;

  @override
  State<_StatefulBell> createState() => _StatefulBellState();
}

class _StatefulBellState extends State<_StatefulBell> {
  int toggles = 0;

  @override
  void initState() {
    super.initState();
    widget.onMount?.call();
  }

  @override
  void didUpdateWidget(_StatefulBell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.on != widget.on) {
      toggles++;
      widget.onUpdate?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return SizedBox.square(
      dimension: theme.size,
      child: ColoredBox(color: theme.color!),
    );
  }
}

Widget _page(Widget glyph, {String label = 'Mark', Object? glyphId}) =>
    PrismScaffold(
      title: const Text('Page'),
      toolbar: [
        PrismToolbarGroup(
          items: [
            PrismToolbarItem(
              label: label,
              icon: glyph,
              glyphId: glyphId,
              onPressed: () {},
            ),
          ],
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

  testWidgets(
    'a stateful custom glyph with glyphId keeps state on toggle and swaps '
    'cleanly across a flight between different states',
    (tester) async {
      var mounts = 0;
      var updates = 0;
      var on = false;
      late StateSetter setPageState;

      final navigator = await _app(
        tester,
        StatefulBuilder(
          builder: (context, setState) {
            setPageState = setState;
            return PrismScaffold(
              title: const Text('Page'),
              toolbar: [
                PrismToolbarGroup(
                  items: [
                    PrismToolbarItem(
                      label: 'Alerts',
                      icon: _StatefulBell(
                        on: on,
                        onMount: () => mounts++,
                        onUpdate: () => updates++,
                      ),
                      glyphId: ('alerts', on),
                      onPressed: () => setState(() => on = !on),
                    ),
                  ],
                ),
              ],
              body: const SizedBox.expand(),
            );
          },
        ),
      );

      expect(mounts, 1);
      expect(updates, 0);

      setPageState(() => on = true);
      await tester.pumpAndSettle();
      expect(mounts, 1, reason: 'toggling must not remount the stateful glyph');
      expect(updates, 1);
      expect(
        tester.state<_StatefulBellState>(find.byType(_StatefulBell)).toggles,
        1,
      );

      final rest = tester.getSize(find.byType(RawPrismSurface).last).width;
      _push(
        navigator,
        _page(
          const _StatefulBell(on: false),
          label: 'Alerts',
          glyphId: ('alerts', false),
        ),
      );
      await tester.pump();
      await tester.pump();
      var frames = 0;
      var most = 0;
      var widest = 0.0;
      final states = <bool>{};
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final bells = find
            .descendant(
              of: _flight(PrismToolbarFlightSlot.trailing),
              matching: find.byType(_StatefulBell),
            )
            .evaluate()
            .toList();
        if (bells.isEmpty) break;
        frames++;
        if (bells.length > most) most = bells.length;
        states.addAll([for (final b in bells) (b.widget as _StatefulBell).on]);
        final glass = find.descendant(
          of: _flight(PrismToolbarFlightSlot.trailing),
          matching: find.byType(RawPrismSurface),
        );
        final width = tester.getSize(glass.first).width;
        if (width > widest) widest = width;
      }
      await tester.pumpAndSettle();
      expect(frames, greaterThan(0));
      expect(states, {true, false});
      expect(most, 2, reason: 'different glyphIds swap cleanly in flight');
      expect(widest, greaterThan(rest + 1));

      _push(
        navigator,
        _page(
          const _StatefulBell(on: false),
          label: 'Alerts',
          glyphId: ('alerts', false),
        ),
      );
      await tester.pump();
      await tester.pump();
      var sameMost = 0;
      var sameFrames = 0;
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final bells = find
            .descendant(
              of: _flight(PrismToolbarFlightSlot.trailing),
              matching: find.byType(_StatefulBell),
            )
            .evaluate()
            .toList();
        if (bells.isEmpty) break;
        sameFrames++;
        if (bells.length > sameMost) sameMost = bells.length;
      }
      await tester.pumpAndSettle();
      expect(sameFrames, greaterThan(0));
      expect(sameMost, 1, reason: 'matching glyphIds stay in place');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('menu items and back buttons honor glyphId in route flights', (
    tester,
  ) async {
    Widget menuPage(int shape) => PrismScaffold(
      title: const Text('Page'),
      leading: PrismBackButton(icon: _Mark(shape), glyphId: ('back', shape)),
      toolbar: [
        PrismToolbarGroup(
          items: [
            PrismToolbarItem.menu(
              label: 'Sort',
              icon: _Mark(shape),
              glyphId: ('sort', shape),
              menu: const PrismMenu(
                children: [PrismMenuAction<String>(title: 'Name')],
              ),
            ),
          ],
        ),
      ],
      body: const SizedBox.expand(),
    );

    final navigator = await _app(tester, menuPage(1));
    final trailing = await _fly(
      tester,
      PrismToolbarFlightSlot.trailing,
      () => _push(navigator, menuPage(2)),
    );
    expect(trailing.frames, greaterThan(0));
    expect(trailing.shapes, {1, 2});
    expect(trailing.most, 2);

    final leading = await _fly(
      tester,
      PrismToolbarFlightSlot.leading,
      () => _push(navigator, menuPage(3)),
    );
    expect(leading.frames, greaterThan(0));
    expect(leading.shapes, {2, 3});
    expect(leading.most, 2);
    expect(tester.takeException(), isNull);
  });
}
