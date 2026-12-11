import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';

final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
const _labels = ['Home', 'Library', 'Browse', 'Settings'];
const _minimizedKey = ValueKey<String>('tab-minimized');
const _searchKey = ValueKey<String>('tab-search');
const _fieldKey = ValueKey<String>('tab-search-field');
const _closeKey = ValueKey<String>('tab-search-close');
const _contentKey = ValueKey<String>('accessory-content');

List<PrismTab> _tabs({bool search = false, List<String> labels = _labels}) => [
  for (final label in labels)
    PrismTab(
      label: label,
      icon: SizedBox(key: ValueKey('icon-$label'), width: 25, height: 25),
    ),
  if (search)
    const PrismTab(
      label: 'Search',
      icon: SizedBox(width: 25, height: 25),
      role: PrismTabRole.search,
    ),
];

void _window(WidgetTester tester, Size size, FakeViewPadding padding) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}

void _iPhone(WidgetTester tester) => _window(
  tester,
  const Size(402, 874),
  const FakeViewPadding(top: 62, bottom: 34),
);

void _iPad(WidgetTester tester) =>
    _window(tester, const Size(1024, 768), FakeViewPadding.zero);

void _foldedDuo(WidgetTester tester) => _window(
  tester,
  const Size(466, 678),
  const FakeViewPadding(right: 84, bottom: 34),
);

class _Selection extends InheritedWidget {
  const new({
    required this.tabs,
    required this.selected,
    required this.minimized,
    required this.onSelected,
    required super.child,
  });

  final List<PrismTab> tabs;
  final int selected;
  final bool minimized;
  final ValueChanged<int> onSelected;

  static _Selection of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Selection>()!;

  @override
  bool updateShouldNotify(_Selection oldWidget) =>
      tabs != oldWidget.tabs ||
      selected != oldWidget.selected ||
      minimized != oldWidget.minimized;
}

class _BarScope extends InheritedWidget {
  const new({required super.child});

  @override
  bool updateShouldNotify(_BarScope oldWidget) => false;
}

class _WrappedBar extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final selection = _Selection.of(context);
    return _BarScope(
      child: PrismTabBar(
        tabs: selection.tabs,
        selectedIndex: selection.selected,
        minimized: selection.minimized,
        onSelected: selection.onSelected,
      ),
    );
  }
}

class _OtherWrappedBar extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => _BarScope(
    child: PrismTabBar(
      tabs: _tabs(labels: const ['Inbox', 'Sent']),
      selectedIndex: 0,
      onSelected: (_) {},
    ),
  );
}

class _App extends StatefulWidget {
  const new({
    required this.wrapped,
    this.tabs,
    this.selected = 0,
    this.minimized = false,
    this.behavior = PrismTabBarMinimizeBehavior.never,
    this.placement = PrismTabBarPlacement.automatic,
    this.search,
    this.accessory = false,
    this.toolbar = const [],
    this.scroll,
  });

  final bool wrapped;
  final List<PrismTab>? tabs;
  final int selected;
  final bool minimized;
  final PrismTabBarMinimizeBehavior behavior;
  final PrismTabBarPlacement placement;
  final PrismTabBarSearch? search;
  final bool accessory;
  final List<PrismToolbarContent> toolbar;
  final ScrollController? scroll;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  late List<PrismTab> tabs = widget.tabs ?? _tabs();
  late int selected = widget.selected;
  final selections = <int>[];
  late Widget _wrappedApp = _app(const _WrappedBar());

  void _select(int index) {
    selections.add(index);
    setState(() => selected = index);
  }

  void replaceTabs(List<PrismTab> value) => setState(() {
    tabs = value;
    selected = 0;
  });

  void replaceBar(Widget? bar) => setState(() => _wrappedApp = _app(bar));

