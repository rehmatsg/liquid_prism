import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/testing.dart';

import '../support/view.dart';

void main() {
  setUp(PrismTesting.reset);
  tearDown(PrismTesting.reset);

  testWidgets('menus open in the fallback after reset() alone on iOS', (
    tester,
  ) async {
    Object? chosen;
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: PrismButton.menu(
            label: 'Options',
            menu: const PrismMenu(
              children: [
                PrismMenuAction<String>(title: 'Archive', value: 'archive'),
              ],
            ),
            onSelected: (value) => chosen = value,
            child: const Text('Options'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsOneWidget);
    expect(prismMenus.isPresented, isTrue);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(chosen, 'archive');
    expect(prismMenus.isPresented, isFalse);

    PrismTesting.setMenuPlatform(PrismFakeMenuPlatform());
    PrismTesting.reset();
    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Archive'), findsOneWidget);
    expect(prismMenus.isPresented, isTrue);

    await prismMenus.dismiss();
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  group('menus', () {
    late PrismFakeMenuPlatform menus;
    setUp(() => PrismTesting.setMenuPlatform(menus = PrismFakeMenuPlatform()));

    Future<List<Object?>> pumpButton(
      WidgetTester tester,
      PrismMenu menu,
    ) async {
      final results = <Object?>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: PrismButton.menu(
              label: 'Options',
              menu: menu,
              onSelected: results.add,
              child: const Text('Options'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Options'));
      await tester.pump();
      return results;
    }

    testWidgets('records the native menu and selects by title', (tester) async {
      var archived = 0;
      final menu = PrismMenu(
        children: [
          PrismMenuAction<String>(
            title: 'Archive',
            value: 'archive',
            onSelected: () => archived++,
          ),
        ],
      );
      final results = await pumpButton(tester, menu);
      expect(menus.presented.single.menu, menu);
      expect(menus.presented.single.anchor, isA<PrismMenuRectAnchor>());
      expect(menus.current, menu);
      expect(prismMenus.isPresented, isTrue);

      await menus.select('Archive');
      await tester.pump();
      expect(results, ['archive']);
      expect(archived, 1);
      expect(menus.current, isNull);
      expect(prismMenus.isPresented, isFalse);
    });

    testWidgets('finds actions in sections, submenus and deferred elements', (
      tester,
    ) async {
      final results = await pumpButton(
        tester,
        PrismMenu(
          children: [
            const PrismMenuSection(
              children: [PrismMenuAction<String>(title: 'Copy', value: 'copy')],
            ),
            const PrismSubmenu(
              title: 'Sort',
              children: [PrismMenuAction<String>(title: 'Date', value: 'date')],
            ),
            PrismMenuDeferred(
              loader: () async => const [
                PrismMenuAction<String>(title: 'Recent', value: 'recent'),
              ],
            ),
          ],
        ),
      );
      await menus.select('Recent');
      await tester.pump();
      await tester.tap(find.text('Options'));
      await tester.pump();
      await menus.select('Date');
      await tester.pump();
      expect(results, ['recent', 'date']);
    });

    testWidgets('an action that keeps the menu presented leaves it open', (
      tester,
    ) async {
      var taps = 0;
      final results = await pumpButton(
        tester,
        PrismMenu(
          children: [
            PrismMenuAction<String>(
              title: 'Increase',
              value: 'up',
              keepsMenuPresented: true,
              onSelected: () => taps++,
            ),
          ],
        ),
      );
      await menus.select('Increase');
      await menus.select('Increase');
      expect(taps, 2);
      expect(menus.current, isNotNull);

      menus.dismiss();
      await tester.pump();
      expect(results, ['up']);
      expect(menus.current, isNull);
    });

    testWidgets('dismissing reports no selection', (tester) async {
      final results = await pumpButton(
        tester,
        const PrismMenu(children: [PrismMenuAction<String>(title: 'Keep')]),
      );
      menus.dismiss();
      await tester.pump();
      expect(results, [null]);
    });

    testWidgets('selecting what is not there throws', (tester) async {
      expect(() => menus.select('Archive'), throwsStateError);
      await pumpButton(
        tester,
        const PrismMenu(
          children: [
            PrismMenuAction<String>(title: 'Hidden', hidden: true),
            PrismMenuAction<String>(title: 'Disabled', enabled: false),
          ],
        ),
      );
      for (final title in ['Hidden', 'Disabled', 'Missing']) {
        await expectLater(menus.select(title), throwsStateError);
      }
    });

    testWidgets('selectMenuAction picks an action by id', (tester) async {
      final results = await pumpButton(
        tester,
        const PrismMenu(
          children: [
            PrismMenuAction<String>(
              id: 'share',
              title: 'Share',
              value: 'shared',
            ),
          ],
        ),
      );
      await PrismTesting.selectMenuAction('share');
      await tester.pump();
      expect(results, ['shared']);
    });

    testWidgets('the fallback path opens a Flutter popup on any host', (
      tester,
    ) async {
      PrismTesting.setMenuPlatform(
        menus = PrismFakeMenuPlatform(nativeMenus: false),
      );
      final results = await pumpButton(
        tester,
        const PrismMenu(
          children: [PrismMenuAction<String>(title: 'Rename', value: 'name')],
        ),
      );
      await tester.pumpAndSettle();
      expect(menus.presented, isEmpty);
      expect(prismMenus.isPresented, isTrue);
      await tester.tap(find.text('Rename'));
      await tester.pumpAndSettle();
      expect(results, ['name']);
    }, variant: iOS);
  });

  group('color picker', () {
    late PrismFakeColorPicker picker;
    setUp(() => PrismTesting.setColorPicker(picker = PrismFakeColorPicker()));

    const blue = Color(0xFF0088FF);
    const red = Color(0xFFFF3B30);

    Widget well({VoidCallback? fallback, ValueChanged<Color>? onChangeEnd}) =>
        CupertinoApp(
          home: Center(
            child: PrismColorWell(
              color: blue,
              title: 'Accent',
              onChanged: (_) {},
              onChangeEnd: onChangeEnd,
              onFallback: fallback,
            ),
          ),
        );

    testWidgets('records the picker and plays its changes', (tester) async {
      final changes = <Color>[];
      final ends = <Color>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: PrismColorWell(
              color: blue,
              title: 'Accent',
              onChanged: changes.add,
              onChangeEnd: ends.add,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(PrismColorWell));
      await tester.pump();
      expect(picker.presented.single, (
        color: blue,
        title: 'Accent',
        supportsAlpha: true,
      ));
      expect(picker.isPresented, isTrue);

      picker
        ..change(red)
        ..dismiss();
      await tester.pump();
      expect(changes, [red]);
      expect(ends, [red]);
      expect(picker.isPresented, isFalse);
      expect(picker.dismiss, throwsStateError);
    });

    testWidgets('an unavailable picker runs the fallback', (tester) async {
      PrismTesting.setColorPicker(
        picker = PrismFakeColorPicker(available: false),
      );
      var fallbacks = 0;
      await tester.pumpWidget(well(fallback: () => fallbacks++));
      await tester.tap(find.byType(PrismColorWell));
      await tester.pump();
      expect(fallbacks, 1);
      expect(picker.presented, isEmpty);
    });
  });

  group('system chrome', () {
    const rail = PrismSystemChromeData(
      verticalBarEdge: AxisDirection.right,
      horizontalSizeClass: PrismSizeClass.regular,
    );

    testWidgets('reports chrome and device settings on any host', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(
        rail,
        reduceTransparency: true,
        glassTintAmount: .25,
        dynamicIsland: const Rect.fromLTWH(138, 11, 126, 37),
        hingeAngle: 90,
      );
      await tester.pumpWidget(
        const PrismSystemChrome(child: SizedBox.expand(key: _body)),
      );
      expect(PrismSystemChrome.of(tester.element(find.byKey(_body))), rail);
      expect(PrismPlatform.systemChrome.value, rail);
      expect(PrismSystemChrome.reduceTransparency.value, isTrue);
      expect(PrismSystemChrome.deviceGlassTintAmount.value, .25);
      expect(
        PrismSystemChrome.dynamicIsland.value,
        const Rect.fromLTWH(138, 11, 126, 37),
      );
      expect(PrismPlatform.hingeAngle.value, 90);

      PrismTesting.setSystemChrome(null);
      await tester.pump();
      expect(PrismSystemChrome.of(tester.element(find.byKey(_body))), isNull);
      expect(PrismSystemChrome.reduceTransparency.value, isFalse);
    });

    test('reports the iOS version until reset', () {
      PrismTesting.setIOSVersion(const PrismOSVersion(27, 1));
      expect(PrismPlatform.iosVersion.value, const PrismOSVersion(27, 1));
      expect(PrismPlatform.supportsVerticalBars, isTrue);

      PrismTesting.setSystemChrome(rail);
      PrismTesting.reset();
      expect(PrismPlatform.iosVersion.value, isNull);
      expect(PrismPlatform.systemChrome.value, isNull);
    });
  });
}

const ValueKey<String> _body = ValueKey('body');
