import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

void phone(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(402, 874)
    ..padding = const FakeViewPadding(top: 62, bottom: 34)
    ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
  addTearDown(tester.view.reset);
}

Widget chat({
  required bool reverse,
  required ScrollController controller,
  int count = 60,
  bool large = false,
  PrismNavigationBarStyle? style,
  Future<void> Function()? onRefresh,
  ScrollPhysics? physics,
}) => CupertinoApp(
  home: PrismScaffold(
    title: const Text('Inline'),
    largeTitle: large ? const Text('Large') : null,
    navigationBarStyle: style,
    scrollController: controller,
    onRefresh: onRefresh,
    bottomBar: const SizedBox(height: 50, child: Text('Composer')),
    body: ListView.builder(
      controller: controller,
      reverse: reverse,
      physics: physics,
      itemCount: count,
      itemBuilder: (context, i) => SizedBox(height: 44, child: Text('Row $i')),
    ),
  ),
);

double edge(WidgetTester tester, PrismEdge side) => tester
    .widgetList<PrismScrollEdge>(find.byType(PrismScrollEdge))
    .singleWhere((e) => e.edge == side)
    .progress;

List<PrismEdge> fadeEdges(WidgetTester tester) => [
  for (final strip
      in tester.widget<PrismEdgeBlur>(find.byType(PrismEdgeBlur)).edges)
    strip.edge,
];

Future<void> finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

