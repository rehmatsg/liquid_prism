import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/scaffold/scaffold_toolbars.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/navigation.dart';
import '../support/view.dart';

const double _y = 400;

PrismToolbarItem _item(
  String label,
  IconData symbol, {
  PrismToolbarPlacement placement = PrismToolbarPlacement.automatic,
}) => PrismToolbarItem(
  label: label,
  icon: Icon(symbol),
  placement: placement,
  onPressed: () {},
);

Widget _page({
  bool leading = false,
  IconData trailing = CupertinoIcons.heart,
  bool bottom = false,
}) => PrismScaffold(
  title: const Text('Page'),
  toolbar: [
    if (leading)
      _item(
        'Close',
        CupertinoIcons.xmark,
        placement: PrismToolbarPlacement.topLeading,
      ),
    PrismToolbarGroup(
      items: [_item('Star', CupertinoIcons.star), _item('Other', trailing)],
    ),
    if (bottom)
      _item(
        'Files',
        CupertinoIcons.folder,
        placement: PrismToolbarPlacement.bottomLeading,
      ),
  ],
  body: const SizedBox.expand(),
);

final Finder _anyFlight = find.byWidgetPredicate(
  (widget) =>
      widget is PrismGroup && widget.key is ValueKey<PrismToolbarFlightSlot>,
);

Finder _flight(PrismToolbarFlightSlot slot) => find.byKey(ValueKey(slot));

final Finder _hidden = find.byWidgetPredicate(
  (widget) => widget is Visibility && !widget.visible,
);

bool _hiddenIcon(WidgetTester tester, IconData symbol) => find
    .byIcon(symbol)
    .evaluate()
    .any(
      (element) => find
          .ancestor(
            of: find.byElementPredicate((e) => e == element),
            matching: _hidden,
          )
          .evaluate()
          .isNotEmpty,
    );

Future<GlobalKey<NavigatorState>> _app(
  WidgetTester tester,
  Widget home, {
  TransitionBuilder? builder,
}) async {
  phone(tester);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(navigatorKey: navigator, builder: builder, home: home),
  );
  await tester.pumpAndSettle();
  return navigator;
}

Future<void> _expectNoFlight(
  WidgetTester tester,
  List<IconData> symbols, {
  int frames = 40,
}) async {
  for (var frame = 0; frame < frames; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
    expect(_anyFlight, findsNothing, reason: 'frame $frame');
    for (final symbol in symbols) {
      expect(_hiddenIcon(tester, symbol), isFalse, reason: '$symbol $frame');
    }
  }
  await tester.pumpAndSettle();
}

class _DragRoute extends PageRoute<void> {
  new({required this.builder});

  final WidgetBuilder builder;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 500);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CupertinoPageTransition(
    primaryRouteAnimation: animation,
    secondaryRouteAnimation: secondaryAnimation,
    linearTransition: navigator!.userGestureInProgress,
    child: child,
  );

  void begin() => navigator!.didStartUserGesture();

  double get position => controller!.value;

  set position(double value) => controller!.value = value;

  void end({required bool complete}) {
    if (complete) {
      navigator!.pop();
      controller!.animateBack(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.fastEaseInToSlowEaseOut,
      );
    } else {
      controller!.animateTo(
        1,
        duration: const Duration(milliseconds: 350),
        curve: Curves.fastEaseInToSlowEaseOut,
      );
    }
    late AnimationStatusListener done;
    done = (_) {
      navigator!.didStopUserGesture();
      controller!.removeStatusListener(done);
    };
    controller!.addStatusListener(done);
  }
}

class _CardRoute extends ModalRoute<void> {
  new({required this.builder});

  final WidgetBuilder builder;
  bool _covering = false;

  @override
  bool get opaque => _covering;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  TickerFuture didPush() {
    animation!.addStatusListener(_cover);
    return super.didPush();
  }

