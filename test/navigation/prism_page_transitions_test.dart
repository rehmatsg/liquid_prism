import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart'
    show
        MaterialApp,
        MaterialPageRoute,
        PredictiveBackPageTransitionsBuilder,
        Scaffold,
        ThemeData;

import '../support/view.dart';

const BorderRadius _kPhoneCorners = BorderRadius.all(Radius.circular(55));
const BorderRadius _kSheetCorners = BorderRadius.all(Radius.circular(28));

({BorderRadius? radius, bool hasShadow}) _clipStateFor(
  WidgetTester tester,
  String label,
) {
  final clipFinder = find.ancestor(
    of: find.text(label),
    matching: find.byType(PrismPageCornerClip),
  );
  if (clipFinder.evaluate().isEmpty) {
    return (radius: null, hasShadow: false);
  }
  final renderObject = tester.renderObject(clipFinder.first);
  BorderRadius? radius;
  var hasShadow = false;
  for (final property in renderObject.toDiagnosticsNode().getProperties()) {
    if (property.name == 'activeCornerRadius') {
      radius = property.value as BorderRadius?;
    } else if (property.name == 'hasActiveShadow') {
      hasShadow = property.value == true;
    }
  }
  return (radius: radius, hasShadow: hasShadow);
}

void main() {
  tearDown(PrismTesting.reset);

  group('MaterialApp + PageTransitionsTheme', () {
    testWidgets(
      'rounds leading corners with card shadow while mid-transition and omits '
      'both at rest',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: key,
            theme: ThemeData(
              platform: TargetPlatform.iOS,
              pageTransitionsTheme: PrismPageTransitions.defaultTheme,
            ),
            home: const Scaffold(body: Text('first')),
          ),
        );
        await tester.pumpAndSettle();

        expect(_clipStateFor(tester, 'first').radius, isNull);
        expect(_clipStateFor(tester, 'first').hasShadow, isFalse);

        key.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('second')),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        final secondMid = _clipStateFor(tester, 'second');
        expect(
          secondMid.radius,
          const BorderRadius.only(
            topLeft: Radius.circular(55),
            bottomLeft: Radius.circular(55),
          ),
        );
        expect(secondMid.hasShadow, isTrue);
        expect(_clipStateFor(tester, 'first').radius, isNull);

        await tester.pumpAndSettle();
        expect(_clipStateFor(tester, 'second').radius, isNull);
        expect(_clipStateFor(tester, 'second').hasShadow, isFalse);
      },
    );

    testWidgets('interactive left-edge back-swipe commits pop on iOS', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: ThemeData(
            platform: TargetPlatform.iOS,
            pageTransitionsTheme: PrismPageTransitions.defaultTheme,
          ),
          home: const Scaffold(body: Text('first')),
        ),
      );

      key.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('second')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('second'), findsOneWidget);

      await tester.dragFrom(const Offset(5, 300), const Offset(700, 0));
      await tester.pumpAndSettle();

      expect(find.text('second'), findsNothing);
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets('short back-swipe cancels and settles back to current route', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: ThemeData(
            platform: TargetPlatform.iOS,
            pageTransitionsTheme: PrismPageTransitions.defaultTheme,
          ),
          home: const Scaffold(body: Text('first')),
        ),
      );

      key.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('second')),
        ),
      );
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(const Offset(5, 300));
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(_clipStateFor(tester, 'second').radius, isNotNull);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('second'), findsOneWidget);
      expect(_clipStateFor(tester, 'second').radius, isNull);
    });

    testWidgets('RTL flips leading corners and edge-swipe side', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          theme: ThemeData(
            platform: TargetPlatform.iOS,
            pageTransitionsTheme: PrismPageTransitions.defaultTheme,
          ),
          home: const Scaffold(body: Text('first')),
        ),
      );

      key.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('second')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        _clipStateFor(tester, 'second').radius,
        const BorderRadius.only(
          topRight: Radius.circular(55),
          bottomRight: Radius.circular(55),
        ),
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(find.byType(MaterialApp));
      await tester.dragFrom(Offset(size.width - 5, 300), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(find.text('second'), findsNothing);
      expect(find.text('first'), findsOneWidget);
    });

    testWidgets('fullscreen dialogs round all four corners', (tester) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: ThemeData(
            platform: TargetPlatform.iOS,
            pageTransitionsTheme: PrismPageTransitions.defaultTheme,
          ),
          home: const Scaffold(body: Text('first')),
        ),
      );

      key.currentState!.push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => const Scaffold(body: Text('modal')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(_clipStateFor(tester, 'modal').radius, _kPhoneCorners);
      await tester.pumpAndSettle();
      expect(_clipStateFor(tester, 'modal').radius, isNull);
    });

    testWidgets('Android rounds all four corners even when theme sets '
        'leadingCornersOnly: true', (tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          theme: ThemeData(
            platform: TargetPlatform.android,
            pageTransitionsTheme: PrismPageTransitions.defaultTheme,
            extensions: const [
              PrismThemeData(
                pageTransition: PrismPageTransitionStyle(
                  fallbackCornerRadius: BorderRadius.all(Radius.circular(36)),
                  leadingCornersOnly: true,
                ),
              ),
            ],
          ),
          home: const Scaffold(body: Text('first')),
        ),
      );

      key.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('second')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        _clipStateFor(tester, 'second').radius,
        const BorderRadius.all(Radius.circular(36)),
      );
      await tester.pumpAndSettle();
      expect(_clipStateFor(tester, 'second').radius, isNull);
    });
  });

  group('CupertinoApp + PrismPageRoute & PrismPage', () {
    testWidgets(
      'PrismPageRoute pushes, clips, and pops via edge-swipe in CupertinoApp',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            home: const CupertinoPageScaffold(child: Text('home')),
          ),
        );

        key.currentState!.push(
          PrismPageRoute<void>(
            title: 'Details',
            builder: (_) => const CupertinoPageScaffold(child: Text('details')),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        expect(
          _clipStateFor(tester, 'details').radius,
          const BorderRadius.only(
            topLeft: Radius.circular(55),
            bottomLeft: Radius.circular(55),
          ),
        );

        await tester.pumpAndSettle();
        expect(_clipStateFor(tester, 'details').radius, isNull);

        await tester.dragFrom(const Offset(5, 300), const Offset(700, 0));
        await tester.pumpAndSettle();
        expect(find.text('details'), findsNothing);
        expect(find.text('home'), findsOneWidget);
      },
      variant: iOS,
    );

    testWidgets('PrismPage drives Navigator 2.0 declarative pages cleanly', (
      tester,
    ) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      var showSecond = false;
      late StateSetter rebuild;

      await tester.pumpWidget(
        CupertinoApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return Navigator(
                pages: <Page<void>>[
                  const PrismPage<void>(
                    key: ValueKey('first'),
                    title: 'First',
                    child: CupertinoPageScaffold(child: Text('first')),
                  ),
                  if (showSecond)
                    const PrismPage<void>(
                      key: ValueKey('second'),
                      title: 'Second',
                      child: CupertinoPageScaffold(child: Text('second')),
                    ),
                ],
                onDidRemovePage: (page) {
                  if (page.key == const ValueKey('second')) {
                    showSecond = false;
                  }
                },
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('first'), findsOneWidget);

      rebuild(() => showSecond = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(_clipStateFor(tester, 'second').radius, isNotNull);

      await tester.pumpAndSettle();
      expect(find.text('second'), findsOneWidget);
      expect(_clipStateFor(tester, 'second').radius, isNull);

      await tester.dragFrom(const Offset(5, 300), const Offset(700, 0));
      await tester.pumpAndSettle();
      expect(find.text('second'), findsNothing);
      expect(find.text('first'), findsOneWidget);
    }, variant: iOS);

    testWidgets(
      'PrismPageRoute defaults to Cupertino slide on Android and supports '
      'adaptive: true for Android predictive back',
      (tester) async {
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: key,
            theme: ThemeData(platform: TargetPlatform.android),
            home: const Scaffold(body: Text('home')),
          ),
        );

        final adaptiveRoute = PrismPageRoute<void>(
          adaptive: true,
          style: const PrismPageTransitionStyle(
            cornerRadius: BorderRadius.all(Radius.circular(40)),
          ),
          builder: (_) => const Scaffold(body: Text('adaptive-pushed')),
        );
        key.currentState!.push(adaptiveRoute);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        expect(
          adaptiveRoute.transitionDuration,
          const Duration(milliseconds: 300),
        );
        expect(adaptiveRoute.barrierColor, isNull);
        expect(
          adaptiveRoute.delegatedTransition,
          const PredictiveBackPageTransitionsBuilder().delegatedTransition,
        );
        expect(
          _clipStateFor(tester, 'adaptive-pushed').radius,
          const BorderRadius.all(Radius.circular(40)),
        );
        await tester.pumpAndSettle();
        key.currentState!.pop();
        await tester.pumpAndSettle();

        key.currentState!.push(
          PrismPageRoute<void>(
            style: const PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(40)),
            ),
            builder: (_) => const Scaffold(body: Text('cupertino-pushed')),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          _clipStateFor(tester, 'cupertino-pushed').radius,
          const BorderRadius.only(
            topLeft: Radius.circular(40),
            bottomLeft: Radius.circular(40),
          ),
        );
        await tester.pumpAndSettle();

        await tester.dragFrom(const Offset(5, 300), const Offset(700, 0));
        await tester.pumpAndSettle();
        expect(find.text('cupertino-pushed'), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });

  group('WidgetsApp & custom routes', () {
    testWidgets(
      'PrismPageCornerClip preserves stateful child without a GlobalKey across '
      'displaced and settled states',
      (tester) async {
        final controller = AnimationController(
          vsync: tester,
          duration: const Duration(milliseconds: 200),
          value: 0.5,
        );
        addTearDown(controller.dispose);
        var initCount = 0;

        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: PrismPageCornerClip(
              animation: controller,
              secondaryAnimation: const AlwaysStoppedAnimation<double>(0),
              style: const PrismPageTransitionStyle(
                cornerRadius: _kPhoneCorners,
              ),
              child: _InitCounter(
                onInit: () => initCount++,
                child: const Text('stateful'),
              ),
            ),
          ),
        );
        expect(initCount, 1);
        expect(_clipStateFor(tester, 'stateful').radius, _kPhoneCorners);

        controller.value = 1.0;
        await tester.pump();
        expect(initCount, 1);
        expect(_clipStateFor(tester, 'stateful').radius, isNull);

        controller.value = 0.6;
        await tester.pump();
        expect(initCount, 1);
        expect(_clipStateFor(tester, 'stateful').radius, _kPhoneCorners);
      },
    );

    testWidgets('PrismPageCornerClip works in custom PageRouteBuilder without '
        'PrismSystemChrome mounted', (tester) async {
      PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        WidgetsApp(
          navigatorKey: key,
          color: const Color(0xFF007AFF),
          builder: (context, child) => child!,
          onGenerateRoute: (_) => PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => const Text('root'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      key.currentState!.push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const Text('custom'),
          transitionsBuilder: (context, animation, secondary, child) =>
              FadeTransition(
                opacity: animation,
                child: PrismPageCornerClip(
                  animation: animation,
                  secondaryAnimation: secondary,
                  child: child,
                ),
              ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_clipStateFor(tester, 'custom').radius, _kPhoneCorners);

      PrismTesting.setSystemChrome(
        null,
        displayCornerRadius: const BorderRadius.all(Radius.circular(32)),
      );
      await tester.pump();
      expect(
        _clipStateFor(tester, 'custom').radius,
        const BorderRadius.all(Radius.circular(32)),
      );

      await tester.pumpAndSettle();
      expect(_clipStateFor(tester, 'custom').radius, isNull);
    });

    testWidgets(
      'custom route mixing in PrismRouteTransitionMixin transitions cleanly',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            home: const CupertinoPageScaffold(child: Text('root')),
          ),
        );

        key.currentState!.push(_CustomPrismRoute(child: const Text('mixed')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expect(_clipStateFor(tester, 'mixed').radius, isNotNull);
        await tester.pumpAndSettle();
        expect(find.text('mixed'), findsOneWidget);
      },
      variant: iOS,
    );
  });

  group('Radius precedence, scopes, shadows & gestures', () {
    testWidgets(
      'precedence: local style > PrismPageCornerRadiusScope > theme > live > '
      'fallback',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        const primary = AlwaysStoppedAnimation<double>(0.5);
        const secondary = AlwaysStoppedAnimation<double>(0);

        Future<BorderRadius?> pumpClip({
          PrismPageTransitionStyle? themeStyle,
          BorderRadius? scopeRadius,
          PrismPageTransitionStyle? localStyle,
        }) async {
          Widget child = PrismPageCornerClip(
            animation: primary,
            secondaryAnimation: secondary,
            style: localStyle,
            child: const Text('page'),
          );
          if (scopeRadius != null) {
            child = PrismPageCornerRadiusScope(
              radius: scopeRadius,
              child: child,
            );
          }
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: PrismTheme(
                data: PrismThemeData(pageTransition: themeStyle),
                child: PrismSystemChrome(child: child),
              ),
            ),
          );
          return _clipStateFor(tester, 'page').radius;
        }

        expect(await pumpClip(), _kPhoneCorners);

        expect(
          await pumpClip(
            themeStyle: const PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(20)),
            ),
          ),
          const BorderRadius.all(Radius.circular(20)),
        );

        expect(
          await pumpClip(
            themeStyle: const PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(20)),
            ),
            scopeRadius: _kSheetCorners,
          ),
          _kSheetCorners,
        );

        expect(
          await pumpClip(
            themeStyle: const PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(20)),
            ),
            scopeRadius: _kSheetCorners,
            localStyle: const PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
          const BorderRadius.all(Radius.circular(12)),
        );

        PrismTesting.setSystemChrome(null);
        expect(
          await pumpClip(
            themeStyle: const PrismPageTransitionStyle(
              fallbackCornerRadius: BorderRadius.all(Radius.circular(30)),
            ),
          ),
          const BorderRadius.all(Radius.circular(30)),
        );

        expect(await pumpClip(), isNull);
      },
    );

    testWidgets('empty shadows list disables shadow while keeping clip', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: PrismPageCornerClip(
            animation: AlwaysStoppedAnimation<double>(0.5),
            secondaryAnimation: AlwaysStoppedAnimation<double>(0),
            style: PrismPageTransitionStyle(
              cornerRadius: BorderRadius.all(Radius.circular(24)),
              shadows: [],
            ),
            child: Text('shadowless'),
          ),
        ),
      );
      final state = _clipStateFor(tester, 'shadowless');
      expect(state.radius, const BorderRadius.all(Radius.circular(24)));
      expect(state.hasShadow, isFalse);
    });

    testWidgets(
      'covering sheet delegatedTransition leaves PrismPageCornerClip inactive',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            home: const CupertinoPageScaffold(child: Text('root')),
          ),
        );

        key.currentState!.push(
          PrismPageRoute<void>(
            builder: (_) => const CupertinoPageScaffold(child: Text('covered')),
          ),
        );
        await tester.pumpAndSettle();

        key.currentState!.push(
          CupertinoSheetRoute<void>(
            scrollableBuilder: (_, _) =>
                const CupertinoPageScaffold(child: Text('sheet')),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));

        expect(_clipStateFor(tester, 'covered').radius, isNull);
        expect(_clipStateFor(tester, 'covered').hasShadow, isFalse);
        await tester.pumpAndSettle();
        expect(find.text('sheet'), findsOneWidget);
      },
      variant: iOS,
    );

    testWidgets(
      'programmatic pop plus continued drag finishes dismissing cleanly',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            home: const CupertinoPageScaffold(child: Text('first')),
          ),
        );
        key.currentState!.push(
          PrismPageRoute<void>(
            builder: (_) => const CupertinoPageScaffold(child: Text('second')),
          ),
        );
        await tester.pumpAndSettle();

        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(40, 0));
        await tester.pump();
        expect(key.currentState!.userGestureInProgress, isTrue);

        key.currentState!.pop();
        await tester.pump();
        await gesture.moveBy(const Offset(20, 0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.text('second'), findsNothing);
        expect(find.text('first'), findsOneWidget);
        expect(key.currentState!.userGestureInProgress, isFalse);
      },
      variant: iOS,
    );

    testWidgets(
      'removing a route during settle animation stops user gesture cleanly',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            home: const CupertinoPageScaffold(child: Text('first')),
          ),
        );
        final route = PrismPageRoute<void>(
          builder: (_) => const CupertinoPageScaffold(child: Text('second')),
        );
        key.currentState!.push(route);
        await tester.pumpAndSettle();

        final gesture = await tester.startGesture(const Offset(5, 300));
        await gesture.moveBy(const Offset(60, 0));
        await tester.pump();
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 50));
        expect(key.currentState!.userGestureInProgress, isTrue);

        key.currentState!.removeRoute(route);
        await tester.pumpAndSettle();
        expect(key.currentState!.userGestureInProgress, isFalse);
      },
      variant: iOS,
    );
  });

  group('PrismScaffold & navigation history integration', () {
    testWidgets(
      'PrismPageRoute title populates PrismBackButton history and flies '
      'toolbars across push and back-swipe',
      (tester) async {
        PrismTesting.setSystemChrome(null, displayCornerRadius: _kPhoneCorners);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          CupertinoApp(
            navigatorKey: key,
            builder: (context, child) =>
                PrismTheme(child: PrismSystemChrome(child: child!)),
            home: const SizedBox.shrink(),
          ),
        );

        key.currentState!.pushReplacement(
          PrismPageRoute<void>(
            title: 'Inbox',
            builder: (_) => PrismScaffold(
              toolbar: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.star),
                  label: 'Star',
                  onPressed: () {},
                ),
              ],
              body: const Center(child: Text('inbox-body')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        key.currentState!.push(
          PrismPageRoute<void>(
            title: 'Thread',
            builder: (_) => PrismScaffold(
              toolbar: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.star),
                  label: 'Star',
                  onPressed: () {},
                ),
              ],
              body: const Center(child: Text('thread-body')),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));
        expect(_clipStateFor(tester, 'thread-body').radius, isNotNull);

        await tester.pumpAndSettle();
        expect(find.byType(PrismBackButton), findsOneWidget);

        await tester.longPress(find.byType(PrismBackButton));
        await tester.pumpAndSettle();
        expect(find.text('Inbox'), findsOneWidget);

        await tester.tap(find.text('Inbox'));
        await tester.pumpAndSettle();
        expect(find.text('inbox-body'), findsOneWidget);
      },
      variant: iOS,
    );
  });

  group('PrismPageTransitionStyle value semantics', () {
    test('equality, hashCode, copyWith, merge, lerp, and diagnostics', () {
      const a = PrismPageTransitionStyle(
        cornerRadius: BorderRadius.all(Radius.circular(20)),
        fallbackCornerRadius: BorderRadius.all(Radius.circular(16)),
        shadows: [BoxShadow(blurRadius: 10)],
        leadingCornersOnly: true,
        backGestureWidth: 20,
      );
      const b = PrismPageTransitionStyle(
        cornerRadius: BorderRadius.all(Radius.circular(40)),
        fallbackCornerRadius: BorderRadius.all(Radius.circular(32)),
        shadows: [BoxShadow(blurRadius: 30)],
        leadingCornersOnly: false,
        backGestureWidth: 40,
      );

      expect(a, equals(a.copyWith()));
      expect(a.hashCode, equals(a.copyWith().hashCode));
      expect(a, isNot(equals(b)));
      expect(a.merge(null), same(a));
      expect(
        a.merge(const PrismPageTransitionStyle(backGestureWidth: 28)),
        equals(a.copyWith(backGestureWidth: 28)),
      );

      expect(PrismPageTransitionStyle.lerp(null, null, 0.5), isNull);
      expect(PrismPageTransitionStyle.lerp(a, a, 0.5), same(a));
      expect(PrismPageTransitionStyle.lerp(a, b, 0), same(a));
      expect(PrismPageTransitionStyle.lerp(a, b, 1), same(b));
      expect(
        PrismPageTransitionStyle.lerp(a, null, 0.25)?.cornerRadius,
        a.cornerRadius,
      );
      expect(PrismPageTransitionStyle.lerp(a, null, 0.5)?.cornerRadius, isNull);
      expect(PrismPageTransitionStyle.lerp(null, b, 0.25)?.shadows, isNull);
      expect(PrismPageTransitionStyle.lerp(null, b, 0.5)?.shadows, b.shadows);

      final mid = PrismPageTransitionStyle.lerp(a, b, 0.5)!;
      expect(mid.cornerRadius, const BorderRadius.all(Radius.circular(30)));
      expect(
        mid.fallbackCornerRadius,
        const BorderRadius.all(Radius.circular(24)),
      );
      expect(mid.shadows?.single.blurRadius, closeTo(20, 1e-6));
      expect(mid.leadingCornersOnly, isFalse);
      expect(mid.backGestureWidth, closeTo(30, 1e-6));

      final overshoot = PrismPageTransitionStyle.lerp(
        const PrismPageTransitionStyle(
          cornerRadius: BorderRadius.zero,
          backGestureWidth: 0,
        ),
        b,
        -0.5,
      )!;
      expect(overshoot.cornerRadius, BorderRadius.zero);
      expect(overshoot.backGestureWidth, 0);

      expect(
        const PrismCupertinoPageTransitionsBuilder(style: a),
        equals(const PrismCupertinoPageTransitionsBuilder(style: a)),
      );
      expect(
        const PrismPageTransitionsBuilder(
          PredictiveBackPageTransitionsBuilder(),
          leadingOnly: false,
          style: a,
        ),
        equals(
          const PrismPageTransitionsBuilder(
            PredictiveBackPageTransitionsBuilder(),
            leadingOnly: false,
            style: a,
          ),
        ),
      );

      const themeA = PrismThemeData(pageTransition: a);
      const themeB = PrismThemeData(pageTransition: b);
      expect(
        themeA.lerp(themeB, 0.5).pageTransition?.backGestureWidth,
        closeTo(30, 1e-6),
      );
    });
  });
}

class _InitCounter extends StatefulWidget {
  const new({required this.onInit, required this.child});

  final VoidCallback onInit;
  final Widget child;

  @override
  State<_InitCounter> createState() => _InitCounterState();
}

class _InitCounterState extends State<_InitCounter> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _CustomPrismRoute extends PageRoute<void>
    with PrismRouteTransitionMixin<void> {
  new({required this.child});

  final Widget child;

  @override
  String? get title => 'Custom';

  @override
  bool get maintainState => true;

  @override
  Widget buildContent(BuildContext context) => child;
}
