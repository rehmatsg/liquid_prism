import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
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

  const menu = PrismMenu(
    children: [
      PrismMenuAction<String>(id: 'archive', title: 'Archive', value: 'arch'),
    ],
  );
  const indicator = Size.square(52 / 3);
  final indicators = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.size == indicator,
  );

  void phone(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874)
      ..padding = const FakeViewPadding(top: 62, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
  }

  final bars =
      <
        String,
        Widget Function({
          required Widget title,
          Widget? largeTitle,
          PrismMenu? titleMenu,
          ValueChanged<Object?>? onSelected,
          ScrollController? scroll,
        })
      >{
        'scaffold':
            ({required title, largeTitle, titleMenu, onSelected, scroll}) =>
                PrismScaffold(
                  title: title,
                  largeTitle: largeTitle,
                  titleMenu: titleMenu,
                  onTitleMenuSelected: onSelected,
                  body: ListView(
                    controller: scroll,
                    children: const [SizedBox(height: 2000)],
                  ),
                ),
        'sliver app bar':
            ({required title, largeTitle, titleMenu, onSelected, scroll}) =>
                CustomScrollView(
                  controller: scroll,
                  slivers: [
                    PrismSliverAppBar(
                      title: title,
                      largeTitle: largeTitle,
                      titleMenu: titleMenu,
                      onTitleMenuSelected: onSelected,
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 2000)),
                  ],
                ),
      };

  for (final MapEntry(key: name, value: bar) in bars.entries) {
    testWidgets('$name inline title opens its menu and reports the value', (
      tester,
    ) async {
      phone(tester);
      final results = <Object?>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: bar(
            title: const Text('Inbox'),
            titleMenu: menu,
            onSelected: results.add,
          ),
        ),
      );
      expect(indicators, findsOneWidget);
      await tester.tap(find.text('Inbox'));
      await tester.pump();
      expect(platform.shows, hasLength(1));
      expect(platform.shows.single.anchor['type'], 'rect');
      final id = platform.shows.single.menuId;
      platform
        ..emit(PrismMenuActionEvent(menuId: id, actionId: 'archive'))
        ..emit(PrismMenuDismissed(menuId: id));
      await tester.pump();
      expect(results, ['arch']);

      await tester.tap(indicators);
      await tester.pump();
      expect(platform.shows, hasLength(2));
    });

    testWidgets('$name inline title menu is one heading button', (
      tester,
    ) async {
      phone(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        CupertinoApp(
          home: bar(title: const Text('Inbox'), titleMenu: menu),
        ),
      );
      final node = tester.getSemantics(find.bySemanticsLabel('Inbox'));
      expect(
        node,
        matchesSemantics(
          label: 'Inbox',
          isButton: true,
          isHeader: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(node.headingLevel, 1);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pump();
      expect(platform.shows, hasLength(1));
      semantics.dispose();
    });

    testWidgets('$name measures the indicator with the centred title', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        CupertinoApp(
          home: bar(title: const Text('Inbox'), titleMenu: menu),
        ),
      );
      final text = tester.getRect(find.text('Inbox'));
      final circle = tester.getRect(indicators);
      expect(circle.left - text.right, closeTo(8, .01));
      expect(circle.center.dy, closeTo(text.center.dy, .5));
      expect((text.left + circle.right) / 2, closeTo(201, .5));
    });

    testWidgets('$name truncates the title before the indicator', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        CupertinoApp(
          home: bar(
            title: const Text(
              'A very long mailbox name that cannot fit in the bar',
            ),
            titleMenu: menu,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.textContaining('A very long'),
      );
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(tester.getRect(indicators).right, lessThanOrEqualTo(402 - 16));
    });

    testWidgets('$name large title has no indicator and opens nothing', (
      tester,
    ) async {
      phone(tester);
      final semantics = tester.ensureSemantics();
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: bar(
            title: const Text('Inline'),
            largeTitle: const Text('Large'),
            titleMenu: menu,
            scroll: scroll,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Large')),
        matchesSemantics(label: 'Large', isHeader: true),
      );
      final large = tester.getRect(find.text('Large'));
      for (final element in indicators.evaluate()) {
        final circle = tester.getRect(find.byWidget(element.widget));
        expect(circle.overlaps(large.inflate(16)), isFalse);
      }
      await tester.tap(find.text('Large'));
      await tester.pump();
      expect(platform.shows, isEmpty);

      scroll.jumpTo(200);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.bySemanticsLabel('Inline')),
        matchesSemantics(
          label: 'Inline',
          isButton: true,
          isHeader: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(find.text('Inline'));
      await tester.pump();
      expect(platform.shows, hasLength(1));
      semantics.dispose();
    });

    testWidgets('$name without a title menu keeps a plain heading', (
      tester,
    ) async {
      phone(tester);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        CupertinoApp(home: bar(title: const Text('Inbox'))),
      );
      expect(indicators, findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Inbox')),
        matchesSemantics(label: 'Inbox', isHeader: true),
      );
      semantics.dispose();
    });
  }

  testWidgets('a glass PrismTitle keeps its own action over a title menu', (
    tester,
  ) async {
    phone(tester);
    var pressed = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: PrismTitle(
            onPressed: () => pressed++,
            child: const Text('Me'),
          ),
          titleMenu: menu,
          body: const SizedBox.expand(),
        ),
      ),
    );
    expect(indicators, findsNothing);
    await tester.tap(find.text('Me'));
    await tester.pump();
    expect(pressed, 1);
    expect(platform.shows, isEmpty);
  });
}
