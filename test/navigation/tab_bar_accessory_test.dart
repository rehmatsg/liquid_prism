import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
const _labels = ['Home', 'Library', 'Browse', 'Settings'];
const _minimizedKey = ValueKey<String>('tab-minimized');
const _prominentKey = ValueKey<String>('tab-prominent');
const _searchKey = ValueKey<String>('tab-search');
const _bodyKey = ValueKey<String>('body');
const _contentKey = ValueKey<String>('accessory-content');

PrismTab _tab(String label, {PrismTabRole? role}) => PrismTab(
  label: label,
  icon: SizedBox(key: ValueKey('icon-$label'), width: 25, height: 25),
  role: role,
);

List<PrismTab> _tabs({bool prominent = false, bool search = false}) => [
  for (final label in _labels) _tab(label),
  if (search) _tab('Search', role: PrismTabRole.search),
  if (prominent) _tab('Add', role: PrismTabRole.prominent),
];

void _window(WidgetTester tester, Size size, FakeViewPadding padding) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}

void _iPhone(WidgetTester tester) => _window(
  tester,
  const Size(402, 874),
  const FakeViewPadding(top: 62, bottom: 34),
);

void _openDuo(WidgetTester tester) => _window(
  tester,
  const Size(669, 951),
  const FakeViewPadding(top: 82, bottom: 34),
);

void _foldedDuo(WidgetTester tester) => _window(
  tester,
  const Size(466, 678),
  const FakeViewPadding(right: 84, bottom: 34),
);

final _placements = <PrismTabBarAccessoryPlacement>[];

class _Content extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    _placements.add(PrismTabBarAccessoryPlacement.of(context));
    return const SizedBox.expand(key: _contentKey);
  }
}

class _Host extends StatefulWidget {
  const new({
    this.tabs,
    this.accessory = true,
    this.minimized = false,
    this.direction = TextDirection.ltr,
    this.reduceMotion = false,
    this.style,
    this.selected = 0,
  });

  final List<PrismTab>? tabs;
  final bool accessory;
  final bool minimized;
  final TextDirection direction;
  final bool reduceMotion;
  final PrismScaffoldStyle? style;
  final int selected;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late bool minimized = widget.minimized;
  late int selected = widget.selected;

  void minimize(bool value) => setState(() => minimized = value);

  @override
  Widget build(BuildContext context) => CupertinoApp(
    home: Directionality(
      textDirection: widget.direction,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: widget.reduceMotion),
          child: PrismScaffold(
            style: widget.style,
            tabBarAccessory: widget.accessory ? const _Content() : null,
            tabBar: PrismTabBar(
              tabs: widget.tabs ?? _tabs(),
              selectedIndex: selected,
              minimized: minimized,
              onExpand: () => minimize(false),
              onSelected: (index) => setState(() => selected = index),
            ),
            body: const SizedBox.expand(key: _bodyKey),
          ),
        ),
      ),
    ),
  );
}

_HostState _host(WidgetTester tester) =>
    tester.state<_HostState>(find.byType(_Host));

Finder _accessory() => find.byWidgetPredicate(
  (w) =>
      w is RawPrismSurface &&
      w.role == PrismRole.tabBar &&
      w.shape == PrismShape.capsule &&
      w.child is SizedBox &&
      (w.child! as SizedBox).width == double.infinity,
);

Rect _accessoryRect(WidgetTester tester) => tester.getRect(_accessory());

double _bodyInset(WidgetTester tester) =>
    MediaQuery.paddingOf(tester.element(find.byKey(_bodyKey))).bottom;

PrismTabBarAccessoryPlacement _placement(WidgetTester tester) =>
    PrismTabBarAccessoryPlacement.of(tester.element(find.byKey(_contentKey)));

Rect? _maybeRect(WidgetTester tester, Key key) {
  final finder = find.byKey(key);
  return finder.evaluate().isEmpty ? null : tester.getRect(finder);
}

