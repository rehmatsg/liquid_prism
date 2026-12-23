import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/testing.dart';

import '../support/navigation.dart';
import '../support/view.dart';

const TestDevice _landscape = (
  size: Size(874, 402),
  padding: FakeViewPadding(left: 62, right: 62, bottom: 20),
);
const TestDevice _shutSideways = (
  size: Size(678, 466),
  padding: FakeViewPadding(right: 84, bottom: 34),
);
const _shutChrome = PrismSystemChromeData(
  verticalBarEdge: AxisDirection.right,
  verticalSizeClass: PrismSizeClass.compact,
  occlusions: [PrismReservedRegion(frame: Rect.fromLTWH(594, 384, 84, 82))],
  hasHinge: true,
);
const _openUprightChrome = PrismSystemChromeData(
  occlusions: [PrismReservedRegion(frame: Rect.fromLTWH(535, 0, 134, 82))],
  hasHinge: true,
);

PrismToolbarItem _item(String label, {PrismToolbarPlacement? placement}) =>
    PrismToolbarItem(
      label: label,
      icon: const Icon(CupertinoIcons.star),
      placement: placement ?? PrismToolbarPlacement.automatic,
      onPressed: () {},
    );

Future<void> _pump(
  WidgetTester tester,
  TestDevice device, {
  int tabs = 4,
  bool search = false,
  Widget? largeTitle,
  List<PrismToolbarContent> toolbar = const [],
  bool pushed = false,
  TextDirection direction = TextDirection.ltr,
}) async {
  window(tester, device);
  final navigator = GlobalKey<NavigatorState>();
  final page = PrismScaffold(
    title: const Text('Page', key: ValueKey('title')),
    largeTitle: largeTitle,
    toolbar: toolbar,
    tabBarSearch: search ? const PrismTabBarSearch() : null,
    tabBar: tabs == 0
        ? null
        : PrismTabBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: [
              for (var i = 0; i < tabs; i++) sizedTab('T$i'),
              if (search) sizedTab('Search', role: PrismTabRole.search),
            ],
          ),
    slivers: const [
      SliverToBoxAdapter(
        child: SizedBox(key: ValueKey('content'), height: 2000),
      ),
    ],
  );
  await tester.pumpWidget(
    CupertinoApp(
      key: UniqueKey(),
      navigatorKey: navigator,
      builder: (context, child) =>
          Directionality(textDirection: direction, child: child!),
      home: pushed ? const SizedBox() : page,
    ),
  );
  if (pushed) {
    navigator.currentState!.push<void>(
      CupertinoPageRoute(builder: (_) => page),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  group('landscape iPhone', () {
    testWidgets('the tab bar is 44 tall with each label beside its icon', (
      tester,
    ) async {
      await _pump(tester, _landscape);
      final bar = tester.getRect(tabBarHousing());
      expect((bar.height, bar.bottom), (44.0, 382.0));
      expect(bar.center.dx, moreOrLessEquals(437, epsilon: .01));
      final icon = tester.getRect(find.byKey(const ValueKey('icon-T1')).first);
      final label = tester.getRect(find.text('T1').first);
      expect(label.left, greaterThan(icon.right));
      expect(label.center.dy, moreOrLessEquals(icon.center.dy, epsilon: 1));
    }, variant: iOS);

    for (final direction in TextDirection.values) {
      testWidgets('the bar and the search circle keep to opposite edges, '
          '${direction.name}', (tester) async {
        for (final tabs in [2, 4]) {
          await _pump(
            tester,
            _landscape,
            tabs: tabs,
            search: true,
            direction: direction,
          );
          final bar = tester.getRect(tabBarHousing());
          final circle = tester.getRect(find.byKey(searchTabKey));
          expect(circle.size, const Size.square(44));
          final ltr = direction == TextDirection.ltr;
          expect(ltr ? bar.left : circle.left, 38);
          expect(ltr ? circle.right : bar.right, 874 - 38);
        }
      }, variant: iOS);
    }

    testWidgets('a large title stays in the row', (tester) async {
      await _pump(
        tester,
        _landscape,
        tabs: 0,
        largeTitle: const Text('Large', key: ValueKey('large')),
      );
      expect(find.byKey(const ValueKey('large')), findsNothing);
      expect(
        tester.getCenter(find.byKey(const ValueKey('title'))),
        within<Offset>(distance: .1, from: const Offset(437, 46)),
      );
      await _pump(
        tester,
        iPhone,
        tabs: 0,
        largeTitle: const Text('Large', key: ValueKey('large')),
      );
      expect(find.byKey(const ValueKey('large')), findsOneWidget);
    }, variant: iOS);

    testWidgets('the row’s controls reach past the safe area', (tester) async {
      await _pump(
        tester,
        _landscape,
        tabs: 0,
        toolbar: [_item('Star')],
        pushed: true,
      );
      expect(tester.getRect(find.bySemanticsLabel('Star')).right, 836);
      expect(tester.getRect(find.bySemanticsLabel('Back')).left, 38);
    }, variant: iOS);
  });

  group('shut iPhone Duo held sideways', () {
    setUp(() => PrismTesting.setSystemChrome(_shutChrome));
    tearDown(PrismTesting.reset);

    testWidgets('the rail is 44 wide and tabs are 46 apart', (tester) async {
      await _pump(tester, _shutSideways);
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(608, 188, 44, 196),
      );
      await _pump(tester, _shutSideways, search: true);
      expect(
        tester.getRect(find.byKey(searchTabKey)),
        const Rect.fromLTWH(608, 340, 44, 44),
      );
    }, variant: iOS);

    testWidgets('rail buttons are 44 circles, 26 from the ends', (
      tester,
    ) async {
      await _pump(
        tester,
        _shutSideways,
        tabs: 0,
        toolbar: [_item('Star')],
        pushed: true,
      );
      final back = tester.getRect(find.bySemanticsLabel('Back'));
      final star = tester.getRect(find.bySemanticsLabel('Star'));
      expect(back, const Rect.fromLTWH(608, 26, 44, 44));
      expect(star, const Rect.fromLTWH(608, 82, 44, 44));
    }, variant: iOS);
  });

  testWidgets('two tabs beside a search circle keep to the bar’s start', (
    tester,
  ) async {
    await _pump(tester, iPhone, tabs: 2, search: true);
    expect(
      tester.getRect(tabBarHousing()),
      const Rect.fromLTWH(21, 791, 188, 62),
    );
    expect(
      tester.getRect(find.byKey(searchTabKey)),
      const Rect.fromLTWH(319, 791, 62, 62),
    );
  }, variant: iOS);

  testWidgets('turning the phone switches the bar in place', (tester) async {
    await _pump(tester, iPhone);
    expect(tester.getSize(tabBarHousing()).height, 62);
    window(tester, _landscape);
    await tester.pumpAndSettle();
    expect(tester.getSize(tabBarHousing()).height, 44);
    expect(tester.takeException(), isNull);
  }, variant: iOS);

  group('a sliver bar lays its title out like the scaffold', () {
    tearDown(PrismTesting.reset);

    Future<(Rect, double)> layout(
      WidgetTester tester, {
      required bool sliver,
      required bool sheet,
    }) async {
      const title = Text('Mail');
      const content = SliverToBoxAdapter(
        child: SizedBox(key: ValueKey('content'), height: 2000),
      );
      await tester.pumpWidget(
        CupertinoApp(
          key: UniqueKey(),
          home: sliver
              ? CustomScrollView(
                  slivers: [
                    PrismSliverAppBar(largeTitle: title, sheet: sheet),
                    content,
                  ],
                )
              : PrismScaffold(
                  largeTitle: title,
                  sheet: sheet,
                  slivers: const [content],
                ),
        ),
      );
      await tester.pumpAndSettle();
      return (tester.getRect(find.text('Mail')), rectOf(tester, 'content').top);
    }

    for (final (name, device, chrome) in [
      ('a landscape iPhone', _landscape, null),
      ('an upright iPhone', iPhone, null),
      ('a shut iPhone Duo held sideways', _shutSideways, _shutChrome),
      ('an upright shut iPhone Duo', duo, null),
      ('an upright open iPhone Duo', duoUnfoldedPortrait, _openUprightChrome),
    ]) {
      for (final sheet in [false, true]) {
        testWidgets('on $name${sheet ? ', in a sheet' : ''}', (tester) async {
          if (chrome != null) PrismTesting.setSystemChrome(chrome);
          window(tester, device);
          final (title, content) = await layout(
            tester,
            sliver: false,
            sheet: sheet,
          );
          final (sliverTitle, sliverContent) = await layout(
            tester,
            sliver: true,
            sheet: sheet,
          );
          expect(sliverTitle, rectMoreOrLessEquals(title, epsilon: .01));
          expect(sliverContent, moreOrLessEquals(content, epsilon: .01));
        }, variant: iOS);
      }
    }
  });
}
