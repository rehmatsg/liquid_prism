import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'scaffold_slivers_test.dart' show phone;

const PrismToolbarFlightSlot _trailing = PrismToolbarFlightSlot.trailing;
const PrismToolbarFlightSlot _leading = PrismToolbarFlightSlot.leading;
const double _y = 400;

PrismToolbarItem _item(String label, IconData symbol) =>
    PrismToolbarItem(label: label, icon: Icon(symbol), onPressed: () {});

PrismToolbarGroup _group(List<(String, IconData)> items) => PrismToolbarGroup(
  items: [for (final (label, symbol) in items) _item(label, symbol)],
);

const (String, IconData) _star = ('Star', CupertinoIcons.star);
const (String, IconData) _heart = ('Heart', CupertinoIcons.heart);
const (String, IconData) _plus = ('Add', CupertinoIcons.plus);
const (String, IconData) _list = ('List', CupertinoIcons.list_bullet);
const (String, IconData) _more = ('More', CupertinoIcons.ellipsis);

Widget _page(List<PrismToolbarContent> toolbar) => PrismScaffold(
  title: const Text('Page'),
  toolbar: toolbar,
  body: const SizedBox.expand(),
);

Finder _flight(PrismToolbarFlightSlot slot) => find.byKey(ValueKey(slot));

Finder _glass(PrismToolbarFlightSlot slot) =>
    find.descendant(of: _flight(slot), matching: find.byType(RawPrismSurface));

Finder _icon(PrismToolbarFlightSlot slot, IconData symbol) =>
    find.descendant(of: _flight(slot), matching: find.byIcon(symbol));

double _opacity(WidgetTester tester, Finder icon) => tester
    .widget<PrismContentPresence>(
      find
          .ancestor(of: icon, matching: find.byType(PrismContentPresence))
          .first,
    )
    .presence
    .clamp(0.0, 1.0);

List<Rect> _rects(WidgetTester tester, Finder finder) => [
  for (final element in finder.evaluate())
    tester.getRect(find.byElementPredicate((e) => e == element)),
];

typedef _Rest = ({Map<IconData, Rect> glyphs, List<Rect> capsules, Rect? back});

_Rest _rest(WidgetTester tester, List<IconData> symbols) {
  final glass = _rects(
    tester,
    find.byType(RawPrismSurface),
  ).where((rect) => rect.left > 100).toList();
  final back = find.byType(PrismBackButton);
  return (
    glyphs: {
      for (final symbol in symbols)
        if (find.byIcon(symbol).evaluate().isNotEmpty)
          symbol: tester.getRect(find.byIcon(symbol).last),
    },
    capsules: glass,
    back: back.evaluate().isEmpty ? null : tester.getRect(back),
  );
}

