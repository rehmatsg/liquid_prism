import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

const _labels = ['Home', 'Library', 'Browse', 'Settings'];
const ValueKey<String> _circleKey = ValueKey('tab-prominent');

List<PrismTab> _tabs({
  int? prominent = 4,
  bool role = true,
  PrismBadge? badge,
}) => [
  for (var i = 0; i < 5; i++)
    if (i < 4 || prominent != null)
      PrismTab(
        label: i == prominent ? 'Add' : _labels[i < 4 ? i : 3],
        icon: const SizedBox(width: 25, height: 25),
        badge: i == prominent ? badge : null,
        role: i == prominent && role ? PrismTabRole.prominent : null,
      ),
];

List<PrismTab> _withAddAt(int at) => [
  for (var i = 0; i < 5; i++)
    if (i == at)
      const PrismTab(
        label: 'Add',
        icon: SizedBox(width: 25, height: 25),
        role: PrismTabRole.prominent,
      )
    else
      PrismTab(
        label: _labels[i < at ? i : i - 1],
        icon: const SizedBox(width: 25, height: 25),
      ),
];

Finder _housing() => find.byWidgetPredicate(
  (w) =>
      w is RawPrismSurface &&
      w.role == PrismRole.tabBar &&
      w.shape != PrismShape.circle,
);

Finder _circle() => find.byWidgetPredicate(
  (w) =>
      w is RawPrismSurface &&
      w.role == PrismRole.tabBar &&
      w.shape == PrismShape.circle,
);

Finder _pill() => find.byKey(const ValueKey('tab-selection'));

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Center(
      child: SizedBox(width: 500, height: 500, child: Center(child: child)),
    ),
  ),
);

class _Bar extends StatefulWidget {
  const new({
    super.key,
    this.tabs,
    this.selected = 1,
    this.style,
    this.axis,
    this.enabled = true,
    this.onLongPressed,
    this.accept = true,
  });

  final List<PrismTab>? tabs;
  final int selected;
  final PrismTabBarStyle? style;
  final Axis? axis;
  final bool enabled;
  final ValueChanged<int>? onLongPressed;
  final bool accept;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  late int selected = widget.selected;
  final requests = <int>[];

  @override
  Widget build(BuildContext context) => PrismTabBar(
    tabs: widget.tabs ?? _tabs(),
    selectedIndex: selected,
    axis: widget.axis,
    style: widget.style,
    onLongPressed: widget.onLongPressed,
    onSelected: !widget.enabled
        ? null
        : (index) {
            requests.add(index);
            if (widget.accept) setState(() => selected = index);
          },
  );
}

List<String> _traversal(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(visit);
  }

  visit(
    tester
        .renderObject(find.byType(PrismTabBar))
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!,
  );
  return labels;
}

double _glyphScale(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(of: _circle(), matching: find.byType(Transform)).first,
    )
    .transform
    .storage[0];

