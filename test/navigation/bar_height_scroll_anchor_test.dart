import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/view.dart';

const _anchor = Key('anchor');

final _railItem = PrismToolbarItem(
  label: 'Settings',
  icon: const Icon(CupertinoIcons.gear),
  onPressed: () {},
);

const _rows = SizedBox(
  height: 2400,
  child: Align(
    alignment: Alignment.topLeft,
    child: Padding(
      padding: EdgeInsets.only(top: 600),
      child: SizedBox(key: _anchor, height: 1, width: 1),
    ),
  ),
);

PrismScaffold _scaffold(
  String kind,
  ScrollController scroll, {
  required bool titled,
}) => PrismScaffold(
  title: titled ? const Text('Alex Doe') : null,
  subtitle: titled ? const Text('Engineer') : null,
  toolbar: [_railItem],
  navigationBarStyle: const PrismNavigationBarStyle(
    minimizationBehavior: PrismMinimizationBehavior.never,
  ),
  scrollController: scroll,
  scrollEdge: false,
  body: kind == 'slivers'
      ? null
      : CustomScrollView(
          controller: scroll,
          slivers: const [
            SliverSafeArea(sliver: SliverToBoxAdapter(child: _rows)),
          ],
        ),
  slivers: kind == 'slivers' ? const [SliverToBoxAdapter(child: _rows)] : null,
);

class _Page extends StatelessWidget {
  const new({required this.kind, required this.scroll, required this.titled});
  final String kind;
  final ScrollController scroll;
  final ValueListenable<bool> titled;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: titled,
    builder: (context, titled, _) => _scaffold(kind, scroll, titled: titled),
  );
}

Widget _app(String kind, ScrollController scroll, ValueNotifier<bool> titled) {
  final page = _Page(
    kind: kind.split(' ').first,
    scroll: scroll,
    titled: titled,
  );
  return CupertinoApp(
    home: kind.endsWith('tab')
        ? PrismScaffold(
            tabBar: PrismTabBar(
              tabs: const [
                PrismTab(label: 'Home', icon: Icon(CupertinoIcons.home)),
                PrismTab(label: 'Profile', icon: Icon(CupertinoIcons.person)),
              ],
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            tabs: [page, const SizedBox()],
          )
        : page,
  );
}

double _anchorY(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_anchor)).dy;

void main() {
  for (final kind in ['body', 'slivers', 'body tab']) {
    testWidgets('a rail title that comes and goes keeps scrolled $kind '
        'content still', (tester) async {
      window(tester, duo);
      final scroll = ScrollController();
      final titled = ValueNotifier(false);
      addTearDown(scroll.dispose);
      addTearDown(titled.dispose);
      await tester.pumpWidget(_app(kind, scroll, titled));
      await tester.pumpAndSettle();

      scroll.jumpTo(300);
      await tester.pumpAndSettle();
      final resting = _anchorY(tester);

      titled.value = true;
      await tester.pump();
      expect(_anchorY(tester), resting);
      await tester.pumpAndSettle();
      expect(find.text('Alex Doe'), findsOneWidget);
      expect(_anchorY(tester), resting);

      titled.value = false;
      await tester.pump();
      expect(_anchorY(tester), resting);
      await tester.pumpAndSettle();
      expect(_anchorY(tester), resting);
    });
  }

  testWidgets('a drag that removes the rail title moves content with the '
      'finger', (tester) async {
    window(tester, duo);
    final scroll = ScrollController();
    final titled = ValueNotifier(false);
    addTearDown(scroll.dispose);
    addTearDown(titled.dispose);
    scroll.addListener(() => titled.value = scroll.offset >= 200);
    await tester.pumpWidget(_app('body', scroll, titled));
    await tester.pumpAndSettle();
    scroll.jumpTo(240);
    await tester.pumpAndSettle();
    expect(find.text('Alex Doe'), findsOneWidget);

    final gesture = await tester.startGesture(const Offset(200, 400));
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    for (var step = 0; step < 12; step++) {
      final before = _anchorY(tester);
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
      await tester.pump();
      expect(_anchorY(tester), before + 10);
    }
    expect(find.text('Alex Doe'), findsNothing);
    await gesture.up();
  });

  testWidgets('switching to a tab with a taller bar leaves the scrolled tab '
      'where it was', (tester) async {
    window(tester, duo);
    final home = ScrollController();
    final profile = ScrollController();
    final selected = ValueNotifier(0);
    addTearDown(home.dispose);
    addTearDown(profile.dispose);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: ValueListenableBuilder(
          valueListenable: selected,
          builder: (context, index, _) => PrismScaffold(
            tabBar: PrismTabBar(
              tabs: const [
                PrismTab(label: 'Home', icon: Icon(CupertinoIcons.home)),
                PrismTab(label: 'Profile', icon: Icon(CupertinoIcons.person)),
              ],
              selectedIndex: index,
              onSelected: (index) => selected.value = index,
            ),
            tabs: [
              _scaffold('body', home, titled: false),
              _scaffold('body', profile, titled: true),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    home.jumpTo(300);
    await tester.pumpAndSettle();

    selected.value = 1;
    await tester.pumpAndSettle();
    expect(home.offset, 300);

    selected.value = 0;
    await tester.pumpAndSettle();
    expect(home.offset, 300);
  });

  testWidgets('a rail title arriving at the top moves content below it', (
    tester,
  ) async {
    window(tester, duo);
    final scroll = ScrollController();
    final titled = ValueNotifier(false);
    addTearDown(scroll.dispose);
    addTearDown(titled.dispose);
    await tester.pumpWidget(_app('body', scroll, titled));
    await tester.pumpAndSettle();
    final untitled = _anchorY(tester);

    titled.value = true;
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(_anchorY(tester), greaterThan(untitled));
  });
}
