import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_customization.dart';

const _tabs = [
  PrismTab(id: 'home', label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(id: 'search', label: 'Search', icon: Icon(CupertinoIcons.search)),
  PrismTab(
    id: 'albums',
    label: 'Albums',
    icon: Icon(CupertinoIcons.square_stack),
  ),
  PrismTab(label: 'Songs', icon: Icon(CupertinoIcons.music_note)),
  PrismTab(id: 'artists', label: 'Artists', icon: Icon(CupertinoIcons.mic)),
  PrismTab(id: 'settings', label: 'Settings', icon: Icon(CupertinoIcons.gear)),
];

const _library = PrismTabSection(
  id: 'library',
  title: 'Library',
  start: 2,
  count: 3,
);

const _labels = ['Home', 'Search', 'Albums', 'Songs', 'Artists', 'Settings'];

PrismTabCustomization _value({
  Set<String> hidden = const {},
  Map<String, List<String>> order = const {},
}) => PrismTabCustomization(hiddenTabs: hidden, sectionOrder: order);

List<String> _drawn(List<int> order) => [for (final i in order) _labels[i]];

Future<List<int>> _pumpBar(
  WidgetTester tester,
  PrismTabCustomizationController controller, {
  int selected = 0,
  List<int>? longPresses,
}) async {
  final selections = <int>[];
  var current = selected;
  await tester.pumpWidget(
    CupertinoApp(
      home: Center(
        child: SizedBox(
          width: 400,
          child: StatefulBuilder(
            builder: (context, setState) => PrismTabBar(
              tabs: _tabs,
              sections: const [_library],
              customization: controller,
              selectedIndex: current,
              onSelected: (index) {
                selections.add(index);
                setState(() => current = index);
              },
              onLongPressed: longPresses?.add,
            ),
          ),
        ),
      ),
    ),
  );
  return selections;
}

List<String> _barLabels(WidgetTester tester) {
  final labels =
      [
        for (final label in _labels)
          if (find.bySemanticsLabel(label).evaluate().isNotEmpty) label,
      ]..sort(
        (a, b) => tester
            .getCenter(find.bySemanticsLabel(a))
            .dx
            .compareTo(tester.getCenter(find.bySemanticsLabel(b)).dx),
      );
  return labels;
}

Future<void> _pumpSidebar(
  WidgetTester tester,
  PrismTabCustomizationController controller, {
  int selected = 0,
  List<PrismTabSection> sections = const [_library],
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(951, 669)
    ..padding = const FakeViewPadding(right: 84, bottom: 34)
    ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    CupertinoApp(
      home: PrismScaffold(
        tabBarPlacement: PrismTabBarPlacement.sidebar,
        tabBar: PrismTabBar(
          tabs: _tabs,
          sections: sections,
          customization: controller,
          selectedIndex: selected,
          onSelected: (_) {},
        ),
        body: const SizedBox.expand(),
      ),
    ),
  );
}

List<String> _sidebarLabels(WidgetTester tester) {
  final rows = [
    for (final label in [..._labels, 'Library', 'More'])
      if (find
          .descendant(of: find.byType(PrismSidebar), matching: find.text(label))
          .hitTestable()
          .evaluate()
          .isNotEmpty)
        label,
  ];
  return rows..sort(
    (a, b) => tester
        .getTopLeft(find.text(a))
        .dy
        .compareTo(tester.getTopLeft(find.text(b)).dy),
  );
}

int _selectedRows(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(PrismSidebar),
        matching: find.byType(CustomPaint),
      ),
    )
    .where(
      (paint) =>
          paint.painter.runtimeType.toString().contains('SelectionPainter'),
    )
    .length;