void main() {
  for (final reverse in [false, true]) {
    final name = reverse ? 'reversed' : 'forward';

    testWidgets('$name scaffold edges follow the visual top and bottom', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(chat(reverse: reverse, controller: controller));
      await tester.pumpAndSettle();
      final max = controller.position.maxScrollExtent;
      expect(max, greaterThan(1000));
      void edges(double top, double bottom, String when) {
        expect(edge(tester, PrismEdge.top), top, reason: '$when: top');
        expect(edge(tester, PrismEdge.bottom), bottom, reason: '$when: bottom');
      }

      edges(reverse ? 1 : 0, reverse ? 0 : 1, 'at rest');
      controller.jumpTo(8);
      await tester.pumpAndSettle();
      edges(reverse ? 1 : .5, reverse ? .5 : 1, '8 points from rest');
      controller.jumpTo(max - 4);
      await tester.pumpAndSettle();
      edges(reverse ? .25 : 1, reverse ? 1 : .25, '4 points from the end');
      controller.jumpTo(max);
      await tester.pumpAndSettle();
      edges(reverse ? 0 : 1, reverse ? 1 : 0, 'at the end');
    });

    testWidgets('$name short content shows neither scaffold edge', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        chat(reverse: reverse, controller: controller, count: 3),
      );
      await tester.pumpAndSettle();
      expect(controller.position.maxScrollExtent, 0);
      expect(edge(tester, PrismEdge.top), 0);
      expect(edge(tester, PrismEdge.bottom), 0);
    });

    testWidgets('$name scroll fade follows the visual edges', (tester) async {
      for (final count in [50, 3]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          CupertinoApp(
            home: PrismScrollEdge.fade(
              style: const PrismScrollEdgeStyle(
                fadeColor: Color(0xFF000000),
                sigma: 0,
              ),
              child: ListView.builder(
                controller: controller,
                reverse: reverse,
                itemCount: count,
                itemBuilder: (context, index) =>
                    SizedBox(height: 40, child: Text('Row $index')),
              ),
            ),
          ),
        );
        await tester.pump();
        if (count == 3) {
          expect(fadeEdges(tester), isEmpty, reason: 'short content');
          continue;
        }
        expect(fadeEdges(tester), [
          if (reverse) PrismEdge.top else PrismEdge.bottom,
        ]);
        controller.jumpTo(200);
        await tester.pumpAndSettle();
        expect(fadeEdges(tester), [PrismEdge.top, PrismEdge.bottom]);
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(fadeEdges(tester), [
          if (reverse) PrismEdge.bottom else PrismEdge.top,
        ]);
      }
    });

    testWidgets('$name large title collapses away from the visual top', (
      tester,
    ) async {
      phone(tester);
      final semantics = tester.ensureSemantics();
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        chat(reverse: reverse, controller: controller, large: true),
      );
      await tester.pumpAndSettle();
      final max = controller.position.maxScrollExtent;
      void collapsed(bool value, String when) {
        expect(
          find.semantics.byLabel('Inline'),
          value ? findsOneWidget : findsNothing,
          reason: when,
        );
        expect(
          find.semantics.byLabel('Large'),
          value ? findsNothing : findsOneWidget,
          reason: when,
        );
      }

      collapsed(reverse, 'at rest');
      controller.jumpTo(reverse ? 0 : max);
      await tester.pumpAndSettle();
      collapsed(true, 'away from the visual top');
      controller.jumpTo(reverse ? max : 0);
      await tester.pumpAndSettle();
      collapsed(false, 'at the visual top');
      expect(tester.getTopLeft(find.text('Large')).dy, closeTo(119.67, .01));
      controller.jumpTo(reverse ? max - 20 : 20);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Large')).dy,
        closeTo(99.67, .01),
        reason: 'the large title scrolls with the content',
      );
      semantics.dispose();
    });

    testWidgets('$name large title follows a pull past the visual top', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        chat(reverse: reverse, controller: controller, large: true),
      );
      await tester.pumpAndSettle();
      final top = reverse ? controller.position.maxScrollExtent : 0.0;
      controller.jumpTo(top);
      await tester.pumpAndSettle();
      final rest = tester.getTopLeft(find.text('Large')).dy;
      final gesture = await tester.startGesture(const Offset(200, 400));
      await gesture.moveBy(const Offset(0, 30));
      await gesture.moveBy(const Offset(0, 120));
      await tester.pump();
      final pulled = (controller.position.pixels - top).abs();
      expect(pulled, greaterThan(20));
      expect(
        tester.getTopLeft(find.text('Large')).dy,
        moreOrLessEquals(rest + pulled, epsilon: .5),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Large')).dy, rest);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('$name hide on scroll moves the bar one for one', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        chat(
          reverse: reverse,
          controller: controller,
          style: const PrismNavigationBarStyle(
            minimizationBehavior: PrismMinimizationBehavior.onScrollDown,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final max = controller.position.maxScrollExtent;
      final top = tester.getTopLeft(find.text('Inline')).dy;
      double moved() => top - tester.getTopLeft(find.text('Inline')).dy;
      expect(moved(), 0, reason: 'shown at rest');
      controller.jumpTo(reverse ? max : 0);
      await tester.pumpAndSettle();
      expect(moved(), 0, reason: 'shown at the visual top');
      for (final advance in [10.0, 40.0, 25.0]) {
        controller.jumpTo(reverse ? max - advance : advance);
        await tester.pumpAndSettle();
        expect(moved(), closeTo(advance, .01), reason: 'advanced $advance');
      }
      controller.jumpTo(reverse ? max - 25 : 25);
      await tester.pumpAndSettle();
      final row = find.text(reverse ? 'Row 50' : 'Row 3');
      final rowTop = tester.getTopLeft(row).dy;
      final gesture = await tester.startGesture(const Offset(200, 500));
      await gesture.moveBy(const Offset(0, -20));
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump();
      final travelled = rowTop - tester.getTopLeft(row).dy;
      expect(travelled, greaterThan(5));
      expect(
        moved(),
        closeTo(25 + travelled, .01),
        reason: 'a finger moving up hides the bar as far as the content moves',
      );
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      testWidgets('$name pull to refresh starts at the visual top, '
          '${platform.name}', (tester) async {
        phone(tester);
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        var refreshed = 0;
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          chat(
            reverse: reverse,
            controller: controller,
            onRefresh: () async => refreshed++,
          ),
        );
        await tester.pumpAndSettle();
        final max = controller.position.maxScrollExtent;
        controller.jumpTo(reverse ? 300 : max - 300);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await finish(tester);
        expect(refreshed, 0, reason: 'a pull that only reaches the top');

        controller.jumpTo(reverse ? max : 0);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, 60));
        await finish(tester);
        expect(refreshed, 0, reason: 'short of the trigger');
        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await finish(tester);
        expect(refreshed, 1, reason: 'past the trigger at the visual top');

        controller.jumpTo(reverse ? 0 : max);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await finish(tester);
        expect(refreshed, 1, reason: 'a push past the visual bottom');
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('$name short content refreshes from a pull down', (
      tester,
    ) async {
      phone(tester);
      var refreshed = 0;
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        chat(
          reverse: reverse,
          controller: controller,
          count: 3,
          physics: const AlwaysScrollableScrollPhysics(),
          onRefresh: () async => refreshed++,
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await finish(tester);
      expect(refreshed, 1);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('$name status bar tap scrolls to the visual top', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController(initialScrollOffset: 500);
      addTearDown(controller.dispose);
      await tester.pumpWidget(chat(reverse: reverse, controller: controller));
      await tester.pumpAndSettle();
      tester.simulateStatusBarTap();
      await tester.pumpAndSettle();
      expect(
        controller.offset,
        reverse ? controller.position.maxScrollExtent : 0,
      );
      expect(edge(tester, PrismEdge.top), 0);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('$name list settles when its estimated end shrinks', (
      tester,
    ) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Inline'),
            largeTitle: const Text('Large'),
            scrollController: controller,
            body: ListView.builder(
              controller: controller,
              reverse: reverse,
              itemCount: 200,
              itemBuilder: (context, i) =>
                  SizedBox(height: i < 20 ? 200 : 44, child: Text('Row $i')),
            ),
          ),
        ),
      );
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(controller.offset, controller.position.maxScrollExtent);
    });
  }

  testWidgets('a status bar tap reaches content before offset zero', (
    tester,
  ) async {
    phone(tester);
    const center = ValueKey('center');
    final controller = ScrollController(initialScrollOffset: 300);
    addTearDown(controller.dispose);
    Widget rows(String prefix, {Key? key}) => SliverList.builder(
      key: key,
      itemCount: 40,
      itemBuilder: (context, i) =>
          SizedBox(height: 44, child: Text('$prefix $i')),
    );
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: const Text('Inline'),
          scrollController: controller,
          body: CustomScrollView(
            controller: controller,
            center: center,
            slivers: [
              rows('Before'),
              rows('After', key: center),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    tester.simulateStatusBarTap();
    await tester.pumpAndSettle();
    expect(controller.position.minScrollExtent, lessThan(0));
    expect(controller.offset, controller.position.minScrollExtent);
    expect(edge(tester, PrismEdge.top), 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('flipping reverse at runtime flips the edges', (tester) async {
    phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(chat(reverse: false, controller: controller));
    await tester.pumpAndSettle();
    expect(edge(tester, PrismEdge.top), 0);
    expect(edge(tester, PrismEdge.bottom), 1);
    await tester.pumpWidget(chat(reverse: true, controller: controller));
    await tester.pumpAndSettle();
    expect(edge(tester, PrismEdge.top), 1);
    expect(edge(tester, PrismEdge.bottom), 0);
    await tester.pumpWidget(chat(reverse: false, controller: controller));
    await tester.pumpAndSettle();
    expect(edge(tester, PrismEdge.top), 0);
    expect(edge(tester, PrismEdge.bottom), 1);
  });

  testWidgets('a right-to-left horizontal fade follows the physical edges', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PrismScrollEdge.fade(
            axis: Axis.horizontal,
            style: const PrismScrollEdgeStyle(sigma: 0),
            child: ListView.builder(
              controller: controller,
              scrollDirection: Axis.horizontal,
              itemCount: 50,
              itemBuilder: (context, index) =>
                  SizedBox(width: 40, child: Text('$index')),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(fadeEdges(tester), [
      PrismEdge.left,
    ], reason: 'more items to the left');
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(fadeEdges(tester), [PrismEdge.right]);
  });

  testWidgets('a sliver app bar in a reversed view follows its own shrink', (
    tester,
  ) async {
    phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: CustomScrollView(
          controller: controller,
          reverse: true,
          slivers: [
            const PrismSliverAppBar(
              title: Text('Inline'),
              largeTitle: Text('Large'),
            ),
            SliverList.builder(
              itemCount: 100,
              itemBuilder: (context, i) =>
                  SizedBox(height: 60, child: Text('Row $i')),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    double strength() =>
        tester.widget<PrismScrollEdge>(find.byType(PrismScrollEdge)).progress;
    expect(strength(), 0);
    controller.jumpTo(300);
    await tester.pumpAndSettle();
    expect(strength(), 1);
  });
}