  Widget _app(Widget? bar) => CupertinoApp(
    home: PrismScaffold(
      scrollController: widget.scroll,
      tabBarMinimizeBehavior: widget.behavior,
      tabBarPlacement: widget.placement,
      tabBarSearch: widget.search,
      tabBarAccessory: widget.accessory
          ? const SizedBox.expand(key: _contentKey)
          : null,
      toolbar: widget.toolbar,
      tabBar: bar,
      body: widget.scroll == null ? const SizedBox.expand() : null,
      slivers: widget.scroll == null
          ? null
          : const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
    ),
  );

  @override
  Widget build(BuildContext context) => widget.wrapped
      ? _Selection(
          tabs: tabs,
          selected: selected,
          minimized: widget.minimized,
          onSelected: _select,
          child: _wrappedApp,
        )
      : _app(
          PrismTabBar(
            tabs: tabs,
            selectedIndex: selected,
            minimized: widget.minimized,
            onSelected: _select,
          ),
        );
}

_AppState _state(WidgetTester tester) =>
    tester.state<_AppState>(find.byType(_App));

PrismTabBarAccessoryPlacement _accessoryPlacement(WidgetTester tester) =>
    PrismTabBarAccessoryPlacement.of(tester.element(find.byKey(_contentKey)));

PrismTabBar _sidebarTabs(WidgetTester tester) =>
    tester.widget<PrismSidebar>(find.byType(PrismSidebar)).tabBar;

