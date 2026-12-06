import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

const _transparent = Color(0x00000000);

void main() {
  void phone(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874)
      ..padding = const FakeViewPadding(top: 62, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
  }

  Widget page({
    Brightness brightness = Brightness.light,
    PrismScaffoldStyle? theme,
    PrismScaffoldStyle? style,
    Color? backgroundColor,
    ScrollController? controller,
  }) => CupertinoApp(
    debugShowCheckedModeBanner: false,
    home: PrismTheme(
      data: PrismThemeData(brightness: brightness, scaffold: theme),
      child: PrismScaffold(
        title: const Text('Page'),
        style: style,
        backgroundColor: backgroundColor,
        body: ListView.builder(
          controller: controller,
          itemCount: 60,
          itemBuilder: (context, index) => const SizedBox(height: 44),
        ),
      ),
    ),
  );

  Future<Color?> fadeColor(
    WidgetTester tester,
    ScrollController controller,
  ) async {
    controller.jumpTo(100);
    await tester.pump();
    return tester
        .widget<PrismEdgeBlur>(find.byType(PrismEdgeBlur))
        .edges
        .single
        .fadeColor;
  }

  testWidgets(
    'a page without a background paints the system background and fades its '
    'scroll edge toward it',
    (tester) async {
      phone(tester);
      for (final (brightness, expected) in [
        (Brightness.light, const Color(0xFFFFFFFF)),
        (Brightness.dark, const Color(0xFF000000)),
      ]) {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          page(brightness: brightness, controller: controller),
        );
        expect(
          find.byType(PrismScaffold),
          paints
            ..rect(rect: Offset.zero & const Size(402, 874), color: expected),
        );
        expect(await fadeColor(tester, controller), expected);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('the widget color beats the local style, which beats the theme', (
    tester,
  ) async {
    phone(tester);
    const themed = Color(0xFF101010);
    const local = Color(0xFF202020);
    const widget = Color(0xFF303030);
    for (final (style, color, expected)
        in <(PrismScaffoldStyle?, Color?, Color)>[
          (null, null, themed),
          (const PrismScaffoldStyle(backgroundColor: local), null, local),
          (const PrismScaffoldStyle(backgroundColor: local), widget, widget),
        ]) {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        page(
          theme: const PrismScaffoldStyle(backgroundColor: themed),
          style: style,
          backgroundColor: color,
          controller: controller,
        ),
      );
      expect(find.byType(PrismScaffold), paints..rect(color: expected));
      expect(await fadeColor(tester, controller), expected);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
    'a transparent background paints nothing and the scroll edge only blurs',
    (tester) async {
      phone(tester);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        page(theme: const PrismScaffoldStyle(backgroundColor: _transparent)),
      );
      expect(find.byType(PrismScaffold), isNot(paints..rect()));
      await tester.pumpWidget(
        page(backgroundColor: _transparent, controller: controller),
      );
      expect(await fadeColor(tester, controller), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'a sheet scaffold paints the elevated system background: white in light, '
    '#1C1C1E in dark',
    (tester) async {
      phone(tester);
      for (final (brightness, expected) in [
        (Brightness.light, const Color(0xFFFFFFFF)),
        (Brightness.dark, const Color(0xFF1C1C1E)),
      ]) {
        await tester.pumpWidget(
          CupertinoApp(
            debugShowCheckedModeBanner: false,
            theme: CupertinoThemeData(brightness: brightness),
            home: const SizedBox.expand(),
          ),
        );
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              CupertinoSheetRoute<void>(
                scrollableBuilder: (context, controller) => PrismScaffold(
                  key: const Key('sheet'),
                  sheet: true,
                  title: const Text('Sheet'),
                  scrollController: controller,
                  slivers: const [
                    SliverToBoxAdapter(child: SizedBox(height: 2000)),
                  ],
                ),
              ),
            );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('sheet')),
          paints..rect(color: expected),
          reason: '$brightness',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('switching to a transparent background keeps the body mounted', (
    tester,
  ) async {
    phone(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(page(controller: controller));
    controller.jumpTo(120);
    await tester.pumpWidget(
      page(backgroundColor: _transparent, controller: controller),
    );
    expect(controller.offset, 120);
  });

  group('status bar', () {
    SystemUiOverlayStyle? annotated(WidgetTester tester) {
      final regions = tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      expect(regions.length, lessThan(2));
      return regions.firstOrNull?.value;
    }

    testWidgets('follows the theme brightness', (tester) async {
      phone(tester);
      await tester.pumpWidget(page());
      final light = SystemChrome.latestStyle;
      expect(light, annotated(tester));
      expect(light?.statusBarBrightness, Brightness.light);
      expect(light?.statusBarIconBrightness, Brightness.dark);
      expect(light?.statusBarColor, _transparent);

      await tester.pumpWidget(page(brightness: Brightness.dark));
      final dark = SystemChrome.latestStyle;
      expect(dark, annotated(tester));
      expect(dark?.statusBarBrightness, Brightness.dark);
      expect(dark?.statusBarIconBrightness, Brightness.light);
    });

    testWidgets('the style overrides it or leaves it to the app', (
      tester,
    ) async {
      phone(tester);
      const theme = PrismScaffoldStyle(
        systemOverlayStyle: SystemUiOverlayStyle.light,
      );
      await tester.pumpWidget(page(theme: theme));
      expect(annotated(tester), SystemUiOverlayStyle.light);

      await tester.pumpWidget(
        page(
          theme: theme,
          style: const PrismScaffoldStyle(setsSystemOverlayStyle: false),
        ),
      );
      expect(annotated(tester), isNull);
    });

    testWidgets('a nested scaffold leaves it to the outermost one', (
      tester,
    ) async {
      phone(tester);
      await tester.pumpWidget(
        const CupertinoApp(
          home: PrismScaffold(
            body: PrismTheme(
              data: PrismThemeData(brightness: Brightness.dark),
              child: PrismScaffold(
                title: Text('Inner'),
                body: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      expect(annotated(tester)?.statusBarBrightness, Brightness.light);
    });
  });
}
