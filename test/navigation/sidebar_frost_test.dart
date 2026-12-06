import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

const _tabs = [
  PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
  PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
];

final Finder _sidebar = find.byType(PrismSidebar);

Future<({int Function() bodyTaps, int? Function() selected})> _pump(
  WidgetTester tester,
  TextDirection direction,
) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(1024, 768)
    ..padding = const FakeViewPadding(top: 24)
    ..viewPadding = const FakeViewPadding(top: 24);
  addTearDown(tester.view.reset);
  var bodyTaps = 0;
  int? selected;
  await tester.pumpWidget(
    CupertinoApp(
      builder: (context, child) =>
          Directionality(textDirection: direction, child: child!),
      home: PrismScaffold(
        tabBarPlacement: PrismTabBarPlacement.sidebar,
        tabBar: PrismTabBar(
          selectedIndex: 0,
          onSelected: (index) => selected = index,
          tabs: _tabs,
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => bodyTaps++,
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  return (bodyTaps: () => bodyTaps, selected: () => selected);
}

Element _frost(WidgetTester tester) => find
    .descendant(of: _sidebar, matching: find.byType(BackdropFilter))
    .evaluate()
    .singleWhere(
      (filter) => find
          .ancestor(
            of: find.byWidget(filter.widget),
            matching: find.byType(RawPrismSurface),
          )
          .evaluate()
          .isEmpty,
    );

Rect _row(WidgetTester tester, String label) => tester.getRect(
  find
      .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
      .first,
);

void main() {
  const rest = {
    TextDirection.ltr: (
      sidebar: Rect.fromLTWH(0, 0, 280, 768),
      toggle: Rect.fromLTWH(212, 24, 48, 48),
      rowLeft: 20.0,
    ),
    TextDirection.rtl: (
      sidebar: Rect.fromLTWH(744, 0, 280, 768),
      toggle: Rect.fromLTWH(764, 24, 48, 48),
      rowLeft: 764.0,
    ),
  };

  for (final direction in TextDirection.values) {
    for (final sliding in [false, true]) {
      testWidgets('${direction.name} ${sliding ? 'mid-slide' : 'at rest'}: '
          'glass sits beside the frost, not inside it', (tester) async {
        await _pump(tester, direction);
        if (sliding) {
          await tester.tap(find.bySemanticsLabel('Hide sidebar'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 80));
        }
        final expected = rest[direction]!;
        final sidebar = tester.getRect(_sidebar);
        final shift = Offset(sidebar.left - expected.sidebar.left, 0);
        if (sliding) {
          expect(shift.dx, isNot(0));
        }
        expect(sidebar, expected.sidebar.shift(shift));

        final frost = _frost(tester);
        expect(tester.getRect(find.byWidget(frost.widget)), sidebar);
        expect(
          tester.getRect(
            find
                .ancestor(
                  of: find.byWidget(frost.widget),
                  matching: find.byType(ClipRect),
                )
                .first,
          ),
          sidebar,
        );
        final glass = find.descendant(
          of: _sidebar,
          matching: find.byType(RawPrismSurface),
        );
        expect(glass, findsOneWidget);
        expect(
          find.descendant(of: find.byWidget(frost.widget), matching: glass),
          findsNothing,
        );
        final filter = frost.renderObject! as RenderBackdropFilter;
        expect(filter.layer, isA<BackdropFilterLayer>());
        expect((filter.layer! as ContainerLayer).firstChild, isNull);

        expect(tester.getRect(glass), expected.toggle.shift(shift));
        for (final (index, tab) in _tabs.indexed) {
          expect(
            _row(tester, tab.label),
            Rect.fromLTWH(
              expected.rowLeft,
              81 + 44.0 * index,
              240,
              44,
            ).shift(shift),
          );
        }
      });
    }

    testWidgets('${direction.name}: semantics order and hit testing', (
      tester,
    ) async {
      final app = await _pump(tester, direction);
      final handle = tester.ensureSemantics();
      expect(
        tester.semantics
            .simulatedAccessibilityTraversal()
            .map((node) => node.label)
            .where((label) => label.isNotEmpty),
        ['Hide sidebar', 'Home', 'Saved', 'Search'],
      );
      handle.dispose();

      final sidebar = tester.getRect(_sidebar);
      final start = direction == TextDirection.ltr
          ? sidebar.topLeft + const Offset(40, 40)
          : sidebar.topRight + const Offset(-40, 40);
      await tester.tapAt(start);
      await tester.pump();
      expect(app.bodyTaps(), 1);

      await tester.tapAt(sidebar.bottomCenter - const Offset(0, 100));
      await tester.pump();
      expect(app.bodyTaps(), 1);

      await tester.tap(find.text('Saved'));
      await tester.pump();
      expect(app.selected(), 1);

      await tester.tap(find.bySemanticsLabel('Hide sidebar'));
      await tester.pumpAndSettle();
      expect(_sidebar, findsNothing);
      expect(find.bySemanticsLabel('Show sidebar'), findsOneWidget);
      expect(app.bodyTaps(), 1);
    });
  }
}