void main() {
  group('layout', () {
    testWidgets('a bar without a role lays out exactly as before', (
      tester,
    ) async {
      Future<({Rect housing, Rect pill, List<Rect> tabs})> measure(
        Axis axis,
        PrismTabBarSizing sizing,
        TextDirection dir,
      ) async {
        await tester.pumpWidget(
          _host(
            _Bar(
              tabs: _tabs(prominent: null),
              axis: axis,
              style: PrismTabBarStyle(sizing: sizing),
            ),
            direction: dir,
          ),
        );
        return (
          housing: tester.getRect(_housing()),
          pill: tester.getRect(_pill()),
          tabs: [
            for (final l in _labels) tester.getRect(find.bySemanticsLabel(l)),
          ],
        );
      }

      final compact = await measure(
        Axis.horizontal,
        PrismTabBarSizing.compact,
        TextDirection.ltr,
      );
      expect(compact.housing, const Rect.fromLTRB(168, 269, 632, 331));
      expect(compact.pill, const Rect.fromLTRB(284, 273, 404, 327));
      expect(compact.tabs.first, const Rect.fromLTRB(176, 273, 288, 327));
      expect(compact.tabs.last, const Rect.fromLTRB(512, 273, 624, 327));

      final fill = await measure(
        Axis.horizontal,
        PrismTabBarSizing.fill,
        TextDirection.ltr,
      );
      expect(fill.housing, const Rect.fromLTRB(150, 269, 650, 331));
      expect(fill.pill, const Rect.fromLTRB(275, 273, 404, 327));
      expect(fill.tabs[2], const Rect.fromLTRB(400, 273, 521, 327));

      final rtl = await measure(
        Axis.horizontal,
        PrismTabBarSizing.compact,
        TextDirection.rtl,
      );
      expect(rtl.housing, const Rect.fromLTRB(168, 269, 632, 331));
      expect(rtl.pill, const Rect.fromLTRB(396, 273, 516, 327));
      expect(rtl.tabs.first, const Rect.fromLTRB(512, 273, 624, 327));

      final vertical = await measure(
        Axis.vertical,
        PrismTabBarSizing.compact,
        TextDirection.ltr,
      );
      expect(vertical.housing, const Rect.fromLTRB(376, 194, 424, 406));
      expect(vertical.pill, const Rect.fromLTRB(378, 246, 422, 304));
      expect(vertical.tabs.last, const Rect.fromLTRB(378, 350, 422, 400));
      expect(_circle(), findsNothing);
    });

    for (final sizing in PrismTabBarSizing.values) {
      testWidgets('horizontal ${sizing.name}: the circle is carved out of the '
          'group and the housing re-pitches its tabs', (tester) async {
        final style = PrismTabBarStyle(sizing: sizing);
        await tester.pumpWidget(
          _host(_Bar(tabs: _tabs(role: false), style: style)),
        );
        final plain = tester.getRect(_housing());

        await tester.pumpWidget(_host(_Bar(key: UniqueKey(), style: style)));
        final housing = tester.getRect(_housing());
        final circle = tester.getRect(_circle());

        expect(circle.width, housing.height, reason: 'circle is bar height');
        expect(circle.height, housing.height);
        expect(circle.left - housing.right, 8, reason: 'native 8 pt gap');
        expect(circle.center.dy, housing.center.dy);
        expect(housing.left, plain.left);
        expect(circle.right, plain.right, reason: 'group keeps its width');
        expect(housing.width, plain.width - 62 - 8);

        final tabs = [
          for (final l in _labels) tester.getRect(find.bySemanticsLabel(l)),
        ];
        final pitch = (housing.width - 16) / 4;
        for (var i = 0; i < 4; i++) {
          expect(tabs[i].width, closeTo(pitch, 1e-9));
          expect(tabs[i].left, closeTo(housing.left + 8 + pitch * i, 1e-9));
        }
        expect(find.text('Add'), findsNothing, reason: 'icon only');
        expect(
          tester.getRect(find.bySemanticsLabel('Add')),
          circle,
          reason: 'the label stays in semantics, on the circle',
        );
      });
    }

    testWidgets('RTL puts the circle on the trailing (left) side', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const _Bar(), direction: TextDirection.rtl),
      );
      final housing = tester.getRect(_housing());
      final circle = tester.getRect(_circle());
      expect(housing.left - circle.right, 8);
      expect(
        tester.getRect(find.bySemanticsLabel('Home')).right,
        housing.right - 8,
        reason: 'first tab at the leading (right) edge',
      );
      expect(
        tester.getRect(find.bySemanticsLabel('Settings')).left,
        closeTo(housing.left + 8, 1e-9),
      );
    });

    testWidgets('vertical: the rail keeps its length and the circle sits '
        '12 pt below it at the rail width', (tester) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: _tabs(prominent: null), axis: Axis.vertical)),
      );
      final plain = tester.getRect(_housing());
      await tester.pumpWidget(
        _host(_Bar(key: UniqueKey(), axis: Axis.vertical)),
      );
      final rail = tester.getRect(_housing());
      final circle = tester.getRect(_circle());
      expect(rail.size, plain.size, reason: 'rail keeps its length');
      expect(rail.size, const Size(48, 212));
      expect(circle.size, const Size(48, 48), reason: 'rail width');
      expect(circle.top - rail.bottom, 12);
      expect(circle.center.dx, rail.center.dx);
      for (var i = 0; i < 4; i++) {
        expect(
          tester.getRect(find.bySemanticsLabel(_labels[i])).top,
          rail.top + 6 + 50.0 * i,
        );
      }
    });

    testWidgets('folded Duo rail matches the native frames', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(466, 678)
        ..padding = const FakeViewPadding(right: 84, bottom: 34)
        ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            tabBar: PrismTabBar(
              tabs: _tabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      expect(
        tester.getRect(_housing()),
        const Rect.fromLTWH(394, 382, 48, 212),
      );
      expect(tester.getRect(_circle()), const Rect.fromLTWH(394, 606, 48, 48));
    });

    testWidgets('iPhone bar matches the native housing and circle frames', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(402, 874)
        ..padding = const FakeViewPadding(top: 62, bottom: 34)
        ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            tabBar: PrismTabBar(
              tabs: _tabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      expect(tester.getRect(_housing()), const Rect.fromLTWH(21, 791, 290, 62));
      expect(tester.getRect(_circle()), const Rect.fromLTWH(319, 791, 62, 62));
      final housing = tester.element(_housing());
      final circle = tester.element(_circle());
      expect(PrismGroupScope.of(housing), isNotNull);
      expect(
        PrismGroupScope.of(circle),
        same(PrismGroupScope.of(housing)),
        reason: "both surfaces join the bar's existing group",
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  testWidgets('the sidebar lists the prominent tab as an ordinary row', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1024, 768)
      ..padding = const FakeViewPadding(top: 24)
      ..viewPadding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    final selected = <int>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          tabBarPlacement: PrismTabBarPlacement.sidebar,
          tabBar: PrismTabBar(
            tabs: _tabs(),
            selectedIndex: 0,
            onSelected: selected.add,
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    expect(_circle(), findsNothing);
    expect(find.text('Add'), findsOneWidget);
    final rows = [
      for (final label in [..._labels, 'Add'])
        tester.getRect(find.bySemanticsLabel(label)),
    ];
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i].left, rows[0].left);
      expect(rows[i].size, rows[0].size);
      expect(rows[i].top, greaterThan(rows[i - 1].top));
    }
    await tester.tap(find.text('Add'));
    expect(selected, [4]);
  });

  group('selection', () {
    testWidgets('selecting the circle fades the pill in place and pops the '
        'glyph; selecting a tab again shows the pill there, lifted', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const _Bar()));
      final state = tester.state<_BarState>(find.byType(_Bar));
      final before = tester.getRect(_pill());
      expect(_glyphScale(tester), 1);

      await tester.tap(find.byKey(_circleKey));
      await tester.pump();
      expect(state.requests, [4]);
      expect(tester.getRect(_pill()).center, before.center);
      await tester.pump(const Duration(milliseconds: 30));
      expect(_glyphScale(tester), greaterThan(1.15));
      final opacity = tester
          .widget<Opacity>(
            find.descendant(of: _pill(), matching: find.byType(Opacity)),
          )
          .opacity;
      expect(opacity, inExclusiveRange(0, 1));
      expect(tester.getRect(_pill()).center, before.center);
      await tester.pump(const Duration(milliseconds: 200));
      expect(_glyphScale(tester), lessThan(1), reason: 'undershoot');
      await tester.pumpAndSettle();
      expect(_pill(), findsNothing, reason: 'hidden while prominent');
      expect(_glyphScale(tester), 1);

      final browse = tester.getRect(find.bySemanticsLabel('Browse'));
      await tester.tap(find.bySemanticsLabel('Browse'));
      await tester.pump();
      expect(state.requests, [4, 2]);
      expect(_pill(), findsNothing, reason: 'fades in from zero');
      await tester.pump(const Duration(milliseconds: 16));
      expect(_pill(), findsOneWidget);
      expect(
        (tester.getRect(_pill()).center.dx - browse.center.dx).abs(),
        lessThan(1),
        reason: 'the pill appears at the new tab instead of travelling',
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_pill()).center.dx, closeTo(browse.center.dx, .5));
    });

    testWidgets('a selection from code leaves and returns to the circle', (
      tester,
    ) async {
      var selected = 0;
      late StateSetter update;
      await tester.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return PrismTabBar(
                tabs: _tabs(),
                selectedIndex: selected,
                onSelected: (i) => setState(() => selected = i),
              );
            },
          ),
        ),
      );
      final home = tester.getRect(_pill()).center;
      update(() => selected = 4);
      await tester.pumpAndSettle();
      expect(_pill(), findsNothing);
      update(() => selected = 3);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      final settings = tester.getRect(find.bySemanticsLabel('Settings'));
      expect(tester.getRect(_pill()).center.dx, closeTo(settings.center.dx, 1));
      expect(home.dx, isNot(closeTo(settings.center.dx, 1)));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(_pill()).center.dx,
        closeTo(settings.center.dx, .5),
      );
    });

    testWidgets('Reduce Motion switches without a pop or a fade', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const _Bar(), reduceMotion: true));
      await tester.tap(find.byKey(_circleKey));
      await tester.pump();
      expect(_pill(), findsNothing);
      expect(_glyphScale(tester), 1);
      await tester.tap(find.bySemanticsLabel('Home'));
      await tester.pump();
      expect(_pill(), findsOneWidget);
      expect(
        tester
            .widget<Opacity>(
              find.descendant(of: _pill(), matching: find.byType(Opacity)),
            )
            .opacity,
        1,
      );
    });

    testWidgets('a drag along the housing never selects the circle', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const _Bar(selected: 0)));
      final state = tester.state<_BarState>(find.byType(_Bar));
      final start = tester.getCenter(find.bySemanticsLabel('Home'));
      final end =
          tester.getCenter(find.byKey(_circleKey)) + const Offset(40, 0);
      final gesture = await tester.startGesture(start);
      for (var i = 1; i <= 20; i++) {
        await gesture.moveTo(Offset.lerp(start, end, i / 20)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(state.requests, [3]);
      final settings = tester.getRect(find.bySemanticsLabel('Settings'));
      expect(
        tester.getRect(_pill()).center.dx,
        closeTo(settings.center.dx, .5),
      );
      expect(
        tester.getRect(_pill()).right,
        lessThan(tester.getRect(_circle()).left),
      );
    });

    testWidgets('a cancelled press on the housing hides the pill again', (
      tester,
    ) async {
      await tester.pumpWidget(_host(const _Bar(selected: 4, accept: false)));
      expect(_pill(), findsNothing);
      final library = tester.getCenter(find.bySemanticsLabel('Library'));
      final gesture = await tester.startGesture(library);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_pill(), findsOneWidget, reason: 'shown under the finger');
      expect(tester.getRect(_pill()).center.dx, closeTo(library.dx, 3));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.state<_BarState>(find.byType(_Bar)).requests, [1]);
      expect(_pill(), findsNothing, reason: 'the request was not accepted');
    });
  });

  group('interaction', () {
    testWidgets('tap, long press and keyboard reach the circle like any tab', (
      tester,
    ) async {
      final longPresses = <int>[];
      await tester.pumpWidget(_host(_Bar(onLongPressed: longPresses.add)));
      final state = tester.state<_BarState>(find.byType(_Bar));
      await tester.longPress(find.byKey(_circleKey));
      await tester.pumpAndSettle();
      expect(longPresses, [4]);
      expect(state.requests, isEmpty, reason: 'a long press does not select');

      await tester.tap(find.byKey(_circleKey));
      await tester.pumpAndSettle();
      expect(state.requests, [4]);
      await tester.tap(find.byKey(_circleKey));
      await tester.pumpAndSettle();
      expect(state.requests, [4, 4], reason: 'reselection is reported');

      tester.semantics.tap(find.semantics.byLabel('Home'));
      await tester.pumpAndSettle();
      Focus.of(
        tester.element(
          find
              .descendant(
                of: find.bySemanticsLabel('Home'),
                matching: find.byType(SizedBox),
              )
              .last,
        ),
      ).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(state.requests.last, 1);
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
      }
      expect(state.requests.sublist(state.requests.length - 3), [
        2,
        3,
        4,
      ], reason: 'arrow keys move from the last housing tab to the circle');
    });

    testWidgets('a disabled bar disables the circle', (tester) async {
      final handle = tester.ensureSemantics();
      final longPresses = <int>[];
      await tester.pumpWidget(
        _host(_Bar(enabled: false, onLongPressed: longPresses.add)),
      );
      await tester.tap(find.byKey(_circleKey), warnIfMissed: false);
      await tester.longPress(find.byKey(_circleKey), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(longPresses, isEmpty);
      final node = tester.getSemantics(find.bySemanticsLabel('Add'));
      expect(node.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
    });

    testWidgets('semantics: one labelled button with the selected state, in '
        'index order', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(_Bar(tabs: _withAddAt(1), selected: 0)));
      expect(find.bySemanticsLabel('Add'), findsOneWidget);
      var node = tester.getSemantics(find.bySemanticsLabel('Add'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isSelected, ui.Tristate.isFalse);
      expect(_traversal(tester), [
        'Home',
        'Add',
        'Library',
        'Browse',
        'Settings',
      ]);

      tester.semantics.tap(find.semantics.byLabel('Add'));
      await tester.pumpAndSettle();
      node = tester.getSemantics(find.bySemanticsLabel('Add'));
      expect(node.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Home'))
            .flagsCollection
            .isSelected,
        ui.Tristate.isFalse,
      );
      handle.dispose();
    });

    testWidgets('a badge on the prominent tab is drawn and announced', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(_Bar(tabs: _tabs(badge: const PrismBadge.count(3)))),
      );
      expect(
        find.descendant(
          of: find.byKey(_circleKey),
          matching: find.byType(PrismBadgedIcon),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Add')).value,
        isNotEmpty,
      );
      handle.dispose();
    });
  });

  group('contract', () {
    testWidgets('two tabs with one role assert', (tester) async {
      await tester.pumpWidget(
        _host(
          PrismTabBar(
            tabs: const [
              PrismTab(
                label: 'A',
                icon: SizedBox(),
                role: PrismTabRole.prominent,
              ),
              PrismTab(
                label: 'B',
                icon: SizedBox(),
                role: PrismTabRole.prominent,
              ),
              PrismTab(label: 'C', icon: SizedBox()),
            ],
            selectedIndex: 2,
            onSelected: (_) {},
          ),
        ),
      );
      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('a search tab is an ordinary tab in the housing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          PrismTabBar(
            tabs: const [
              PrismTab(label: 'Home', icon: SizedBox(width: 25, height: 25)),
              PrismTab(
                label: 'Search',
                icon: SizedBox(width: 25, height: 25),
                role: PrismTabRole.search,
              ),
              PrismTab(
                label: 'Add',
                icon: SizedBox(width: 25, height: 25),
                role: PrismTabRole.prominent,
              ),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      );
      expect(find.text('Search'), findsOneWidget);
      expect(
        tester.getRect(find.bySemanticsLabel('Search')).right,
        lessThan(tester.getRect(_housing()).right),
      );
    });

    test('PrismTab compares and describes its role', () {
      const icon = SizedBox();
      const plain = PrismTab(label: 'Add', icon: icon);
      const prominent = PrismTab(
        label: 'Add',
        icon: icon,
        role: PrismTabRole.prominent,
      );
      expect(prominent, isNot(plain));
      expect(
        prominent,
        const PrismTab(label: 'Add', icon: icon, role: PrismTabRole.prominent),
      );
      expect(
        prominent.hashCode,
        const PrismTab(
          label: 'Add',
          icon: icon,
          role: PrismTabRole.prominent,
        ).hashCode,
      );
      expect(
        prominent.toDiagnosticsNode().toStringDeep(),
        contains('role: prominent'),
      );
      expect(plain.toDiagnosticsNode().toStringDeep(), isNot(contains('role')));
    });
  });
}