  void _cover(AnimationStatus status) {
    final covering = status == AnimationStatus.completed;
    if (covering == _covering) return;
    _covering = covering;
    changedInternalState();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => ScaleTransition(
    scale: Tween<double>(begin: .3, end: 1).animate(animation),
    child: ClipRRect(borderRadius: BorderRadius.circular(24), child: child),
  );
}

void main() {
  group('release detection', () {
    Future<void> run(
      WidgetTester tester, {
      required bool complete,
      required bool stock,
    }) async {
      final navigator = await _app(
        tester,
        PrismScaffold(
          title: const Text('Page'),
          toolbar: [_item('Star', CupertinoIcons.star)],
          body: const SizedBox.expand(),
        ),
      );
      final route = stock
          ? CupertinoPageRoute<void>(
              builder: (_) => _page(trailing: CupertinoIcons.bell),
            )
          : _DragRoute(builder: (_) => _page(trailing: CupertinoIcons.bell));
      navigator.currentState!.push<void>(route);
      await tester.pumpAndSettle();
      TestGesture? gesture;
      if (route is _DragRoute) {
        route
          ..begin()
          ..position = .95;
        await tester.pump();
        await tester.pump();
        for (var value = .9; value > (complete ? .35 : .7); value -= .05) {
          route.position = value;
          await tester.pump(const Duration(milliseconds: 16));
        }
      } else {
        gesture = await tester.startGesture(const Offset(2, _y));
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        final to = complete ? 260.0 : 100.0;
        for (var x = 22.0; x < to; x += 20) {
          await gesture.moveTo(Offset(x, _y));
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      Finder back() => find.descendant(
        of: _flight(PrismToolbarFlightSlot.leading),
        matching: find.byType(RawPrismSurface),
      );
      Rect trailing() => tester.getRect(
        find.descendant(
          of: _flight(PrismToolbarFlightSlot.trailing),
          matching: find.byType(RawPrismSurface),
        ),
      );
      final held = trailing();
      for (var frame = 0; frame < 90; frame++) {
        await tester.pump(const Duration(microseconds: 16667));
        expect(trailing(), held, reason: 'a held drag starts nothing');
        expect(PrismPresence.of(tester.element(back())), 1);
        expect(
          contentPresence(
            tester,
            find.descendant(
              of: _flight(PrismToolbarFlightSlot.trailing),
              matching: find.byIcon(CupertinoIcons.bell),
            ),
          ),
          1,
        );
      }
      if (route is _DragRoute) {
        route.end(complete: complete);
      } else {
        await gesture!.up();
      }
      int? moved;
      int? morphed;
      for (var frame = 1; frame <= 30; frame++) {
        await tester.pump(const Duration(microseconds: 16667));
        if (_flight(PrismToolbarFlightSlot.trailing).evaluate().isEmpty) break;
        if (moved == null && trailing() != held) moved = frame;
        if (morphed == null &&
            back().evaluate().isNotEmpty &&
            PrismPresence.of(tester.element(back())) < 1) {
          morphed = frame;
        }
      }
      if (complete) {
        expect(moved, isNotNull);
        expect(
          morphed,
          lessThanOrEqualTo((NativeMotion.barSwipeRelease * 60).ceil() + 2),
          reason: 'the morph starts at its measured delay after release',
        );
      } else {
        expect(
          moved,
          lessThanOrEqualTo(2),
          reason: 'the capsules return with the page from the release',
        );
        expect(morphed, isNull, reason: 'a cancel runs no morph');
      }
      await tester.pumpAndSettle();
      expect(navigator.currentState!.canPop(), !complete);
      expect(tester.takeException(), isNull);
    }

    for (final stock in [true, false]) {
      final name = stock ? 'the Cupertino back gesture' : 'a custom gesture';
      testWidgets('$name: a completing release starts the morph', (
        tester,
      ) async {
        await run(tester, complete: true, stock: stock);
      });
      testWidgets('$name: a cancelling release returns the capsules', (
        tester,
      ) async {
        await run(tester, complete: false, stock: stock);
      });
    }
  });

  testWidgets('a route that is not a page route never takes part in a flight, '
      'in either direction', (tester) async {
    final navigator = await _app(tester, _page(leading: true, bottom: true));
    final card = _CardRoute(
      builder: (_) => _page(trailing: CupertinoIcons.bell, bottom: true),
    );
    navigator.currentState!.push<void>(card);
    await _expectNoFlight(tester, [
      CupertinoIcons.xmark,
      CupertinoIcons.heart,
      CupertinoIcons.bell,
      CupertinoIcons.folder,
    ]);
    expect(card.opaque, isTrue);
    final bell = tester.getRect(find.byIcon(CupertinoIcons.bell));
    navigator.currentState!.push<void>(
      CupertinoPageRoute(
        builder: (_) => _page(trailing: CupertinoIcons.trash, bottom: true),
      ),
    );
    await _expectNoFlight(tester, [
      CupertinoIcons.bell,
      CupertinoIcons.trash,
      CupertinoIcons.chevron_back,
      CupertinoIcons.folder,
    ]);
    navigator.currentState!.pop();
    await _expectNoFlight(tester, [
      CupertinoIcons.bell,
      CupertinoIcons.trash,
      CupertinoIcons.folder,
    ]);
    expect(tester.getRect(find.byIcon(CupertinoIcons.bell)), bell);
    navigator.currentState!.pop();
    await _expectNoFlight(tester, [
      CupertinoIcons.xmark,
      CupertinoIcons.heart,
      CupertinoIcons.bell,
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HeroMode turns every slot off and the toolbars slide with '
      'their pages', (tester) async {
    addTearDown(tester.view.reset);
    Future<void> check({required bool rail}) async {
      if (rail) {
        window(tester, duo);
      }
      Widget page(IconData trailing) => HeroMode(
        enabled: false,
        child: _page(leading: true, trailing: trailing, bottom: true),
      );
      final navigator = await _app(tester, page(CupertinoIcons.heart));
      if (rail) {
        tester.view.physicalSize = const Size(466, 678);
        await tester.pump();
      }
      final star = tester.getCenter(find.byIcon(CupertinoIcons.star));
      navigator.currentState!.push<void>(
        CupertinoPageRoute(builder: (_) => page(CupertinoIcons.bell)),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_anyFlight, findsNothing);
      expect(find.byIcon(CupertinoIcons.star), findsNWidgets(2));
      final centres = [
        for (final element in find.byIcon(CupertinoIcons.star).evaluate())
          tester.getCenter(find.byElementPredicate((e) => e == element)),
      ];
      expect(
        centres.every((centre) => centre != star),
        isTrue,
        reason: 'both toolbars move with their pages',
      );
      for (final symbol in [
        CupertinoIcons.star,
        CupertinoIcons.xmark,
        CupertinoIcons.folder,
        CupertinoIcons.chevron_back,
      ]) {
        expect(_hiddenIcon(tester, symbol), isFalse);
      }
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      await _expectNoFlight(tester, [CupertinoIcons.star], frames: 20);
    }

    await check(rail: false);
    await check(rail: true);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a nested navigator flies only with its own hero controller', (
    tester,
  ) async {
    Future<GlobalKey<NavigatorState>> nest({HeroController? controller}) async {
      final inner = GlobalKey<NavigatorState>();
      final navigator = Navigator(
        key: inner,
        observers: [?controller],
        onGenerateRoute: (_) =>
            CupertinoPageRoute<void>(builder: (_) => _page()),
      );
      await _app(tester, navigator);
      return inner;
    }

    final plain = await nest();
    plain.currentState!.push<void>(
      CupertinoPageRoute(builder: (_) => _page(trailing: CupertinoIcons.bell)),
    );
    await _expectNoFlight(tester, [
      CupertinoIcons.heart,
      CupertinoIcons.bell,
      CupertinoIcons.chevron_back,
    ]);

    final controller = HeroController();
    addTearDown(controller.dispose);
    final flying = await nest(controller: controller);
    flying.currentState!.push<void>(
      CupertinoPageRoute(builder: (_) => _page(trailing: CupertinoIcons.bell)),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_flight(PrismToolbarFlightSlot.trailing), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test(
    'a badge keeps no toolbar out of a flight; custom and bare items do',
    () {
      final badged = PrismToolbarItem(
        label: 'Mail',
        icon: const Icon(CupertinoIcons.mail),
        badge: const PrismBadge.dot(),
        onPressed: () {},
      );
      final bare = PrismToolbarItem(
        label: 'Account',
        icon: const Icon(CupertinoIcons.person),
        sharedBackground: false,
        onPressed: () {},
      );
      const custom = PrismToolbarItem.custom(
        child: SizedBox.square(dimension: 30),
      );
      expect(ScaffoldToolbars.canFlyToolbar([badged]), isTrue);
      expect(
        ScaffoldToolbars.canFlyToolbar([
          PrismToolbarGroup(items: [badged]),
        ]),
        isTrue,
      );
      expect(ScaffoldToolbars.canFlyToolbar([badged, bare]), isFalse);
      expect(ScaffoldToolbars.canFlyToolbar([badged, custom]), isFalse);
    },
  );

  testWidgets('a badge rides with its item and fades where it changes', (
    tester,
  ) async {
    final inFlight = find.descendant(
      of: _flight(PrismToolbarFlightSlot.trailing),
      matching: find.byType(PrismBadgeView),
    );
    Widget page(PrismBadge? badge) => PrismScaffold(
      title: const Text('Page'),
      toolbar: [
        PrismToolbarGroup(
          items: [
            PrismToolbarItem(
              label: 'Mail',
              icon: const Icon(CupertinoIcons.mail),
              badge: badge,
              onPressed: () {},
            ),
            _item('Star', CupertinoIcons.star),
          ],
        ),
      ],
      body: const SizedBox.expand(),
    );

    for (final (badge, next, count) in [
      (const PrismBadge.dot(), const PrismBadge.dot(), 1),
      (const PrismBadge.dot(), null, 1),
      (const PrismBadge.count(2), const PrismBadge.count(3), 2),
    ]) {
      final navigator = await _app(tester, page(badge));
      navigator.currentState!.push<void>(
        CupertinoPageRoute(builder: (_) => page(next)),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_flight(PrismToolbarFlightSlot.trailing), findsOneWidget);
      expect(inFlight, findsNWidgets(count), reason: '$badge to $next');
      final mail = tester.getCenter(
        find.descendant(
          of: _flight(PrismToolbarFlightSlot.trailing),
          matching: find.byIcon(CupertinoIcons.mail),
        ),
      );
      for (final element in inFlight.evaluate()) {
        final dot = tester.getCenter(
          find.byElementPredicate((e) => e == element),
        );
        expect((dot - mail).distance, lessThan(30), reason: '$badge');
      }
      await tester.pumpAndSettle();
      expect(inFlight, findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a toolbar keeps its state when it gains or loses the ability '
      'to fly', (tester) async {
    final flyable = ValueNotifier(true);
    addTearDown(flyable.dispose);
    final actions = find.byKey(const ValueKey('top-actions'));
    for (final rail in [false, true]) {
      await _app(
        tester,
        ValueListenableBuilder<bool>(
          valueListenable: flyable,
          builder: (context, flies, _) => PrismScaffold(
            title: const Text('Page'),
            toolbar: [
              _item('Star', CupertinoIcons.star),
              if (!flies)
                const PrismToolbarItem.custom(
                  axisBehavior: PrismToolbarAxisBehavior.verticalPreferred,
                  child: SizedBox.square(dimension: 30),
                ),
            ],
            body: const SizedBox.expand(),
          ),
        ),
      );
      if (rail) {
        window(tester, duo);
        await tester.pumpAndSettle();
      }
      final slot = rail
          ? PrismToolbarFlightSlot.rail
          : PrismToolbarFlightSlot.trailing;
      final state = tester.state(actions);
      expect(flyingHero(slot), findsOneWidget, reason: 'rail $rail');
      flyable.value = false;
      await tester.pump();
      expect(tester.state(actions), same(state), reason: 'rail $rail');
      expect(flyingHero(slot), findsNothing, reason: 'rail $rail');
      flyable.value = true;
      await tester.pumpAndSettle();
      expect(tester.state(actions), same(state), reason: 'rail $rail');
      expect(flyingHero(slot), findsOneWidget, reason: 'rail $rail');
    }
    expect(tester.takeException(), isNull);
  });
}
