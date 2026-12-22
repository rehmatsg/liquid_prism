import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/tab_lens_halo.dart';

import '../support/navigation.dart';
import '../support/view.dart';

Rect _rect(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

Rect _group(WidgetTester tester) => tester.getRect(find.byType(PrismTabBar));

Widget _host(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  Brightness? brightness,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: PrismTheme(
      brightness: brightness,
      child: Center(
        child: SizedBox(width: 500, height: 500, child: Center(child: child)),
      ),
    ),
  ),
);

class _Bar extends StatefulWidget {
  const new({
    required this.tabs,
    this.selected = 0,
    this.minimized = false,
    this.style,
    this.axis,
    this.restores = true,
  });

  final List<PrismTab> tabs;
  final int selected;
  final bool minimized;
  final PrismTabBarStyle? style;
  final Axis? axis;
  final bool restores;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  late int selected = widget.selected;
  late bool minimized = widget.minimized;
  final selections = <int>[];
  int expands = 0;

  void minimize(bool value) => setState(() => minimized = value);

  @override
  Widget build(BuildContext context) => PrismTabBar(
    tabs: widget.tabs,
    selectedIndex: selected,
    axis: widget.axis,
    style: widget.style,
    minimized: minimized,
    onExpand: () {
      expands++;
      if (widget.restores) setState(() => minimized = false);
    },
    onSelected: (index) {
      selections.add(index);
      setState(() => selected = index);
    },
  );
}

_BarState _state(WidgetTester tester) =>
    tester.state<_BarState>(find.byType(_Bar));

Future<void> _minimize(WidgetTester tester) async {
  _state(tester).minimize(true);
  await tester.pumpAndSettle();
}

Widget _scaffold({
  required ScrollController scroll,
  PrismTabBarMinimizeBehavior behavior =
      PrismTabBarMinimizeBehavior.onScrollDown,
  List<PrismTab>? tabs,
  ValueChanged<int>? onSelected,
}) => CupertinoApp(
  home: PrismScaffold(
    scrollController: scroll,
    tabBarMinimizeBehavior: behavior,
    tabBar: PrismTabBar(
      tabs: tabs ?? sizedTabs(selectedIcons: true, prominent: true),
      selectedIndex: 0,
      onSelected: onSelected ?? (_) {},
    ),
    slivers: const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
  ),
);

bool _isMinimized() => find.byKey(minimizedTabKey).evaluate().isNotEmpty;

bool _requested(WidgetTester tester) => tester
    .element(find.byType(PrismTabBar))
    .getInheritedWidgetOfExactType<PrismChrome>()!
    .tabBarMinimized;

Future<void> _move(
  WidgetTester tester,
  TestGesture gesture,
  double dy, {
  bool Function()? until,
}) async {
  final steps = dy.abs().round();
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(Offset(0, dy.sign));
    await tester.pump(const Duration(milliseconds: 8));
    if (until?.call() ?? false) return;
  }
}

Future<void> _release(WidgetTester tester, TestGesture gesture) async {
  await tester.pump(const Duration(milliseconds: 300));
  await gesture.up();
  await tester.pumpAndSettle();
}

PaintPattern _clipsCorners({required bool left, required bool right}) =>
    paints..clipPath(
      pathMatcher: predicate<Path>((path) {
        final bounds = path.getBounds();
        bool cuts(Offset corner, double inset) =>
            !path.contains(corner + Offset(inset, 2));
        return cuts(bounds.topLeft, 2) == left &&
            cuts(bounds.topRight, -2) == right;
      }, 'cuts the top left corner: $left, the top right one: $right'),
    );

