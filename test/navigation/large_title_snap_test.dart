import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _row = 52.0;
const _content = Key('content');
const _finger = Offset(201, 500);

void main() {
  void phone(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874)
      ..padding = const FakeViewPadding(top: 62, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
  }

  Widget page(
    ScrollController controller, {
    bool slivers = true,
    bool reverse = false,
    bool largeTitle = true,
    Widget? header,
    double contentHeight = 4000,
    bool reduceMotion = false,
  }) => CupertinoApp(
    debugShowCheckedModeBanner: false,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: PrismScaffold(
      title: const Text('Inbox'),
      largeTitle: largeTitle ? const Text('Inbox') : null,
      header: header,
      navigationBarStyle: const PrismNavigationBarStyle(revealExtent: _row),
      scrollController: slivers ? controller : null,
      slivers: slivers
          ? [
              SliverToBoxAdapter(
                child: SizedBox(key: _content, height: contentHeight),
              ),
            ]
          : null,
      body: slivers
          ? null
          : ListView(
              controller: controller,
              reverse: reverse,
              children: [SizedBox(key: _content, height: contentHeight)],
            ),
    ),
  );

  Future<void> release(
    WidgetTester tester,
    ScrollController controller,
    double dy,
  ) async {
    final before = controller.offset;
    final gesture = await tester.startGesture(_finger);
    await gesture.moveBy(Offset(0, dy.sign * kDragSlopDefault));
    await tester.pump(const Duration(milliseconds: 16));
    final slop = (controller.offset - before).abs();
    await gesture.moveBy(Offset(0, dy.sign * (dy.abs() - slop)));
    await tester.pump(const Duration(milliseconds: 300));
    expect((controller.offset - before).abs(), moreOrLessEquals(dy.abs()));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  for (final slivers in [true, false]) {
    final owner = slivers ? 'scaffold slivers' : 'a body list';
    testWidgets(
      'releasing past the middle of the large title row collapses it and '
      'short of it expands it, in $owner',
      (tester) async {
        phone(tester);
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(page(controller, slivers: slivers));

        await release(tester, controller, -30);
        expect(controller.offset, _row);

        controller.jumpTo(0);
        await release(tester, controller, -22);
        expect(controller.offset, 0);

        controller.jumpTo(_row);
        await tester.pump();
        await release(tester, controller, 22);
        expect(controller.offset, _row);

        await release(tester, controller, 30);
        expect(controller.offset, 0);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets('a reversed list snaps by its distance from the visual top', (
    tester,
  ) async {
    phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(page(controller, slivers: false, reverse: true));
    final top = controller.position.maxScrollExtent;
    controller.jumpTo(top);
    await tester.pump();

    await release(tester, controller, -30);
    expect(controller.offset, top - _row);

    await release(tester, controller, 30);
    expect(controller.offset, top);

    await release(tester, controller, -22);
    expect(controller.offset, top);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  Future<void> flingDown(WidgetTester tester) async {
    var time = Duration.zero;
    final gesture = await tester.startGesture(_finger);
    for (final dy in <double>[kDragSlopDefault, 1, 1, 1, 1, 1, 1]) {
      time += const Duration(milliseconds: 8);
      await gesture.moveBy(Offset(0, dy), timeStamp: time);
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
  }

  Future<List<double>> frames(
    WidgetTester tester,
    ScrollController controller,
  ) async {
    final offsets = <double>[];
    while (tester.binding.hasScheduledFrame) {
      await tester.pump(const Duration(milliseconds: 16));
      offsets.add(controller.offset);
    }
    return offsets;
  }

  for (final (from, settled) in [(100.0, _row), (85.0, 0.0)]) {
    testWidgets(
      'a fling toward the top that comes to rest in the row snaps to $settled '
      'only once it stops',
      (tester) async {
        phone(tester);
        Future<List<double>> fling({required bool reduceMotion}) async {
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(page(controller, reduceMotion: reduceMotion));
          controller.jumpTo(from);
          await tester.pump();
          await flingDown(tester);
          final offsets = await frames(tester, controller);
          await tester.pumpWidget(const SizedBox.shrink());
          return offsets;
        }

        final coasted = await fling(reduceMotion: true);
        expect(coasted.last, inExclusiveRange(0, _row));
        expect(coasted.length, greaterThan(30));

        final snapped = await fling(reduceMotion: false);
        expect(snapped.take(coasted.length), coasted);
        expect(snapped.length, greaterThan(coasted.length));
        expect(snapped.last, settled);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets(
    'a finger that stops a fling in the row holds it until released',
    (tester) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(page(controller));
      controller.jumpTo(100);
      await tester.pump();
      await flingDown(tester);
      while (controller.offset > _row - 10) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final gesture = await tester.startGesture(_finger);
      final held = controller.offset;
      await tester.pump(const Duration(seconds: 1));
      expect(controller.offset, held);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(controller.offset, held * 2 < _row ? 0 : _row);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'no snap without a large title, for a header, without room to collapse, '
    'under Reduce Motion or after a programmatic scroll',
    (tester) async {
      phone(tester);
      for (final (name, app) in <(String, Widget Function(ScrollController))>[
        ('no large title', (c) => page(c, largeTitle: false)),
        (
          'a custom header',
          (c) =>
              page(c, largeTitle: false, header: const SizedBox(height: _row)),
        ),
        ('reduced motion', (c) => page(c, reduceMotion: true)),
        ('short content', (c) => page(c, contentHeight: 720)),
      ]) {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(app(controller));
        if (name == 'short content') {
          expect(
            controller.position.maxScrollExtent,
            inExclusiveRange(30, _row),
          );
        }
        await release(tester, controller, -30);
        expect(controller.offset, moreOrLessEquals(30), reason: name);
        await tester.pumpWidget(const SizedBox.shrink());
      }

      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(page(controller));
      controller.jumpTo(30);
      await tester.pumpAndSettle();
      expect(controller.offset, 30);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('a nested scroll view the title does not follow never snaps', (
    tester,
  ) async {
    phone(tester);
    final outer = ScrollController();
    final inner = ScrollController();
    addTearDown(outer.dispose);
    addTearDown(inner.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: const Text('Inbox'),
          largeTitle: const Text('Inbox'),
          navigationBarStyle: const PrismNavigationBarStyle(revealExtent: _row),
          scrollController: outer,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 600,
                child: ListView(
                  controller: inner,
                  children: const [SizedBox(height: 2000)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await release(tester, inner, -30);
    expect(inner.offset, moreOrLessEquals(30));
    expect(outer.offset, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
