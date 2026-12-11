import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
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

  const showMenu = CustomSemanticsAction(label: 'Show menu');
  final navigator = GlobalKey<NavigatorState>();

  Widget app({PrismToolbarStyle? toolbar, String? rootTitle = 'Inbox'}) =>
      CupertinoApp(
        navigatorKey: navigator,
        builder: (context, child) => PrismTheme(
          data: PrismThemeData(toolbar: toolbar),
          child: child!,
        ),
        home: PrismScaffold(
          historyTitle: rootTitle,
          body: const Center(child: Text('Root')),
        ),
      );

  Future<void> push(
    WidgetTester tester,
    Widget page, {
    String? routeTitle,
    String? name,
  }) async {
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        title: routeTitle,
        settings: RouteSettings(name: name),
        builder: (_) => page,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pushStack(WidgetTester tester) async {
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Mailboxes'))),
      routeTitle: 'Mailboxes',
    );
    await push(
      tester,
      const PrismScaffold(
        historyTitle: 'Thread',
        body: Center(child: Text('Thread')),
      ),
    );
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Message'))),
    );
  }

  List<Map<String, Object?>> shownItems() => [
    for (final item in platform.shows.last.menu['items']! as List<Object?>)
      item! as Map<String, Object?>,
  ];

  void select(String title) {
    final menuId = platform.shows.last.menuId;
    final item = shownItems().firstWhere((item) => item['title'] == title);
    platform
      ..emit(
        PrismMenuActionEvent(menuId: menuId, actionId: item['id']! as String),
      )
      ..emit(PrismMenuDismissed(menuId: menuId));
  }

  testWidgets('a long press lists the earlier pages, nearest first', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await pushStack(tester);

    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(platform.shows, hasLength(1));
    expect(platform.shows.single.anchor['type'], 'rect');
    expect(shownItems().map((item) => item['title']), [
      'Thread',
      'Mailboxes',
      'Inbox',
    ]);
    expect(find.text('Message'), findsOneWidget);
  });

  testWidgets('choosing a page pops back to it', (tester) async {
    await tester.pumpWidget(app());
    await pushStack(tester);

    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    select('Mailboxes');
    await tester.pumpAndSettle();
    expect(find.text('Mailboxes'), findsOneWidget);
    expect(find.text('Thread'), findsNothing);
    expect(find.text('Message'), findsNothing);
    expect(navigator.currentState!.canPop(), isTrue);

    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Inbox']);
  });

  testWidgets('a tap still pops one page', (tester) async {
    await tester.pumpWidget(app());
    await pushStack(tester);
    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Thread'), findsOneWidget);
    expect(platform.shows, isEmpty);
  });

  testWidgets('the history is a show-menu action on the back button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app());
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Detail'))),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Back'));
    expect(
      node,
      matchesSemantics(
        label: 'Back',
        textDirection: TextDirection.ltr,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasLongPressAction: true,
        customActions: const [showMenu],
      ),
    );
    node.owner!.performAction(
      node.id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(showMenu),
    );
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Inbox']);
    semantics.dispose();
  });

  testWidgets('untitled pages are left out; route names are not titles', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app(rootTitle: null));
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Detail'))),
      name: '/detail',
    );
    await push(tester, const PrismScaffold(body: Center(child: Text('Leaf'))));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Back')),
      isNot(matchesSemantics(customActions: const [showMenu])),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(platform.shows, isEmpty);
    semantics.dispose();
  });

  testWidgets('the toolbar style opts out', (tester) async {
    await tester.pumpWidget(
      app(toolbar: const PrismToolbarStyle(showsBackHistory: false)),
    );
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Detail'))),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(platform.shows, isEmpty);
  });

  testWidgets('a custom menu replaces the history', (tester) async {
    var chosen = 0;
    await tester.pumpWidget(app());
    await push(
      tester,
      PrismScaffold(
        leading: PrismBackButton(
          menu: PrismMenu(
            children: [
              PrismMenuAction<Object?>(
                title: 'Start over',
                onSelected: () => chosen++,
              ),
            ],
          ),
        ),
        body: const Center(child: Text('Detail')),
      ),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Start over']);
    select('Start over');
    await tester.pumpAndSettle();
    expect(chosen, 1);
    expect(find.text('Detail'), findsOneWidget);
  });

  testWidgets('a custom menu delivers its action values', (tester) async {
    final chosen = <Object?>[];
    await tester.pumpWidget(app());
    await push(
      tester,
      PrismScaffold(
        leading: PrismBackButton(
          menu: const PrismMenu(
            children: [
              PrismMenuAction<String>(title: 'Archive', value: 'archive'),
            ],
          ),
          onSelected: chosen.add,
        ),
        body: const Center(child: Text('Detail')),
      ),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    select('Archive');
    await tester.pumpAndSettle();
    expect(chosen, ['archive']);
    expect(find.text('Detail'), findsOneWidget);
  });

  testWidgets('a fullscreen dialog close button has no history', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            const PrismScaffold(body: Center(child: Text('Compose'))),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.bySemanticsLabel('Close'));
    await tester.pump();
    expect(platform.shows, isEmpty);
  });

  testWidgets('a page that blocks popping keeps the stack', (tester) async {
    final attempts = <bool>[];
    await tester.pumpWidget(app());
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Detail'))),
    );
    await push(
      tester,
      PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) => attempts.add(didPop),
        child: const PrismScaffold(body: Center(child: Text('Draft'))),
      ),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    select('Inbox');
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    expect(attempts, [false]);
  });

  testWidgets('a sliver app bar names its page', (tester) async {
    await tester.pumpWidget(app());
    await push(
      tester,
      const CustomScrollView(
        slivers: [
          PrismSliverAppBar(historyTitle: 'Library', title: Text('Library')),
          SliverToBoxAdapter(child: Text('Shelf')),
        ],
      ),
    );
    await push(
      tester,
      const CustomScrollView(
        slivers: [
          PrismSliverAppBar(title: Text('Book')),
          SliverToBoxAdapter(child: Text('Pages')),
        ],
      ),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Library', 'Inbox']);
  });

  testWidgets('a history title set back to null names the page no more', (
    tester,
  ) async {
    final title = ValueNotifier<String?>('Thread');
    addTearDown(title.dispose);
    await tester.pumpWidget(app());
    await push(
      tester,
      ValueListenableBuilder<String?>(
        valueListenable: title,
        builder: (context, value, _) => PrismScaffold(
          historyTitle: value,
          body: const Center(child: Text('Thread')),
        ),
      ),
    );
    title.value = null;
    await tester.pump();
    await push(
      tester,
      const PrismScaffold(body: Center(child: Text('Message'))),
    );
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Inbox']);
  });

  testWidgets('an untitled scaffold keeps its sliver app bar title', (
    tester,
  ) async {
    final revision = ValueNotifier<int>(0);
    addTearDown(revision.dispose);
    await tester.pumpWidget(app());
    await push(
      tester,
      ValueListenableBuilder<int>(
        valueListenable: revision,
        builder: (context, value, _) => PrismScaffold(
          body: const CustomScrollView(
            slivers: [
              PrismSliverAppBar(
                historyTitle: 'Library',
                title: Text('Library'),
              ),
              SliverToBoxAdapter(child: Text('Shelf')),
            ],
          ),
          bottomBar: Text('Revision $value'),
        ),
      ),
    );
    revision.value++;
    await tester.pump();
    await push(tester, const PrismScaffold(body: Center(child: Text('Book'))));
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pump();
    expect(shownItems().map((item) => item['title']), ['Library', 'Inbox']);
  });

  testWidgets('without native menus the history opens the fallback popup', (
    tester,
  ) async {
    PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(app());
    await pushStack(tester);
    await tester.longPress(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(platform.shows, isEmpty);
    await tester.tap(find.text('Inbox').last);
    await tester.pumpAndSettle();
    expect(find.text('Root'), findsOneWidget);
    expect(navigator.currentState!.canPop(), isFalse);
  });
}