void main() {
  group('a shape with uneven corners', () {
    const style = PrismTabBarStyle(
      shape: PrismShape.uneven(topLeading: 30, bottomLeading: 30),
    );

    for (final direction in TextDirection.values) {
      final ltr = direction == TextDirection.ltr;

      testWidgets('clips the minimizing tabs as the glass, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _Bar(tabs: sizedTabs(), style: style),
            direction: direction,
          ),
        );
        _state(tester).minimize(true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        expect(
          find.byKey(const ValueKey('tab-minimizing-content')),
          _clipsCorners(left: ltr, right: !ltr),
        );
      });

      testWidgets('clips a held tab’s halo as the glass, ${direction.name}', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            _Bar(tabs: sizedTabs(), style: style),
            direction: direction,
          ),
        );
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(PrismTabBar)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter is LensHalo,
          ),
          _clipsCorners(left: ltr, right: !ltr),
        );
        await gesture.up();
        await tester.pumpAndSettle();
      });
    }
  });

  testWidgets('a concentric shape clips the minimizing tabs to the corners '
      'of its container', (tester) async {
    await tester.pumpWidget(
      _host(
        PrismContainerShape(
          shape: const PrismShape.rect(cornerRadius: 30),
          child: _Bar(
            tabs: sizedTabs(),
            style: const PrismTabBarStyle(shape: PrismShape.concentric()),
          ),
        ),
      ),
    );
    _state(tester).minimize(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(
      find.byKey(const ValueKey('tab-minimizing-content')),
      _clipsCorners(left: true, right: true),
    );
  });

  group('geometry', () {
    for (final sizing in PrismTabBarSizing.values) {
      for (final prominent in [false, true]) {
        testWidgets(
          '${sizing.name}${prominent ? ' with a prominent tab' : ''}: '
          'the bar keeps its size and the circles sit inside it',
          (tester) async {
            await tester.pumpWidget(
              _host(
                _Bar(
                  tabs: sizedTabs(selectedIcons: true, prominent: prominent),
                  style: PrismTabBarStyle(sizing: sizing),
                ),
              ),
            );
            final group = _group(tester);
            await _minimize(tester);
            expect(_group(tester), group, reason: 'layout size is unchanged');
            expect(group.height, 62);
            expect(
              _rect(tester, minimizedTabKey),
              Rect.fromLTWH(group.left + 7, group.top + 7, 48, 48),
            );
            expect(
              tester.getRect(tabBarHousing()),
              _rect(tester, minimizedTabKey),
            );
            if (prominent) {
              expect(
                _rect(tester, prominentTabKey),
                Rect.fromLTWH(group.right - 55, group.top + 7, 48, 48),
              );
            } else {
              expect(find.byKey(prominentTabKey), findsNothing);
            }
            for (final label in tabLabels.skip(1)) {
              expect(find.text(label), findsNothing);
              expect(find.bySemanticsLabel(label), findsNothing);
            }
            expect(find.text('Home'), findsNothing, reason: 'no label');
          },
        );
      }
    }

    testWidgets('RTL mirrors both circles', (tester) async {
      await tester.pumpWidget(
        _host(
          _Bar(tabs: sizedTabs(selectedIcons: true, prominent: true)),
          direction: TextDirection.rtl,
        ),
      );
      final group = _group(tester);
      await _minimize(tester);
      expect(
        _rect(tester, minimizedTabKey),
        Rect.fromLTWH(group.right - 55, group.top + 7, 48, 48),
      );
      expect(
        _rect(tester, prominentTabKey),
        Rect.fromLTWH(group.left + 7, group.top + 7, 48, 48),
      );
    });

    testWidgets('a search tab leaves the housing for the trailing circle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, search: true))),
      );
      final group = _group(tester);
      expect(find.text('Search'), findsOneWidget);
      expect(find.byKey(searchTabKey), findsNothing);
      await _minimize(tester);
      expect(
        _rect(tester, searchTabKey),
        Rect.fromLTWH(group.right - 55, group.top + 7, 48, 48),
      );
      expect(find.text('Search'), findsNothing, reason: 'icon only');
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
    });

    testWidgets('a prominent tab keeps the circle and hides the search tab', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _Bar(
            tabs: sizedTabs(selectedIcons: true, search: true, prominent: true),
          ),
        ),
      );
      await _minimize(tester);
      expect(find.byKey(searchTabKey), findsNothing);
      expect(find.bySemanticsLabel('Search'), findsNothing);
      expect(find.byKey(prominentTabKey), findsOneWidget);
    });

    testWidgets('a selected search tab is the minimized tab, not a circle', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _Bar(tabs: sizedTabs(selectedIcons: true, search: true), selected: 4),
        ),
      );
      await _minimize(tester);
      expect(find.byKey(searchTabKey), findsNothing);
      expect(tester.getSemantics(find.byKey(minimizedTabKey)).label, 'Search');
    });

    testWidgets('a selected prominent tab keeps the last ordinary tab in the '
        'leading circle', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, prominent: true))),
      );
      await tester.tap(find.bySemanticsLabel('Browse'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(prominentTabKey));
      await tester.pumpAndSettle();
      await _minimize(tester);
      final node = tester.getSemantics(find.byKey(minimizedTabKey));
      expect(node.label, 'Browse');
      expect(node.flagsCollection.isSelected, ui.Tristate.isFalse);
      expect(
        tester
            .getSemantics(find.byKey(prominentTabKey))
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
      handle.dispose();
    });

    testWidgets('iPhone window matches the native minimized frames', (
      tester,
    ) async {
      window(tester, iPhone);
      Future<EdgeInsets> pump({required bool minimized}) async {
        await tester.pumpWidget(
          CupertinoApp(
            home: PrismScaffold(
              tabBar: PrismTabBar(
                tabs: sizedTabs(selectedIcons: true, prominent: true),
                selectedIndex: 0,
                minimized: minimized,
                onSelected: (_) {},
              ),
              body: const SizedBox.expand(key: ValueKey('body')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return MediaQuery.paddingOf(
          tester.element(find.byKey(const ValueKey('body'))),
        );
      }

      final resting = await pump(minimized: false);
      final minimized = await pump(minimized: true);
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
      expect(
        _rect(tester, prominentTabKey),
        const Rect.fromLTWH(326, 798, 48, 48),
      );
      expect(minimized, resting, reason: 'the body inset does not change');
    }, variant: iOS);

    testWidgets('open Duo window: circles flush with the ends of the centred '
        'group, as native', (tester) async {
      window(tester, duoUnfoldedPortrait);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            style: const PrismScaffoldStyle(tabBarMaxWidth: 400),
            tabBar: PrismTabBar(
              tabs: sizedTabs(selectedIcons: true, prominent: true),
              selectedIndex: 0,
              minimized: true,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_group(tester), const Rect.fromLTWH(134.5, 868, 400, 62));
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(134.5, 875, 48, 48),
      );
      expect(
        _rect(tester, prominentTabKey),
        const Rect.fromLTWH(534.5 - 48, 875, 48, 48),
      );
    }, variant: iOS);

    group('the circles sit at the group ends, inset only when the group '
        'spans its row', () {
      Future<void> pump(
        WidgetTester tester, {
        required Size size,
        required List<PrismTab> tabs,
        PrismTabBarStyle? style,
        double? maxWidth,
      }) async {
        window(tester, (
          size: size,
          padding: const FakeViewPadding(top: 62, bottom: 34),
        ));
        await tester.pumpWidget(
          CupertinoApp(
            home: PrismScaffold(
              style: PrismScaffoldStyle(tabBarMaxWidth: maxWidth),
              tabBar: PrismTabBar(
                tabs: tabs,
                style: style,
                selectedIndex: 0,
                minimized: true,
                onSelected: (_) {},
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('a compact bar narrower than its row: flush', (tester) async {
        await pump(
          tester,
          size: const Size(402, 874),
          tabs: [
            for (final label in tabLabels.take(3))
              sizedTab(label, selectedIcon: true),
          ],
        );
        final group = _group(tester);
        expect(group.width, lessThan(360));
        expect(
          _rect(tester, minimizedTabKey),
          Rect.fromLTWH(group.left, 798, 48, 48),
        );
      }, variant: iOS);

      testWidgets('a bar spanning the open Duo row: inset, 28 from the '
          'window edges', (tester) async {
        await pump(
          tester,
          size: const Size(669, 951),
          tabs: sizedTabs(selectedIcons: true, prominent: true),
          style: const PrismTabBarStyle(sizing: PrismTabBarSizing.fill),
          maxWidth: 1000,
        );
        expect(_group(tester), const Rect.fromLTWH(21, 868, 627, 62));
        expect(
          _rect(tester, minimizedTabKey),
          const Rect.fromLTWH(28, 875, 48, 48),
        );
        expect(
          _rect(tester, prominentTabKey),
          const Rect.fromLTWH(669 - 28 - 48, 875, 48, 48),
        );
      }, variant: iOS);

      testWidgets('the same bar capped at 400: flush with the group', (
        tester,
      ) async {
        await pump(
          tester,
          size: const Size(669, 951),
          tabs: sizedTabs(selectedIcons: true, prominent: true),
          style: const PrismTabBarStyle(sizing: PrismTabBarSizing.fill),
        );
        final group = _group(tester);
        expect(group.width, 400);
        expect(
          _rect(tester, minimizedTabKey),
          Rect.fromLTWH(group.left, 875, 48, 48),
        );
      }, variant: iOS);
    });

    testWidgets('a vertical bar ignores the flag', (tester) async {
      await tester.pumpWidget(
        _host(
          _Bar(
            tabs: sizedTabs(selectedIcons: true, prominent: true),
            axis: Axis.vertical,
          ),
        ),
      );
      final housing = tester.getRect(tabBarHousing());
      final circle = _rect(tester, prominentTabKey);
      await _minimize(tester);
      expect(find.byKey(minimizedTabKey), findsNothing);
      expect(tester.getRect(tabBarHousing()), housing);
      expect(_rect(tester, prominentTabKey), circle);
      expect(find.bySemanticsLabel('Library'), findsOneWidget);
    });

    testWidgets('the folded Duo rail ignores the scaffold behaviour', (
      tester,
    ) async {
      window(tester, duo);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(_scaffold(scroll: scroll));
      await tester.pumpAndSettle();
      final housing = tester.getRect(tabBarHousing());
      expect(housing, const Rect.fromLTWH(394, 382, 48, 212));
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -200);
      expect(scroll.offset, greaterThan(100));
      expect(_isMinimized(), isFalse);
      await _release(tester, gesture);
      expect(tester.getRect(tabBarHousing()), housing);
    });

    testWidgets('a top dock does not minimize on scroll', (tester) async {
      window(tester, iPhone);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            scrollController: scroll,
            tabBarPlacement: PrismTabBarPlacement.top,
            tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
            tabBar: PrismTabBar(
              tabs: sizedTabs(selectedIcons: true),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            slivers: const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(const Offset(200, 500));
      await _move(tester, gesture, -200);
      expect(scroll.offset, greaterThan(100));
      expect(_requested(tester), isFalse);
      expect(_isMinimized(), isFalse);
      await _release(tester, gesture);
    }, variant: iOS);

    testWidgets('the sidebar ignores the flag', (tester) async {
      window(tester, iPad);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            tabBarPlacement: PrismTabBarPlacement.sidebar,
            tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
            tabBar: PrismTabBar(
              tabs: sizedTabs(selectedIcons: true, prominent: true),
              selectedIndex: 0,
              minimized: true,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(minimizedTabKey), findsNothing);
      for (final label in [...tabLabels, 'Add']) {
        expect(find.text(label), findsOneWidget);
      }
    });
  });

  group('unchanged by default', () {
    testWidgets('minimized: false lays out exactly as before', (tester) async {
      Future<({Rect housing, Rect tab})> measure(
        PrismTabBarSizing sizing,
        TextDirection direction,
      ) async {
        await tester.pumpWidget(
          _host(
            PrismTabBar(
              tabs: sizedTabs(selectedIcons: true),
              selectedIndex: 1,
              style: PrismTabBarStyle(sizing: sizing),
              onSelected: (_) {},
            ),
            direction: direction,
          ),
        );
        return (
          housing: tester.getRect(tabBarHousing()),
          tab: tester.getRect(find.bySemanticsLabel('Home')),
        );
      }

      final compact = await measure(
        PrismTabBarSizing.compact,
        TextDirection.ltr,
      );
      expect(compact.housing, const Rect.fromLTRB(168, 269, 632, 331));
      expect(compact.tab, const Rect.fromLTRB(176, 273, 288, 327));
      final fill = await measure(PrismTabBarSizing.fill, TextDirection.ltr);
      expect(fill.housing, const Rect.fromLTRB(150, 269, 650, 331));
      final rtl = await measure(PrismTabBarSizing.compact, TextDirection.rtl);
      expect(rtl.tab, const Rect.fromLTRB(512, 273, 624, 327));
      expect(find.byKey(minimizedTabKey), findsNothing);
    });

    testWidgets('a scaffold with the default behaviour never minimizes', (
      tester,
    ) async {
      window(tester, iPhone);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            scrollController: scroll,
            tabBar: PrismTabBar(
              tabs: sizedTabs(selectedIcons: true, prominent: true),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            slivers: const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
          ),
        ),
      );
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
      expect(
        _rect(tester, prominentTabKey),
        const Rect.fromLTWH(319, 791, 62, 62),
      );
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -200);
      expect(scroll.offset, greaterThan(100));
      expect(_isMinimized(), isFalse);
      await _release(tester, gesture);
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
    }, variant: iOS);
  });

  group('scaffold', () {
    Future<ScrollController> mount(
      WidgetTester tester, {
      PrismTabBarMinimizeBehavior behavior =
          PrismTabBarMinimizeBehavior.onScrollDown,
      List<PrismTab>? tabs,
      ValueChanged<int>? onSelected,
      double initial = 0,
    }) async {
      window(tester, iPhone);
      final scroll = ScrollController(initialScrollOffset: initial);
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _scaffold(
          scroll: scroll,
          behavior: behavior,
          tabs: tabs,
          onSelected: onSelected,
        ),
      );
      await tester.pumpAndSettle();
      return scroll;
    }

    testWidgets('65 points in one drag minimize while the finger is down', (
      tester,
    ) async {
      final scroll = await mount(tester);
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -120, until: () => _requested(tester));
      expect(_requested(tester), isTrue);
      expect(scroll.offset, inInclusiveRange(65, 66));
      await tester.pump();
      expect(_isMinimized(), isTrue, reason: 'collapsing, finger down');
      await _release(tester, gesture);
      expect(_isMinimized(), isTrue);
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
    }, variant: iOS);

    testWidgets('short drags do not add up', (tester) async {
      final scroll = await mount(tester);
      for (var i = 0; i < 8; i++) {
        final gesture = await tester.startGesture(const Offset(200, 400));
        await _move(tester, gesture, -(kTouchSlop + 10));
        expect(_requested(tester), isFalse);
        await _release(tester, gesture);
      }
      expect(scroll.offset, greaterThan(70));
      expect(_isMinimized(), isFalse);
    }, variant: iOS);

    testWidgets('tapping the minimized tab restores the bar', (tester) async {
      await mount(tester, initial: 400);
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -100);
      await _release(tester, gesture);
      expect(_isMinimized(), isTrue);
      await tester.tap(find.byKey(minimizedTabKey));
      await tester.pumpAndSettle();
      expect(_isMinimized(), isFalse);
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
    }, variant: iOS);

    testWidgets('the status bar restores the bar when its scroll starts', (
      tester,
    ) async {
      final scroll = await mount(tester, initial: 400);
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -100);
      await _release(tester, gesture);
      expect(_isMinimized(), isTrue);
      tester.simulateStatusBarTap();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(scroll.offset, greaterThan(100), reason: 'still scrolling up');
      expect(_requested(tester), isFalse);
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      expect(_isMinimized(), isFalse);
    }, variant: iOS);

    testWidgets('scrolling back restores only at the top edge', (tester) async {
      final scroll = await mount(tester);
      var gesture = await tester.startGesture(const Offset(200, 300));
      await _move(tester, gesture, -150);
      await _release(tester, gesture);
      expect(_isMinimized(), isTrue);
      final minimizedAt = scroll.offset;

      gesture = await tester.startGesture(const Offset(200, 300));
      await _move(tester, gesture, minimizedAt - 40);
      expect(scroll.offset, greaterThan(20));
      await _release(tester, gesture);
      expect(_requested(tester), isTrue, reason: 'short of the top');

      gesture = await tester.startGesture(const Offset(200, 300));
      var above = 0.0;
      await _move(
        tester,
        gesture,
        200,
        until: () {
          if (_requested(tester)) above = scroll.offset;
          return !_requested(tester);
        },
      );
      expect(_requested(tester), isFalse);
      expect(above, greaterThan(0), reason: 'minimized until the top');
      expect(scroll.offset, lessThanOrEqualTo(0));
      expect(_isMinimized(), isTrue, reason: 'restore animates out');
      await tester.pumpAndSettle();
      expect(_isMinimized(), isFalse);
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: iOS);

    testWidgets('onScrollUp mirrors the trigger and restores at the bottom', (
      tester,
    ) async {
      final scroll = await mount(
        tester,
        behavior: PrismTabBarMinimizeBehavior.onScrollUp,
      );
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final bottom = scroll.offset;

      var gesture = await tester.startGesture(const Offset(200, 300));
      await _move(tester, gesture, -60);
      expect(_requested(tester), isFalse, reason: 'wrong direction');
      await _move(tester, gesture, 200, until: () => _requested(tester));
      expect(_requested(tester), isTrue);
      expect(bottom - scroll.offset, inInclusiveRange(65, 66));
      await _move(tester, gesture, 40);
      await _release(tester, gesture);

      gesture = await tester.startGesture(const Offset(200, 300));
      await _move(tester, gesture, -60);
      await _release(tester, gesture);
      expect(scroll.offset, lessThan(bottom));
      expect(_requested(tester), isTrue, reason: 'short of the bottom');

      gesture = await tester.startGesture(const Offset(200, 300));
      await _move(tester, gesture, -300, until: () => !_requested(tester));
      expect(scroll.offset, greaterThanOrEqualTo(bottom));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_isMinimized(), isFalse);
    }, variant: iOS);

    testWidgets('the minimized circles select and restore', (tester) async {
      final selected = <int>[];
      await mount(
        tester,
        tabs: sizedTabs(selectedIcons: true, search: true),
        onSelected: selected.add,
        initial: 400,
      );
      final gesture = await tester.startGesture(const Offset(200, 400));
      await _move(tester, gesture, -100);
      await _release(tester, gesture);
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(326, 798, 48, 48),
      );
      await tester.tap(find.byKey(searchTabKey));
      await tester.pumpAndSettle();
      expect(selected, [4]);
      expect(_isMinimized(), isFalse);
    }, variant: iOS);
  });

  group('interaction', () {
    testWidgets('a tap on the minimized tab calls onExpand', (tester) async {
      await tester.pumpWidget(
        _host(
          _Bar(
            tabs: sizedTabs(selectedIcons: true),
            minimized: true,
            restores: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(minimizedTabKey));
      await tester.pumpAndSettle();
      expect(_state(tester).expands, 1);
      expect(_state(tester).selections, isEmpty);
      expect(_isMinimized(), isTrue, reason: 'the flag is controlled');
    });

    testWidgets('the minimized prominent circle selects and restores', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, prominent: true))),
      );
      await _minimize(tester);
      await tester.tap(find.byKey(prominentTabKey));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_state(tester).expands, 1);
      expect(_isMinimized(), isFalse);
    });

    testWidgets('the minimized search circle selects the search tab and '
        'restores the bar with it selected', (tester) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, search: true))),
      );
      await _minimize(tester);
      await tester.tap(find.byKey(searchTabKey));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_state(tester).expands, 1);
      expect(find.text('Search'), findsOneWidget);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Search'))
            .flagsCollection
            .isSelected,
        ui.Tristate.isTrue,
      );
    });

    testWidgets('semantics: one collapsed button and the trailing circle', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, prominent: true))),
      );
      await _minimize(tester);
      final node = tester.getSemantics(find.byKey(minimizedTabKey));
      expect(node.label, 'Home');
      expect(node.value, 'Collapsed');
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(semanticsTraversal(tester), ['Home', 'Add']);
      tester.semantics.tap(find.semantics.byLabel('Home'));
      await tester.pumpAndSettle();
      expect(_state(tester).expands, 1);
      expect(semanticsTraversal(tester), [...tabLabels, 'Add']);
      handle.dispose();
    });

    testWidgets('hidden tabs are not focusable while minimized', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, prominent: true))),
      );
      Set<FocusNode> nodes() => {
        for (final widget in tester.widgetList<Focus>(
          find.descendant(
            of: find.byType(PrismTabBar),
            matching: find.byType(Focus),
          ),
        ))
          ?widget.focusNode,
      };
      final resting = nodes();
      expect(resting, hasLength(5));
      await _minimize(tester);
      final minimized = nodes();
      expect(minimized, hasLength(2));
      expect(resting.containsAll(minimized), isTrue);
      final focus = Focus.of(
        tester.element(
          find
              .descendant(
                of: find.byKey(minimizedTabKey),
                matching: find.byType(GestureDetector),
              )
              .first,
        ),
      )..requestFocus();
      await tester.pump();
      expect(focus.hasFocus, isTrue);
      Actions.invoke(focus.context!, const ActivateIntent());
      await tester.pumpAndSettle();
      expect(_state(tester).expands, 1);
    });

    for (final brightness in Brightness.values) {
      testWidgets('${brightness.name}: the minimized icon is the selected copy '
          'in the selected colour', (tester) async {
        await tester.pumpWidget(
          _host(
            _Bar(tabs: sizedTabs(selectedIcons: true, prominent: true)),
            brightness: brightness,
          ),
        );
        Color? colorOf(Finder finder) =>
            IconTheme.of(tester.element(finder.first)).color;
        final accent = tester.widget<Text>(find.text('Home')).style!.color;
        final label = tester.widget<Text>(find.text('Library')).style!.color;
        final circle = colorOf(
          find.descendant(
            of: find.byKey(prominentTabKey),
            matching: find.byKey(const ValueKey('icon-Add')),
          ),
        );
        await _minimize(tester);
        final icon = find.descendant(
          of: find.byKey(minimizedTabKey),
          matching: find.byKey(const ValueKey('selected-Home')),
        );
        expect(icon, findsOneWidget);
        expect(colorOf(icon), accent);
        expect(
          colorOf(
            find.descendant(
              of: find.byKey(prominentTabKey),
              matching: find.byKey(const ValueKey('icon-Add')),
            ),
          ),
          circle,
        );
        expect(circle, label);
        if (brightness == Brightness.dark) {
          expect(circle!.computeLuminance(), greaterThan(.5));
        } else {
          expect(circle!.computeLuminance(), lessThan(.1));
        }
      });
    }
  });

  group('transition', () {
    testWidgets('one morph spring drives the housing and both circles', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(_Bar(tabs: sizedTabs(selectedIcons: true, prominent: true))),
      );
      final group = _group(tester);
      _state(tester).minimize(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final housing = _rect(tester, minimizedTabKey);
      final circle = _rect(tester, prominentTabKey);
      expect(housing.width, inExclusiveRange(48, group.width - 70));
      expect(housing.left, inExclusiveRange(group.left, group.left + 7));
      expect(circle.width, inExclusiveRange(48, 62));
      expect(circle.center.dx, closeTo(group.right - 31, 1e-6));
      expect(circle.center.dy, closeTo(group.center.dy, 1e-6));
      expect(tester.getRect(tabBarHousing()), housing);
      expect(
        find.byKey(const ValueKey('tab-minimizing-content')),
        findsOneWidget,
        reason: 'the other items fade out',
      );
      await tester.pump(const Duration(milliseconds: 180));
      final contracted = _rect(tester, minimizedTabKey);
      expect(contracted.width, lessThan(48), reason: 'the morph overshoots');
      expect(contracted.width, greaterThan(40));
      expect(
        find.byKey(const ValueKey('tab-minimizing-content')),
        findsNothing,
      );
      await tester.pumpAndSettle();
      expect(_rect(tester, minimizedTabKey).size, const Size(48, 48));
    });

    testWidgets('hit testing uses the interpolated rects', (tester) async {
      await tester.pumpWidget(
        _host(
          _Bar(
            tabs: sizedTabs(selectedIcons: true, prominent: true),
            restores: false,
          ),
        ),
      );
      final group = _group(tester);
      final restHousing = tester.getRect(tabBarHousing());
      _state(tester).minimize(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final housing = _rect(tester, minimizedTabKey);
      await tester.tapAt(housing.centerRight - const Offset(3, 0));
      await tester.pump();
      expect(_state(tester).expands, 1);
      final outside = Offset(
        (housing.right + restHousing.right) / 2,
        group.center.dy,
      );
      expect(restHousing.contains(outside), isTrue);
      await tester.tapAt(outside);
      await tester.pump();
      expect(_state(tester).expands, 1);
      expect(_state(tester).selections, isEmpty);
      final circle = _rect(tester, prominentTabKey);
      await tester.tapAt(circle.center);
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
    });

    testWidgets('Reduce Motion switches states without the contraction', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          _Bar(tabs: sizedTabs(selectedIcons: true, prominent: true)),
          reduceMotion: true,
        ),
      );
      final group = _group(tester);
      _state(tester).minimize(true);
      await tester.pump();
      expect(
        _rect(tester, minimizedTabKey),
        Rect.fromLTWH(group.left + 7, group.top + 7, 48, 48),
      );
      expect(
        find.byKey(const ValueKey('tab-minimizing-content')),
        findsNothing,
      );
      expect(tester.hasRunningAnimations, isFalse);
      _state(tester).minimize(false);
      await tester.pump();
      expect(find.byKey(minimizedTabKey), findsNothing);
      expect(find.text('Library'), findsOneWidget);
    });
  });

  test('diagnostics describe the flag and the behaviour', () {
    final bar = PrismTabBar(
      tabs: sizedTabs(selectedIcons: true),
      selectedIndex: 0,
      minimized: true,
      onExpand: () {},
      onSelected: (_) {},
    );
    final text = bar.toDiagnosticsNode().toStringDeep();
    expect(text, contains('minimized'));
    expect(text, contains('has onExpand'));
    expect(
      PrismTabBar(
        tabs: sizedTabs(selectedIcons: true),
        selectedIndex: 0,
        onSelected: (_) {},
      ).toDiagnosticsNode().toStringDeep(),
      isNot(contains('minimized')),
    );
    const scaffold = PrismScaffold(
      tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollUp,
      body: SizedBox(),
    );
    expect(
      scaffold.toDiagnosticsNode().toStringDeep(),
      contains('tabBarMinimizeBehavior: onScrollUp'),
    );
    expect(
      const PrismScaffold(body: SizedBox()).toDiagnosticsNode().toStringDeep(),
      isNot(contains('tabBarMinimizeBehavior')),
    );
  });
}
