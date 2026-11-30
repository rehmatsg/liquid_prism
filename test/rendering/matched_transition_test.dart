import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';

Widget _glass(String label) => PrismSurface(
  child: SizedBox(width: 60, height: 48, child: Center(child: Text(label))),
);

Widget _row(
  bool visible, {
  required PrismTransition transition,
  PrismTransitionStyle? style,
  bool reduceMotion = false,
}) => CupertinoApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Center(
        child: PrismGroup(
          spacing: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _glass('Base'),
              const SizedBox(width: 10),
              SizedBox(
                width: 60,
                height: 48,
                child: PrismVisibility(
                  visible: visible,
                  transition: transition,
                  style: style,
                  child: _glass('Extra'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

double _scale(WidgetTester tester, String label) => tester
    .widgetList<Transform>(
      find.ancestor(of: find.text(label), matching: find.byType(Transform)),
    )
    .map((transform) => transform.transform.storage[0])
    .firstWhere((scale) => scale != 1, orElse: () => 1);

double _opacity(WidgetTester tester, String label) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text(label), matching: find.byType(Opacity)).first,
    )
    .opacity;

void main() {
  test('matched glass leaves its neighbour small and arrives full size', () {
    const from = Offset(-40, 24);
    const centre = Offset(30, 24);
    final start = prismMatchedStretch(
      progress: 0,
      scale: .2,
      from: from,
      centre: centre,
    );
    expect(start.scaleX, .2);
    expect(start.scaleY, .2);
    expect(start.offset, const Offset(-70, 0));

    final half = prismMatchedStretch(
      progress: .5,
      scale: .2,
      from: from,
      centre: centre,
    );
    expect(half.scaleX, closeTo(.6, 1e-9));
    expect(half.offset, const Offset(-35, 0));

    final over = prismMatchedStretch(
      progress: 1.1,
      scale: .2,
      from: from,
      centre: centre,
    );
    expect(over.scaleX, closeTo(1.08, 1e-9));
    expect(over.offset.dx, closeTo(7, 1e-9));

    expect(
      prismMatchedStretch(
        progress: 1,
        scale: .2,
        from: from,
        centre: centre,
      ).isIdentity,
      isTrue,
    );
  });

  test('materializing glass settles from its starting scale', () {
    expect(prismMaterializeStretch(0, 1.2).scaleX, 1.2);
    expect(prismMaterializeStretch(.5, 1.2).scaleY, closeTo(1.1, 1e-9));
    expect(prismMaterializeStretch(1, 1.2).isIdentity, isTrue);
    expect(prismMaterializeStretch(1.3, 1.2).isIdentity, isTrue);
    expect(prismMaterializeStretch(-.2, 1.2).scaleX, 1.2);
    expect(prismMaterializeStretch(0, 1.2).offset, Offset.zero);
  });

  test('the neighbour pulse follows the measured native curve', () {
    const peak = NativeGlassTransition.pulse;
    expect(prismNeighbourPulse(0, peak), 0);
    expect(prismNeighbourPulse(.065, peak), 0);
    var highest = 0.0;
    for (var time = 0.0; time < 1.1; time += .001) {
      highest = math.max(highest, prismNeighbourPulse(time, peak));
    }
    expect(highest, closeTo(peak, 1e-3));
    expect(prismNeighbourPulse(.19, peak), closeTo(.245, .02));
    expect(prismNeighbourPulse(.45, peak), closeTo(-.056, .015));
    expect(prismNeighbourPulse(.7, peak), closeTo(.012, .01));
    expect(prismNeighbourPulse(1.1, peak).abs(), lessThan(.003));
    expect(prismNeighbourPulse(.19, 0), 0);
  });

  testWidgets('materialize enters larger in place and settles', (tester) async {
    const transition = PrismTransition.materialize;
    await tester.pumpWidget(_row(false, transition: transition));
    expect(find.text('Extra'), findsNothing);

    await tester.pumpWidget(_row(true, transition: transition));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), inExclusiveRange(1, 1.2));
    expect(_opacity(tester, 'Extra'), inExclusiveRange(0, 1));
    expect(_scale(tester, 'Base'), 1);

    await tester.pumpAndSettle();
    expect(_scale(tester, 'Extra'), 1);

    await tester.pumpWidget(_row(false, transition: transition));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), inExclusiveRange(1, 1.2));
    await tester.pumpAndSettle();
    expect(find.text('Extra'), findsNothing);
  });

  testWidgets('materializeScale replaces the default', (tester) async {
    const transition = PrismTransition.materialize;
    const style = PrismTransitionStyle(materializeScale: 1);
    await tester.pumpWidget(_row(false, transition: transition, style: style));
    await tester.pumpWidget(_row(true, transition: transition, style: style));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), 1);
    expect(_opacity(tester, 'Extra'), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
  });

  testWidgets('matched glass with no neighbour materializes instead', (
    tester,
  ) async {
    const transition = PrismTransition.matchedGeometry;
    await tester.pumpWidget(_row(false, transition: transition));
    await tester.pumpWidget(_row(true, transition: transition));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), inExclusiveRange(1, 1.2));
    expect(_opacity(tester, 'Extra'), inExclusiveRange(0, 1));
    expect(_scale(tester, 'Base'), 1);
    await tester.pumpAndSettle();
    expect(_opacity(tester, 'Extra'), 1);

    await tester.pumpWidget(_row(false, transition: transition));
    await tester.pumpAndSettle();
    expect(find.text('Extra'), findsNothing);
  });

  testWidgets('reduce motion drops the entering scale', (tester) async {
    const transition = PrismTransition.materialize;
    await tester.pumpWidget(
      _row(false, transition: transition, reduceMotion: true),
    );
    await tester.pumpWidget(
      _row(true, transition: transition, reduceMotion: true),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('an identity visibility passes the outer geometry through', (
    tester,
  ) async {
    Widget build(bool visible) => CupertinoApp(
      home: Center(
        child: PrismVisibility(
          visible: visible,
          child: PrismVisibility(
            visible: true,
            transition: PrismTransition.identity,
            child: _glass('Extra'),
          ),
        ),
      ),
    );
    await tester.pumpWidget(build(false));
    await tester.pumpWidget(build(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scale(tester, 'Extra'), inExclusiveRange(1, 1.2));
    await tester.pumpAndSettle();
  });

  testWidgets('changing the transition keeps the content mounted', (
    tester,
  ) async {
    var mounts = 0;
    Widget build(PrismTransition transition) => CupertinoApp(
      home: Center(
        child: PrismVisibility(
          visible: true,
          transition: transition,
          child: PrismSurface(child: _Counted(onMount: () => mounts++)),
        ),
      ),
    );
    await tester.pumpWidget(build(PrismTransition.identity));
    await tester.pumpWidget(build(PrismTransition.materialize));
    await tester.pumpWidget(build(PrismTransition.matchedGeometry));
    expect(mounts, 1);
  });

  test('transition style carries its geometry fields', () {
    const style = PrismTransitionStyle(
      materializeScale: 1.1,
      matchedScale: .3,
      pulse: .2,
    );
    const same = PrismTransitionStyle(
      materializeScale: 1.1,
      matchedScale: .3,
      pulse: .2,
    );
    expect(style, same);
    expect(style.hashCode, same.hashCode);
    expect(style == const PrismTransitionStyle(matchedScale: .3), isFalse);
    expect(style == style.copyWith(materializeScale: 1), isFalse);
    expect(style.copyWith(pulse: 0).pulse, 0);
    expect(style.copyWith(pulse: 0).matchedScale, .3);
    final merged = style.merge(const PrismTransitionStyle(matchedScale: .5));
    expect(merged.matchedScale, .5);
    expect(merged.materializeScale, 1.1);
    expect(merged.pulse, .2);
  });
}

class _Counted extends StatefulWidget {
  const new({required this.onMount});

  final VoidCallback onMount;

  @override
  State<_Counted> createState() => _CountedState();
}

class _CountedState extends State<_Counted> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(width: 60, height: 48);
}