Future<GlobalKey<NavigatorState>> _app(
  WidgetTester tester,
  Widget home, {
  bool reduced = false,
}) async {
  phone(tester);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(
      navigatorKey: navigator,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
  return navigator;
}

double _swipeProgress(WidgetTester tester, GlobalKey<NavigatorState> nav) {
  late Route<Object?> top;
  nav.currentState!.popUntil((route) {
    top = route;
    return true;
  });
  return 1 - (top as ModalRoute<Object?>).animation!.value;
}

Future<TestGesture> _drag(WidgetTester tester, double to) async {
  final gesture = await tester.startGesture(const Offset(2, _y));
  await gesture.moveBy(const Offset(20, 0));
  await tester.pump();
  for (var x = 22.0; x < to; x += 20) {
    await gesture.moveTo(Offset(x, _y));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.moveTo(Offset(to, _y));
  for (var frame = 0; frame < 4; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  return gesture;
}

void main() {
  testWidgets('while the finger is down, persisting capsules follow about '
      'half the swipe and nothing else changes', (tester) async {
    final navigator = await _app(
      tester,
      _page([
        _group([_star]),
      ]),
    );
    final a = _rest(tester, [CupertinoIcons.star]);
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page([
          _group([_star, _heart]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    final b = _rest(tester, [CupertinoIcons.star, CupertinoIcons.heart]);
    final back = b.back!;
    final gesture = await _drag(tester, 120);
    for (final hold in [120.0, 241.0]) {
      await gesture.moveTo(Offset(hold, _y));
      Rect? held;
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final p = _swipeProgress(tester, navigator);
        final f = NativeMotion.barSwipeTracking * p;
        final capsule = tester.getRect(_glass(_trailing));
        final expected = Rect.lerp(b.capsules.single, a.capsules.single, f)!;
        expect(capsule.left, closeTo(expected.left, .01));
        expect(capsule.width, closeTo(expected.width, .01));
        expect(capsule.height, b.capsules.single.height);
        if (held != null) expect(capsule, held, reason: 'held at $hold');
        held = capsule;
        for (final symbol in [CupertinoIcons.star, CupertinoIcons.heart]) {
          final icon = _icon(_trailing, symbol);
          expect(icon, findsOneWidget);
          expect(_opacity(tester, icon), 1);
          final rect = tester.getRect(icon);
          expect(rect.size, b.glyphs[symbol]!.size);
          expect(
            (rect.center -
                    (b.glyphs[symbol]!.center +
                        expected.center -
                        b.capsules.single.center))
                .distance,
            lessThan(.01),
            reason: 'glyphs ride with the capsule centre',
          );
        }
        final leaving = _glass(_leading);
        expect(tester.getRect(leaving), back);
        expect(PrismPresence.of(tester.element(leaving)), 1);
        final chevron = _icon(_leading, CupertinoIcons.chevron_back);
        expect(_opacity(tester, chevron), 1);
      }
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a completed swipe morphs after release from the held geometry '
      'without a jump', (tester) async {
    final navigator = await _app(
      tester,
      _page([
        _group([_star]),
      ]),
    );
    final a = _rest(tester, [CupertinoIcons.star]);
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page([
          _group([_star, _heart]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    final b = _rest(tester, [CupertinoIcons.star, CupertinoIcons.heart]);
    final gesture = await _drag(tester, 260);
    Rect capsule() => tester.getRect(_glass(_trailing));
    double heart() => _icon(_trailing, CupertinoIcons.heart).evaluate().isEmpty
        ? 0
        : _opacity(tester, _icon(_trailing, CupertinoIcons.heart));
    var last = capsule();
    var lastHeart = heart();
    var lastBack = PrismPresence.of(tester.element(_glass(_leading)));
    await gesture.up();
    var tallest = 0.0;
    var faded = false;
    for (var frame = 0; frame < 70; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      if (_flight(_trailing).evaluate().isEmpty) break;
      final now = capsule();
      expect((now.center - last.center).distance, lessThan(4));
      expect((now.width - last.width).abs(), lessThan(5));
      expect((now.height - last.height).abs(), lessThan(3));
      final opacity = heart();
      expect((opacity - lastHeart).abs(), lessThan(.25));
      final backOpacity = PrismPresence.of(tester.element(_glass(_leading)));
      expect((backOpacity - lastBack).abs(), lessThan(.25));
      if (frame < 3) {
        expect(opacity, 1, reason: 'the swap waits for the morph to start');
      }
      tallest = now.height > tallest ? now.height : tallest;
      faded |= opacity < .5;
      last = now;
      lastHeart = opacity;
      lastBack = backOpacity;
    }
    expect(tallest, greaterThan(b.capsules.single.height * 1.1));
    expect(faded, isTrue);
    await tester.pumpAndSettle();
    expect(navigator.currentState!.canPop(), isFalse);
    expect(_rest(tester, [CupertinoIcons.star]).capsules, a.capsules);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a cancelled swipe returns the capsules with the page and '
      'changes nothing else', (tester) async {
    final navigator = await _app(
      tester,
      _page([
        _group([_star]),
      ]),
    );
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page([
          _group([_star, _heart]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    final b = _rest(tester, [CupertinoIcons.star, CupertinoIcons.heart]);
    final gesture = await _drag(tester, 100);
    await gesture.up();
    for (var frame = 0; frame < 40; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      if (_flight(_trailing).evaluate().isEmpty) break;
      final p = _swipeProgress(tester, navigator);
      final capsule = tester.getRect(_glass(_trailing));
      expect(capsule.height, b.capsules.single.height);
      expect(
        capsule.width,
        closeTo(
          b.capsules.single.width +
              (44 - b.capsules.single.width) *
                  NativeMotion.barSwipeTracking *
                  p,
          .01,
        ),
      );
      for (final symbol in [CupertinoIcons.star, CupertinoIcons.heart]) {
        expect(_opacity(tester, _icon(_trailing, symbol)), 1);
      }
      expect(PrismPresence.of(tester.element(_glass(_leading))), 1);
    }
    await tester.pumpAndSettle();
    expect(navigator.currentState!.canPop(), isTrue);
    final after = _rest(tester, [CupertinoIcons.star, CupertinoIcons.heart]);
    expect(after.capsules, b.capsules);
    expect(after.glyphs, b.glyphs);
    expect(after.back, b.back);
    expect(tester.takeException(), isNull);
  });

  testWidgets('neighbours that end as one capsule approach each other during '
      'the swipe', (tester) async {
    final navigator = await _app(
      tester,
      _page([
        _group([_plus, _list]),
      ]),
    );
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page([
          _group([_plus, _list]),
          _group([_more]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    final gesture = await _drag(tester, 60);
    double gap() {
      final rects = _rects(tester, _glass(_trailing))
        ..sort((a, b) => a.left.compareTo(b.left));
      return rects.last.left - rects.first.right;
    }

    final start = gap();
    await gesture.moveTo(const Offset(240, _y));
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(gap(), lessThan(start - 5));
    expect(_opacity(tester, _icon(_trailing, CupertinoIcons.ellipsis)), 1);
    expect(
      tester.widget<PrismGroup>(_flight(_trailing)).spacing,
      greaterThan(0),
      reason: 'the group merges the approaching glass',
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduce Motion keeps the items pinned during the swipe and '
      'cross-fades them after release', (tester) async {
    final navigator = await _app(
      tester,
      _page([
        _group([_star]),
      ]),
      reduced: true,
    );
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page([
          _group([_star, _heart]),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    final b = _rest(tester, [CupertinoIcons.star, CupertinoIcons.heart]);
    final gesture = await _drag(tester, 260);
    expect(tester.getRect(_glass(_trailing)), b.capsules.single);
    expect(_opacity(tester, _icon(_trailing, CupertinoIcons.heart)), 1);
    await gesture.up();
    final heart = b.glyphs[CupertinoIcons.heart]!;
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(microseconds: 16667));
      final icon = _icon(_trailing, CupertinoIcons.heart);
      if (icon.evaluate().isEmpty) break;
      expect(tester.getRect(icon).size, heart.size);
      expect(tester.getRect(_glass(_trailing)).height, 44);
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
