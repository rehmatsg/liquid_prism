import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/callout.dart';
import 'package:liquid_prism/src/controls/tip_content.dart';

import '../support/view.dart';

const PrismTip _tip = PrismTip(title: 'Favorites', message: 'Always on top.');

final Finder _bubble = find.byType(TipContent);

class _Host extends StatefulWidget {
  const new({
    this.tip = _tip,
    this.alignment = Alignment.center,
    this.side,
    this.textDirection = TextDirection.ltr,
    this.reduceMotion = false,
  });

  final PrismTip tip;
  final Alignment alignment;
  final PrismTipSide? side;
  final TextDirection textDirection;
  final bool reduceMotion;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool visible = false;
  int taps = 0;
  int elsewhere = 0;
  final reasons = <PrismTipDismissal>[];

  void show() => setState(() => visible = true);

  @override
  Widget build(BuildContext context) => CupertinoApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: widget.reduceMotion),
      child: Directionality(textDirection: widget.textDirection, child: child!),
    ),
    home: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => elsewhere++,
          ),
        ),
        Align(
          alignment: widget.alignment,
          child: PrismTipAnchor(
            tip: widget.tip,
            visible: visible,
            side: widget.side,
            onDismissed: (reason) => setState(() {
              reasons.add(reason);
              visible = false;
            }),
            child: PrismButton(label: 'Star', onPressed: () => taps++),
          ),
        ),
      ],
    ),
  );
}

Future<_HostState> _open(WidgetTester tester, _Host host) async {
  await tester.pumpWidget(host);
  final state = tester.state<_HostState>(find.byType(_Host))..show();
  await tester.pumpAndSettle();
  return state;
}

