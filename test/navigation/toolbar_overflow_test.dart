import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';

import '../menu/fake_platform.dart';

typedef _Window = ({Size size, FakeViewPadding padding});

const _Window _landscape = (
  size: Size(678, 380),
  padding: FakeViewPadding(right: 84, bottom: 21),
);
const _Window _duo = (
  size: Size(466, 678),
  padding: FakeViewPadding(right: 84, bottom: 34),
);
const _Window _phone = (
  size: Size(402, 874),
  padding: FakeViewPadding(top: 62, bottom: 34),
);

void main() {
  late FakePrismMenuPlatform platform;
  setUp(() {
    platform = FakePrismMenuPlatform();
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.iOS;
  });
  tearDown(() => PrismMenuEngine.debugTargetPlatformOverride = null);

  Future<void> pumpScaffold(
    WidgetTester tester,
    List<PrismToolbarContent> toolbar, {
    _Window window = _duo,
    TextDirection textDirection = TextDirection.ltr,
    List<PrismMenuElement> overflowMenu = const [],
    PrismToolbarStyle? style,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = window.size
      ..padding = window.padding
      ..viewPadding = window.padding;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CupertinoApp(
        home: Directionality(
          textDirection: textDirection,
          child: PrismTheme(
            data: PrismThemeData(toolbar: style),
            child: PrismScaffold(
              toolbar: toolbar,
              overflowMenu: overflowMenu,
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
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, Object?>>> showOverflow(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    return (platform.shows.last.menu['items']! as List<Object?>)
        .cast<Map<String, Object?>>();
  }

  Future<List<Map<String, Object?>>> openOverflow(
    WidgetTester tester,
    List<PrismToolbarContent> toolbar,
  ) async {
    await pumpScaffold(tester, toolbar, window: _landscape);
    return await showOverflow(tester);
  }

  PrismToolbarItem star(
    String label, {
    PrismToolbarOverflow overflow = PrismToolbarOverflow.automatic,
    bool prominent = false,
    bool sharedBackground = true,
  }) => PrismToolbarItem(
    icon: const Icon(CupertinoIcons.star),
    label: label,
    onPressed: () {},
    overflow: overflow,
    prominent: prominent,
    sharedBackground: sharedBackground,
  );

  List<String> labels(int count) => [for (var i = 0; i < count; i++) 'A$i'];

  List<String> shown(List<String> labels) => [
    for (final label in labels)
      if (find.bySemanticsLabel(label).evaluate().isNotEmpty) label,
  ];

  List<Object?> titles(List<Map<String, Object?>> items) => [
    for (final item in items) item['title'],
  ];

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

  testWidgets('the rail folds only what does not fit, from the end', (
    tester,
  ) async {
    final all = labels(8);
    await pumpScaffold(tester, [
      PrismToolbarGroup(items: [for (final label in all) star(label)]),
    ]);
    final kept = shown(all);
    expect(kept, isNotEmpty);
    expect(kept, all.take(kept.length));
    expect(kept.length, lessThan(all.length - 1));
    final more = tester.getRect(find.bySemanticsLabel('More'));
    expect(
      more.top,
      greaterThan(tester.getRect(find.bySemanticsLabel(kept.last)).bottom),
    );
    expect(titles(await showOverflow(tester)), all.skip(kept.length));
  });

  testWidgets('lower priorities fold first and equal ones from the end', (
    tester,
  ) async {
    final all = labels(8);
    await pumpScaffold(tester, [
      PrismToolbarGroup(
        items: [
          star('A0', overflow: const PrismToolbarOverflow.priority(-1)),
          for (final label in all.sublist(1, 7)) star(label),
          star('A7', overflow: const PrismToolbarOverflow.priority(1)),
        ],
      ),
    ]);
    final kept = shown(all);
    expect(kept, isNot(contains('A0')));
    expect(kept, contains('A7'));
    expect(kept.first, 'A1');
    final folded = titles(await showOverflow(tester));
    expect(folded.first, 'A0');
    expect(folded, [
      for (final label in all)
        if (!kept.contains(label)) label,
    ]);
  });

  testWidgets('an item that never folds stays while the others fold', (
    tester,
  ) async {
    final all = labels(8);
    await pumpScaffold(tester, [
      PrismToolbarGroup(
        items: [
          for (final label in all.take(7)) star(label),
          star('A7', overflow: PrismToolbarOverflow.never),
        ],
      ),
    ]);
    expect(shown(all), contains('A7'));
    expect(titles(await showOverflow(tester)), isNot(contains('A7')));
  });

  testWidgets('a rail of items that never fold scrolls without More', (
    tester,
  ) async {
    final all = labels(12);
    await pumpScaffold(tester, [
      PrismToolbarGroup(
        items: [
          for (final label in all)
            star(label, overflow: PrismToolbarOverflow.never),
        ],
      ),
    ], window: _landscape);
    expect(find.bySemanticsLabel('More'), findsNothing);
    expect(find.bySemanticsLabel('A0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('prominent and glassless items fold in order like the rest', (
    tester,
  ) async {
    final all = labels(8);
    await pumpScaffold(tester, [
      for (final label in all.take(6)) star(label),
      star('A6', prominent: true),
      star('A7', sharedBackground: false),
    ]);
    final kept = shown(all);
    expect(kept, all.take(kept.length));
    expect(titles(await showOverflow(tester)), all.skip(kept.length));
    expect(kept, isNot(contains('A6')));
  });

  testWidgets('a rail that fits keeps every item and adds no More', (
    tester,
  ) async {
    await pumpScaffold(tester, [star('A0'), star('A1')]);
    expect(shown(labels(2)), ['A0', 'A1']);
    expect(find.bySemanticsLabel('More'), findsNothing);
  });

  testWidgets('right-to-left rails fold in the same order', (tester) async {
    final all = labels(8);
    await pumpScaffold(tester, [
      PrismToolbarGroup(items: [for (final label in all) star(label)]),
    ]);
    final ltr = shown(all);
    await pumpScaffold(tester, [
      PrismToolbarGroup(items: [for (final label in all) star(label)]),
    ], textDirection: TextDirection.rtl);
    expect(shown(all), ltr);
  });

  testWidgets('items always in the overflow menu leave the bar', (
    tester,
  ) async {
    var archived = 0;
    await pumpScaffold(tester, [
      star('Share'),
      PrismToolbarGroup(
        items: [
          star('Edit'),
          PrismToolbarItem(
            label: 'Archive',
            onPressed: () => archived++,
            overflow: PrismToolbarOverflow.always,
          ),
        ],
      ),
    ], window: _phone);
    expect(shown(['Share', 'Edit', 'Archive']), ['Share', 'Edit']);
    final edit = tester.getRect(find.bySemanticsLabel('Edit'));
    expect(
      tester.getRect(find.bySemanticsLabel('More')).left,
      greaterThan(edit.right),
    );
    final items = await showOverflow(tester);
    expect(titles(items), ['Archive']);
    choose(items.single['id']! as String);
    await tester.pump();
    expect(archived, 1);
  });

  testWidgets('right-to-left bars end with More on the left', (tester) async {
    await pumpScaffold(
      tester,
      [star('Edit'), star('Archive', overflow: PrismToolbarOverflow.always)],
      window: _phone,
      textDirection: TextDirection.rtl,
    );
    expect(
      tester.getRect(find.bySemanticsLabel('More')).right,
      lessThanOrEqualTo(tester.getRect(find.bySemanticsLabel('Edit')).left),
    );
  });

  testWidgets('app overflow elements end the menu and keep it shown', (
    tester,
  ) async {
    var exported = 0;
    await pumpScaffold(
      tester,
      [star('Edit'), star('Archive', overflow: PrismToolbarOverflow.always)],
      window: _phone,
      overflowMenu: [
        const PrismMenuDivider(),
        PrismMenuSection(
          title: 'File',
          children: [
            PrismMenuAction<void>(
              id: 'export',
              title: 'Export',
              onSelected: () => exported++,
            ),
          ],
        ),
      ],
    );
    final items = await showOverflow(tester);
    expect(items.map((item) => item['type']), ['action', 'divider', 'section']);
    expect(items.first['title'], 'Archive');
    choose('export');
    await tester.pump();
    expect(exported, 1);
  });

  testWidgets('app overflow elements alone still show More', (tester) async {
    await pumpScaffold(
      tester,
      [star('Edit')],
      overflowMenu: const [PrismMenuAction<void>(title: 'Export')],
    );
    expect(shown(['Edit']), ['Edit']);
    expect(titles(await showOverflow(tester)), ['Export']);
  });

  testWidgets('folded rows keep selection and the destructive role', (
    tester,
  ) async {
    final items = await openOverflow(tester, [
      PrismToolbarItem(
        label: 'Bold',
        selected: true,
        onPressed: () {},
        overflow: PrismToolbarOverflow.always,
      ),
      PrismToolbarItem(
        label: 'Delete',
        role: PrismButtonRole.destructive,
        onPressed: () {},
        overflow: PrismToolbarOverflow.always,
      ),
      const PrismToolbarItem.menu(
        label: 'Sort',
        overflow: PrismToolbarOverflow.always,
        menu: PrismMenu(
          children: [
            PrismMenuAction<String>(
              title: 'Date',
              subtitle: 'Newest first',
              value: 'date',
              state: PrismMenuElementState.on,
            ),
          ],
        ),
      ),
    ]);
    expect(items[0]['state'], 'on');
    expect(items[1]['destructive'], isTrue);
    final sort = items[2]['menu']! as Map<String, Object?>;
    final date =
        (sort['items']! as List<Object?>).single! as Map<String, Object?>;
    expect(date['subtitle'], 'Newest first');
    expect(date['state'], 'on');
  });

  testWidgets('the toolbar style replaces the overflow glyph', (tester) async {
    await pumpScaffold(
      tester,
      [star('Archive', overflow: PrismToolbarOverflow.always)],
      window: _phone,
      style: const PrismToolbarStyle(
        overflowIcon: Icon(CupertinoIcons.ellipsis_circle),
      ),
    );
    expect(find.byIcon(CupertinoIcons.ellipsis_circle), findsOneWidget);
  });

  testWidgets('a standalone toolbar puts its overflow-only items in More', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: PrismToolbar(
            style: const PrismToolbarStyle(
              overflowIcon: Icon(CupertinoIcons.ellipsis_circle),
            ),
            content: [
              star('Edit'),
              star('Archive', overflow: PrismToolbarOverflow.always),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(shown(['Edit', 'Archive']), ['Edit']);
    expect(find.byIcon(CupertinoIcons.ellipsis_circle), findsOneWidget);
    expect(titles(await showOverflow(tester)), ['Archive']);
  });

  test('overflow values compare by value and default to automatic', () {
    final zero = int.parse('0');
    expect(PrismToolbarOverflow.priority(zero), PrismToolbarOverflow.automatic);
    expect(PrismToolbarOverflow.never, isNot(PrismToolbarOverflow.always));
    expect(PrismToolbarOverflow.never.priority, isNull);
    const item = PrismToolbarItem(label: 'A', onPressed: null);
    expect(item.overflow, PrismToolbarOverflow.automatic);
    expect(
      item,
      isNot(
        const PrismToolbarItem(
          label: 'A',
          onPressed: null,
          overflow: PrismToolbarOverflow.never,
        ),
      ),
    );
    expect(
      const PrismToolbarItem.custom(child: SizedBox()).overflow,
      PrismToolbarOverflow.never,
    );
    const icon = Icon(CupertinoIcons.ellipsis_circle);
    const styled = PrismToolbarStyle(overflowIcon: icon);
    expect(const PrismToolbarStyle().merge(styled).overflowIcon, icon);
    expect(const PrismToolbarStyle().copyWith(overflowIcon: icon), styled);
    expect(styled, isNot(const PrismToolbarStyle()));
  });
}
