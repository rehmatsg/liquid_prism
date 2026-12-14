import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import '../support/view.dart';

const _anchor = Key('content top');
const _large = Key('large title');
const _rows = [
  SliverToBoxAdapter(
    child: SizedBox(
      height: 2400,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(key: _anchor, height: 1),
      ),
    ),
  ),
];

Widget _page(
  ScrollController controller, {
  required bool sliver,
  required Widget title,
  Widget? largeTitle,
  Widget? subtitle,
  PrismNavigationBarStyle? style,
}) => CupertinoApp(
  home: sliver
      ? CustomScrollView(
          controller: controller,
          slivers: [
            PrismSliverAppBar(
              title: title,
              largeTitle: largeTitle,
              subtitle: subtitle,
              navigationBarStyle: style,
              scrollEdge: false,
            ),
            ..._rows,
          ],
        )
      : PrismScaffold(
          scrollController: controller,
          title: title,
          largeTitle: largeTitle,
          subtitle: subtitle,
          navigationBarStyle: style,
          scrollEdge: false,
          slivers: _rows,
        ),
);

void _duo(WidgetTester tester, {bool rail = true}) {
  final padding = FakeViewPadding(
    right: rail ? 84 : 0,
    top: rail ? 0 : 82,
    bottom: 34,
  );
  window(tester, (size: const Size(466, 678), padding: padding));
}

TextStyle _style(WidgetTester tester, String title) =>
    DefaultTextStyle.of(tester.element(find.text(title))).style;

