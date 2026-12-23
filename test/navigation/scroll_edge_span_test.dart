import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';

import '../support/view.dart';

const _title = Key('title');

Finder _edge(PrismEdge edge) => find.byWidgetPredicate(
  (widget) => widget is PrismScrollEdge && widget.edge == edge,
);

void main() {
  for (final (name, size, padding, column) in [
    (
      'a right rail',
      const Size(466, 678),
      const FakeViewPadding(right: 84, bottom: 34),
      (0.0, 382.0),
    ),
    (
      'a left rail',
      const Size(466, 678),
      const FakeViewPadding(left: 84, bottom: 34),
      (84.0, 466.0),
    ),
    (
      'a portrait phone',
      const Size(402, 874),
      const FakeViewPadding(top: 62, bottom: 34),
      (0.0, 402.0),
    ),
    (
      'a landscape phone',
      const Size(874, 402),
      const FakeViewPadding(left: 62, right: 62, bottom: 21),
      (62.0, 812.0),
    ),
  ]) {
    for (final variant in PrismScrollEdgeVariant.values) {
      testWidgets(
        'with $name, ${variant.name} edges span the page and the bar keeps '
        'to the content column',
        (tester) async {
          window(tester, (size: size, padding: padding));
          final controller = ScrollController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            CupertinoApp(
              home: PrismScaffold(
                title: const Text('Library', key: _title),
                scrollEdgeStyle: PrismScrollEdgeStyle(variant: variant),
                scrollController: controller,
                bottomBar: const SizedBox(height: 48),
                slivers: const [
                  SliverToBoxAdapter(child: SizedBox(height: 3000)),
                ],
              ),
            ),
          );
          controller.jumpTo(100);
          await tester.pumpAndSettle();

          for (final edge in [
            PrismEdge.top,
            if (variant == PrismScrollEdgeVariant.soft) PrismEdge.bottom,
          ]) {
            final rect = tester.getRect(_edge(edge));
            expect(rect.left, 0, reason: '$name ${edge.name}');
            expect(rect.right, size.width, reason: '$name ${edge.name}');
          }
          final title = tester.getRect(find.byKey(_title));
          expect(title.left, greaterThanOrEqualTo(column.$1), reason: name);
          expect(title.right, lessThanOrEqualTo(column.$2), reason: name);
        },
        variant: iOS,
      );
    }
  }

  testWidgets('a docked sidebar keeps the top edge beside it', (tester) async {
    window(tester, const (
      size: Size(1024, 768),
      padding: FakeViewPadding(top: 24, bottom: 20),
    ));
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: const Text('Library'),
          scrollController: controller,
          tabBarPlacement: PrismTabBarPlacement.sidebar,
          tabBar: PrismTabBar(
            tabs: const [
              PrismTab(icon: Icon(CupertinoIcons.house), label: 'Home'),
              PrismTab(icon: Icon(CupertinoIcons.search), label: 'Search'),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
          slivers: const [SliverToBoxAdapter(child: SizedBox(height: 3000))],
        ),
      ),
    );
    controller.jumpTo(100);
    await tester.pumpAndSettle();
    final edge = tester.getRect(_edge(PrismEdge.top));
    expect(edge.left, NativeSidebar.width);
    expect(edge.right, 1024);
  }, variant: iOS);
}
