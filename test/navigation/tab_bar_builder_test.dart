import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _wrapperKey = ValueKey<String>('wrapper');

PrismTab _tab(String label) =>
    PrismTab(label: label, icon: const SizedBox(width: 25, height: 25));

Widget _page({
  required Size size,
  PrismTabBarPlacement placement = PrismTabBarPlacement.automatic,
  ValueChanged<int>? onSelected,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(size: size),
    child: PrismTheme(
      child: PrismScaffold(
        tabBarPlacement: placement,
        tabBar: PrismTabBar(
          tabs: [_tab('Home'), _tab('Library')],
          selectedIndex: 0,
          onSelected: onSelected,
        ),
        tabBarBuilder: (context, tabBar) =>
            KeyedSubtree(key: _wrapperKey, child: tabBar),
        body: const SizedBox.expand(),
      ),
    ),
  ),
);

void main() {
  testWidgets('tabBarBuilder wraps the bar the scaffold draws', (tester) async {
    int? selected;
    await tester.pumpWidget(
      _page(
        size: const Size(402, 874),
        onSelected: (index) => selected = index,
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(_wrapperKey),
        matching: find.byType(PrismTabBar),
      ),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Library'));
    await tester.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets('the sidebar lists the tabs of a bar that has a builder', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _page(
        size: const Size(1200, 800),
        placement: PrismTabBarPlacement.sidebar,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Library'), findsOneWidget);
  });
}
