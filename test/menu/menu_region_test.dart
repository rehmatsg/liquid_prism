import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';

import 'fake_platform.dart';

void main() {
  late FakePrismMenuPlatform platform;

  setUp(() {
    platform = FakePrismMenuPlatform();
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = .iOS;
  });

  tearDown(() {
    PrismMenuEngine.debugTargetPlatformOverride = null;
  });

  testWidgets('tapPoint anchor mode presents at the tap point', (t) async {
    const menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);
    await t.pumpWidget(
      const Directionality(
        textDirection: .ltr,
        child: Center(
          child: SizedBox(
            width: 200,
            height: 60,
            child: PrismMenuRegion(
              menu: menu,
              anchor: .tapPoint,
              child: Text('trigger'),
            ),
          ),
        ),
      ),
    );

    await t.tapAt(t.getCenter(find.text('trigger')) + const Offset(20, 5));
    await t.pump();

    expect(platform.shows, hasLength(1));
    final anchor = platform.shows.single.anchor;
    expect(anchor['type'], 'point');
    final center = t.getCenter(find.text('trigger'));
    expect(anchor['x'], closeTo(center.dx + 20, 1));
    expect(anchor['y'], closeTo(center.dy + 5, 1));
  });

  testWidgets('default (triggerRect) anchor sends the region bounds', (
    t,
  ) async {
    const menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);
    await t.pumpWidget(
      const Directionality(
        textDirection: .ltr,
        child: Align(
          alignment: .topLeft,
          child: PrismMenuRegion(
            menu: menu,
            child: SizedBox(width: 100, height: 40, child: Text('trigger')),
          ),
        ),
      ),
    );

    await t.tap(find.text('trigger'));
    await t.pump();

    final anchor = platform.shows.single.anchor;
    expect(anchor['type'], 'rect');
    expect(anchor['width'], 100.0);
    expect(anchor['height'], 40.0);
  });

  testWidgets('builder mode: the child drives show; pointer still anchors', (
    t,
  ) async {
    const menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);
    await t.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Center(
          child: PrismMenuRegion.builder(
            menu: menu,
            builder: (context, show) => GestureDetector(
              onTap: show,
              child: const SizedBox(width: 80, height: 30, child: Text('btn')),
            ),
          ),
        ),
      ),
    );

    await t.tap(find.text('btn'));
    await t.pump();
    expect(platform.shows, hasLength(1));
    expect(platform.shows.single.anchor['type'], 'point');
  });

  testWidgets('onSelected is called after dismissal with the value', (t) async {
    Object? reported;
    const menu = PrismMenu(
      children: [PrismMenuAction<Object?>(title: 'A', value: 'alpha')],
    );
    await t.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: PrismMenuRegion(
          menu: menu,
          onSelected: (v) => reported = v,
          child: const SizedBox(width: 100, height: 40, child: Text('trigger')),
        ),
      ),
    );

    await t.tap(find.text('trigger'));
    await t.pump();
    final menuId = platform.shows.single.menuId;
    final actionId =
        ((platform.shows.single.menu['items']! as List).single as Map)['id']
            as String;
    platform
      ..emit(PrismMenuActionEvent(menuId: menuId, actionId: actionId))
      ..emit(PrismMenuDismissed(menuId: menuId));
    await t.pump();
    expect(reported, 'alpha');
  });

  testWidgets('disposing the region dismisses its menu and drops actions', (
    t,
  ) async {
    var actionCalls = 0;
    var reported = false;
    await t.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: PrismMenuRegion(
          menu: PrismMenu(
            children: [
              PrismMenuAction<Object?>(
                title: 'A',
                onSelected: () => actionCalls++,
              ),
            ],
          ),
          onSelected: (_) => reported = true,
          child: const SizedBox(width: 100, height: 40, child: Text('trigger')),
        ),
      ),
    );

    await t.tap(find.text('trigger'));
    await t.pump();
    final menuId = platform.shows.single.menuId;
    final actionId =
        ((platform.shows.single.menu['items']! as List).single as Map)['id']
            as String;

    await t.pumpWidget(const SizedBox());
    expect(platform.dismissCalls, 1);
    expect(PrismMenuEngine.instance.isPresented, isFalse);

    platform
      ..emit(PrismMenuActionEvent(menuId: menuId, actionId: actionId))
      ..emit(PrismMenuDismissed(menuId: menuId));
    await t.pump();
    expect(actionCalls, 0);
    expect(reported, isFalse);
  });

  testWidgets('a region removed mid-show leaves another region menu open', (
    t,
  ) async {
    var actionCalls = 0;
    Widget regions({required bool first}) => Directionality(
      textDirection: .ltr,
      child: Column(
        children: [
          if (first)
            const PrismMenuRegion(
              menu: PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]),
              child: SizedBox(width: 100, height: 40, child: Text('first')),
            ),
          PrismMenuRegion(
            key: const ValueKey('second'),
            menu: PrismMenu(
              children: [
                PrismMenuAction<Object?>(
                  title: 'B',
                  onSelected: () => actionCalls++,
                ),
              ],
            ),
            child: const SizedBox(
              width: 100,
              height: 40,
              child: Text('second'),
            ),
          ),
        ],
      ),
    );
    await t.pumpWidget(regions(first: true));

    final firstShow = platform.showGate = Completer<bool>();
    await t.tap(find.text('first'));
    await t.pump();
    platform.showGate = null;
    await t.tap(find.text('second'));
    await t.pump();
    final second = platform.shows.last;
    final actionId =
        ((second.menu['items']! as List).single as Map)['id'] as String;

    await t.pumpWidget(regions(first: false));
    firstShow.complete(true);
    await t.pump();
    expect(platform.dismissCalls, 0);
    expect(PrismMenuEngine.instance.isPresented, isTrue);

    platform.emit(
      PrismMenuActionEvent(menuId: second.menuId, actionId: actionId),
    );
    await t.pump();
    expect(actionCalls, 1);
  });

  testWidgets('a region removed during the handshake presents nothing', (
    t,
  ) async {
    var reported = false;
    final handshake = platform.handshakeGate = Completer<void>();
    await t.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: PrismMenuRegion(
          menu: const PrismMenu(
            children: [PrismMenuAction<Object?>(title: 'A')],
          ),
          onSelected: (_) => reported = true,
          child: const SizedBox(width: 100, height: 40, child: Text('trigger')),
        ),
      ),
    );

    await t.tap(find.text('trigger'));
    await t.pump();
    await t.pumpWidget(const SizedBox());
    handshake.complete();
    await t.pump();
    expect(platform.shows, isEmpty);
    expect(platform.dismissCalls, 0);
    expect(PrismMenuEngine.instance.isPresented, isFalse);
    expect(reported, isFalse);
  });

  testWidgets('long-press trigger opens on long press, not tap', (t) async {
    const menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);
    await t.pumpWidget(
      const Directionality(
        textDirection: .ltr,
        child: PrismMenuRegion(
          menu: menu,
          trigger: .longPress,
          child: SizedBox(width: 100, height: 40, child: Text('trigger')),
        ),
      ),
    );

    await t.tap(find.text('trigger'));
    await t.pump();
    expect(platform.shows, isEmpty);

    await t.longPress(find.text('trigger'));
    await t.pump();
    expect(platform.shows, hasLength(1));
  });

  testWidgets('each region form exposes exactly one actionable node', (
    t,
  ) async {
    const menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);
    final photo = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAAIAAAUAAX'
      'peqz8AAAAASUVORK5CYII=',
    );
    final semantics = t.ensureSemantics();
    var opened = 0;
    await t.pumpWidget(
      CupertinoApp(
        home: Center(
          child: Column(
            mainAxisSize: .min,
            children: [
              const PrismMenuRegion(
                menu: menu,
                child: Icon(CupertinoIcons.ellipsis, semanticLabel: 'More'),
              ),
              PrismMenuRegion(
                menu: menu,
                trigger: .longPress,
                child: Image.memory(
                  photo,
                  semanticLabel: 'Sunset',
                  width: 120,
                  height: 80,
                ),
              ),
              PrismMenuRegion.builder(
                menu: menu,
                builder: (context, show) =>
                    PrismButton(label: 'Share', onPressed: show),
              ),
              PrismMenuRegion.builder(
                menu: menu,
                builder: (context, show) => PrismButton(
                  label: 'Draft',
                  onPressed: () => opened++,
                  onLongPress: show,
                ),
              ),
              PrismMenuRegion.builder(
                menu: menu,
                trigger: .longPress,
                builder: (context, show) => PrismButton(
                  label: 'Reply',
                  onPressed: () => opened++,
                  onLongPress: show,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    const showMenu = [CustomSemanticsAction(label: 'Show menu')];
    Matcher control(
      String label, {
      bool longPress = false,
      List<CustomSemanticsAction>? customActions,
    }) => matchesSemantics(
      label: label,
      isButton: true,
      hasEnabledState: true,
      isEnabled: true,
      hasSelectedState: true,
      hasTapAction: true,
      hasLongPressAction: longPress,
      customActions: customActions,
    );
    expect(
      t.getSemantics(find.byType(Column)),
      isSemantics(
        children: [
          matchesSemantics(
            label: 'More',
            isButton: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
          matchesSemantics(
            label: 'Sunset',
            isImage: true,
            isFocusable: true,
            hasLongPressAction: true,
            hasFocusAction: true,
            customActions: showMenu,
          ),
          control('Share'),
          control('Draft', longPress: true),
          control('Reply', longPress: true, customActions: showMenu),
        ],
      ),
    );

    void perform(String label, SemanticsAction action) {
      final node = t.getSemantics(find.bySemanticsLabel(label));
      node.owner!.performAction(node.id, action);
    }

    perform('More', .tap);
    perform('Sunset', .longPress);
    perform('Share', .tap);
    perform('Draft', .tap);
    perform('Draft', .longPress);
    for (final label in ['Sunset', 'Reply']) {
      final node = t.getSemantics(find.bySemanticsLabel(label));
      node.owner!.performAction(
        node.id,
        SemanticsAction.customAction,
        CustomSemanticsAction.getIdentifier(showMenu.single),
      );
    }
    await t.pump();
    expect(platform.shows, hasLength(6));
    expect(opened, 1);
    semantics.dispose();
    imageCache.clearLiveImages();
  });
}