void main() {
  group('placement', () {
    CalloutGeometry geometry(Rect target, {CalloutSide? preferred}) =>
        CalloutGeometry(
          target: target,
          bounds: const Rect.fromLTRB(10, 60, 392, 800),
          arrow: const Size(26, 13),
          radius: 34,
          preferred: preferred,
        );
    const body = Size(300, 120);

    test('takes the preferred side, then the one with room', () {
      final middle = Rect.fromCenter(
        center: const Offset(200, 400),
        width: 44,
        height: 44,
      );
      expect(geometry(middle).sideOf(body), CalloutSide.below);
      expect(
        geometry(middle, preferred: CalloutSide.above).sideOf(body),
        CalloutSide.above,
      );
      expect(
        geometry(middle, preferred: CalloutSide.left).sideOf(body),
        CalloutSide.below,
      );
      const low = Rect.fromLTWH(180, 740, 44, 44);
      expect(geometry(low).sideOf(body), CalloutSide.above);
    });

    test('points at the target while the body stays in bounds', () {
      for (final x in [60.0, 200.0, 340.0]) {
        final target = Rect.fromCenter(
          center: Offset(x, 100),
          width: 44,
          height: 44,
        );
        final placed = geometry(target).place(body);
        expect(placed.tip, Offset(x, target.bottom));
        expect(placed.body.left, greaterThanOrEqualTo(10));
        expect(placed.body.right, lessThanOrEqualTo(392));
      }
    });

    test('keeps the arrow on the body for a target in the corner', () {
      final placed = geometry(const Rect.fromLTWH(380, 62, 20, 20)).place(body);
      expect(placed.tip.dx, lessThan(placed.body.right));
      final path = calloutPath(
        placed.body,
        side: placed.side,
        tip: placed.tip,
        arrow: const Size(26, 13),
        radius: 34,
      );
      final bounds = path.getBounds();
      expect(bounds.right, closeTo(placed.body.right, .5));
      expect(bounds.top, closeTo(placed.tip.dy, 2));
      expect(path.computeMetrics().length, 1);
    });
  });

  testWidgets('a tip opens beside its control inside the safe area', (
    tester,
  ) async {
    window(tester, iPhone);
    for (final alignment in [
      Alignment.center,
      Alignment.bottomRight,
      Alignment.topLeft,
    ]) {
      await tester.pumpWidget(const SizedBox());
      await _open(tester, _Host(alignment: alignment));
      final bubble = tester.getRect(_bubble);
      final button = tester.getRect(find.byType(PrismButton).first);
      expect(bubble.overlaps(button), isFalse);
      expect(bubble.left, greaterThanOrEqualTo(10));
      expect(bubble.right, lessThanOrEqualTo(iPhone.size.width - 10));
    }
  }, variant: iOS);

  testWidgets('a tip clears the keyboard', (tester) async {
    window(tester, iPhone);
    await _open(tester, const _Host());
    expect(
      tester.getRect(_bubble).top,
      greaterThan(tester.getRect(find.byType(PrismButton)).bottom),
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 420);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(_bubble).bottom,
      lessThanOrEqualTo(iPhone.size.height - 420),
    );
  }, variant: iOS);

  testWidgets('leading and trailing follow the reading direction', (
    tester,
  ) async {
    window(tester, iPad);
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(const SizedBox());
      await _open(
        tester,
        _Host(side: PrismTipSide.trailing, textDirection: direction),
      );
      final right =
          tester.getRect(_bubble).left >
          tester.getRect(find.byType(PrismButton)).right;
      expect(right, direction == TextDirection.ltr);
    }
  }, variant: iOS);

  testWidgets('it grows from the arrow and leaves the tree when closed', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(const _Host());
    final state = tester.state<_HostState>(find.byType(_Host))..show();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final growing = tester.getRect(_bubble);
    final button = tester.getRect(find.byType(PrismButton));
    await tester.pumpAndSettle();
    final open = tester.getRect(_bubble);
    expect(growing.width, lessThan(open.width));
    expect(growing.center.dx, closeTo(button.center.dx, 1));
    expect(growing.top, lessThan(open.top));
    await tester.tapAt(const Offset(20, 800));
    await tester.pumpAndSettle();
    expect(state.reasons, [PrismTipDismissal.outside]);
    expect(_bubble, findsNothing);
  }, variant: iOS);

  testWidgets('it only fades with Reduce Motion', (tester) async {
    window(tester, iPhone);
    await tester.pumpWidget(const _Host(reduceMotion: true));
    tester.state<_HostState>(find.byType(_Host)).show();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final early = tester.getRect(_bubble);
    await tester.pumpAndSettle();
    expect(tester.getRect(_bubble), early);
  }, variant: iOS);

  testWidgets('every way out reports its reason and lets the touch through', (
    tester,
  ) async {
    window(tester, iPhone);
    var learned = 0;
    final state = await _open(
      tester,
      _Host(
        tip: PrismTip(
          title: 'Favorites',
          actions: [
            PrismTipAction(label: 'Learn', onPressed: () => learned++),
            PrismTipAction(
              label: 'Stay',
              onPressed: () => learned++,
              dismisses: false,
            ),
          ],
        ),
      ),
    );
    Future<void> reopen() async {
      state.show();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect((learned, state.visible), (1, true));
    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    await reopen();
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
    await reopen();
    await tester.tap(find.text('Star'));
    await tester.pumpAndSettle();
    await reopen();
    await tester.tapAt(const Offset(20, 800));
    await tester.pumpAndSettle();
    await reopen();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(learned, 2);
    expect(state.taps, 1);
    expect(state.elsewhere, 1);
    expect(state.reasons, [
      PrismTipDismissal.action,
      PrismTipDismissal.close,
      PrismTipDismissal.target,
      PrismTipDismissal.outside,
      PrismTipDismissal.escape,
    ]);
  }, variant: iOS);

  testWidgets('a long tip at a large text size scrolls inside its room', (
    tester,
  ) async {
    window(tester, iPhone);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      _Host(
        tip: PrismTip(title: 'Favorites', message: 'Always on top. ' * 40),
      ),
    );
    final bubble = tester.getRect(_bubble);
    expect(bubble.top, greaterThanOrEqualTo(0));
    expect(bubble.bottom, lessThanOrEqualTo(iPhone.size.height));
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: _bubble, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position.maxScrollExtent, greaterThan(0));
  }, variant: iOS);

  testWidgets('a tip waits for its page to arrive', (tester) async {
    window(tester, iPhone);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      CupertinoApp(navigatorKey: navigator, home: const SizedBox()),
    );
    navigator.currentState!
        .push(
          CupertinoPageRoute<void>(
            builder: (_) => Center(
              child: PrismTipAnchor(
                tip: _tip,
                child: PrismButton(label: 'Star', onPressed: () {}),
              ),
            ),
          ),
        )
        .ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(_bubble, findsNothing);
    await tester.pumpAndSettle();
    expect(_bubble, findsOneWidget);
  }, variant: iOS);

  testWidgets('a sequence opens each step after the last one closed', (
    tester,
  ) async {
    window(tester, iPhone);
    var ended = 0;
    final tour = PrismTipSequence<String>(['a', 'b'], onEnd: () => ended++);
    addTearDown(tour.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final step in ['a', 'b'])
              PrismTipAnchor.sequence(
                sequence: tour,
                step: step,
                tip: PrismTip(title: 'Tip $step'),
                child: PrismButton(label: step, onPressed: () {}),
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_bubble, findsNothing);
    tour.start();
    await tester.pumpAndSettle();
    expect(find.text('Tip a'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tour.current, isNull);
    expect(find.text('Tip b'), findsNothing);
    await tester.pumpAndSettle();
    expect(tour.current, 'b');
    expect(find.text('Tip a'), findsNothing);
    expect(find.text('Tip b'), findsOneWidget);
    tour.next();
    await tester.pumpAndSettle();
    expect((tour.isRunning, ended), (false, 1));
    expect(_bubble, findsNothing);
  }, variant: iOS);

  test('a sequence moves past steps that are not on screen', () {
    final tour = PrismTipSequence<int>([1, 2, 3]);
    addTearDown(tour.dispose);
    tour
      ..start()
      ..next();
    expect(tour.current, 2);
    tour.end();
    expect(tour.isRunning, isFalse);
  });

  testWidgets('a toolbar item and a tab show their tips', (tester) async {
    window(tester, iPhone);
    final tour = PrismTipSequence<String>(['item', 'tab']);
    addTearDown(tour.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          toolbar: [
            PrismToolbarItem(
              label: 'Filter',
              icon: const Icon(CupertinoIcons.star),
              onPressed: () {},
              tip: PrismTipPresentation.sequence(
                sequence: tour,
                step: 'item',
                tip: const PrismTip(title: 'Item tip'),
              ),
            ),
          ],
          tabBar: PrismTabBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: [
              const PrismTab(icon: Icon(CupertinoIcons.home), label: 'Home'),
              PrismTab(
                icon: const Icon(CupertinoIcons.star),
                label: 'Saved',
                tip: PrismTipPresentation.sequence(
                  sequence: tour,
                  step: 'tab',
                  tip: const PrismTip(title: 'Tab tip'),
                ),
              ),
            ],
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    tour.start();
    await tester.pumpAndSettle();
    final item = tester.getRect(_bubble);
    expect(find.text('Item tip'), findsOneWidget);
    expect(item.top, lessThan(iPhone.size.height / 2));
    tour.next();
    await tester.pumpAndSettle();
    expect(find.text('Tab tip'), findsOneWidget);
    final bar = tester.getRect(find.byType(PrismTabBar));
    expect(tester.getRect(_bubble).bottom, lessThanOrEqualTo(bar.top + 1));
  }, variant: iOS);

  testWidgets('a card gives its space back when it is dismissed', (
    tester,
  ) async {
    window(tester, iPhone);
    var visible = true;
    PrismTipDismissal? reason;
    await tester.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              PrismTipCard(
                tip: _tip,
                visible: visible,
                arrow: PrismTipSide.below,
                onDismissed: (value) => setState(() {
                  reason = value;
                  visible = false;
                }),
              ),
              const Text('Below'),
            ],
          ),
        ),
      ),
    );
    final before = tester.getTopLeft(find.text('Below')).dy;
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final during = tester.getTopLeft(find.text('Below')).dy;
    expect(during, inExclusiveRange(0, before));
    await tester.pumpAndSettle();
    expect(reason, PrismTipDismissal.close);
    expect(tester.getTopLeft(find.text('Below')).dy, 0);
  }, variant: iOS);

  testWidgets('a tooltip with an arrow grows toward its target', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(
      const CupertinoApp(
        home: Center(
          child: PrismTooltip(
            message: 'Refresh',
            style: PrismTooltipStyle(showsArrow: true),
            child: SizedBox.square(dimension: 44, child: Text('x')),
          ),
        ),
      ),
    );
    tester.state<PrismTooltipState>(find.byType(PrismTooltip)).show();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final growing = tester.getRect(find.text('Refresh')).width;
    await tester.pump(const Duration(milliseconds: 600));
    expect(growing, lessThan(tester.getRect(find.text('Refresh')).width));
    final border = tester.widget<CalloutGrowth>(find.byType(CalloutGrowth));
    final target = tester.getRect(find.byType(PrismTooltip));
    expect(border.geometry.target, target);
    expect(tester.getRect(find.text('Refresh')).bottom, lessThan(target.top));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }, variant: iOS);
}
