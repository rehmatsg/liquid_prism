import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart'
    show SystemChromeListener;

void main() {
  test('OS versions parse, compare and have value equality', () {
    expect(
      PrismOSVersion.tryParse('iOS 27.1.2'),
      const PrismOSVersion(27, 1, 2),
    );
    expect(PrismOSVersion.tryParse('26'), const PrismOSVersion(26));
    expect(PrismOSVersion.tryParse('unknown'), isNull);
    const version = PrismOSVersion(27, 1);
    expect(version.isAtLeast(27), isTrue);
    expect(version.isAtLeast(27, 1), isTrue);
    expect(version.isAtLeast(27, 1, 1), isFalse);
    expect(version.isAtLeast(28), isFalse);
    expect(const PrismOSVersion(26, 4).compareTo(version), lessThan(0));
    expect(version.hashCode, const PrismOSVersion(27, 1).hashCode);
    expect('$version', '27.1.0');
  });

  test('chrome snapshots decode hinge state and default to none', () {
    final plain = PrismSystemChromeData.fromMap({'supported': true})!;
    expect(plain.hasHinge, isFalse);
    expect(plain.posture, isNull);
    final folded = PrismSystemChromeData.fromMap({
      'supported': true,
      'hasHinge': true,
      'posture': 'partiallyOpen',
    })!;
    expect(folded.hasHinge, isTrue);
    expect(folded.posture, PrismFoldPosture.partiallyOpen);
    expect(folded, isNot(plain));
    expect(
      PrismSystemChromeData.fromMap({
        'supported': true,
        'hasHinge': true,
        'posture': 'sideways',
      })!.posture,
      isNull,
    );
  });

  testWidgets('the platform reports version, posture and a live hinge angle', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    late MockStreamHandlerEventSink sink;
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('liquid_prism/menus'),
        (call) async => 'iOS 27.1.2',
      )
      ..setMockStreamHandler(
        SystemChromeListener.channel,
        MockStreamHandler.inline(
          onListen: (_, events) {
            sink = events;
          },
        ),
      );
    addTearDown(() async {
      messenger
        ..setMockMethodCallHandler(
          const MethodChannel('liquid_prism/menus'),
          null,
        )
        ..setMockStreamHandler(SystemChromeListener.channel, null);
      await SystemChromeListener.instance.reset();
    });
    await SystemChromeListener.instance.reset();

    expect(PrismPlatform.isIOS, isTrue);
    expect(PrismPlatform.iosVersion.value, isNull);
    expect(PrismPlatform.hasHinge, isFalse);
    expect(PrismPlatform.hingeAngle.value, isNull);
    await tester.pump();
    await tester.pump();
    expect(PrismPlatform.iosVersion.value, const PrismOSVersion(27, 1, 2));
    expect(PrismPlatform.isIOSAtLeast(27, 1), isTrue);
    expect(PrismPlatform.hasNativeLiquidGlass, isTrue);
    expect(PrismPlatform.supportsVerticalBars, isTrue);
    expect(PrismPlatform.isIOSAtLeast(28), isFalse);

    var snapshots = 0;
    var angles = 0;
    void countSnapshot() => snapshots++;
    void countAngle() => angles++;
    PrismPlatform.systemChrome.addListener(countSnapshot);
    PrismPlatform.hingeAngle.addListener(countAngle);
    addTearDown(() {
      PrismPlatform.systemChrome.removeListener(countSnapshot);
      PrismPlatform.hingeAngle.removeListener(countAngle);
    });

    sink.success({
      'supported': true,
      'hasHinge': true,
      'posture': 'partiallyOpen',
      'hingeAngle': 95.0,
    });
    await tester.pump();
    expect(PrismPlatform.hasHinge, isTrue);
    expect(PrismPlatform.foldPosture, PrismFoldPosture.partiallyOpen);
    expect(PrismPlatform.hingeAngle.value, 95);
    expect(snapshots, 1);

    for (final angle in [110.0, 140.0, 172.5]) {
      sink.success({'hingeAngle': angle});
    }
    await tester.pump();
    expect(PrismPlatform.hingeAngle.value, 172.5);
    expect(angles, 4);
    expect(snapshots, 1, reason: 'angle ticks do not rebuild chrome readers');
    expect(PrismPlatform.foldPosture, PrismFoldPosture.partiallyOpen);

    sink.success({
      'supported': true,
      'hasHinge': true,
      'posture': 'fullyOpen',
      'hingeAngle': 180.0,
    });
    await tester.pump();
    expect(PrismPlatform.foldPosture, PrismFoldPosture.fullyOpen);
    expect(snapshots, 2);

    sink.success({'hingeAngle': null});
    await tester.pump();
    expect(PrismPlatform.hingeAngle.value, isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('off iOS the platform reports nothing', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await SystemChromeListener.instance.reset();
    expect(PrismPlatform.isIOS, isFalse);
    expect(PrismPlatform.iosVersion.value, isNull);
    expect(PrismPlatform.hasNativeLiquidGlass, isFalse);
    expect(PrismPlatform.hasHinge, isFalse);
    expect(PrismPlatform.foldPosture, isNull);
    expect(PrismPlatform.hingeAngle.value, isNull);
    debugDefaultTargetPlatformOverride = null;
  });
}
