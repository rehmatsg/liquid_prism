import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_section.dart';

const _tabs = [
  PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
  PrismTab(label: 'Albums', icon: Icon(CupertinoIcons.square_stack)),
  PrismTab(label: 'Songs', icon: Icon(CupertinoIcons.music_note)),
  PrismTab(label: 'Artists', icon: Icon(CupertinoIcons.mic)),
  PrismTab(label: 'Favourites', icon: Icon(CupertinoIcons.heart)),
  PrismTab(label: 'Recent', icon: Icon(CupertinoIcons.clock)),
  PrismTab(label: 'Settings', icon: Icon(CupertinoIcons.gear)),
];

const _sections = [
  PrismTabSection(title: 'Library', start: 2, count: 3),
  PrismTabSection(title: 'Playlists', start: 5, count: 2),
];

const _expandNative = <(double, double)>[
  (-0.001, 0.0278),
  (0.016, 0.1462),
  (0.033, 0.2978),
  (0.049, 0.4455),
  (0.066, 0.5747),
  (0.083, 0.6803),
  (0.099, 0.7632),
  (0.116, 0.8269),
  (0.133, 0.8747),
  (0.149, 0.9101),
  (0.166, 0.9360),
  (0.183, 0.9546),
  (0.199, 0.9680),
  (0.216, 0.9776),
  (0.233, 0.9843),
  (0.249, 0.9891),
  (0.266, 0.9924),
  (0.283, 0.9948),
  (0.299, 0.9964),
  (0.316, 0.9975),
  (0.333, 0.9983),
  (0.349, 0.9988),
  (0.366, 1.0000),
];

const _nativeOnset = -0.011;

double _native(double t) {
  if (t <= _expandNative.first.$1) {
    return _expandNative.first.$2 *
        math.max(0, t - _nativeOnset) /
        (_expandNative.first.$1 - _nativeOnset);
  }
  for (var i = 1; i < _expandNative.length; i++) {
    final (t1, p1) = _expandNative[i];
    if (t <= t1) {
      final (t0, p0) = _expandNative[i - 1];
      return p0 + (p1 - p0) * (t - t0) / (t1 - t0);
    }
  }
  return 1;
}

Future<void> _pump(
  WidgetTester tester, {
  int selected = 0,
  List<PrismTabSection> sections = _sections,
  PrismTabBarPlacement placement = PrismTabBarPlacement.sidebar,
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  ValueChanged<int>? onSelected,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(951, 669)
    ..padding = const FakeViewPadding(right: 84, bottom: 34)
    ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    CupertinoApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Directionality(textDirection: direction, child: child!),
      ),
      home: PrismScaffold(
        tabBarPlacement: placement,
        tabBar: PrismTabBar(
          selectedIndex: selected,
          onSelected: onSelected ?? (_) {},
          tabs: _tabs,
          sections: sections,
        ),
        body: const SizedBox.expand(),
      ),
    ),
  );
}

Rect _row(WidgetTester tester, String label) => tester.getRect(
  find
      .ancestor(of: find.text(label), matching: find.byType(GestureDetector))
      .first,
);

Finder _chevron(String title) => find.descendant(
  of: find.ancestor(
    of: find.text(title),
    matching: find.byType(GestureDetector),
  ),
  matching: find.byKey(const ValueKey('prism-sidebar-chevron')),
);

double _angle(WidgetTester tester, String title) {
  final transform = tester
      .widget<Transform>(
        find.ancestor(of: _chevron(title), matching: find.byType(Transform)),
      )
      .transform;
  return math.atan2(transform.storage[1], transform.storage[0]);
}

int _selectionPainters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(PrismSidebar),
        matching: find.byType(CustomPaint),
      ),
    )
    .where(
      (paint) =>
          paint.painter.runtimeType.toString().contains('SelectionPainter'),
    )
    .length;

