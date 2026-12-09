import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';

const _tabs = [
  PrismTab(id: 'home', label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(id: 'search', label: 'Search', icon: Icon(CupertinoIcons.search)),
  PrismTab(
    id: 'albums',
    label: 'Albums',
    icon: Icon(CupertinoIcons.square_stack),
  ),
  PrismTab(id: 'songs', label: 'Songs', icon: Icon(CupertinoIcons.music_note)),
  PrismTab(id: 'artists', label: 'Artists', icon: Icon(CupertinoIcons.mic)),
  PrismTab(label: 'Settings', icon: Icon(CupertinoIcons.gear)),
];

const _library = PrismTabSection(
  id: 'library',
  title: 'Library',
  start: 2,
  count: 3,
);

const _frame = Duration(microseconds: 16667);

double _spring(double t, double response, double ratio) {
  if (t <= 0) return 0;
  final w = 2 * math.pi / response;
  if (ratio >= 1) return 1 - math.exp(-w * t) * (1 + w * t);
  final wd = w * math.sqrt(1 - ratio * ratio);
  return 1 -
      math.exp(-ratio * w * t) *
          (math.cos(wd * t) + ratio * w / wd * math.sin(wd * t));
}

Future<List<int>> _pump(
  WidgetTester tester, {
  PrismTabCustomizationController? controller,
  int selected = 0,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(951, 669)
    ..padding = const FakeViewPadding(right: 84, bottom: 34)
    ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
  addTearDown(tester.view.reset);
  final selections = <int>[];
  await tester.pumpWidget(
    CupertinoApp(
      home: PrismScaffold(
        tabBarPlacement: PrismTabBarPlacement.sidebar,
        tabBar: PrismTabBar(
          tabs: _tabs,
          sections: const [_library],
          customization: controller,
          selectedIndex: selected,
          onSelected: selections.add,
        ),
        body: const SizedBox.expand(),
      ),
    ),
  );
  return selections;
}

PrismTabCustomizationController _controller(
  WidgetTester tester, [
  PrismTabCustomization? value,
]) {
  final controller = PrismTabCustomizationController(value);
  addTearDown(controller.dispose);
  return controller;
}

Finder _inSidebar(Finder finder) =>
    find.descendant(of: find.byType(PrismSidebar), matching: finder);

Rect _row(WidgetTester tester, String label) => tester.getRect(
  find
      .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
      .first,
);

Finder _check(int index) => find.byKey(ValueKey('prism-sidebar-check-$index'));

Finder _handle(int index) =>
    find.byKey(ValueKey('prism-sidebar-handle-$index'));

int _selectedRows(WidgetTester tester) => tester
    .widgetList<CustomPaint>(_inSidebar(find.byType(CustomPaint)))
    .where(
      (paint) =>
          paint.painter.runtimeType.toString().contains('SelectionPainter') &&
          (paint.painter! as dynamic).fill ==
              NativeSidebar.selection(Brightness.light),
    )
    .length;

void main() {
  testWidgets('only a sidebar with a controller has an Edit button', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Edit'), findsNothing);

    await _pump(tester, controller: _controller(tester));
    final edit = tester.getRect(
      find.byKey(const ValueKey('prism-sidebar-edit')),
    );
    expect(edit.left, 10);
    expect(edit.top, 24);
    expect(edit.height, 48);
    expect(
      tester.getRect(find.bySemanticsLabel('Hide sidebar')),
      const Rect.fromLTWH(212, 24, 48, 48),
    );
    expect(_check(0), findsNothing);
    expect(_handle(2), findsNothing);
  });

  testWidgets('edit mode lays out the native controls', (tester) async {
    final controller = _controller(
      tester,
      PrismTabCustomization(hiddenTabs: const {'search'}),
    );
    await _pump(tester, controller: controller);
    final home = _row(tester, 'Home');
    expect(find.text('Search'), findsNothing);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsNothing);
    expect(find.bySemanticsLabel('Hide sidebar'), findsNothing);
    expect(
      tester.getRect(find.byKey(const ValueKey('prism-sidebar-done'))),
      const Rect.fromLTWH(10, 24, 48, 48),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('prism-sidebar-reset'))).right,
      260,
    );
    expect(
      find.text('Drag to customize items in the sidebar.'),
      findsOneWidget,
    );
    expect(_row(tester, 'Home').top, home.top + 56);
    expect(tester.getTopLeft(find.text('Home')).dx, 20 + 54 + 36);
    expect(
      tester.getRect(_check(0)),
      Rect.fromLTWH(20 + 17, _row(tester, 'Home').top + 9, 26, 26),
    );
    expect(find.text('Search'), findsOneWidget);
    expect(_check(5), findsNothing, reason: 'tabs without an id stay put');
    expect(_handle(0), findsNothing, reason: 'loose tabs have no handle');
    final handle = tester.getRect(_handle(3));
    expect(handle.width, 27);
    expect(handle.right, 20 + 240 - 16.5);
    expect(handle.height, 44);
  });

  testWidgets('entering edit mode follows the measured springs', (
    tester,
  ) async {
    await _pump(tester, controller: _controller(tester));
    final rest = _row(tester, 'Albums').top;
    await tester.tap(find.text('Edit'));
    double layout() => (_row(tester, 'Albums').top - rest) / 56;
    double content() => (tester.getTopLeft(find.text('Albums')).dx - 74) / 36;
    var previous = (0.0, 0.0);
    for (var frame = 1; frame <= 40; frame++) {
      await tester.pump(_frame);
      final t = (frame - 1) / 60;
      final (rows, shift) = (layout(), content());
      expect(rows, closeTo(_spring(t, .235, 1), .02), reason: 'frame $frame');
      expect(
        shift,
        closeTo(_spring(t - .035, .255, .88), .02),
        reason: 'frame $frame',
      );
      if (shift > 0.001) {
        final check = tester.widget<Opacity>(
          find.ancestor(of: _check(2), matching: find.byType(Opacity)).first,
        );
        expect(check.opacity, closeTo(shift.clamp(0, 1), 1e-6));
        expect(
          tester.getTopLeft(_check(2)).dx,
          closeTo(20 + 17 - 44 * (1 - shift), 1e-6),
        );
      }
      expect(rows, greaterThanOrEqualTo(previous.$1 - 1e-9));
      expect(rows - previous.$1, lessThan(.25));
      previous = (rows, shift);
    }
    expect(layout(), 1);
    expect(content(), closeTo(1, 1e-9));
  });

  testWidgets('leaving edit mode follows the leaving springs', (tester) async {
    final controller = _controller(tester);
    await _pump(tester, controller: controller);
    final rest = _row(tester, 'Albums').top;
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs'));
    await tester.pump();
    final songs = _row(tester, 'Songs').height;
    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    var previousSongs = songs;
    for (var frame = 1; frame <= 40; frame++) {
      await tester.pump(_frame);
      final t = (frame - 1) / 60;
      final rows = 1 - (_row(tester, 'Albums').top - rest) / 56;
      final shift = 1 - (tester.getTopLeft(find.text('Albums')).dx - 74) / 36;
      expect(rows, closeTo(_spring(t, .22, 1), .02), reason: 'frame $frame');
      expect(
        shift,
        closeTo(_spring(t - .035, .24, .9), .02),
        reason: 'frame $frame',
      );
      final visible = find.text('Songs').evaluate().isEmpty
          ? 0.0
          : tester
                .getSize(
                  find
                      .ancestor(
                        of: find.text('Songs'),
                        matching: find.byWidgetPredicate(
                          (widget) =>
                              widget is Align &&
                              widget.alignment == Alignment.topCenter,
                        ),
                      )
                      .first,
                )
                .height;
      expect(visible, closeTo(songs * (1 - rows), .5), reason: 'frame $frame');
      expect(visible, lessThanOrEqualTo(previousSongs + 1e-6));
      previousSongs = visible;
    }
    await tester.pumpAndSettle();
    expect(find.text('Songs'), findsNothing);
  });

  testWidgets('the controller changes once, when Done is tapped', (
    tester,
  ) async {
    final controller = _controller(tester);
    var changes = 0;
    controller.addListener(() => changes++);
    final selections = await _pump(tester, controller: controller);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Songs'));
    await tester.pump();
    await tester.tap(find.text('Search'));
    await tester.pump();
    expect(changes, 0);
    expect(selections, isEmpty);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Songs')),
      isSemantics(
        label: 'Songs',
        isButton: true,
        hasCheckedState: true,
        isChecked: false,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    await tester.pump();
    expect(changes, 1);
    expect(controller.value.hiddenTabs, {'songs', 'search'});
    expect(find.text('Edit'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Songs'), findsNothing);
    expect(find.text('Search'), findsNothing);
    expect(_check(0), findsNothing);
  });

  testWidgets('Reset restores the default and Done writes it', (tester) async {
    final controller = _controller(
      tester,
      PrismTabCustomization(
        hiddenTabs: const {'home'},
        sectionOrder: const {
          'library': ['artists', 'songs', 'albums'],
        },
      ),
    );
    await _pump(tester, controller: controller);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(_row(tester, 'Artists').top, lessThan(_row(tester, 'Albums').top));

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(_row(tester, 'Albums').top, lessThan(_row(tester, 'Artists').top));
    expect(controller.value.hiddenTabs, {'home'});

    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    await tester.pumpAndSettle();
    expect(controller.value, PrismTabCustomization());
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('dragging a handle reorders within the section, smoothly', (
    tester,
  ) async {
    final controller = _controller(tester);
    await _pump(tester, controller: controller);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    final albums = _row(tester, 'Albums').top;

    final gesture = await tester.startGesture(tester.getCenter(_handle(4)));
    await gesture.moveBy(const Offset(0, -20));
    await tester.pump();
    final previous = {
      for (final label in ['Albums', 'Songs', 'Artists'])
        label: _row(tester, label).top,
    };
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(const Offset(0, -7));
      await tester.pump(_frame);
      for (final label in ['Albums', 'Songs']) {
        final top = _row(tester, label).top;
        expect(top, greaterThanOrEqualTo(previous[label]! - 1e-6));
        expect(top - previous[label]!, lessThanOrEqualTo(7 + 1e-6));
        previous[label] = top;
      }
    }
    await gesture.up();
    var last = _row(tester, 'Artists').top;
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(_frame);
      final top = _row(tester, 'Artists').top;
      expect((top - last).abs(), lessThan(10), reason: 'frame $frame');
      last = top;
    }
    await tester.pumpAndSettle();
    expect(_row(tester, 'Artists').top, closeTo(albums, 1e-6));
    expect(_row(tester, 'Albums').top, closeTo(albums + 44, 1e-6));
    expect(controller.value, PrismTabCustomization());

    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    await tester.pumpAndSettle();
    expect(controller.value.sectionOrder, {
      'library': ['artists', 'albums', 'songs'],
    });
  });

  testWidgets('a handle reorders through accessibility actions', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final announcements = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final data = (message! as Map<Object?, Object?>)['data'];
        if (data case {'message': final String text}) announcements.add(text);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    final controller = _controller(tester);
    await _pump(tester, controller: controller);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    final reorder = find.bySemanticsLabel('Reorder Albums');
    expect(reorder, findsOneWidget);
    final node = tester.getSemantics(reorder);
    final down = node.getSemanticsData().customSemanticsActionIds!.map(
      CustomSemanticsAction.getAction,
    );
    expect(down.map((action) => action!.label), ['Move down']);
    tester.semantics.performAction(
      find.semantics.byLabel('Reorder Albums'),
      SemanticsAction.customAction,
      args: CustomSemanticsAction.getIdentifier(down.single!),
    );
    await tester.pumpAndSettle();
    expect(_row(tester, 'Songs').top, lessThan(_row(tester, 'Albums').top));
    expect(announcements, ['Albums moved to position 2 of 3']);
    handle.dispose();
  });

  testWidgets('unchecking the selected tab drops its selection at once', (
    tester,
  ) async {
    final controller = _controller(tester);
    await _pump(tester, controller: controller, selected: 2);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(_selectedRows(tester), 1);
    await tester.tap(find.text('Albums'));
    await tester.pump();
    expect(_selectedRows(tester), 0);
    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    await tester.pumpAndSettle();
    expect(_selectedRows(tester), 0);
    expect(find.text('Albums'), findsNothing);
  });

  testWidgets('reduce motion enters and leaves edit mode in one frame', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pump(tester, controller: _controller(tester));
    await tester.tap(find.text('Edit'));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Home')).dx, 20 + 54 + 36);
    await tester.tap(find.byKey(const ValueKey('prism-sidebar-done')));
    await tester.pump();
    expect(tester.getTopLeft(find.text('Home')).dx, 20 + 54);
  });

  testWidgets('every string comes from PrismLocalizations', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(951, 669);
    addTearDown(tester.view.reset);
    final controller = _controller(tester);
    await tester.pumpWidget(
      CupertinoApp(
        localizationsDelegates: [
          PrismLocalizationsDelegate((_, cupertino) => _German(cupertino)),
          DefaultCupertinoLocalizations.delegate,
        ],
        home: PrismScaffold(
          tabBarPlacement: PrismTabBarPlacement.sidebar,
          tabBar: PrismTabBar(
            tabs: _tabs,
            sections: const [_library],
            customization: controller,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await tester.tap(find.text('Bearbeiten'));
    await tester.pumpAndSettle();
    expect(find.text('Zurücksetzen'), findsOneWidget);
    expect(find.text('Ziehen zum Anpassen.'), findsOneWidget);
    expect(find.bySemanticsLabel('Fertig'), findsOneWidget);
    expect(find.bySemanticsLabel('Albums verschieben'), findsOneWidget);
    expect(
      const PrismDefaultLocalizations().tabMovedAnnouncement('Songs', 1, 3),
      'Songs moved to position 1 of 3',
    );
  });
}

class _German extends PrismDefaultLocalizations {
  const new([super.cupertino]);

  @override
  String get editSidebarButtonLabel => 'Bearbeiten';

  @override
  String get doneEditingButtonLabel => 'Fertig';

  @override
  String get resetSidebarButtonLabel => 'Zurücksetzen';

  @override
  String get sidebarEditingHint => 'Ziehen zum Anpassen.';

  @override
  String reorderTabLabel(String tab) => '$tab verschieben';
}