void main() {
  testWidgets('Duo accessory keeps its body gap beside rail tabs', (
    tester,
  ) async {
    _duo(tester);
    const accessory = Key('page tabs');
    for (final spacing in <double?>[null, 0]) {
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Applications'),
            navigationBarStyle: PrismNavigationBarStyle(
              contentSpacing: spacing,
            ),
            accessory: const PreferredSize(
              preferredSize: Size.fromHeight(38),
              child: SizedBox(key: accessory),
            ),
            tabBar: PrismTabBar(
              tabs: const [
                PrismTab(label: 'Home', icon: Icon(CupertinoIcons.home)),
                PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
              ],
              selectedIndex: 1,
              onSelected: (_) {},
            ),
            slivers: _rows,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byKey(_anchor)).dy -
            tester.getBottomLeft(find.byKey(accessory)).dy,
        spacing ?? 16,
      );
    }
  });

  testWidgets('a caller-owned body scrolls once in both directions', (
    tester,
  ) async {
    _duo(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: const Text('Library'),
          scrollEdge: false,
          body: ListView(
            controller: scroll,
            children: const [
              SizedBox(key: _anchor, height: 100),
              SizedBox(height: 1500),
            ],
          ),
        ),
      ),
    );

    final anchor = find.byKey(_anchor);
    final initialY = tester.getTopLeft(anchor).dy;
    final gesture = await tester.startGesture(const Offset(170, 520));
    await gesture.moveBy(const Offset(0, -21));
    await tester.pump();
    final initialOffset = scroll.offset;
    for (final delta in [-12.0, -15.0, -19.0, 6.0, 11.0, 16.0]) {
      await gesture.moveBy(Offset(0, delta));
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.getTopLeft(anchor).dy + scroll.offset,
        closeTo(initialY, .01),
      );
    }
    expect(scroll.offset, greaterThan(initialOffset));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  for (final sliver in [false, true]) {
    final kind = sliver ? 'sliver' : 'scaffold';

    testWidgets('Duo $kind title modes reveal the same title', (tester) async {
      _duo(tester);
      final semantics = tester.ensureSemantics();
      try {
        for (final mode in PrismTitleDisplayMode.values) {
          await tester.pumpWidget(const SizedBox.shrink());
          final scroll = ScrollController();
          addTearDown(scroll.dispose);
          final title = mode == PrismTitleDisplayMode.large
              ? 'Expanded'
              : 'Library';
          final compact = mode == PrismTitleDisplayMode.inline;
          await tester.pumpWidget(
            _page(
              scroll,
              sliver: sliver,
              title: const Text('Library'),
              largeTitle: mode == PrismTitleDisplayMode.large
                  ? const Text('Expanded')
                  : null,
              subtitle: const Text('Details'),
              style: PrismNavigationBarStyle(titleDisplayMode: mode),
            ),
          );
          await tester.pumpAndSettle();
          expect(_style(tester, title).fontSize, compact ? 15 : 22);
          expect(
            _style(tester, title).fontWeight,
            compact ? FontWeight.w600 : FontWeight.w700,
          );
          expect(_style(tester, 'Details').fontSize, compact ? 12 : 11);
          expect(tester.getTopLeft(find.byKey(_anchor)).dy, 82);
          scroll.jumpTo(400);
          await tester.pumpAndSettle();
          expect(find.semantics.byLabel(RegExp(title)), findsNothing);
          expect(tester.getTopLeft(find.byKey(_anchor)).dy + scroll.offset, 82);
          final header = tester.renderObject<RenderSliver>(
            find.byType(SliverPersistentHeader).first,
          );
          expect(header.geometry!.maxScrollObstructionExtent, 24);
          scroll.jumpTo(220);
          await tester.pumpAndSettle();
          expect(find.semantics.byLabel(RegExp(title)), findsOneWidget);
          expect(_style(tester, title).fontSize, compact ? 15 : 22);
          expect(tester.getTopLeft(find.byKey(_anchor)).dy + scroll.offset, 82);
          expect(header.geometry!.maxScrollObstructionExtent, 82);
        }
      } finally {
        semantics.dispose();
      }
    });

    Future<ScrollController> hardBar(
      WidgetTester tester,
      PrismTitleDisplayMode mode,
    ) async {
      _duo(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final style = PrismNavigationBarStyle(
        titleDisplayMode: mode,
        minimizationBehavior: PrismMinimizationBehavior.never,
      );
      const edge = PrismScrollEdgeStyle(variant: PrismScrollEdgeVariant.hard);
      await tester.pumpWidget(
        CupertinoApp(
          home: sliver
              ? CustomScrollView(
                  controller: scroll,
                  slivers: [
                    PrismSliverAppBar(
                      title: const Text('Settings'),
                      navigationBarStyle: style,
                      scrollEdgeStyle: edge,
                    ),
                    ..._rows,
                  ],
                )
              : PrismScaffold(
                  scrollController: scroll,
                  title: const Text('Settings'),
                  navigationBarStyle: style,
                  scrollEdgeStyle: edge,
                  slivers: _rows,
                ),
        ),
      );
      await tester.pumpAndSettle();
      return scroll;
    }

    const modes = [
      PrismTitleDisplayMode.automatic,
      PrismTitleDisplayMode.inline,
    ];

    testWidgets('Duo $kind titles centre in the 48-point control row', (
      tester,
    ) async {
      for (final mode in modes) {
        await hardBar(tester, mode);
        expect(
          tester.getCenter(find.text('Settings')).dy,
          closeTo(24 + 48 / 2, .01),
          reason: mode.name,
        );
        expect(tester.getTopLeft(find.byKey(_anchor)).dy, 82);
      }
    });

    testWidgets('Duo $kind hard edge ends at the 82-point bar frame', (
      tester,
    ) async {
      for (final mode in modes) {
        final scroll = await hardBar(tester, mode);
        scroll.jumpTo(100);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(PrismEdgeBlur)).bottom,
          82,
          reason: mode.name,
        );
      }
    });

    testWidgets('a standard iPhone $kind keeps its measured bar metrics', (
      tester,
    ) async {
      window(tester, iPhone);
      for (final mode in [
        PrismTitleDisplayMode.automatic,
        PrismTitleDisplayMode.inline,
      ]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        final style = PrismNavigationBarStyle(
          titleDisplayMode: mode,
          minimizationBehavior: PrismMinimizationBehavior.never,
        );
        const edge = PrismScrollEdgeStyle(variant: PrismScrollEdgeVariant.hard);
        await tester.pumpWidget(
          CupertinoApp(
            home: sliver
                ? CustomScrollView(
                    controller: scroll,
                    slivers: [
                      PrismSliverAppBar(
                        title: const Text('Settings'),
                        largeTitle: mode == PrismTitleDisplayMode.automatic
                            ? const Text('Settings', key: _large)
                            : null,
                        navigationBarStyle: style,
                        scrollEdgeStyle: edge,
                      ),
                      ..._rows,
                    ],
                  )
                : PrismScaffold(
                    scrollController: scroll,
                    title: const Text('Settings'),
                    largeTitle: mode == PrismTitleDisplayMode.automatic
                        ? const Text('Settings', key: _large)
                        : null,
                    navigationBarStyle: style,
                    scrollEdgeStyle: edge,
                    slivers: _rows,
                  ),
          ),
        );
        await tester.pumpAndSettle();
        if (mode == PrismTitleDisplayMode.inline) {
          expect(tester.getCenter(find.text('Settings')).dy, 62 + 44 / 2);
          expect(tester.getTopLeft(find.byKey(_anchor)).dy, 62 + 44 + 12);
        } else {
          expect(
            tester.getTopLeft(find.byKey(_large)).dy,
            closeTo(116 + 3.67, .01),
          );
          expect(
            tester.getTopLeft(find.byKey(_anchor)).dy,
            closeTo(116 + 52, .2),
          );
        }
        scroll.jumpTo(300);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.byType(PrismEdgeBlur)).bottom,
          116,
          reason: mode.name,
        );
      }
    });

    testWidgets('Duo $kind retains explicit typography and insets', (
      tester,
    ) async {
      _duo(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        PrismTheme(
          data: const PrismThemeData(
            navigationBar: PrismNavigationBarStyle(
              titleDisplayMode: PrismTitleDisplayMode.large,
              titleStyle: TextStyle(fontSize: 19),
              minimizationSafeArea: PrismMinimizationSafeArea.enabled,
            ),
          ),
          child: _page(
            scroll,
            sliver: sliver,
            title: const Text('Library'),
            style: const PrismNavigationBarStyle(
              titleDisplayMode: PrismTitleDisplayMode.inline,
              titleStyle: TextStyle(fontWeight: FontWeight.w500),
              controlRowHeight: 64,
              contentSpacing: 3,
              minimizationSafeArea: PrismMinimizationSafeArea.disabled,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 19);
      expect(_style(tester, 'Library').fontWeight, FontWeight.w500);
      expect(tester.getTopLeft(find.byKey(_anchor)).dy, 91);
      scroll.jumpTo(400);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(_anchor)).dy + scroll.offset, 91);
    });

    testWidgets('pinned Duo $kind uses compact type after scrolling', (
      tester,
    ) async {
      _duo(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _page(
          scroll,
          sliver: sliver,
          title: const Text('Library'),
          style: const PrismNavigationBarStyle(
            minimizationBehavior: PrismMinimizationBehavior.never,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 28);
      scroll.jumpTo(300);
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 17);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 28);
    });

    testWidgets('horizontal $kind large title retains its keyed element', (
      tester,
    ) async {
      _duo(tester, rail: false);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final titleKey = GlobalKey();
      await tester.pumpWidget(
        _page(
          scroll,
          sliver: sliver,
          title: Text('Library', key: titleKey),
          style: const PrismNavigationBarStyle(
            titleDisplayMode: PrismTitleDisplayMode.large,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final titleElement = tester.element(find.byKey(titleKey));
      expect(_style(tester, 'Library').fontSize, 34);
      scroll.jumpTo(300);
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 17);
      expect(tester.element(find.byKey(titleKey)), same(titleElement));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(_style(tester, 'Library').fontSize, 34);
      expect(tester.element(find.byKey(titleKey)), same(titleElement));
    });

    testWidgets(
      'horizontal Duo $kind aligns bar buttons across title variants',
      (tester) async {
        _duo(tester, rail: false);
        final backCenters = <double>[];
        final actionCenters = <double>[];
        final variants = <Widget?>[
          const Text('Inbox'),
          null,
          const PrismTitle(child: Text('Inbox')),
        ];
        for (final title in variants) {
          await tester.pumpWidget(const SizedBox.shrink());
          final leading = PrismBackButton(onPressed: () {});
          final toolbar = [
            PrismToolbarItem(
              label: 'More',
              icon: const Icon(CupertinoIcons.ellipsis),
              onPressed: () {},
            ),
          ];
          await tester.pumpWidget(
            CupertinoApp(
              home: sliver
                  ? CustomScrollView(
                      slivers: [
                        PrismSliverAppBar(
                          leading: leading,
                          title: title,
                          toolbar: toolbar,
                          scrollEdge: false,
                        ),
                        ..._rows,
                      ],
                    )
                  : PrismScaffold(
                      leading: leading,
                      title: title,
                      toolbar: toolbar,
                      scrollEdge: false,
                      slivers: _rows,
                    ),
            ),
          );
          await tester.pumpAndSettle();
          final backY = tester.getCenter(find.byType(PrismBackButton)).dy;
          final actionY = tester
              .getCenter(find.byIcon(CupertinoIcons.ellipsis))
              .dy;
          expect(backY, closeTo(actionY, .5));
          backCenters.add(backY);
          actionCenters.add(actionY);
        }
        for (var i = 1; i < backCenters.length; i++) {
          expect(backCenters[i], closeTo(backCenters[0], .01));
          expect(actionCenters[i], closeTo(actionCenters[0], .01));
        }
      },
    );
  }
}