void main() {
  group('PrismTabCustomization', () {
    test('compares by value, whatever the order of the hidden ids', () {
      final a = _value(
        hidden: {'home', 'artists'},
        order: {
          'library': ['artists', 'albums'],
        },
      );
      final b = _value(
        hidden: {'artists', 'home'},
        order: {
          'library': ['artists', 'albums'],
        },
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(
        a,
        isNot(
          _value(
            hidden: {'home', 'artists'},
            order: {
              'library': ['albums', 'artists'],
            },
          ),
        ),
      );
      expect(a, isNot(_value(hidden: {'home'})));
      expect(PrismTabCustomization(), _value());
    });

    test('is immutable and copies what it is given', () {
      final hidden = {'home'};
      final order = <String, List<String>>{
        'library': ['albums'],
      };
      final value = _value(hidden: hidden, order: order);
      hidden.add('search');
      order['library']!.add('artists');
      expect(value.hiddenTabs, {'home'});
      expect(value.sectionOrder['library'], ['albums']);
      expect(() => value.hiddenTabs.add('x'), throwsUnsupportedError);
      expect(
        () => value.sectionOrder['library']!.add('x'),
        throwsUnsupportedError,
      );
    });

    test('copyWith replaces only the given fields', () {
      final value = _value(
        hidden: {'home'},
        order: {
          'library': ['albums'],
        },
      );
      expect(
        value.copyWith(hiddenTabs: {}),
        _value(
          order: {
            'library': ['albums'],
          },
        ),
      );
      expect(value.copyWith(), value);
    });

    test('writes stable, sorted JSON and reads it back', () {
      final value = _value(
        hidden: {'settings', 'home'},
        order: {
          'zeta': ['b', 'a'],
          'library': ['artists', 'albums'],
        },
      );
      final json = jsonEncode(value.toJson());
      expect(
        json,
        '{"version":1,"hiddenTabs":["home","settings"],'
        '"sectionOrder":{"library":["artists","albums"],"zeta":["b","a"]}}',
      );
      final read = PrismTabCustomization.fromJson(
        jsonDecode(json) as Map<String, Object?>,
      );
      expect(read, value);
      expect(jsonEncode(read.toJson()), json);
      expect(
        jsonEncode(PrismTabCustomization().toJson()),
        '{"version":1,"hiddenTabs":[],"sectionOrder":{}}',
      );
    });

    test('reads newer or damaged values without throwing', () {
      expect(
        PrismTabCustomization.fromJson(const {
          'version': 7,
          'hiddenTabs': ['home', 3, null],
          'sectionOrder': {
            'library': ['albums', false],
            'broken': 'x',
          },
          'pinned': ['songs'],
        }),
        _value(
          hidden: {'home'},
          order: {
            'library': ['albums'],
          },
        ),
      );
      expect(
        PrismTabCustomization.fromJson(const {'hiddenTabs': 'home'}),
        _value(),
      );
      expect(PrismTabCustomization.fromJson(const {}), _value());
    });

    test('describes its fields', () {
      expect(
        _value(hidden: {'home'}).toString(),
        contains('hiddenTabs: [home]'),
      );
    });
  });

  test('the controller notifies and resets to the default', () {
    final controller = PrismTabCustomizationController(
      _value(hidden: {'home'}),
    );
    addTearDown(controller.dispose);
    var changes = 0;
    controller
      ..addListener(() => changes++)
      ..value = _value(hidden: {'home'});
    expect(changes, 0);
    controller.value = _value(hidden: {'search'});
    expect(changes, 1);
    controller.reset();
    expect(controller.value, _value());
    expect(changes, 2);
    final fresh = PrismTabCustomizationController();
    addTearDown(fresh.dispose);
    expect(fresh.value, _value());
  });

  group('applying a value', () {
    test('section order follows the value and ignores unknown ids', () {
      expect(
        _drawn(
          sectionTabOrder(
            _tabs,
            _library,
            _value(
              order: {
                'library': ['ghost', 'artists', 'albums', 'artists'],
              },
            ),
          ),
        ),
        ['Artists', 'Songs', 'Albums'],
      );
      expect(
        _drawn(
          sectionTabOrder(
            _tabs,
            _library,
            _value(
              order: {
                'library': ['artists'],
              },
            ),
          ),
        ),
        ['Artists', 'Songs', 'Albums'],
      );
      expect(
        _drawn(
          sectionTabOrder(
            _tabs,
            const PrismTabSection(title: 'Library', start: 2, count: 3),
            _value(
              order: {
                'library': ['artists', 'albums'],
              },
            ),
          ),
        ),
        ['Albums', 'Songs', 'Artists'],
      );
    });

    test('hidden tabs leave the bar, which keeps at least two', () {
      expect(
        _drawn(
          tabBarOrder(
            _tabs,
            const [_library],
            _value(
              hidden: {'home', 'ghost'},
              order: {
                'library': ['artists', 'albums'],
              },
            ),
          ),
        ),
        ['Search', 'Artists', 'Songs', 'Albums', 'Settings'],
      );
      expect(
        _drawn(
          tabBarOrder(
            _tabs,
            const [_library],
            _value(hidden: {'home', 'search', 'albums', 'artists', 'settings'}),
          ),
        ),
        ['Home', 'Songs'],
      );
    });
  });

  group('the bar', () {
    testWidgets('draws the customized tabs and reports original indices', (
      tester,
    ) async {
      final controller = PrismTabCustomizationController(
        _value(
          hidden: {'search'},
          order: {
            'library': ['artists', 'albums'],
          },
        ),
      );
      addTearDown(controller.dispose);
      final longPresses = <int>[];
      final selections = await _pumpBar(
        tester,
        controller,
        longPresses: longPresses,
      );
      expect(_barLabels(tester), [
        'Home',
        'Artists',
        'Songs',
        'Albums',
        'Settings',
      ]);

      await tester.tap(find.bySemanticsLabel('Artists'));
      await tester.pumpAndSettle();
      expect(selections, [4]);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Artists')),
        isSemantics(isSelected: true, hasSelectedState: true, isButton: true),
      );

      await tester.longPress(find.bySemanticsLabel('Songs'));
      await tester.pumpAndSettle();
      expect(longPresses, [3]);

      controller.value = _value();
      await tester.pumpAndSettle();
      expect(_barLabels(tester), _labels);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Artists')),
        isSemantics(isSelected: true, hasSelectedState: true, isButton: true),
      );
    });

    testWidgets('a drag commits the tab under the finger by original index', (
      tester,
    ) async {
      final controller = PrismTabCustomizationController(
        _value(hidden: {'home', 'search'}),
      );
      addTearDown(controller.dispose);
      final selections = await _pumpBar(tester, controller, selected: 2);
      final gesture = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('Albums')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.moveTo(tester.getCenter(find.bySemanticsLabel('Artists')));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(selections.last, 4);
    });

    testWidgets('keyboard focus follows the drawn order', (tester) async {
      final controller = PrismTabCustomizationController(
        _value(
          hidden: {'home'},
          order: {
            'library': ['artists', 'albums'],
          },
        ),
      );
      addTearDown(controller.dispose);
      final selections = await _pumpBar(tester, controller, selected: 1);
      final order = <int>[];
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        order.add(selections.last);
      }
      expect(order, [1, 4, 3, 2, 5]);
    });

    testWidgets('a hidden selected tab leaves the bar without a selection', (
      tester,
    ) async {
      final controller = PrismTabCustomizationController();
      addTearDown(controller.dispose);
      final selections = await _pumpBar(tester, controller, selected: 4);
      expect(find.byKey(const ValueKey('tab-selection')), findsOneWidget);

      controller.value = _value(hidden: {'artists'});
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Artists'), findsNothing);
      expect(find.byKey(const ValueKey('tab-selection')), findsNothing);
      for (final label in ['Home', 'Search', 'Albums', 'Songs', 'Settings']) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(
            isSelected: false,
            hasSelectedState: true,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
          ),
          reason: label,
        );
      }
      expect(selections, isEmpty);

      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pumpAndSettle();
      expect(selections, [0]);
      expect(find.byKey(const ValueKey('tab-selection')), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Home')),
        isSemantics(
          isSelected: true,
          hasSelectedState: true,
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
    });

    testWidgets('a bar without a controller is unchanged', (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: SizedBox(
              width: 400,
              child: PrismTabBar(
                tabs: _tabs,
                sections: const [_library],
                selectedIndex: 0,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(_barLabels(tester), _labels);
      expect(find.byType(PrismTabBar), findsOneWidget);
    });
  });

  group('the sidebar', () {
    testWidgets('leaves hidden tabs out and orders sections by the value', (
      tester,
    ) async {
      final controller = PrismTabCustomizationController(
        _value(
          hidden: {'search'},
          order: {
            'library': ['artists', 'albums'],
          },
        ),
      );
      addTearDown(controller.dispose);
      await _pumpSidebar(tester, controller);
      expect(_sidebarLabels(tester), [
        'Home',
        'Settings',
        'Library',
        'Artists',
        'Songs',
        'Albums',
      ]);

      controller.value = _value(hidden: {'albums', 'artists'});
      await tester.pump();
      expect(_sidebarLabels(tester), [
        'Home',
        'Search',
        'Settings',
        'Library',
        'Songs',
      ]);
    });

    testWidgets('a section whose tabs are all hidden loses its header', (
      tester,
    ) async {
      final controller = PrismTabCustomizationController(
        _value(hidden: {'albums', 'artists'}),
      );
      addTearDown(controller.dispose);
      await _pumpSidebar(tester, controller);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Songs'), findsOneWidget);

      await _pumpSidebar(
        tester,
        controller,
        sections: const [
          PrismTabSection(title: 'Library', start: 2, count: 1),
          PrismTabSection(title: 'More', start: 4, count: 2),
        ],
      );
      expect(find.text('Library'), findsNothing);
      expect(
        _sidebarLabels(tester),
        ['Home', 'Search', 'Songs', 'Settings']..insert(3, 'More'),
      );
    });

    testWidgets('a hidden selected tab leaves no row selected', (tester) async {
      final controller = PrismTabCustomizationController();
      addTearDown(controller.dispose);
      await _pumpSidebar(tester, controller, selected: 5);
      expect(_selectedRows(tester), 1);
      controller.value = _value(hidden: {'settings'});
      await tester.pump();
      expect(find.text('Settings'), findsNothing);
      expect(_selectedRows(tester), 0);
    });
  });

  testWidgets('a scaffold bar follows the controller', (tester) async {
    final controller = PrismTabCustomizationController();
    addTearDown(controller.dispose);
    var selected = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (context, setState) => PrismScaffold(
            tabBar: PrismTabBar(
              tabs: _tabs,
              customization: controller,
              selectedIndex: selected,
              onSelected: (index) => setState(() => selected = index),
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Albums'), findsOneWidget);
    controller.value = _value(hidden: {'home', 'albums'});
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Albums'), findsNothing);
    expect(find.byType(PrismTabBar), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Settings'));
    await tester.pumpAndSettle();
    expect(selected, 5);
  });
}
