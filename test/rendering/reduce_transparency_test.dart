import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart'
    show SystemChromeListener;
import 'package:liquid_prism/src/rendering/recipe.dart';

import '../support/rendering.dart';

void main() {
  group('opaque recipe', () {
    PrismRecipe recipe(
      PrismGlass glass, {
      bool dark = false,
      bool reduce = true,
      bool disabledProminent = false,
    }) => PrismRecipe.resolve(
      glass,
      dark ? Brightness.dark : Brightness.light,
      PrismRole.button,
      customOptics: false,
      disabledProminent: disabledProminent,
      reduceTransparency: reduce,
    );

    test('is null unless Reduce Transparency is on', () {
      expect(recipe(PrismGlass.regular, reduce: false).opaque, isNull);
      expect(
        recipe(PrismGlass.regular, reduce: false),
        PrismRecipe.resolve(
          PrismGlass.regular,
          Brightness.light,
          PrismRole.button,
          customOptics: false,
        ),
      );
    });

    test('uses the measured opaque fills', () {
      expect(recipe(PrismGlass.regular).opaque, const Color(0xFFFFFFFF));
      expect(
        recipe(PrismGlass.clear, dark: true).opaque,
        const Color(0xFF141414),
      );
      const blue = Color(0xFF0088FF);
      expect(recipe(PrismGlass.regular.tint(blue)).opaque, blue);
      expect(
        recipe(PrismGlass.regular.tint(blue), disabledProminent: true).opaque,
        const Color(0xFFE2E2E2),
      );
      expect(
        recipe(
          PrismGlass.regular.tint(blue),
          dark: true,
          disabledProminent: true,
        ).opaque,
        const Color(0xFF2D2D2D),
      );
      expect(
        recipe(PrismGlass.regular.tint(const Color(0x800088FF))).opaque,
        Color.alphaBlend(const Color(0x800088FF), const Color(0xFFFFFFFF)),
      );
    });
  });

  testWidgets('opaque glass paints the measured fill over any backdrop', (
    tester,
  ) async {
    final key = GlobalKey();
    Future<List<int>> centre({
      required Brightness brightness,
      required Color background,
      PrismGlass glass = PrismGlass.regular,
    }) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: key,
          background: background,
          child: PrismTheme(
            data: PrismThemeData(
              brightness: brightness,
              reduceTransparency: true,
            ),
            child: SizedBox(
              width: 120,
              height: 44,
              child: PrismSurface(glass: glass),
            ),
          ),
        ),
      );
      return (await pixelsAt(tester, key, [const Offset(120, 80)])).single;
    }

    for (final background in [
      const Color(0xFF000000),
      const Color(0xFFFFFFFF),
      const Color(0xFFFF0000),
    ]) {
      expect(
        await centre(brightness: Brightness.light, background: background),
        [255, 255, 255, 255],
      );
      expect(
        await centre(brightness: Brightness.dark, background: background),
        [20, 20, 20, 255],
      );
      expect(
        await centre(
          brightness: Brightness.light,
          background: background,
          glass: PrismGlass.regular.tint(const Color(0xFF0088FF)),
        ),
        [0, 136, 255, 255],
      );
    }
  });

  Widget chrome({bool? reduceTransparency, ScrollController? controller}) =>
      CupertinoApp(
        home: PrismTheme(
          data: PrismThemeData(reduceTransparency: reduceTransparency),
          child: PrismScaffold(
            title: const Text('Inbox'),
            trailing: PrismToolbar.group(
              items: [
                PrismToolbarItem(
                  label: 'Share',
                  icon: const Icon(CupertinoIcons.share),
                  onPressed: () {},
                ),
              ],
            ),
            tabBar: PrismTabBar(
              tabs: const [
                PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
                PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
              ],
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: ListView.builder(
              controller: controller,
              itemCount: 100,
              itemBuilder: (context, index) => SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Text('Row $index'),
                    if (index == 2)
                      PrismButton(
                        label: 'Glass',
                        onPressed: () {},
                        child: const Text('Glass'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Iterable<Layer> backdrops(WidgetTester tester) =>
      tester.layers.whereType<BackdropFilterLayer>();

  testWidgets('no backdrop pass runs for opaque chrome', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(chrome(controller: controller));
    await tester.pumpAndSettle();
    controller.jumpTo(200);
    await tester.pumpAndSettle();
    expect(backdrops(tester), isNotEmpty);
    expect(find.byType(PrismEdgeBlur), findsWidgets);

    await tester.pumpWidget(
      chrome(reduceTransparency: true, controller: controller),
    );
    await tester.pumpAndSettle();
    expect(backdrops(tester), isEmpty);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox && widget.color == const Color(0xFFEDEDED),
      ),
      findsOneWidget,
      reason: 'the tab selection pill is the measured opaque grey',
    );
    expect(
      find.descendant(
        of: find.byType(PrismScrollEdge),
        matching: find.byType(PrismEdgeBlur),
      ),
      findsNothing,
      reason: 'the scroll edge is an opaque bar background',
    );
  });

  testWidgets('Reduce Transparency follows the device setting live', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    late MockStreamHandlerEventSink events;
    messenger
      ..setMockMethodCallHandler(
        const MethodChannel('liquid_prism/menus'),
        (call) async => 'iOS 27.1',
      )
      ..setMockStreamHandler(
        SystemChromeListener.channel,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            events = sink;
            sink.success({'supported': false, 'reduceTransparency': true});
          },
        ),
      );
    addTearDown(() {
      unawaited(SystemChromeListener.instance.reset());
      messenger.setMockMethodCallHandler(
        const MethodChannel('liquid_prism/menus'),
        null,
      );
    });
    unawaited(SystemChromeListener.instance.reset());

    await tester.pumpWidget(chrome());
    await tester.pump();
    await tester.pump();
    expect(PrismSystemChrome.reduceTransparency.value, isTrue);
    expect(backdrops(tester), isEmpty);

    events.success({'supported': false, 'reduceTransparency': false});
    await tester.pump();
    await tester.pump();
    expect(backdrops(tester), isNotEmpty);

    events.success({'supported': false, 'reduceTransparency': true});
    await tester.pump();
    await tester.pump();
    expect(backdrops(tester), isEmpty);

    await tester.pumpWidget(chrome(reduceTransparency: false));
    await tester.pump();
    expect(
      backdrops(tester),
      isNotEmpty,
      reason: 'the theme overrides the device',
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('the sidebar material becomes the opaque bar background', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1024, 768);
    addTearDown(tester.view.reset);
    Future<void> pump({bool? reduceTransparency}) => tester.pumpWidget(
      CupertinoApp(
        home: PrismTheme(
          data: PrismThemeData(
            brightness: Brightness.dark,
            reduceTransparency: reduceTransparency,
          ),
          child: PrismScaffold(
            tabBarPlacement: PrismTabBarPlacement.sidebar,
            tabBar: PrismTabBar(
              selectedIndex: 0,
              onSelected: (_) {},
              tabs: const [
                PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
                PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
              ],
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );
    Finder material(Color color) => find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.color == color,
    );

    await pump();
    await tester.pumpAndSettle();
    expect(material(const Color(0xFF000000)), findsNothing);
    expect(backdrops(tester), isNotEmpty);

    await pump(reduceTransparency: true);
    await tester.pumpAndSettle();
    expect(material(const Color(0xFF000000)), findsOneWidget);
    expect(backdrops(tester), isEmpty);
  });

  testWidgets('a content scroll fade keeps its fade and drops its blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: PrismTheme(
          data: PrismThemeData(reduceTransparency: true),
          child: PrismEdgeBlur(
            edges: [
              PrismEdgeBlurStrip(
                edge: PrismEdge.top,
                extent: 40,
                sigma: 6,
                haze: 32,
                fadeColor: Color(0xFFFFFFFF),
              ),
            ],
            child: SizedBox.expand(),
          ),
        ),
      ),
    );
    final strips =
        (tester.renderObject(find.byType(PrismEdgeBlur)) as dynamic).specs
            as List<PrismEdgeBlurStrip>;
    expect(strips.single.blurs, isFalse);
    expect(strips.single.hazes, isFalse);
    expect(strips.single.fades, isTrue);
  });
}
