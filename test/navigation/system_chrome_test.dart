import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart'
    show
        MethodChannelSystemChrome,
        PrismSystemChromePlatform,
        SystemChromeListener,
        systemChromeFromWire;

import '../support/view.dart';

const _fold = [455.5, 0.0, 40.0, 669.0, 20.0, 0.0, 20.0, 0.0, 1.0];

void main() {
  test('parses edges, margins and inactive regions', () {
    final chrome = systemChromeFromWire({
      'supported': true,
      'verticalBarEdge': 'right',
      'occlusions': [
        [867.0, 0.0, 84.0, 120.0, 0.0, 0.0, 0.0, 0.0, 1.0],
        [677.0, 21.0, 58.0, 37.0, 0.0, 0.0, 0.0, 0.0, 0.0],
      ],
      'divisions': [
        [455.5, 0.0, 40.0, 669.0, 20.0, 0.0, 20.0, 0.0, 0.0],
      ],
    })!;
    expect(chrome.verticalBarEdge, AxisDirection.right);
    expect(chrome.occlusions.map((r) => r.active), [true, false]);
    expect(
      chrome.divisions.single.reserved,
      const Rect.fromLTWH(475.5, 0, 0, 669),
    );
    expect(chrome.displayFeatures, isEmpty, reason: 'the fold is flat');
    expect(systemChromeFromWire({'supported': false}), isNull);
    final optedOut = systemChromeFromWire({
      'supported': true,
      'verticalBarEdge': 'right',
      'verticalBarBehavior': 'disabled',
    })!;
    expect(optedOut.verticalBarEdge, AxisDirection.right);
    expect(optedOut.hasVerticalBar, isFalse);
  });

  test('parses the layout margins, 16 when a payload has none', () {
    final reported = systemChromeFromWire({
      'supported': true,
      'layoutMargins': [20.0, 0.0],
    })!;
    expect(reported.layoutMargins, const EdgeInsetsDirectional.only(start: 20));
    expect(reported, isNot(systemChromeFromWire({'supported': true})));
    for (final payload in <Object?>[null, 20.0, <Object?>[]]) {
      expect(
        systemChromeFromWire({'supported': true, 'layoutMargins': payload})!
            .layoutMargins,
        const EdgeInsetsDirectional.symmetric(horizontal: 16),
        reason: '$payload',
      );
    }
    expect(
      const PrismSystemChromeData().layoutMargins,
      const EdgeInsetsDirectional.symmetric(horizontal: 16),
    );
  });

  group('with the plugin', () {
    late List<MethodCall> calls;
    setUp(() => calls = []);

    Future<void> report(
      WidgetTester tester,
      Map<String, Object?> chrome,
    ) async {
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(MethodChannelSystemChrome.methodChannel, (
          call,
        ) async {
          if (call.method == 'getPlatformVersion') return 'iOS 27.1';
          calls.add(call);
          return true;
        })
        ..setMockStreamHandler(
          MethodChannelSystemChrome.eventChannel,
          MockStreamHandler.inline(
            onListen: (_, sink) => sink.success({'supported': true, ...chrome}),
          ),
        );
      addTearDown(() {
        unawaited(SystemChromeListener.instance.reset());
        messenger
          ..setMockMethodCallHandler(
            MethodChannelSystemChrome.methodChannel,
            null,
          )
          ..setMockStreamHandler(MethodChannelSystemChrome.eventChannel, null);
      });
      unawaited(SystemChromeListener.instance.reset());
    }

    testWidgets('an app-level scope keeps dialogs out of the fold', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(951, 669);
      addTearDown(tester.view.reset);
      await report(tester, {
        'verticalBarEdge': 'right',
        'divisions': [_fold],
      });
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        CupertinoApp(
          navigatorKey: navigator,
          builder: (context, child) => PrismSystemChrome(child: child!),
          home: const SizedBox.expand(),
        ),
      );
      await tester.pump();
      final context = navigator.currentContext!;
      expect(
        PrismSystemChrome.of(context)?.verticalBarEdge,
        AxisDirection.right,
      );

      showCupertinoDialog<void>(
        context: context,
        builder: (_) => const CupertinoAlertDialog(title: Text('Saved')),
      );
      await tester.pumpAndSettle();
      final dialog = tester.getRect(find.byType(CupertinoAlertDialog));

      expect(
        dialog.right <= 455.5 || dialog.left >= 495.5,
        isTrue,
        reason: '$dialog',
      );
    }, variant: iOS);

    testWidgets('the scaffold reuses an app-level scope', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(951, 669);
      addTearDown(tester.view.reset);
      await report(tester, {
        'verticalBarEdge': 'right',
        'divisions': [_fold],
      });
      await tester.pumpWidget(
        CupertinoApp(
          builder: (context, child) => PrismSystemChrome(child: child!),
          home: const PrismScaffold(body: SizedBox.expand(key: _body)),
        ),
      );
      await tester.pump();
      final features = MediaQuery.of(tester.element(find.byKey(_body)))
          .displayFeatures;
      expect(features, hasLength(1));
    }, variant: iOS);

    testWidgets('vertical bar behavior goes to the plugin', (tester) async {
      await report(tester, const {});
      expect(
        await PrismSystemChrome.setVerticalBarBehavior(
          PrismVerticalBarBehavior.disabled,
        ),
        isTrue,
      );
      expect(calls.single.method, 'setVerticalBarBehavior');
      expect(calls.single.arguments, {'behavior': 'disabled'});
    }, variant: iOS);
  });

  testWidgets('without the plugin there is no report and no opt-out', (
    tester,
  ) async {
    await tester.pumpWidget(
      const PrismSystemChrome(child: SizedBox.expand(key: _body)),
    );
    expect(PrismSystemChrome.of(tester.element(find.byKey(_body))), isNull);
    final applied = await tester.runAsync(
      () => PrismSystemChrome.setVerticalBarBehavior(
        PrismVerticalBarBehavior.disabled,
      ),
    );
    expect(applied, isFalse);
    unawaited(SystemChromeListener.instance.reset());
  }, variant: iOS);

  testWidgets(
    'PlatformException from system chrome channels is handled cleanly',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          MethodChannelSystemChrome.methodChannel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );
      addTearDown(() async {
        messenger.setMockMethodCallHandler(
          MethodChannelSystemChrome.methodChannel,
          null,
        );
        await SystemChromeListener.instance.reset();
      });
      await SystemChromeListener.instance.reset();

      expect(
        await PrismSystemChrome.setVerticalBarBehavior(
          PrismVerticalBarBehavior.disabled,
        ),
        isFalse,
      );
      SystemChromeListener.instance.start();
      await tester.pump();
      expect(PrismPlatform.iosVersion.value, isNull);
      expect(tester.takeException(), isNull);
    },
    variant: iOS,
  );

  testWidgets('system chrome uses PrismSystemChromePlatform.instance', (
    tester,
  ) async {
    final controller = StreamController<Object?>.broadcast();
    final fake = _FakeSystemChromePlatform(controller.stream);
    final previous = PrismSystemChromePlatform.instance;
    PrismSystemChromePlatform.instance = fake;
    addTearDown(() async {
      PrismSystemChromePlatform.instance = previous;
      await SystemChromeListener.instance.reset();
      await controller.close();
    });
    await SystemChromeListener.instance.reset();

    SystemChromeListener.instance.start();
    await tester.pump();
    await tester.pump();
    expect(PrismPlatform.iosVersion.value, const PrismOSVersion(27, 2));

    controller.add({'supported': true, 'verticalBarEdge': 'left'});
    await tester.pump();
    expect(
      PrismSystemChrome.listenable.value?.verticalBarEdge,
      AxisDirection.left,
    );
    expect(
      await PrismSystemChrome.setVerticalBarBehavior(
        PrismVerticalBarBehavior.disabled,
      ),
      isTrue,
    );
    expect(fake.behaviors, [PrismVerticalBarBehavior.disabled]);
  }, variant: iOS);

  testWidgets(
    'display corner radius updates even when vertical bars are unsupported',
    (tester) async {
      final controller = StreamController<Object?>.broadcast();
      final fake = _FakeSystemChromePlatform(controller.stream);
      final previous = PrismSystemChromePlatform.instance;
      PrismSystemChromePlatform.instance = fake;
      addTearDown(() async {
        PrismSystemChromePlatform.instance = previous;
        await SystemChromeListener.instance.reset();
        await controller.close();
      });
      await SystemChromeListener.instance.reset();

      BorderRadius? observed;
      await tester.pumpWidget(
        CupertinoApp(
          builder: (context, child) => PrismSystemChrome(child: child!),
          home: Builder(
            builder: (context) {
              observed = PrismSystemChrome.displayCornerRadiusOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(observed, isNull);

      controller.add({
        'supported': false,
        'displayCornerRadius': [55.0, 55.0, 48.0, 48.0],
      });
      await tester.pump();
      await tester.pump();
      expect(
        observed,
        const BorderRadius.only(
          topLeft: Radius.circular(55),
          topRight: Radius.circular(55),
          bottomLeft: Radius.circular(48),
          bottomRight: Radius.circular(48),
        ),
      );
      expect(PrismPlatform.displayCornerRadius.value, observed);

      controller.add({
        'supported': false,
        'displayCornerRadius': [double.nan, 0, 0, 0],
      });
      await tester.pump();
      await tester.pump();
      expect(observed, isNull);
    },
    variant: iOS,
  );

  testWidgets('PrismSystemChromeScope overrides displayCornerRadius', (
    tester,
  ) async {
    const scopedRadius = BorderRadius.all(Radius.circular(24));
    BorderRadius? observed;
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismSystemChromeScope(
          displayCornerRadius: scopedRadius,
          child: Builder(
            builder: (context) {
              observed = PrismSystemChrome.displayCornerRadiusOf(context);
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    expect(observed, scopedRadius);
  });
}

final class _FakeSystemChromePlatform extends PrismSystemChromePlatform {
  new(this._events);

  final Stream<Object?> _events;
  final List<PrismVerticalBarBehavior> behaviors = [];

  @override
  Future<String?> getPlatformVersion() async => 'iOS 27.2';

  @override
  Future<bool> setVerticalBarBehavior(PrismVerticalBarBehavior behavior) async {
    behaviors.add(behavior);
    return true;
  }

  @override
  Stream<Object?> get chromeEvents => _events;
}

const ValueKey<String> _body = ValueKey('body');
