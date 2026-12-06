import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, ThemeMode;

import 'fake_platform.dart';

void main() {
  late FakePrismMenuPlatform platform;
  setUp(() {
    platform = FakePrismMenuPlatform();
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.iOS;
  });
  tearDown(() {
    PrismMenuEngine.debugTargetPlatformOverride = null;
  });
  const menu = PrismMenu(
    children: [
      PrismMenuAction<String>(
        id: 'chosen',
        title: 'Choose me',
        value: 'chosen-value',
      ),
    ],
  );
  Widget app(Widget child) => CupertinoApp(
    home: PrismTheme(
      brightness: Brightness.dark,
      child: Center(child: child),
    ),
  );
  void select() {
    final id = platform.shows.last.menuId;
    platform
      ..emit(PrismMenuActionEvent(menuId: id, actionId: 'chosen'))
      ..emit(PrismMenuDismissed(menuId: id));
  }

  testWidgets(
    'glass button opens one native session and reports the value on dismissal',
    (tester) async {
      final results = <Object?>[];
      await tester.pumpWidget(
        app(
          PrismButton.menu(
            menu: menu,
            label: 'Options',
            onSelected: results.add,
            child: const Text('Options'),
          ),
        ),
      );
      await tester.tap(find.byType(PrismButton));
      await tester.pump();
      expect(platform.shows, hasLength(1));
      expect(platform.shows.single.anchor['type'], 'rect');
      expect(platform.shows.single.menu['appearance'], 'dark');
      select();
      await tester.pumpAndSettle();
      expect(results, ['chosen-value']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('toolbar anchors to its action rather than '
      'the entire group; disabled menu does nothing', (tester) async {
    Object? result;
    await tester.pumpWidget(
      app(
        PrismToolbar.group(
          items: [
            PrismToolbarItem.menu(
              key: const ValueKey('active-menu'),
              icon: const Icon(CupertinoIcons.ellipsis),
              label: 'Active menu',
              menu: menu,
              onSelected: (v) => result = v,
            ),
            const PrismToolbarItem.menu(
              key: ValueKey('disabled-menu'),
              icon: Icon(CupertinoIcons.star),
              label: 'Disabled menu',
              menu: menu,
              enabled: false,
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('active-menu')));
    await tester.pump();
    final action = tester.getRect(find.byKey(const ValueKey('active-menu')));
    final anchor = platform.shows.single.anchor;
    expect(anchor['width'], closeTo(action.width, .01));
    expect(anchor['height'], closeTo(action.height, .01));
    expect(anchor['x'], closeTo(action.left, .01));
    expect(
      anchor['width']! as double,
      lessThan(tester.getSize(find.byType(PrismToolbar)).width),
    );
    select();
    await tester.pumpAndSettle();
    expect(result, 'chosen-value');
    await tester.tap(find.byKey(const ValueKey('disabled-menu')));
    await tester.pumpAndSettle();
    expect(platform.shows, hasLength(1));
  });

  testWidgets(
    'disabled glass menu and disposal during a native menu are safe',
    (tester) async {
      var callbacks = 0;
      await tester.pumpWidget(
        app(
          const PrismButton.menu(
            enabled: false,
            menu: menu,
            label: 'Disabled',
            child: Text('Disabled'),
          ),
        ),
      );
      await tester.tap(find.byType(PrismButton));
      await tester.pumpAndSettle();
      expect(platform.shows, isEmpty);
      await tester.pumpWidget(
        app(
          PrismButton.menu(
            menu: menu,
            label: 'Options',
            onSelected: (_) => callbacks++,
            child: const Text('Options'),
          ),
        ),
      );
      await tester.tap(find.byType(PrismButton));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      select();
      await tester.pump();
      expect(callbacks, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('native anchor includes the scale applied to a trigger', (
    tester,
  ) async {
    late BuildContext trigger;
    await tester.pumpWidget(
      app(
        Transform.scale(
          scale: 1.5,
          child: Builder(
            builder: (context) {
              trigger = context;
              return const SizedBox(width: 80, height: 40);
            },
          ),
        ),
      ),
    );
    final pending = prismMenus.show<Object?>(context: trigger, menu: menu);
    await tester.pump();
    expect(platform.shows.single.anchor['width'], 120);
    expect(platform.shows.single.anchor['height'], 60);
    select();
    await pending;
  });

  testWidgets('native menus open with the same brightness as the glass', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late BuildContext trigger;
    final home = Builder(
      builder: (context) {
        trigger = context;
        return const SizedBox();
      },
    );
    for (final (app, expected) in [
      (CupertinoApp(home: home), 'dark'),
      (MaterialApp(themeMode: ThemeMode.light, home: home), 'light'),
      (
        CupertinoApp(
          home: PrismTheme(brightness: Brightness.light, child: home),
        ),
        'light',
      ),
    ]) {
      await tester.pumpWidget(app);
      final pending = prismMenus.show<Object?>(context: trigger, menu: menu);
      await tester.pump();
      expect(platform.shows.last.menu['appearance'], expected);
      expect(PrismTheme.brightnessOf(trigger).name, expected);
      select();
      await pending;
    }
  });

  group('owned menus close when their trigger is removed', () {
    var actionCalls = 0;
    var reported = 0;
    final owned = PrismMenu(
      children: [
        PrismMenuAction<String>(
          id: 'owned',
          title: 'Owned',
          value: 'owned-value',
          onSelected: () => actionCalls++,
        ),
      ],
    );
    final triggers = <String, Widget Function()>{
      'button': () => PrismButton.menu(
        menu: owned,
        label: 'Options',
        onSelected: (_) => reported++,
        child: const Text('Options'),
      ),
      'toolbar item': () => PrismToolbar.group(
        items: [
          PrismToolbarItem.menu(
            icon: const Icon(CupertinoIcons.ellipsis),
            label: 'Options',
            menu: owned,
            onSelected: (_) => reported++,
          ),
        ],
      ),
    };
    setUp(() {
      actionCalls = 0;
      reported = 0;
    });

    for (final MapEntry(key: name, value: build) in triggers.entries) {
      testWidgets('$name exposes one button node', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(app(build()));
        expect(
          tester.getSemantics(find.bySemanticsLabel('Options')),
          matchesSemantics(
            label: 'Options',
            textDirection: TextDirection.ltr,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasSelectedState: true,
            hasTapAction: true,
            customActions: const [],
          ),
        );
        semantics.dispose();
      });

      testWidgets('$name removed with its native menu open dismisses it', (
        tester,
      ) async {
        await tester.pumpWidget(app(build()));
        await tester.tap(find.bySemanticsLabel('Options'));
        await tester.pump();
        final id = platform.shows.single.menuId;
        await tester.pumpWidget(app(const SizedBox()));
        expect(platform.dismissCalls, 1);
        expect(PrismMenuEngine.instance.isPresented, isFalse);
        platform
          ..emit(PrismMenuActionEvent(menuId: id, actionId: 'owned'))
          ..emit(PrismMenuDismissed(menuId: id));
        await tester.pump();
        expect(actionCalls, 0);
        expect(reported, 0);
      });

      testWidgets('$name removed with its fallback popup open closes it', (
        tester,
      ) async {
        platform.nativeMenu = false;
        PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.android;
        final visible = ValueNotifier(true);
        addTearDown(visible.dispose);
        await tester.pumpWidget(
          app(
            ValueListenableBuilder(
              valueListenable: visible,
              builder: (_, shown, _) => shown ? build() : const SizedBox(),
            ),
          ),
        );
        await tester.tap(find.bySemanticsLabel('Options'));
        await tester.pumpAndSettle();
        expect(find.text('Owned'), findsOneWidget);
        visible.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Owned'), findsNothing);
        expect(actionCalls, 0);
        expect(reported, 0);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('primary action', () {
    var primaryCalls = 0;
    final triggers = <String, Widget Function({bool enabled})>{
      'button': ({enabled = true}) => PrismButton.menu(
        menu: menu,
        label: 'Compose',
        enabled: enabled,
        primaryAction: () => primaryCalls++,
        child: const Text('Compose'),
      ),
      'toolbar item': ({enabled = true}) => PrismToolbar.group(
        items: [
          PrismToolbarItem.menu(
            icon: const Icon(CupertinoIcons.square_pencil),
            label: 'Compose',
            menu: menu,
            enabled: enabled,
            primaryAction: () => primaryCalls++,
          ),
        ],
      ),
    };
    const showMenu = CustomSemanticsAction(label: 'Show menu');
    setUp(() => primaryCalls = 0);

    for (final MapEntry(key: name, value: build) in triggers.entries) {
      testWidgets('$name runs it on tap and opens the menu on long press', (
        tester,
      ) async {
        final events = <PrismHapticEvent>[];
        await tester.pumpWidget(
          app(
            PrismTheme(
              data: PrismThemeData(
                haptics: PrismHaptics((_, event) => events.add(event)),
              ),
              child: build(),
            ),
          ),
        );
        await tester.tap(find.bySemanticsLabel('Compose'));
        await tester.pump();
        expect(primaryCalls, 1);
        expect(platform.shows, isEmpty);

        await tester.longPress(find.bySemanticsLabel('Compose'));
        await tester.pump();
        expect(primaryCalls, 1);
        expect(platform.shows, hasLength(1));
        expect(platform.shows.single.anchor['type'], 'rect');
        expect(events.map((event) => event.kind), [PrismHapticKind.longPress]);
      });

      testWidgets('$name exposes the tap and a show-menu action', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(app(build()));
        final node = tester.getSemantics(find.bySemanticsLabel('Compose'));
        expect(
          node,
          matchesSemantics(
            label: 'Compose',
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
        expect(platform.shows, hasLength(1));
        expect(primaryCalls, 0);
        semantics.dispose();
      });

      testWidgets('$name offers no show-menu action while disabled', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(app(build(enabled: false)));
        expect(
          tester.getSemantics(find.bySemanticsLabel('Compose')),
          matchesSemantics(
            label: 'Compose',
            textDirection: TextDirection.ltr,
            isButton: true,
            hasEnabledState: true,
            hasSelectedState: true,
          ),
        );
        await tester.longPress(find.bySemanticsLabel('Compose'));
        await tester.pump();
        expect(platform.shows, isEmpty);
        expect(primaryCalls, 0);
        semantics.dispose();
      });
    }
  });
}