double _capsuleGap(Rect a, Rect b) {
  (Offset, Offset, double) axis(Rect r) {
    if (r.width >= r.height) {
      final radius = r.height / 2;
      return (
        Offset(r.left + radius, r.center.dy),
        Offset(r.right - radius, r.center.dy),
        radius,
      );
    }
    final radius = r.width / 2;
    return (
      Offset(r.center.dx, r.top + radius),
      Offset(r.center.dx, r.bottom - radius),
      radius,
    );
  }

  final (a1, a2, ra) = axis(a);
  final (b1, b2, rb) = axis(b);
  var best = double.infinity;
  for (var i = 0; i <= 40; i++) {
    final p = Offset.lerp(a1, a2, i / 40)!;
    for (var j = 0; j <= 40; j++) {
      best = math.min(best, (p - Offset.lerp(b1, b2, j / 40)!).distance);
    }
  }
  return best - ra - rb;
}

Future<void> _mount(WidgetTester tester, Widget host) async {
  await tester.pumpWidget(host);
  await tester.pumpAndSettle();
}

void main() {
  setUp(_placements.clear);

  group('iPhone geometry', () {
    for (final prominent in [false, true]) {
      final name = prominent ? 'with a prominent tab' : 'four tabs';
      testWidgets('$name: expanded above the group, inline between the '
          'circles', (tester) async {
        _iPhone(tester);
        await _mount(tester, _Host(tabs: _tabs(prominent: prominent)));
        expect(_accessoryRect(tester), const Rect.fromLTWH(21, 735, 360, 48));
        expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
        final expandedInset = _bodyInset(tester);

        _host(tester).minimize(true);
        await tester.pumpAndSettle();
        expect(
          _accessoryRect(tester),
          prominent
              ? const Rect.fromLTWH(90, 798, 222, 48)
              : const Rect.fromLTWH(90, 798, 284, 48),
        );
        expect(_placement(tester), PrismTabBarAccessoryPlacement.inline);
        expect(_bodyInset(tester), expandedInset - 56);
        final circle = tester.getRect(find.byKey(_minimizedKey));
        expect(_accessoryRect(tester).left - circle.right, 14);
        if (prominent) {
          expect(
            tester.getRect(find.byKey(_prominentKey)).left -
                _accessoryRect(tester).right,
            14,
          );
        }
      }, variant: _iOS);
    }

    testWidgets('the body inset grows by 56 only while expanded', (
      tester,
    ) async {
      _iPhone(tester);
      await _mount(tester, const _Host(accessory: false));
      final plain = _bodyInset(tester);
      await _mount(tester, const _Host());
      expect(_bodyInset(tester), plain + 56);
      _host(tester).minimize(true);
      await tester.pump();
      expect(
        _bodyInset(tester),
        plain,
        reason: 'the inset returns in the frame minimize starts',
      );
      expect(_placement(tester), PrismTabBarAccessoryPlacement.inline);
    }, variant: _iOS);

    testWidgets('a plain search tab takes the trailing circle', (tester) async {
      _iPhone(tester);
      await _mount(tester, _Host(tabs: _tabs(search: true), minimized: true));
      final trailing = tester.getRect(find.byKey(_searchKey));
      expect(trailing.left - _accessoryRect(tester).right, 14);
    }, variant: _iOS);

    testWidgets('a selected search tab leaves the row to the edge', (
      tester,
    ) async {
      _iPhone(tester);
      await _mount(
        tester,
        _Host(tabs: _tabs(search: true), minimized: true, selected: 4),
      );
      expect(find.byKey(_searchKey), findsNothing);
      expect(_accessoryRect(tester), const Rect.fromLTWH(90, 798, 284, 48));
    }, variant: _iOS);

    testWidgets('RTL mirrors the inline row', (tester) async {
      _iPhone(tester);
      await _mount(
        tester,
        _Host(
          tabs: _tabs(prominent: true),
          minimized: true,
          direction: TextDirection.rtl,
        ),
      );
      expect(_accessoryRect(tester), const Rect.fromLTWH(90, 798, 222, 48));
      final circle = tester.getRect(find.byKey(_minimizedKey));
      expect(circle.left - _accessoryRect(tester).right, 14);
      final prominent = tester.getRect(find.byKey(_prominentKey));
      expect(_accessoryRect(tester).left - prominent.right, 14);
    }, variant: _iOS);
  });

  group('iPhone Duo geometry', () {
    testWidgets('open: expanded at the 400 pt group, inline between the '
        'circles', (tester) async {
      _openDuo(tester);
      await _mount(
        tester,
        _Host(
          tabs: _tabs(prominent: true),
          style: const PrismScaffoldStyle(tabBarMaxWidth: 400),
        ),
      );
      final group = tester.getRect(find.byType(PrismTabBar));
      expect(group, const Rect.fromLTWH(134.5, 868, 400, 62));
      expect(_accessoryRect(tester), const Rect.fromLTWH(134.5, 812, 400, 48));
      _host(tester).minimize(true);
      await tester.pumpAndSettle();
      final circle = tester.getRect(find.byKey(_minimizedKey));
      final prominent = tester.getRect(find.byKey(_prominentKey));
      final accessory = _accessoryRect(tester);
      expect(circle, const Rect.fromLTWH(134.5, 875, 48, 48));
      expect(prominent, const Rect.fromLTWH(486.5, 875, 48, 48));
      expect(accessory, const Rect.fromLTWH(196.5, 875, 276, 48));
      expect(accessory.left - circle.right, 14);
      expect(prominent.left - accessory.right, 14);
    }, variant: _iOS);

    testWidgets('folded: in the content column at the circle row, always '
        'expanded', (tester) async {
      _foldedDuo(tester);
      await _mount(tester, _Host(tabs: _tabs(prominent: true)));
      expect(
        tester.getRect(find.byKey(_prominentKey)),
        const Rect.fromLTWH(394, 606, 48, 48),
      );
      expect(_accessoryRect(tester), const Rect.fromLTWH(50, 606, 290, 48));
      expect(_bodyInset(tester), 72);
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      _host(tester).minimize(true);
      await tester.pumpAndSettle();
      expect(_accessoryRect(tester), const Rect.fromLTWH(50, 606, 290, 48));
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
    }, variant: _iOS);

    testWidgets('open in landscape: the rail posture', (tester) async {
      _window(
        tester,
        const Size(951, 669),
        const FakeViewPadding(top: 24, right: 84, bottom: 21),
      );
      await _mount(tester, _Host(tabs: _tabs(prominent: true)));
      expect(_accessoryRect(tester), const Rect.fromLTWH(50, 597, 775, 48));
      expect(_bodyInset(tester), 72);
    }, variant: _iOS);
  });

  group('unchanged without an accessory', () {
    testWidgets('bar, body inset and semantics match a scaffold without one', (
      tester,
    ) async {
      _iPhone(tester);
      await _mount(tester, const _Host(accessory: false));
      final bar = tester.getRect(find.byType(PrismTabBar));
      final inset = _bodyInset(tester);
      expect(_accessory(), findsNothing);
      _host(tester).minimize(true);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(PrismTabBar)), bar);
      expect(_bodyInset(tester), inset);
      expect(_accessory(), findsNothing);
    }, variant: _iOS);

    testWidgets('outside an accessory the placement reads expanded', (
      tester,
    ) async {
      late BuildContext inner;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            inner = context;
            return const SizedBox();
          },
        ),
      );
      expect(PrismTabBarAccessoryPlacement.maybeOf(inner), isNull);
      expect(
        PrismTabBarAccessoryPlacement.of(inner),
        PrismTabBarAccessoryPlacement.expanded,
      );
    });
  });

  group('motion', () {
    Future<List<(Rect, Rect?, Rect?, Rect?)>> frames(
      WidgetTester tester,
      bool minimized,
    ) async {
      final out = <(Rect, Rect?, Rect?, Rect?)>[];
      _host(tester).minimize(minimized);
      for (var i = 0; i < 50; i++) {
        await tester.pump(
          i == 0 ? Duration.zero : const Duration(microseconds: 16667),
        );
        out.add((
          _accessoryRect(tester),
          _maybeRect(tester, _minimizedKey),
          _maybeRect(tester, _prominentKey),
          _maybeRect(tester, _searchKey),
        ));
      }
      await tester.pumpAndSettle();
      return out;
    }

    for (final (name, tabs) in [
      ('four tabs', _tabs()),
      ('a prominent tab', _tabs(prominent: true)),
      ('a search tab', _tabs(search: true)),
    ]) {
      testWidgets('$name: no pop and no collision with the circles through '
          'minimize and restore', (tester) async {
        _iPhone(tester);
        await _mount(tester, _Host(tabs: tabs));
        final expanded = _accessoryRect(tester);
        for (final minimized in [true, false]) {
          var last = _accessoryRect(tester);
          final samples = await frames(tester, minimized);
          for (final (i, (accessory, circle, prominent, search))
              in samples.indexed) {
            final step = math.max(
              (accessory.left - last.left).abs(),
              (accessory.top - last.top).abs(),
            );
            expect(
              step,
              lessThan(20),
              reason: 'frame $i: the accessory must not jump',
            );
            last = accessory;
            for (final other in [prominent, search]) {
              if (other == null) continue;
              expect(
                _capsuleGap(accessory, other),
                greaterThan(0),
                reason: 'frame $i: the accessory meets a circle',
              );
            }
            if (circle != null && circle.width <= 56) {
              expect(
                _capsuleGap(accessory, circle),
                greaterThan(0),
                reason: 'frame $i: the accessory meets the minimized tab',
              );
            }
          }
        }
        expect(_accessoryRect(tester), expanded);
      }, variant: _iOS);
    }

    for (final prominent in [false, true]) {
      testWidgets('${prominent ? 'prominent' : 'four tabs'}: while '
          'minimizing it only meets the housing where the tabs have faded, '
          'and never the selected icon', (tester) async {
        _iPhone(tester);
        await _mount(tester, _Host(tabs: _tabs(prominent: prominent)));
        double items() {
          final content = find.descendant(
            of: find.byKey(const ValueKey('tab-minimizing-content')),
            matching: find.byType(Opacity),
          );
          if (content.evaluate().isEmpty) return 0;
          return tester.widget<Opacity>(content.first).opacity;
        }

        for (final minimized in [true, false]) {
          _host(tester).minimize(minimized);
          for (var i = 0; i < 45; i++) {
            await tester.pump(
              i == 0 ? Duration.zero : const Duration(microseconds: 16667),
            );
            final accessory = _accessoryRect(tester);
            final icon = _maybeRect(
              tester,
              const ValueKey('tab-minimized-icon'),
            );
            if (icon != null) {
              expect(
                _capsuleGap(
                  accessory,
                  Rect.fromCenter(center: icon.center, width: 25, height: 25),
                ),
                greaterThan(0),
                reason: 'frame $i: the accessory covers the selected icon',
              );
            }
            final housing = _maybeRect(tester, _minimizedKey);
            if (minimized &&
                housing != null &&
                _capsuleGap(accessory, housing) < 0) {
              expect(
                items(),
                lessThan(.25),
                reason: 'frame $i: the accessory meets visible tabs',
              );
            }
          }
          await tester.pumpAndSettle();
        }
      }, variant: _iOS);
    }

    testWidgets('the tab bar paints over the accessory', (tester) async {
      _iPhone(tester);
      await _mount(tester, const _Host());
      final order = <Object>[];
      void visit(Element element) {
        final widget = element.widget;
        if (widget is PrismTabBar) order.add('bar');
        if (widget is RawPrismSurface &&
            widget.shape == PrismShape.capsule &&
            widget.child is SizedBox &&
            (widget.child! as SizedBox).width == double.infinity) {
          order.add('accessory');
        }
        element.visitChildren(visit);
      }

      tester.binding.rootElement!.visitChildren(visit);
      expect(order, ['accessory', 'bar']);
    }, variant: _iOS);

    testWidgets('restore follows the native springs: the row first, the '
        'width 0.05 s later', (tester) async {
      _iPhone(tester);
      await _mount(tester, const _Host(minimized: true));
      final inline = _accessoryRect(tester);
      _host(tester).minimize(false);
      final rows = <double>[];
      final lefts = <double>[];
      for (var i = 0; i < 18; i++) {
        await tester.pump(
          i == 0 ? Duration.zero : const Duration(microseconds: 16667),
        );
        final rect = _accessoryRect(tester);
        rows.add((inline.top - rect.top) / (inline.top - 735));
        lefts.add((inline.left - rect.left) / (inline.left - 21));
      }
      const nativeRow = [
        0.051, 0.172, 0.324, 0.480, 0.624, 0.746, 0.844, 0.918, //
        0.971, 1.006, 1.026, 1.036, 1.038, 1.036, 1.032,
      ];
      const nativeLeft = [
        0.037, 0.127, 0.246, 0.377, 0.505, 0.624, 0.727, 0.814, //
        0.884, 0.938, 0.978, 1.006, 1.023, 1.034,
      ];
      for (var i = 0; i < nativeRow.length; i++) {
        expect(
          rows[i + 1],
          closeTo(nativeRow[i], .012),
          reason: 'row, frame ${i + 1}',
        );
      }
      for (var i = 0; i < 3; i++) {
        expect(
          lefts[i + 1],
          closeTo(0, 1e-6),
          reason: 'width waits, frame ${i + 1}',
        );
      }
      for (var i = 0; i < nativeLeft.length; i++) {
        expect(
          lefts[i + 4],
          closeTo(nativeLeft[i], .012),
          reason: 'width, frame ${i + 4}',
        );
      }
      await tester.pumpAndSettle();
    }, variant: _iOS);

    testWidgets('minimize: the width moves in the frame the bar does, the row '
        'after it', (tester) async {
      _iPhone(tester);
      await _mount(tester, const _Host());
      final expanded = _accessoryRect(tester);
      _host(tester).minimize(true);
      await tester.pump();
      await tester.pump(const Duration(microseconds: 16667));
      final first = _accessoryRect(tester);
      expect(first.left, greaterThan(expanded.left));
      expect(first.top, expanded.top);
      expect(
        tester.getRect(find.byKey(_minimizedKey)).width,
        lessThan(360),
        reason: 'the bar morph started in the same frame',
      );
      await tester.pump(const Duration(microseconds: 16667 * 2));
      expect(_accessoryRect(tester).top, greaterThan(expanded.top));
      await tester.pumpAndSettle();
    }, variant: _iOS);

    testWidgets('Reduce Motion switches in one frame', (tester) async {
      _iPhone(tester);
      await _mount(tester, const _Host(reduceMotion: true));
      _host(tester).minimize(true);
      await tester.pump();
      expect(_accessoryRect(tester), const Rect.fromLTWH(90, 798, 284, 48));
      expect(tester.hasRunningAnimations, isFalse);
      _host(tester).minimize(false);
      await tester.pump();
      expect(_accessoryRect(tester), const Rect.fromLTWH(21, 735, 360, 48));
    }, variant: _iOS);
  });

  group('scaffold', () {
    testWidgets('scrolling down minimizes it with the bar', (tester) async {
      _iPhone(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await _mount(
        tester,
        CupertinoApp(
          home: PrismScaffold(
            scrollController: scroll,
            tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
            tabBarAccessory: const _Content(),
            tabBar: PrismTabBar(
              tabs: _tabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            slivers: const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
          ),
        ),
      );
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(_placement(tester), PrismTabBarAccessoryPlacement.inline);
      expect(_accessoryRect(tester), const Rect.fromLTWH(90, 798, 284, 48));
      await tester.tap(find.byKey(_minimizedKey));
      await tester.pumpAndSettle();
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      expect(_accessoryRect(tester), const Rect.fromLTWH(21, 735, 360, 48));
    }, variant: _iOS);

    testWidgets('tab bar search keeps it expanded above the collapsed row', (
      tester,
    ) async {
      _iPhone(tester);
      final query = TextEditingController();
      addTearDown(query.dispose);
      var selected = 0;
      await _mount(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CupertinoApp(
            home: PrismScaffold(
              tabBarSearch: PrismTabBarSearch(controller: query),
              tabBarAccessory: const _Content(),
              tabBar: PrismTabBar(
                tabs: _tabs(search: true),
                selectedIndex: selected,
                onSelected: (index) => setState(() => selected = index),
              ),
              body: const SizedBox.expand(key: _bodyKey),
            ),
          ),
        ),
      );
      final resting = _bodyInset(tester);
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      expect(_accessoryRect(tester), const Rect.fromLTWH(28, 742, 346, 48));
      expect(_bodyInset(tester), resting - 7);
    }, variant: _iOS);

    testWidgets('rail search lifts it 56 pt above the circle row', (
      tester,
    ) async {
      _foldedDuo(tester);
      final query = TextEditingController();
      addTearDown(query.dispose);
      var selected = 0;
      await _mount(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CupertinoApp(
            home: PrismScaffold(
              tabBarSearch: PrismTabBarSearch(controller: query),
              tabBarAccessory: const _Content(),
              tabBar: PrismTabBar(
                tabs: _tabs(search: true),
                selectedIndex: selected,
                onSelected: (index) => setState(() => selected = index),
              ),
              body: const SizedBox.expand(key: _bodyKey),
            ),
          ),
        ),
      );
      expect(_accessoryRect(tester), const Rect.fromLTWH(50, 606, 290, 48));
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      expect(_accessoryRect(tester), const Rect.fromLTWH(50, 550, 290, 48));
      expect(_bodyInset(tester), 128);
    }, variant: _iOS);

    testWidgets('inline content receives taps through the bar row', (
      tester,
    ) async {
      _iPhone(tester);
      var taps = 0;
      await _mount(
        tester,
        CupertinoApp(
          home: PrismScaffold(
            tabBarAccessory: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox.expand(key: _contentKey),
            ),
            tabBar: PrismTabBar(
              tabs: _tabs(prominent: true),
              selectedIndex: 0,
              minimized: true,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      await tester.tap(find.byKey(_contentKey));
      expect(taps, 1);
    }, variant: _iOS);

    testWidgets('a software keyboard hides it with the bar', (tester) async {
      _iPhone(tester);
      await _mount(tester, const _Host());
      expect(_accessory(), findsOneWidget);
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pump();
      expect(find.byType(PrismTabBar), findsNothing);
      expect(_accessory(), findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(_accessoryRect(tester), const Rect.fromLTWH(21, 735, 360, 48));
    }, variant: _iOS);

    testWidgets('with the tabs in a sidebar it sits at the content bottom', (
      tester,
    ) async {
      _window(tester, const Size(1024, 768), const FakeViewPadding(top: 24));
      await _mount(
        tester,
        CupertinoApp(
          home: PrismScaffold(
            tabBarPlacement: PrismTabBarPlacement.sidebar,
            tabBarAccessory: const _Content(),
            tabBar: PrismTabBar(
              tabs: _tabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(key: _bodyKey),
          ),
        ),
      );
      final accessory = _accessoryRect(tester);
      final body = tester.getRect(find.byKey(_bodyKey));
      expect(accessory.height, 48);
      expect(accessory.bottom, 768 - 21);
      expect(accessory.width, 440);
      expect(accessory.center.dx, closeTo(body.center.dx, 200));
      expect(_placement(tester), PrismTabBarAccessoryPlacement.expanded);
      expect(_bodyInset(tester), 768 - accessory.top + 3);
    }, variant: _iOS);
  });
}
