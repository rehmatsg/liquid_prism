import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';

import '../menu/fake_platform.dart';

void main() {
  late FakePrismMenuPlatform platform;
  setUp(() {
    platform = FakePrismMenuPlatform();
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.iOS;
  });
  tearDown(() => PrismMenuEngine.debugTargetPlatformOverride = null);

  Future<List<Map<String, Object?>>> openOverflow(
    WidgetTester tester,
    List<PrismToolbarItem> toolbar,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(678, 380)
      ..padding = const FakeViewPadding(right: 84, bottom: 21)
      ..viewPadding = const FakeViewPadding(right: 84, bottom: 21);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          toolbar: toolbar,
          tabBar: PrismTabBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: const [
              PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
              PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
              PrismTab(label: 'Find', icon: Icon(CupertinoIcons.search)),
            ],
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    return (platform.shows.last.menu['items']! as List<Object?>)
        .cast<Map<String, Object?>>();
  }

  void choose(String actionId) {
    final id = platform.shows.last.menuId;
    platform
      ..emit(PrismMenuActionEvent(menuId: id, actionId: actionId))
      ..emit(PrismMenuDismissed(menuId: id));
  }

  testWidgets('a folded menu item reports its selection to its own callback', (
    tester,
  ) async {
    final sorted = <Object?>[];
    final filtered = <Object?>[];
    var actionCalls = 0;
    final items = await openOverflow(tester, [
      PrismToolbarItem.menu(
        label: 'Sort',
        icon: const Icon(CupertinoIcons.sort_down),
        onSelected: sorted.add,
        menu: PrismMenu(
          children: [
            PrismMenuAction<String>(
              id: 'by-date',
              title: 'Date',
              value: 'date',
              onSelected: () => actionCalls++,
            ),
          ],
        ),
      ),
      PrismToolbarItem.menu(
        label: 'Filter',
        icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
        onSelected: filtered.add,
        menu: PrismMenu(
          children: [
            PrismMenuSection(
              children: [
                PrismMenuDeferred(
                  id: 'later',
                  loader: () => const [
                    PrismMenuAction<String>(
                      id: 'unread',
                      title: 'Unread',
                      value: 'unread',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
    expect(items.map((item) => item['type']), ['submenu', 'submenu']);

    choose('by-date');
    await tester.pump();
    expect(sorted, ['date']);
    expect(filtered, isEmpty);
    expect(actionCalls, 1);

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    final loaded = await platform.deferredResolver!(
      platform.shows.last.menuId,
      'later',
    );
    expect((loaded!.single! as Map<String, Object?>)['id'], 'unread');
    choose('unread');
    await tester.pump();
    expect(filtered, ['unread']);
    expect(sorted, ['date']);
  });

  testWidgets('a disabled item folds into a disabled row', (tester) async {
    var pressed = 0;
    final items = await openOverflow(tester, [
      const PrismToolbarItem.menu(
        label: 'Sort',
        icon: Icon(CupertinoIcons.sort_down),
        enabled: false,
        menu: PrismMenu(
          children: [PrismMenuAction<String>(title: 'Date', value: 'date')],
        ),
      ),
      const PrismToolbarItem(
        label: 'Share',
        icon: Icon(CupertinoIcons.share),
        onPressed: null,
      ),
      PrismToolbarItem(
        label: 'Star',
        icon: const Icon(CupertinoIcons.star),
        onPressed: () => pressed++,
      ),
    ]);
    expect(items[0], {
      'type': 'action',
      'id': startsWith('lm_'),
      'title': 'Sort',
      'disabled': true,
    });
    expect(items[1]['disabled'], isTrue);
    expect(items[2].containsKey('disabled'), isFalse);

    choose(items[2]['id']! as String);
    await tester.pump();
    expect(pressed, 1);
  });
}
