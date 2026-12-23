import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/view.dart';
import 'toolbar_flight_harness.dart';

PrismToolbarGroup _action(String label, IconData symbol) =>
    toolbarGroup([(label, symbol)]);

final Finder _flight = find.byWidgetPredicate(
  (widget) =>
      widget is PrismGroup &&
      (widget.key == const ValueKey(PrismToolbarFlightSlot.trailing) ||
          widget.key == const ValueKey(PrismToolbarFlightSlot.rail)),
);

Finder _flightIcon(IconData symbol) =>
    find.descendant(of: _flight, matching: find.byIcon(symbol));

void main() {
  testWidgets('a push splits from the existing capsule and pop rejoins it', (
    tester,
  ) async {
    final more = _action('More', CupertinoIcons.ellipsis);
    final add = _action('Add', CupertinoIcons.plus);

    final navigator = await openApp(tester, toolbarPage([more]));
    final anchor = tester.getCenter(find.byIcon(CupertinoIcons.ellipsis));
    pushPage(navigator, toolbarPage([add, more]));
    await startFlight(tester);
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
    await startFlight(tester);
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

  group('a prominent action', () {
    final glass = find.descendant(
      of: _flight,
      matching: find.byType(RawPrismSurface),
    );
    double tint(WidgetTester tester) =>
        tester.widget<RawPrismSurface>(glass).glass?.tintColor?.a ?? 0;
    PrismToolbarItem prominent(IconData symbol) => PrismToolbarItem(
      label: 'Done',
      icon: Icon(symbol),
      prominent: true,
      onPressed: () {},
    );
    Future<List<double>> tints(WidgetTester tester) async {
      await startFlight(tester);
      final seen = <double>[];
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 35));
        expect(glass, findsOneWidget);
        seen.add(tint(tester));
      }
      await tester.pumpAndSettle();
      return seen;
    }

    testWidgets('fades its tint in and out inside one morphing glass', (
      tester,
    ) async {
      final navigator = await openApp(
        tester,
        toolbarPage([_action('More', CupertinoIcons.ellipsis)]),
      );
      pushPage(navigator, toolbarPage([prominent(CupertinoIcons.checkmark)]));
      final rising = await tints(tester);
      expect(rising, orderedEquals(rising.toList()..sort()));
      expect(rising.first, lessThan(.5));
      expect(rising.last, greaterThan(.9));

      navigator.currentState!.pop();
      final falling = await tints(tester);
      expect(
        falling,
        orderedEquals(falling.toList()..sort((a, b) => b.compareTo(a))),
      );
      expect(falling.first, greaterThan(.5));
      expect(falling.last, lessThan(.1));
    });

    testWidgets('cross-fades a symbol it shares with a regular one', (
      tester,
    ) async {
      final navigator = await openApp(
        tester,
        toolbarPage([prominent(CupertinoIcons.checkmark)]),
      );
      pushPage(
        navigator,
        toolbarPage([_action('Done', CupertinoIcons.checkmark)]),
      );
      await startFlight(tester);
      await tester.pump(const Duration(milliseconds: 130));
      expect(glass, findsOneWidget);
      final marks = _flightIcon(CupertinoIcons.checkmark);
      expect(marks, findsNWidgets(2));
      expect(tester.getCenter(marks.first), tester.getCenter(marks.last));
      await tester.pumpAndSettle();
    });

    testWidgets('turns into the action that takes its place, not the one of '
        'its tint', (tester) async {
      final navigator = await openApp(
        tester,
        toolbarPage([
          _action('Add', CupertinoIcons.plus),
          prominent(CupertinoIcons.checkmark),
        ]),
      );
      final place = tester.getCenter(find.byIcon(CupertinoIcons.checkmark));
      pushPage(
        navigator,
        toolbarPage([_action('More', CupertinoIcons.ellipsis)]),
      );
      await startFlight(tester);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 35));
        expect(
          tester.getCenter(_flightIcon(CupertinoIcons.ellipsis)).dx,
          closeTo(place.dx, .5),
        );
      }
      expect(
        tester.getCenter(_flightIcon(CupertinoIcons.plus)).dx,
        greaterThan(place.dx - 50),
      );
      await tester.pumpAndSettle();
    });

    for (final leaves in [true, false]) {
      testWidgets('merges with the regular action it '
          '${leaves ? 'leaves beside' : 'takes in'}', (tester) async {
        final more = _action('More', CupertinoIcons.ellipsis);
        final done = prominent(CupertinoIcons.checkmark);
        final navigator = await openApp(
          tester,
          toolbarPage(leaves ? [done, more] : [more, done]),
        );
        pushPage(navigator, toolbarPage([if (leaves) more else done]));
        final leaving = _flightIcon(
          leaves ? CupertinoIcons.checkmark : CupertinoIcons.ellipsis,
        );
        final staying = _flightIcon(
          leaves ? CupertinoIcons.ellipsis : CupertinoIcons.checkmark,
        );
        await startFlight(tester);
        double gap() =>
            (tester.getCenter(leaving).dx - tester.getCenter(staying).dx).abs();
        await tester.pump(const Duration(milliseconds: 35));
        final apart = gap();
        await tester.pump(const Duration(milliseconds: 200));
        expect(gap(), lessThan(apart / 2));
        await tester.pumpAndSettle();
        expect(leaving, findsNothing);
      });
    }
  });

  testWidgets('one new action materializes at its own position without glass', (
    tester,
  ) async {
    final navigator = await openApp(tester, toolbarPage([]));
    pushPage(navigator, toolbarPage([_action('Add', CupertinoIcons.plus)]));
    await startFlight(tester);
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
    final navigator = await openApp(tester, toolbarPage([]));
    pushPage(
      navigator,
      toolbarPage([
        _action('Add', CupertinoIcons.plus),
        _action('Star', CupertinoIcons.star),
      ]),
    );
    final group = _flight;
    final glass = find.descendant(
      of: group,
      matching: find.byType(RawPrismSurface),
    );
    final add = _flightIcon(CupertinoIcons.plus);
    final star = _flightIcon(CupertinoIcons.star);

    Future<void> verifyFrames() async {
      await startFlight(tester);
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
      final navigator = await openApp(
        tester,
        toolbarPage([_action('More', CupertinoIcons.ellipsis)]),
      );
      pushPage(navigator, toolbarPage([_action('Star', CupertinoIcons.star)]));
      await startFlight(tester);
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
    final navigator = await openApp(
      tester,
      toolbarPage([_action('More', CupertinoIcons.ellipsis)]),
    );
    pushPage(navigator, toolbarPage([_action('Add', CupertinoIcons.plus)]));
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
    final navigator = await openApp(tester, toolbarPage([]), device: duo);
    pushPage(navigator, toolbarPage([]));
    await tester.pumpAndSettle();
    final back = tester.getCenter(find.byType(PrismBackButton));
    pushPage(navigator, toolbarPage([_action('Add', CupertinoIcons.plus)]));
    await startFlight(tester);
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
      final loaded = ValueNotifier<bool>(false);
      addTearDown(loaded.dispose);

      final navigator = await openApp(
        tester,
        toolbarPage([
          PrismToolbarItem(
            label: 'More',
            icon: const Icon(CupertinoIcons.ellipsis),
            onPressed: () {},
          ),
        ]),
      );
      final anchorX = tester.getCenter(find.byIcon(CupertinoIcons.ellipsis)).dx;

      pushPage(
        navigator,
        ValueListenableBuilder<bool>(
          valueListenable: loaded,
          builder: (context, ready, _) => toolbarPage([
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
      );

      await startFlight(tester);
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
    final navigator = await openApp(
      tester,
      PrismScaffold(
        title: const Text('Root'),
        toolbar: [_action('More', CupertinoIcons.ellipsis)],
        body: const SizedBox.expand(),
      ),
      device: duo,
    );

    pushPage(
      navigator,
      PrismScaffold(
        leading: PrismBackButton(onPressed: () {}),
        title: const Text('Detail'),
        toolbar: [
          _action('Add', CupertinoIcons.plus),
          _action('More', CupertinoIcons.ellipsis),
        ],
        body: const SizedBox.expand(),
      ),
    );
    await startFlight(tester);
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
    final navigator = await openApp(
      tester,
      PrismScaffold(
        leading: const SizedBox(width: 40, height: 40),
        title: const Text('Root'),
        toolbar: [_action('More', CupertinoIcons.ellipsis)],
        body: const SizedBox.expand(),
      ),
      device: duo,
    );

    pushPage(
      navigator,
      PrismScaffold(
        leading: const SizedBox(width: 40, height: 40),
        title: const Text('Detail'),
        toolbar: [_action('Add', CupertinoIcons.plus)],
        body: const SizedBox.expand(),
      ),
    );
    await startFlight(tester);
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
    final navigator = await openApp(
      tester,
      PrismScaffold(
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
      device: duo,
    );

    pushPage(
      navigator,
      PrismScaffold(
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
    );
    await startFlight(tester);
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