void main() {
  for (final wrapped in [false, true]) {
    final bar = wrapped ? 'wrapped bar' : 'bare bar';

    group(bar, () {
      testWidgets('scrolling down minimizes the bar', (tester) async {
        _iPhone(tester);
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          _App(
            wrapped: wrapped,
            scroll: scroll,
            behavior: PrismTabBarMinimizeBehavior.onScrollDown,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(_minimizedKey), findsNothing);
        final gesture = await tester.startGesture(const Offset(200, 400));
        for (var i = 0; i < 100; i++) {
          await gesture.moveBy(const Offset(0, -1));
          await tester.pump(const Duration(milliseconds: 8));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byKey(_minimizedKey), findsOneWidget);
      }, variant: _iOS);

      testWidgets('the accessory moves inline beside the minimized bar', (
        tester,
      ) async {
        _iPhone(tester);
        await tester.pumpWidget(
          _App(wrapped: wrapped, accessory: true, minimized: true),
        );
        expect(
          _accessoryPlacement(tester),
          PrismTabBarAccessoryPlacement.inline,
          reason: 'inline from the first frame',
        );
        await tester.pumpAndSettle();
        expect(
          _accessoryPlacement(tester),
          PrismTabBarAccessoryPlacement.inline,
        );
      }, variant: _iOS);

      testWidgets('the search tab opens the field and closing re-selects the '
          'previous tab', (tester) async {
        _iPhone(tester);
        await tester.pumpWidget(
          _App(
            wrapped: wrapped,
            tabs: _tabs(search: true),
            search: const PrismTabBarSearch(placeholder: 'Find'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(_fieldKey), findsNothing);
        await tester.tap(find.byKey(_searchKey));
        await tester.pump();
        expect(
          find.byKey(_fieldKey),
          findsOneWidget,
          reason: 'the field opens in the frame the selection changes',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(_closeKey));
        await tester.pumpAndSettle();
        expect(_state(tester).selections, [4, 0]);
        expect(find.byKey(_fieldKey), findsNothing);
      }, variant: _iOS);

      testWidgets('a selected search tab shows the field from the first '
          'frame', (tester) async {
        _iPhone(tester);
        await tester.pumpWidget(
          _App(
            wrapped: wrapped,
            tabs: _tabs(search: true),
            selected: 4,
            search: const PrismTabBarSearch(placeholder: 'Find'),
          ),
        );
        expect(find.byKey(_fieldKey), findsOneWidget);
      }, variant: _iOS);

      testWidgets('a regular width moves the tabs into the sidebar from the '
          'first frame', (tester) async {
        _iPad(tester);
        await tester.pumpWidget(
          _App(wrapped: wrapped, placement: PrismTabBarPlacement.sidebar),
        );
        expect(find.byType(PrismSidebar), findsOneWidget);
        expect(find.byType(PrismTabBar), findsNothing);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Library'));
        await tester.pump();
        expect(_state(tester).selections, [1]);
        expect(_sidebarTabs(tester).selectedIndex, 1);
      });

      testWidgets('the rail folds the toolbar around the tabs', (tester) async {
        _foldedDuo(tester);
        PrismToolbarItem item(String label) => PrismToolbarItem(
          icon: const Icon(CupertinoIcons.star),
          label: label,
          onPressed: () {},
        );
        await tester.pumpWidget(
          _App(
            wrapped: wrapped,
            toolbar: [
              PrismToolbarGroup(items: [item('Filter'), item('Sort')]),
              PrismToolbarGroup(
                items: [item('Share'), item('Save'), item('Pin')],
              ),
            ],
          ),
        );
        expect(find.bySemanticsLabel('More'), findsOneWidget);
        expect(find.bySemanticsLabel('Pin'), findsNothing);
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('More'), findsOneWidget);
        expect(find.bySemanticsLabel('Filter'), findsOneWidget);
      });
    });
  }

  group('wrapped bar', () {
    testWidgets('follows the wrapper when only the wrapper rebuilds', (
      tester,
    ) async {
      _iPad(tester);
      await tester.pumpWidget(
        const _App(wrapped: true, placement: PrismTabBarPlacement.sidebar),
      );
      await tester.pumpAndSettle();
      _state(tester).replaceTabs(_tabs(labels: const ['Mail', 'Notes']));
      await tester.pump();
      expect(_sidebarTabs(tester).tabs.map((tab) => tab.label), [
        'Mail',
        'Notes',
      ]);
      expect(find.text('Mail'), findsOneWidget);
    });

    testWidgets('follows a different wrapper', (tester) async {
      _iPad(tester);
      await tester.pumpWidget(
        const _App(wrapped: true, placement: PrismTabBarPlacement.sidebar),
      );
      await tester.pumpAndSettle();
      _state(tester).replaceBar(const _OtherWrappedBar());
      await tester.pump();
      expect(_sidebarTabs(tester).tabs.map((tab) => tab.label), [
        'Inbox',
        'Sent',
      ]);
      expect(find.text('Home'), findsNothing);
    });

    testWidgets('catches up with a bar built during layout', (tester) async {
      _iPad(tester);
      await tester.pumpWidget(
        const _App(wrapped: true, placement: PrismTabBarPlacement.sidebar),
      );
      _state(
        tester,
      ).replaceBar(LayoutBuilder(builder: (context, _) => const _WrappedBar()));
      await tester.pumpAndSettle();
      expect(find.byType(PrismSidebar), findsOneWidget);
      await tester.tap(find.text('Browse'));
      await tester.pumpAndSettle();
      expect(_sidebarTabs(tester).selectedIndex, 2);
    });

    testWidgets('lets the accessory go when the bar is removed', (
      tester,
    ) async {
      _iPhone(tester);
      await tester.pumpWidget(
        const _App(wrapped: true, accessory: true, minimized: true),
      );
      await tester.pumpAndSettle();
      expect(_accessoryPlacement(tester), PrismTabBarAccessoryPlacement.inline);
      _state(tester).replaceBar(null);
      await tester.pumpAndSettle();
      expect(
        _accessoryPlacement(tester),
        PrismTabBarAccessoryPlacement.expanded,
      );
      expect(tester.takeException(), isNull);
    }, variant: _iOS);
  });

  testWidgets('a tab bar feature without a PrismTabBar asserts', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: PrismScaffold(
          tabBarAccessory: SizedBox.expand(),
          tabBar: SizedBox(height: 50),
          body: SizedBox.expand(),
        ),
      ),
    );
    expect(
      tester.takeException(),
      isA<AssertionError>().having(
        (error) => error.message,
        'message',
        contains('built no PrismTabBar'),
      ),
    );
  });
}
