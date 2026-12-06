import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart'
    show SystemChromeScope;

const _rows = [SliverToBoxAdapter(child: SizedBox(height: 2400))];

const _duoRail = PrismSystemChromeData(
  verticalBarEdge: AxisDirection.right,
  layoutMargins: EdgeInsetsDirectional.only(start: 20),
);

void _window(WidgetTester tester, Size size, FakeViewPadding padding) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..viewPadding = padding
    ..padding = padding;
  addTearDown(tester.view.reset);
}

Widget _page({
  required bool sliver,
  required PrismSystemChromeData? system,
  TextDirection direction = TextDirection.ltr,
  bool sheet = false,
  PrismNavigationBarStyle? style,
  Widget? largeTitle,
}) => SystemChromeScope(
  chrome: system,
  child: CupertinoApp(
    home: Directionality(
      textDirection: direction,
      child: sliver
          ? CustomScrollView(
              slivers: [
                PrismSliverAppBar(
                  title: const Text('Settings'),
                  largeTitle: largeTitle,
                  sheet: sheet,
                  navigationBarStyle: style,
                ),
                ..._rows,
              ],
            )
          : PrismScaffold(
              title: const Text('Settings'),
              largeTitle: largeTitle,
              sheet: sheet,
              navigationBarStyle: style,
              slivers: _rows,
            ),
    ),
  ),
);

void main() {
  for (final sliver in [false, true]) {
    final kind = sliver ? 'sliver bar' : 'scaffold';

    testWidgets('a Duo $kind title sits on the reported 20-point margin', (
      tester,
    ) async {
      _window(
        tester,
        const Size(466, 678),
        const FakeViewPadding(right: 84, bottom: 34),
      );
      await tester.pumpWidget(_page(sliver: sliver, system: _duoRail));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Settings')).dx, 20);

      await tester.pumpWidget(
        _page(
          sliver: sliver,
          system: _duoRail,
          style: const PrismNavigationBarStyle(gutter: 24),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Settings')).dx,
        24,
        reason: 'an explicit gutter wins',
      );

      await tester.pumpWidget(
        _page(
          sliver: sliver,
          system: _duoRail,
          sheet: true,
          style: const PrismNavigationBarStyle(
            titleAlignment: PrismTitleAlignment.leading,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Settings')).dx,
        16,
        reason: 'a sheet keeps its own 16-point margin',
      );
    });

    testWidgets('a right-to-left Duo $kind title follows the leading margin', (
      tester,
    ) async {
      _window(
        tester,
        const Size(466, 678),
        const FakeViewPadding(left: 84, bottom: 34),
      );
      await tester.pumpWidget(
        _page(
          sliver: sliver,
          direction: TextDirection.rtl,
          system: const PrismSystemChromeData(
            verticalBarEdge: AxisDirection.left,
            layoutMargins: EdgeInsetsDirectional.only(start: 20),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopRight(find.text('Settings')).dx, 466 - 20);
    });

    testWidgets('a phone $kind keeps its 16-point title inset', (tester) async {
      _window(
        tester,
        const Size(402, 874),
        const FakeViewPadding(top: 62, bottom: 34),
      );
      for (final system in [null, const PrismSystemChromeData()]) {
        await tester.pumpWidget(
          _page(
            sliver: sliver,
            system: system,
            largeTitle: const Text('Large'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('Large')).dx,
          16,
          reason: system == null ? 'nothing reported' : 'no margin reported',
        );
      }
    });
  }
}
