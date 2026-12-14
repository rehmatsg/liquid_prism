import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/view.dart';

PrismToolbarGroup _action(String label, IconData symbol) => PrismToolbarGroup(
  items: [PrismToolbarItem(label: label, icon: Icon(symbol), onPressed: () {})],
);

Widget _page(List<PrismToolbarContent> toolbar) => PrismScaffold(
  title: const Text('Page'),
  toolbar: toolbar,
  body: const SizedBox.expand(),
);

final Finder _flight = find.byWidgetPredicate(
  (widget) =>
      widget is PrismGroup &&
      (widget.key == const ValueKey(PrismToolbarFlightSlot.trailing) ||
          widget.key == const ValueKey(PrismToolbarFlightSlot.rail)),
);

Finder _flightIcon(IconData symbol) =>
    find.descendant(of: _flight, matching: find.byIcon(symbol));

void _push(
  GlobalKey<NavigatorState> navigator,
  List<PrismToolbarContent> toolbar,
) {
  navigator.currentState!.push<void>(
    CupertinoPageRoute(builder: (_) => _page(toolbar)),
  );
}

void main() {
  testWidgets('a push splits from the existing capsule and pop rejoins it', (
    tester,
  ) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    final more = _action('More', CupertinoIcons.ellipsis);
    final add = _action('Add', CupertinoIcons.plus);

    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _page([more])),
    );
    await tester.pumpAndSettle();
    final anchor = tester.getCenter(find.byIcon(CupertinoIcons.ellipsis));
    _push(navigator, [add, more]);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final entering = _flightIcon(CupertinoIcons.plus);
    expect(entering, findsOneWidget);
    final early = tester.getCenter(entering);
    await tester.pump(const Duration(milliseconds: 120));
    final later = tester.getCenter(entering);
    expect(
      (early.dx - anchor.dx).abs(),
      lessThan((later.dx - anchor.dx).abs()),
    );
    await tester.pumpAndSettle();

    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final leaving = _flightIcon(CupertinoIcons.plus);
    final split = tester.getCenter(leaving);
    await tester.pump(const Duration(milliseconds: 150));
    expect(
      (tester.getCenter(leaving).dx - anchor.dx).abs(),
      lessThan((split.dx - anchor.dx).abs()),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.plus), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a prominent action materializes instead of splitting from or '
      'pairing with glass of another tint', (tester) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    final more = _action('More', CupertinoIcons.ellipsis);
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _page([more])),
    );
    await tester.pumpAndSettle();
    _push(navigator, [
      PrismToolbarItem(
        label: 'Done',
        icon: const Icon(CupertinoIcons.checkmark),
        prominent: true,
        onPressed: () {},
      ),
    ]);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final entering = _flightIcon(CupertinoIcons.checkmark);
    final early = tester.getCenter(entering);
    expect(_flightIcon(CupertinoIcons.ellipsis), findsOneWidget);
    expect(
      find.descendant(of: _flight, matching: find.byType(RawPrismSurface)),
      findsNWidgets(2),
    );
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getCenter(entering).dx, closeTo(early.dx, .1));
    await tester.pumpAndSettle();
  });

  testWidgets('one new action materializes at its own position without glass', (
    tester,
  ) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _page([])),
    );
    await tester.pumpAndSettle();
    _push(navigator, [_action('Add', CupertinoIcons.plus)]);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final entering = _flightIcon(CupertinoIcons.plus);
    final early = tester.getCenter(entering);
    final glass = find.descendant(
      of: _flight,
      matching: find.byType(RawPrismSurface),
    );
    expect(PrismPresence.of(tester.element(glass)), inExclusiveRange(0, 1));
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.getCenter(entering).dx, closeTo(early.dx, .1));
    expect(tester.getCenter(entering).dy, closeTo(early.dy, .1));
    await tester.pumpAndSettle();
  });

  testWidgets('two materializing actions keep separate glass and icon slots', (
    tester,
  ) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _page([])),
    );
    await tester.pumpAndSettle();
    _push(navigator, [
      _action('Add', CupertinoIcons.plus),
      _action('Star', CupertinoIcons.star),
    ]);
    final group = _flight;
    final glass = find.descendant(
      of: group,
      matching: find.byType(RawPrismSurface),
    );
    final add = _flightIcon(CupertinoIcons.plus);
    final star = _flightIcon(CupertinoIcons.star);

    Future<void> verifyFrames() async {
      await tester.pump();
      await tester.pump();
      Offset? addCenter;
      Offset? starCenter;
      for (final ms in [35, 55, 70]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(tester.widget<PrismGroup>(group).spacing, 0);
        expect(glass, findsNWidgets(2));
        expect(
          tester.getRect(glass.first).overlaps(tester.getRect(glass.last)),
          isFalse,
        );
        expect(add, findsOneWidget);
        expect(star, findsOneWidget);
        addCenter ??= tester.getCenter(add);
        starCenter ??= tester.getCenter(star);
        expect((tester.getCenter(add) - addCenter).distance, lessThan(.01));
        expect((tester.getCenter(star) - starCenter).distance, lessThan(.01));
      }
      await tester.pumpAndSettle();
    }

    await verifyFrames();
    navigator.currentState!.pop();
    await verifyFrames();
  });

  testWidgets(
    'same-count pages overlap the old and new symbols inside one glass',
    (tester) async {
      phone(tester);
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: navigator,
          home: _page([_action('More', CupertinoIcons.ellipsis)]),
        ),
      );
      await tester.pumpAndSettle();
      _push(navigator, [_action('Star', CupertinoIcons.star)]);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      final old = _flightIcon(CupertinoIcons.ellipsis);
      final next = _flightIcon(CupertinoIcons.star);
      expect(old, findsOneWidget);
      expect(next, findsOneWidget);
      expect(tester.getCenter(next), tester.getCenter(old));
      expect(
        find.descendant(of: _flight, matching: find.byType(RawPrismSurface)),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('canceling the back swipe returns the original toolbar', (
    tester,
  ) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: _page([_action('More', CupertinoIcons.ellipsis)]),
      ),
    );
    await tester.pumpAndSettle();
    _push(navigator, [_action('Add', CupertinoIcons.plus)]);
    await tester.pumpAndSettle();

    final swipe = await tester.startGesture(const Offset(2, 280));
    await swipe.moveBy(const Offset(40, 0));
    await tester.pump();
    await swipe.moveBy(const Offset(50, 0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(_flightIcon(CupertinoIcons.plus), findsOneWidget);
    await swipe.up();
    await tester.pumpAndSettle();

    expect(navigator.currentState!.canPop(), isTrue);
    expect(find.bySemanticsLabel('Add').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back anchors a new action on the Duo rail', (tester) async {
    phone(tester);
    window(tester, duo);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: _page([])),
    );
    _push(navigator, []);
    await tester.pumpAndSettle();
    final back = tester.getCenter(find.byType(PrismBackButton));
    _push(navigator, [_action('Add', CupertinoIcons.plus)]);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    final entering = _flightIcon(CupertinoIcons.plus);
    final early = tester.getCenter(entering);
    expect(early.dx, closeTo(back.dx, 1));
    expect(early.dy, closeTo(back.dy, 28));
    final glass = find.descendant(
      of: _flight,
      matching: find.byType(RawPrismSurface),
    );
    final restingBack = tester.getSize(glass.first).width;
    await tester.pump(const Duration(milliseconds: 150));
    final overshoot = tester.getCenter(entering);
    expect(overshoot.dy, greaterThan(early.dy));
    expect(tester.getSize(glass.first).width, greaterThan(restingBack));
    expect(overshoot.dx, closeTo(back.dx, 1));

    await tester.pumpAndSettle();
    final resting = tester.getCenter(find.byIcon(CupertinoIcons.plus));
    expect(overshoot.dy, greaterThan(resting.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a destination toolbar growing mid-flight stays trailing-aligned',
    (tester) async {
      phone(tester);
      final navigator = GlobalKey<NavigatorState>();
      final loaded = ValueNotifier<bool>(false);
      addTearDown(loaded.dispose);

      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: navigator,
          home: _page([
            PrismToolbarItem(
              label: 'More',
              icon: const Icon(CupertinoIcons.ellipsis),
              onPressed: () {},
            ),
          ]),
        ),
      );
      await tester.pumpAndSettle();
      final anchorX = tester.getCenter(find.byIcon(CupertinoIcons.ellipsis)).dx;

      navigator.currentState!.push<void>(
        CupertinoPageRoute(
          builder: (_) => ValueListenableBuilder<bool>(
            valueListenable: loaded,
            builder: (context, ready, _) => _page([
              if (ready)
                PrismToolbarItem(
                  label: 'Bookmark',
                  icon: const Icon(CupertinoIcons.bookmark),
                  onPressed: () {},
                ),
              PrismToolbarItem(
                label: 'More',
                icon: const Icon(CupertinoIcons.ellipsis),
                onPressed: () {},
              ),
            ]),
          ),
        ),
      );

      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      loaded.value = true;
      var checked = 0;
      var drift = 0.0;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        final flying = _flightIcon(CupertinoIcons.ellipsis);
        if (flying.evaluate().isEmpty) continue;
        checked++;
        final dx = (tester.getCenter(flying.last).dx - anchorX).abs();
        if (dx > drift) drift = dx;
      }
      expect(checked, greaterThan(0));
      expect(drift, lessThan(3));
      await tester.pumpAndSettle();

      expect(find.byIcon(CupertinoIcons.bookmark), findsOneWidget);
      expect(
        tester.getCenter(find.byIcon(CupertinoIcons.ellipsis)).dx,
        closeTo(anchorX, 1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('explicit PrismBackButton keeps rail flight on folded Duo', (
    tester,
  ) async {
    phone(tester);
    window(tester, duo);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: PrismScaffold(
          title: const Text('Root'),
          toolbar: [_action('More', CupertinoIcons.ellipsis)],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => PrismScaffold(
          leading: PrismBackButton(onPressed: () {}),
          title: const Text('Detail'),
          toolbar: [
            _action('Add', CupertinoIcons.plus),
            _action('More', CupertinoIcons.ellipsis),
          ],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.byKey(const ValueKey(PrismToolbarFlightSlot.rail)),
      findsOneWidget,
    );
    expect(_flightIcon(CupertinoIcons.plus), findsOneWidget);
    expect(_flightIcon(CupertinoIcons.ellipsis), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom leading on folded Duo still flies rail actions', (
    tester,
  ) async {
    phone(tester);
    window(tester, duo);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: PrismScaffold(
          leading: const SizedBox(width: 40, height: 40),
          title: const Text('Root'),
          toolbar: [_action('More', CupertinoIcons.ellipsis)],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => PrismScaffold(
          leading: const SizedBox(width: 40, height: 40),
          title: const Text('Detail'),
          toolbar: [_action('Add', CupertinoIcons.plus)],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.byKey(const ValueKey(PrismToolbarFlightSlot.rail)),
      findsOneWidget,
    );
    expect(_flightIcon(CupertinoIcons.plus), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom-placed rail actions fly on folded Duo', (tester) async {
    phone(tester);
    window(tester, duo);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: PrismScaffold(
          title: const Text('Root'),
          toolbar: [
            PrismToolbarItem(
              label: 'Filter',
              icon: const Icon(CupertinoIcons.slider_horizontal_3),
              placement: PrismToolbarPlacement.bottom,
              onPressed: () {},
            ),
          ],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => PrismScaffold(
          title: const Text('Detail'),
          toolbar: [
            PrismToolbarItem(
              label: 'Compose',
              icon: const Icon(CupertinoIcons.square_pencil),
              placement: PrismToolbarPlacement.bottom,
              onPressed: () {},
            ),
          ],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final bottomFlight = find.byKey(
      const ValueKey(PrismToolbarFlightSlot.railBottom),
    );
    expect(bottomFlight, findsOneWidget);
    expect(
      find.descendant(
        of: bottomFlight,
        matching: find.byIcon(CupertinoIcons.square_pencil),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
