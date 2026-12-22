import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';

import '../support/navigation.dart';
import '../support/view.dart';

const _tabs = [
  PrismTab(label: 'First', icon: Icon(CupertinoIcons.house)),
  PrismTab(label: 'Second', icon: Icon(CupertinoIcons.star)),
];

void main() {
  double edge(WidgetTester tester) => tester
      .widget<PrismScrollEdge>(
        find.byWidgetPredicate(
          (widget) => widget is PrismScrollEdge && widget.edge == PrismEdge.top,
        ),
      )
      .progress;

  bool tabBarMinimized(WidgetTester tester) => tester
      .element(find.byType(PrismTabBar))
      .getInheritedWidgetOfExactType<PrismChrome>()!
      .tabBarMinimized;

  Future<ValueNotifier<int>> pumpHost(
    WidgetTester tester, {
    required List<Widget> pages,
    ValueChanged<int>? onSelected,
    PrismTabBarMinimizeBehavior minimize = PrismTabBarMinimizeBehavior.never,
    GlobalKey<NavigatorState>? navigator,
    List<PrismHapticKind>? haptics,
  }) async {
    phone(tester);
    final selected = ValueNotifier(0);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        navigatorKey: navigator,
        home: PrismTheme(
          data: PrismThemeData(
            haptics: PrismHaptics((_, event) => haptics?.add(event.kind)),
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: selected,
            builder: (context, index, _) => PrismScaffold(
              tabBarMinimizeBehavior: minimize,
              tabBar: PrismTabBar(
                selectedIndex: index,
                onSelected: onSelected ?? (next) => selected.value = next,
                tabs: _tabs,
              ),
              tabs: pages,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return selected;
  }

  testWidgets('a tab page builds the first time it is selected and then '
      'stays alive', (tester) async {
    final builds = <String, int>{};
    final selected = await pumpHost(
      tester,
      pages: [
        _Page('Inbox', builds: builds),
        _Page('Archive', builds: builds),
      ],
    );
    expect(builds, {'Inbox': 1});
    expect(find.text('Archive 0', skipOffstage: false), findsNothing);

    selected.value = 1;
    await tester.pumpAndSettle();
    expect(builds, {'Inbox': 1, 'Archive': 1});
    expect(find.text('Archive 0'), findsOneWidget);
    expect(find.text('Inbox 0'), findsNothing);
    expect(find.text('Inbox 0', skipOffstage: false), findsOneWidget);

    selected.value = 0;
    await tester.pumpAndSettle();
    expect(builds, {'Inbox': 1, 'Archive': 1});
    expect(find.text('Inbox 0'), findsOneWidget);
  });

  testWidgets('the app owns the selection', (tester) async {
    final requests = <int>[];
    final selected = await pumpHost(
      tester,
      onSelected: requests.add,
      pages: [const _Page('Inbox'), const _Page('Archive')],
    );
    await tester.tap(find.bySemanticsLabel('Second').last);
    await tester.pumpAndSettle();
    expect(requests, [1]);
    expect(find.text('Inbox 0'), findsOneWidget);
    expect(find.text('Archive 0', skipOffstage: false), findsNothing);

    selected.value = 1;
    await tester.pumpAndSettle();
    expect(find.text('Archive 0'), findsOneWidget);
  });

  testWidgets('a hidden tab scrolling never moves the bar', (tester) async {
    final lists = [ScrollController(), ScrollController()];
    for (final controller in lists) {
      addTearDown(controller.dispose);
    }
    final selected = await pumpHost(
      tester,
      pages: [
        _Page('Inbox', controller: lists[0]),
        _Page('Archive', controller: lists[1]),
      ],
    );
    selected.value = 1;
    await tester.pumpAndSettle();
    selected.value = 0;
    await tester.pumpAndSettle();

    lists[1].jumpTo(600);
    await tester.pumpAndSettle();
    expect(edge(tester), 0);

    lists[0].jumpTo(600);
    await tester.pumpAndSettle();
    expect(edge(tester), greaterThan(0));
  }, variant: iOS);

  testWidgets('each tab gets its scroll edge and tab bar back on the frame '
      'it returns', (tester) async {
    final lists = [ScrollController(), ScrollController()];
    for (final controller in lists) {
      addTearDown(controller.dispose);
    }
    final selected = await pumpHost(
      tester,
      minimize: PrismTabBarMinimizeBehavior.onScrollDown,
      pages: [
        _Page('Inbox', controller: lists[0]),
        _Page('Archive', controller: lists[1]),
      ],
    );
    final gesture = await tester.startGesture(const Offset(200, 500));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(edge(tester), greaterThan(0));
    expect(tabBarMinimized(tester), isTrue);

    selected.value = 1;
    await tester.pump();
    await tester.pump();
    expect(edge(tester), 0);
    expect(tabBarMinimized(tester), isFalse);
    await tester.pumpAndSettle();

    selected.value = 0;
    await tester.pump();
    expect(edge(tester), greaterThan(0));
    expect(tabBarMinimized(tester), isTrue);
  }, variant: iOS);

  testWidgets('a hidden bar comes back hidden after a tab whose bar never '
      'hides', (tester) async {
    final list = ScrollController();
    addTearDown(list.dispose);
    final selected = await pumpHost(
      tester,
      pages: [
        _Page(
          'Inbox',
          controller: list,
          minimization: PrismMinimizationBehavior.onScrollDown,
        ),
        const _Page('Archive', minimization: PrismMinimizationBehavior.never),
      ],
    );
    double hidden() => tester
        .widget<NavigationBarPresence>(find.byType(NavigationBarPresence).first)
        .progress
        .value;
    list.jumpTo(900);
    await tester.pumpAndSettle();
    expect(hidden(), 1);

    selected.value = 1;
    await tester.pumpAndSettle();
    expect(hidden(), 0);

    selected.value = 0;
    await tester.pumpAndSettle();
    expect(hidden(), 1);
  }, variant: iOS);

  testWidgets('a scaffold that stops hosting tabs refreshes its own body', (
    tester,
  ) async {
    phone(tester);
    var refreshed = 0;
    Widget host({required bool tabs}) => CupertinoApp(
      home: PrismScaffold(
        title: const Text('Feed'),
        onRefresh: () async => refreshed++,
        tabBar: PrismTabBar(selectedIndex: 0, onSelected: (_) {}, tabs: _tabs),
        tabs: tabs ? const [_Page('Inbox'), _Page('Archive')] : null,
        body: tabs ? null : const _Page('Inbox'),
      ),
    );
    await tester.pumpWidget(host(tabs: true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(host(tabs: false));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Inbox 2'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  }, variant: iOS);

  testWidgets('a refresh stays with its tab and plays its haptic only while '
      'that tab shows', (tester) async {
    final haptics = <PrismHapticKind>[];
    final refresh = PrismRefreshController();
    addTearDown(refresh.dispose);
    var pending = Completer<bool>();
    final selected = await pumpHost(
      tester,
      haptics: haptics,
      pages: [
        _Page(
          'Inbox',
          refreshController: refresh,
          onRefresh: () => pending.future,
        ),
        const _Page('Archive'),
      ],
    );
    final refreshing = find.bySemanticsLabel('Refreshing');
    unawaited(refresh.refresh());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(refreshing, findsOneWidget);

    selected.value = 1;
    await tester.pump();
    await tester.pump();
    expect(refreshing, findsNothing);
    expect(refresh.isRefreshing, isTrue);

    selected.value = 0;
    await tester.pump();
    expect(refreshing, findsOneWidget);

    selected.value = 1;
    await tester.pump();
    haptics.clear();
    pending.complete(true);
    await finishRefresh(tester);
    expect(haptics, isEmpty);
    expect(refresh.isRefreshing, isFalse);

    selected.value = 0;
    await tester.pumpAndSettle();
    expect(refreshing, findsNothing);

    pending = Completer<bool>();
    unawaited(refresh.refresh());
    await tester.pump();
    pending.complete(true);
    await finishRefresh(tester);
    expect(haptics, contains(PrismHapticKind.refreshSucceeded));
    expect(tester.takeException(), isNull);
  }, variant: iOS);

  testWidgets('reselecting a tab reaches only that tab', (tester) async {
    final reselections = <String, int>{};
    final selected = await pumpHost(
      tester,
      pages: [
        _Page('Inbox', reselections: reselections),
        _Page('Archive', reselections: reselections),
      ],
    );
    selected.value = 1;
    await tester.pumpAndSettle();
    selected.value = 0;
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('First').last);
    await tester.pumpAndSettle();
    expect(reselections, {'Inbox': 1});
  });

  testWidgets("a tab navigator's first page declares the bar, and a page "
      'pushed on that navigator draws a warning once', (tester) async {
    final branch = GlobalKey<NavigatorState>();
    await pumpHost(
      tester,
      pages: [
        Navigator(
          key: branch,
          onGenerateRoute: (_) =>
              CupertinoPageRoute<void>(builder: (_) => const _Page('Inbox')),
        ),
        const _Page('Archive'),
      ],
    );
    expect(find.text('Inbox'), findsWidgets);
    expect(find.byKey(const ValueKey('top-actions')), findsOneWidget);

    final printed = <String>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    addTearDown(() => debugPrint = print);
    for (final title in ['Message', 'Reply']) {
      branch.currentState!.push<void>(
        CupertinoPageRoute(
          builder: (_) =>
              PrismScaffold(title: Text(title), body: const SizedBox.expand()),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(printed.where((m) => m.contains('root navigator')), hasLength(1));
  });

  testWidgets('a status bar tap scrolls only the shown tab, through its own '
      'primary scroll controller', (tester) async {
    final selected = await pumpHost(
      tester,
      pages: [
        Navigator(
          onGenerateRoute: (_) =>
              CupertinoPageRoute<void>(builder: (_) => const _Page('Inbox')),
        ),
        const _Page('Archive'),
      ],
    );
    selected.value = 1;
    await tester.pumpAndSettle();
    selected.value = 0;
    await tester.pumpAndSettle();
    ScrollableState list(String name) => tester.state<ScrollableState>(
      find
          .ancestor(
            of: find.text('$name 0', skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          )
          .first,
    );
    final (inbox, archive) = (list('Inbox'), list('Archive'));
    for (final scrollable in [inbox, archive]) {
      scrollable.position.jumpTo(500);
    }
    await tester.pumpAndSettle();

    tester.simulateStatusBarTap();
    await tester.pumpAndSettle();
    expect(inbox.position.pixels, 0);
    expect(archive.position.pixels, 500);
  }, variant: iOS);

  testWidgets("a tab's first visit keeps the previous tab for a frame, then "
      'swaps its bar and scroll edge together', (tester) async {
    final selected = await pumpHost(
      tester,
      pages: [const _Page('Inbox'), const _Page('Archive', scrollEdge: false)],
    );
    final topEdge = find.byWidgetPredicate(
      (widget) => widget is PrismScrollEdge && widget.edge == PrismEdge.top,
    );
    expect(topEdge, findsOneWidget);

    selected.value = 1;
    await tester.pump();
    expect(find.text('Archive 0'), findsNothing);
    expect(topEdge, findsOneWidget);

    await tester.pump();
    expect(find.text('Archive 0'), findsOneWidget);
    expect(topEdge, findsNothing);
  });

  testWidgets('a title still fading out stays with its tab', (tester) async {
    final titled = ValueNotifier(true);
    addTearDown(titled.dispose);
    final selected = await pumpHost(
      tester,
      pages: [
        ValueListenableBuilder<bool>(
          valueListenable: titled,
          builder: (context, shown, _) => PrismScaffold(
            title: shown ? const Text('Inbox') : null,
            toolbar: [
              PrismToolbarItem(
                label: 'Edit',
                icon: const Icon(CupertinoIcons.pencil),
                onPressed: () {},
              ),
            ],
            body: const SizedBox.expand(),
          ),
        ),
        const PrismScaffold(body: SizedBox.expand()),
      ],
    );
    titled.value = false;
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Inbox'), findsOneWidget);

    selected.value = 1;
    await tester.pump();
    await tester.pump();
    expect(find.text('Inbox'), findsNothing);
  });

  testWidgets('pages that are not scaffolds keep the host bar mounted', (
    tester,
  ) async {
    phone(tester);
    final selected = ValueNotifier(0);
    addTearDown(selected.dispose);
    var mounts = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: ValueListenableBuilder<int>(
          valueListenable: selected,
          builder: (context, index, _) => PrismScaffold(
            title: const Text('Host'),
            accessory: _Mounts(onMount: () => mounts++),
            tabBar: PrismTabBar(
              selectedIndex: index,
              onSelected: (next) => selected.value = next,
              tabs: _tabs,
            ),
            tabs: const [SizedBox.expand(), SizedBox.expand()],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final index in [1, 0, 1]) {
      selected.value = index;
      await tester.pumpAndSettle();
    }
    expect(mounts, 1);
  });

  testWidgets('switching tabs shows and hides the title on one frame', (
    tester,
  ) async {
    final selected = await pumpHost(
      tester,
      pages: [
        const PrismScaffold(title: Text('Inbox'), body: SizedBox.expand()),
        const PrismScaffold(body: SizedBox.expand()),
      ],
    );

    selected.value = 1;
    await tester.pump();
    expect(find.text('Inbox'), findsNothing);

    selected.value = 0;
    await tester.pump();
    expect(
      tester
          .widget<PrismContentPresence>(
            find
                .ancestor(
                  of: find.text('Inbox'),
                  matching: find.byType(PrismContentPresence),
                )
                .first,
          )
          .presence,
      1,
    );
  });

  testWidgets('switching tabs replaces the toolbar on one frame and a pushed '
      'page still takes it in flight', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final selected = await pumpHost(
      tester,
      navigator: navigator,
      pages: [
        const _Page('Inbox', action: CupertinoIcons.star),
        const _Page('Archive', action: CupertinoIcons.mail),
      ],
    );
    Finder action(IconData icon) => find.descendant(
      of: find.byKey(const ValueKey('top-actions')),
      matching: find.byIcon(icon),
    );
    selected.value = 1;
    await tester.pumpAndSettle();
    selected.value = 0;
    await tester.pumpAndSettle();

    for (final (index, shown, hidden) in [
      (1, CupertinoIcons.mail, CupertinoIcons.star),
      (0, CupertinoIcons.star, CupertinoIcons.mail),
    ]) {
      selected.value = index;
      await tester.pump();
      expect(action(hidden), findsNothing);
      expect(PrismPresence.of(tester.element(action(shown))), 1);
    }
    await tester.pumpAndSettle();

    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => PrismScaffold(
          title: const Text('Message'),
          toolbar: [
            PrismToolbarItem(
              label: 'Reply',
              icon: const Icon(CupertinoIcons.reply),
              onPressed: () {},
            ),
          ],
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey(PrismToolbarFlightSlot.trailing)),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

class _Page extends StatefulWidget {
  const new(
    this.name, {
    this.builds,
    this.reselections,
    this.controller,
    this.refreshController,
    this.onRefresh,
    this.action,
    this.minimization,
    this.scrollEdge = true,
  });

  final String name;
  final Map<String, int>? builds;
  final Map<String, int>? reselections;
  final ScrollController? controller;
  final PrismRefreshController? refreshController;
  final Future<bool> Function()? onRefresh;
  final IconData? action;
  final PrismMinimizationBehavior? minimization;
  final bool scrollEdge;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  PrismTabReselection? _reselection;

  @override
  void initState() {
    super.initState();
    widget.builds?.update(widget.name, (n) => n + 1, ifAbsent: () => 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reselection?.removeListener(_reselected);
    _reselection = PrismTabReselection.maybeOf(context)
      ?..addListener(_reselected);
  }

  void _reselected() =>
      widget.reselections?.update(widget.name, (n) => n + 1, ifAbsent: () => 1);

  @override
  void dispose() {
    _reselection?.removeListener(_reselected);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrismScaffold(
    title: Text(widget.name),
    largeTitle: Text(widget.name),
    navigationBarStyle: PrismNavigationBarStyle(
      minimizationBehavior: widget.minimization,
    ),
    scrollController: widget.controller,
    scrollEdge: widget.scrollEdge,
    refreshController: widget.refreshController,
    onRefresh: widget.onRefresh,
    toolbar: [
      if (widget.action case final action?)
        PrismToolbarItem(
          label: widget.name,
          icon: Icon(action),
          onPressed: () {},
        ),
    ],
    body: ListView.builder(
      controller: widget.controller,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: 60,
      itemBuilder: (context, index) =>
          SizedBox(height: 44, child: Text('${widget.name} $index')),
    ),
  );
}

class _Mounts extends StatefulWidget implements PreferredSizeWidget {
  const new({required this.onMount});

  final VoidCallback onMount;

  @override
  Size get preferredSize => const Size.fromHeight(36);

  @override
  State<_Mounts> createState() => _MountsState();
}

class _MountsState extends State<_Mounts> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(height: 36);
}
