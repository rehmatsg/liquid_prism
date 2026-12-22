import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/testing.dart';

import '../support/view.dart';

const TestDevice _landscape = (
  size: Size(678, 380),
  padding: FakeViewPadding(right: 84, bottom: 21),
);

void main() {
  late PrismFakeMenuPlatform menus;
  setUp(() {
    PrismTesting.reset();
    PrismTesting.setMenuPlatform(menus = PrismFakeMenuPlatform());
  });

  Future<void> pumpScaffold(
    WidgetTester tester,
    List<PrismToolbarContent> toolbar, {
    TestDevice device = duo,
    TextDirection textDirection = TextDirection.ltr,
    List<PrismMenuElement> overflowMenu = const [],
    PrismToolbarStyle? style,
  }) async {
    window(tester, device);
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

  Future<List<PrismMenuElement>> showOverflow(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    return menus.presented.last.menu.children;
  }

  Future<List<PrismMenuElement>> openOverflow(
    WidgetTester tester,
    List<PrismToolbarContent> toolbar,
  ) async {
    await pumpScaffold(tester, toolbar, device: _landscape);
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

  List<String> titles(List<PrismMenuElement> items) => [
    for (final item in items)
      switch (item) {
        PrismMenuAction<Object?>(:final title) ||
        PrismSubmenu(:final title) ||
        PrismMenuSection(:final title) => title,
        PrismMenuDivider() || PrismMenuDeferred() => '',
      },
  ];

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
    expect(items, [isA<PrismSubmenu>(), isA<PrismSubmenu>()]);

    await menus.select('Date');
    await tester.pump();
    expect(sorted, ['date']);
    expect(filtered, isEmpty);
    expect(actionCalls, 1);

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    await menus.select('Unread');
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
    final rows = items.cast<PrismMenuAction<Object?>>();
    expect(titles(rows), ['Sort', 'Share', 'Star']);
    expect(rows.map((row) => row.enabled), [false, false, true]);

    await menus.select('Star');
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
      greaterThanOrEqualTo(
        tester.getRect(find.bySemanticsLabel(kept.last)).bottom,
      ),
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
    ], device: _landscape);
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
    ], device: iPhone);
    expect(shown(['Share', 'Edit', 'Archive']), ['Share', 'Edit']);
    final edit = tester.getRect(find.bySemanticsLabel('Edit'));
    expect(
      tester.getRect(find.bySemanticsLabel('More')).left,
      greaterThanOrEqualTo(edit.right),
    );
    final items = await showOverflow(tester);
    expect(titles(items), ['Archive']);
    await menus.select('Archive');
    await tester.pump();
    expect(archived, 1);
  });

  testWidgets('right-to-left bars end with More on the left', (tester) async {
    await pumpScaffold(
      tester,
      [star('Edit'), star('Archive', overflow: PrismToolbarOverflow.always)],
      device: iPhone,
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
      device: iPhone,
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
    expect(items, [
      isA<PrismMenuAction<Object?>>(),
      isA<PrismMenuDivider>(),
      isA<PrismMenuSection>(),
    ]);
    expect(titles(items).first, 'Archive');
    await menus.select('Export');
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
    expect(
      (items[0] as PrismMenuAction<Object?>).state,
      PrismMenuElementState.on,
    );
    expect((items[1] as PrismMenuAction<Object?>).destructive, isTrue);
    final date =
        (items[2] as PrismSubmenu).children.single as PrismMenuAction<Object?>;
    expect(date.subtitle, 'Newest first');
    expect(date.state, PrismMenuElementState.on);
  });

  testWidgets('the toolbar style replaces the overflow glyph', (tester) async {
    await pumpScaffold(
      tester,
      [star('Archive', overflow: PrismToolbarOverflow.always)],
      device: iPhone,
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

  group('native counts', () {
    PrismToolbarGroup group(
      int count, {
      String prefix = 'A',
      PrismToolbarPlacement placement = PrismToolbarPlacement.automatic,
    }) => PrismToolbarGroup(
      placement: placement,
      items: [for (var i = 0; i < count; i++) star('$prefix$i')],
    );
    PrismToolbarGroup low(int count) =>
        group(count, prefix: 'B', placement: PrismToolbarPlacement.bottom);
    const lowLabels = ['B0', 'B1', 'B2', 'B3', 'B4', 'B5', 'B6', 'B7'];
    Finder more() => find.bySemanticsLabel('More');

    Future<void> pumpBars(
      WidgetTester tester,
      TestDevice device,
      List<PrismToolbarContent> toolbar, {
      int tabs = 0,
      bool pushed = false,
    }) async {
      window(tester, device);
      final navigator = GlobalKey<NavigatorState>();
      final page = PrismScaffold(
        title: const Text('Title'),
        toolbar: toolbar,
        tabBar: tabs == 0
            ? null
            : PrismTabBar(
                selectedIndex: 0,
                onSelected: (_) {},
                tabs: [
                  for (var i = 0; i < tabs; i++)
                    PrismTab(
                      label: 'T$i',
                      icon: const Icon(CupertinoIcons.star),
                    ),
                ],
              ),
        body: const SizedBox.expand(),
      );
      await tester.pumpWidget(
        CupertinoApp(
          key: UniqueKey(),
          navigatorKey: navigator,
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

    testWidgets('an iPhone bar keeps six items, or five beside More', (
      tester,
    ) async {
      await pumpBars(tester, iPhone, [group(6)]);
      expect(shown(labels(6)), labels(6));
      expect(more(), findsNothing);
      await pumpBars(tester, iPhone, [group(7)]);
      expect(shown(labels(7)), labels(5));
      expect(titles(await showOverflow(tester)), ['A5', 'A6']);
      await pumpBars(tester, iPhone, [group(6)], pushed: true);
      expect(shown(labels(6)), labels(4), reason: 'beside a back button');
    });

    testWidgets('a bar of items that never fold scrolls', (tester) async {
      final all = labels(12);
      await pumpBars(tester, iPhone, [
        PrismToolbarGroup(
          items: [
            for (final label in all)
              star(label, overflow: PrismToolbarOverflow.never),
          ],
        ),
      ]);
      expect(more(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bottom toolbar folds into its own More', (tester) async {
      await pumpBars(tester, iPhone, [group(1), low(6)]);
      expect(shown(lowLabels), lowLabels.take(6));
      expect(more(), findsNothing);
      await pumpBars(tester, iPhone, [group(1), low(7)]);
      expect(shown(lowLabels), lowLabels.take(5));
      expect(tester.getCenter(more()).dy, greaterThan(800));
      expect(titles(await showOverflow(tester)), ['B5', 'B6']);
    });

    testWidgets('the regions of a bottom toolbar fold from the last one', (
      tester,
    ) async {
      await pumpBars(tester, iPhone, [
        group(3, prefix: 'L', placement: PrismToolbarPlacement.bottomLeading),
        group(4, prefix: 'R', placement: PrismToolbarPlacement.bottomTrailing),
      ]);
      expect(shown(['L0', 'L1', 'L2']), ['L0', 'L1', 'L2']);
      expect(shown(['R0', 'R1', 'R2', 'R3']), isNot(contains('R3')));
      expect(titles(await showOverflow(tester)).last, 'R3');
    });

    testWidgets('an open upright Duo spaces its top items for a larger bar', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(
        const PrismSystemChromeData(
          occlusions: [
            PrismReservedRegion(frame: Rect.fromLTWH(525, 0, 144, 82)),
          ],
          hasHinge: true,
        ),
      );
      await pumpBars(tester, duoUnfoldedPortrait, [group(8)]);
      expect(shown(labels(8)), labels(8));
      final item = tester.getCenter(find.bySemanticsLabel('A4')).dx;
      final before = tester.getCenter(find.bySemanticsLabel('A3')).dx;
      expect(item - before, 54);
      await pumpBars(tester, duoUnfoldedPortrait, [group(9)]);
      expect(shown(labels(9)), labels(7));
    });

    testWidgets('a rail without tabs uses its whole length', (tester) async {
      const sideways = (
        size: Size(678, 466),
        padding: FakeViewPadding(right: 84, bottom: 34),
      );
      const chrome = PrismSystemChromeData(
        verticalBarEdge: AxisDirection.right,
        occlusions: [
          PrismReservedRegion(frame: Rect.fromLTWH(594, 384, 84, 82)),
        ],
        hasHinge: true,
      );
      PrismTesting.setSystemChrome(chrome);
      await pumpBars(tester, sideways, [group(7)]);
      expect(shown(labels(7)), labels(7));
      expect(more(), findsNothing);
      await pumpBars(tester, sideways, [group(8)]);
      expect(shown(labels(8)), labels(6));
      await pumpBars(tester, sideways, [low(8)]);
      expect(shown(lowLabels), lowLabels.take(5));
      expect(
        tester.getRect(more()).top,
        greaterThan(tester.getRect(find.bySemanticsLabel('B4')).bottom),
      );
    });

    testWidgets('a crowded rail folds the bottom items first, into the top '
        'More', (tester) async {
      for (final (count, top, bottom) in [(1, 1, 0), (2, 1, 0), (4, 1, 0)]) {
        await pumpBars(
          tester,
          duo,
          [group(count), low(3)],
          tabs: 5,
          pushed: true,
        );
        expect(shown(labels(count)), labels(top), reason: '$count shut');
        expect(shown(lowLabels), lowLabels.take(bottom), reason: '$count shut');
        expect(titles(await showOverflow(tester)), [
          ...labels(count).skip(top),
          ...lowLabels.take(3).skip(bottom),
        ]);
      }
      for (final (count, top, bottom) in [(1, 1, 1), (2, 2, 0), (4, 2, 0)]) {
        await pumpBars(
          tester,
          duoUnfolded,
          [group(count), low(3)],
          tabs: 5,
          pushed: true,
        );
        expect(shown(labels(count)), labels(top), reason: '$count open');
        expect(shown(lowLabels), lowLabels.take(bottom), reason: '$count open');
      }
    });
  });
}