void main() {
  test('sections must lie inside the tabs and not overlap', () {
    expect(debugCheckTabSections(8, _sections), isTrue);
    expect(
      () => debugCheckTabSections(8, const [
        PrismTabSection(title: 'A', start: 2, count: 3),
        PrismTabSection(title: 'B', start: 4, count: 2),
      ]),
      throwsFlutterError,
    );
    expect(
      () => debugCheckTabSections(8, const [
        PrismTabSection(title: 'A', start: 6, count: 3),
      ]),
      throwsFlutterError,
    );
    expect(
      () => PrismTabSection(title: 'A', start: 0, count: 0),
      throwsAssertionError,
    );
  });

  test('PrismTabSection compares by value', () {
    expect(
      const PrismTabSection(title: 'A', start: 1, count: 2),
      PrismTabSection(title: 'A', start: 1, count: int.parse('2')),
    );
    expect(
      const PrismTabSection(title: 'A', start: 1, count: 2).hashCode,
      PrismTabSection(title: 'A', start: 1, count: int.parse('2')).hashCode,
    );
    expect(
      const PrismTabSection(title: 'A', start: 1, count: 2),
      isNot(const PrismTabSection(title: 'A', start: 1, count: 3)),
    );
    expect(
      const PrismTabSection(title: 'A', start: 1, count: 2).toString(),
      contains('title: "A"'),
    );
  });

  testWidgets('an overlapping section asserts in the sidebar', (tester) async {
    await _pump(
      tester,
      sections: const [
        PrismTabSection(title: 'A', start: 2, count: 3),
        PrismTabSection(title: 'B', start: 3, count: 3),
      ],
    );
    expect(tester.takeException(), isA<FlutterError>());
  });

  testWidgets('lists loose tabs first, then each section under its header', (
    tester,
  ) async {
    await _pump(tester);

    final order = [
      'Home',
      'Search',
      'Settings',
      'Library',
      'Albums',
      'Songs',
      'Artists',
      'Playlists',
      'Favourites',
      'Recent',
    ];
    final tops = [for (final label in order) _row(tester, label).top];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i], greaterThan(tops[i - 1]), reason: order[i]);
    }

    final settings = _row(tester, 'Settings');
    final library = _row(tester, 'Library');
    expect(library.top - settings.bottom, 10);
    expect(library, Rect.fromLTWH(20, library.top, 240, 44));
    expect(_row(tester, 'Albums').top, library.bottom);
    expect(_row(tester, 'Albums').left, 20);
    expect(_row(tester, 'Artists').bottom, _row(tester, 'Playlists').top - 10);
    expect(_row(tester, 'Favourites').top, _row(tester, 'Playlists').bottom);

    expect(tester.getTopLeft(find.text('Library')).dx, 20 + 16);
    expect(tester.getTopLeft(find.text('Albums')).dx, 20 + 54);
    final title = tester.widget<RichText>(
      find.descendant(
        of: find.text('Library'),
        matching: find.byType(RichText),
      ),
    );
    final colors = PrismColors.of(tester.element(find.text('Library')));
    expect(title.text.style!.fontSize, 17);
    expect(title.text.style!.fontWeight, FontWeight.w500);
    expect(title.text.style!.color, colors.secondaryLabel);

    final chevron = tester.getRect(_chevron('Library'));
    expect(chevron.size, const Size(14, 10.5));
    expect(chevron.center.dx, closeTo(20 + 240 - 1 - 22, .01));
    expect(chevron.center.dy, closeTo(library.center.dy, .01));
    expect(_angle(tester, 'Library'), closeTo(math.pi / 2, 1e-9));
  });

  testWidgets('a sidebar that starts with a section has no gap above it', (
    tester,
  ) async {
    await _pump(
      tester,
      sections: const [PrismTabSection(title: 'All', start: 0, count: 8)],
    );
    final header = _row(tester, 'All');
    await _pump(tester, sections: const []);
    expect(header.top, _row(tester, 'Home').top);
  });

  testWidgets('the bar draws the flat list whatever the sections', (
    tester,
  ) async {
    await _pump(tester, placement: PrismTabBarPlacement.bottom);
    final grouped = {
      for (final tab in _tabs) tab.label: tester.getRect(find.text(tab.label)),
    };
    expect(find.text('Library'), findsNothing);
    await _pump(
      tester,
      placement: PrismTabBarPlacement.bottom,
      sections: const [],
    );
    for (final tab in _tabs) {
      expect(tester.getRect(find.text(tab.label)), grouped[tab.label]);
    }
  });

  testWidgets(
    'collapsing follows the native spring and moves rows, the content '
    'below and the chevron together',
    (tester) async {
      await _pump(tester);
      final library = _row(tester, 'Library');
      final playlists = _row(tester, 'Playlists').top;
      const travel = 3 * 44.0;

      await tester.tap(find.text('Library'));
      var previous = 0.0;
      final frames = <double>[];
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(microseconds: 16667));
        final progress = (playlists - _row(tester, 'Playlists').top) / travel;
        frames.add(progress);
        expect(progress, greaterThanOrEqualTo(previous - 1e-9));
        previous = progress;

        expect(
          1 - _angle(tester, 'Library') / (math.pi / 2),
          closeTo(progress, 1e-6),
        );
        if (progress == 1) continue;
        expect(
          _row(tester, 'Artists').bottom,
          closeTo(_row(tester, 'Playlists').top - 10, 1e-6),
        );
        final clip = tester.getRect(
          find.ancestor(
            of: find.text('Albums'),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Align && widget.alignment == Alignment.bottomCenter,
            ),
          ),
        );
        expect(clip.top, closeTo(library.bottom, 1e-6));
        expect(clip.height, closeTo(travel * (1 - progress), 1e-6));
      }
      for (var frame = 1; frame < frames.length; frame++) {
        final t = frame / 60;
        expect(
          frames[frame],
          closeTo(_native(t + _nativeOnset), .01),
          reason: 'frame $frame',
        );
      }
      expect(frames[22], 1);
      expect(frames[18], lessThan(1));

      expect(find.text('Albums').hitTestable(), findsNothing);
      expect(_angle(tester, 'Library'), closeTo(0, 1e-9));
      expect(_row(tester, 'Playlists').top, library.bottom + 10);
    },
  );

  testWidgets('expanding reverses the motion without a jump', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    final collapsed = _row(tester, 'Playlists').top;

    await tester.tap(find.text('Library'));
    var previous = 0.0;
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      final progress = (_row(tester, 'Playlists').top - collapsed) / 132;
      expect(progress, greaterThanOrEqualTo(previous - 1e-9));
      expect(progress - previous, lessThan(.2));
      expect(
        _angle(tester, 'Library') / (math.pi / 2),
        closeTo(progress, 1e-6),
      );
      previous = progress;
    }
    expect(previous, 1);
    expect(find.text('Albums').hitTestable(), findsOneWidget);
  });

  testWidgets('reduce motion collapses in one frame', (tester) async {
    await _pump(tester, reduceMotion: true);
    await tester.tap(find.text('Library'));
    await tester.pump();
    expect(find.text('Albums').hitTestable(), findsNothing);
    expect(_angle(tester, 'Library'), 0);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the header is a button with an expanded state', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final header = find.bySemanticsLabel('Library');
    expect(
      tester.getSemantics(header),
      isSemantics(
        label: 'Library',
        isButton: true,
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Albums'), findsOneWidget);

    tester.semantics.tap(find.semantics.byLabel('Library'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(header),
      isSemantics(
        label: 'Library',
        isButton: true,
        hasExpandedState: true,
        isExpanded: false,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Albums'), findsNothing);
    handle.dispose();
  });

  testWidgets('the keyboard toggles a focused header', (tester) async {
    await _pump(tester);
    Focus.of(
      tester.element(
        find
            .descendant(
              of: find.ancestor(
                of: find.text('Library'),
                matching: find.byType(FocusableActionDetector),
              ),
              matching: find.byType(Stack),
            )
            .first,
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Albums').hitTestable(), findsNothing);
  });

  testWidgets('a selected tab in a collapsed section leaves no row selected', (
    tester,
  ) async {
    var selected = 3;
    await _pump(tester, selected: selected, onSelected: (i) => selected = i);
    expect(_selectionPainters(tester), 1);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(_selectionPainters(tester), 0);
    expect(selected, 3);

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(_selectionPainters(tester), 1);
  });

  testWidgets('collapsed sections stay collapsed while the sidebar hides', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Hide sidebar'));
    await tester.pumpAndSettle();
    expect(find.byType(PrismSidebar), findsNothing);
    await tester.tap(find.bySemanticsLabel('Show sidebar'));
    await tester.pumpAndSettle();

    expect(find.text('Albums').hitTestable(), findsNothing);
    expect(_angle(tester, 'Library'), 0);
    expect(find.text('Favourites').hitTestable(), findsOneWidget);
  });

  testWidgets('right to left mirrors the header', (tester) async {
    await _pump(tester, direction: TextDirection.rtl);
    final library = _row(tester, 'Library');
    expect(tester.getTopRight(find.text('Library')).dx, library.right - 16);
    expect(
      tester.getRect(_chevron('Library')).center.dx,
      closeTo(library.left + 1 + 22, .01),
    );
    expect(_angle(tester, 'Library'), closeTo(-math.pi / 2, 1e-9));
  });
}
