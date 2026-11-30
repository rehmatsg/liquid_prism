import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

void main() {
  Widget page(List<Widget> slivers) => CupertinoApp(
    home: PrismScaffold(title: const Text('Gaming'), slivers: slivers),
  );

  Widget carousel() => SizedBox(
    height: 100,
    child: ListView(
      key: const ValueKey('carousel'),
      scrollDirection: Axis.horizontal,
      children: [
        for (var index = 0; index < 12; index++)
          SizedBox(width: 150, child: Text('Card $index')),
      ],
    ),
  );

  void rail(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(466, 678)
      ..padding = const FakeViewPadding(right: 84, bottom: 34)
      ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
  }

  testWidgets('an edge-to-edge sliver spans under the rail and rests inside', (
    tester,
  ) async {
    rail(tester);
    await tester.pumpWidget(
      page([
        const SliverToBoxAdapter(
          child: SizedBox(key: ValueKey('before'), height: 40),
        ),
        PrismSliverEdgeToEdge.box(child: carousel()),
        const SliverToBoxAdapter(
          child: SizedBox(key: ValueKey('after'), height: 40),
        ),
      ]),
    );
    await tester.pumpAndSettle();
    final list = tester.getRect(find.byKey(const ValueKey('carousel')));
    expect(list.left, 0);
    expect(list.right, 466);
    for (final key in ['before', 'after']) {
      final inset = tester.getRect(find.byKey(ValueKey(key)));
      expect(inset.right, 466 - 84, reason: key);
    }
    expect(
      tester.getRect(find.byKey(const ValueKey('after'))).top,
      greaterThan(list.bottom - 1),
    );
    expect(tester.getRect(find.text('Card 0')).left, 0);
    final position = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const ValueKey('carousel')),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    expect(position.maxScrollExtent, 12 * 150 + 84 - 466);

    await tester.dragFrom(Offset(455, list.center.dy), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(100));
  });

  testWidgets('a plain horizontal list stays inside the rail inset', (
    tester,
  ) async {
    rail(tester);
    await tester.pumpWidget(page([SliverToBoxAdapter(child: carousel())]));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey('carousel'))).right, 382);
  });

  testWidgets('without side chrome the sliver changes nothing', (tester) async {
    await tester.pumpWidget(
      page([PrismSliverEdgeToEdge.box(child: carousel())]),
    );
    await tester.pumpAndSettle();
    final list = tester.getRect(find.byKey(const ValueKey('carousel')));
    expect(list.left, 0);
    expect(list.right, 800);
  });
}
