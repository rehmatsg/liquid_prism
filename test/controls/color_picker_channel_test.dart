import 'dart:ui' show Color, ColorSpace;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/color_picker_bridge.dart';
import 'package:liquid_prism/testing.dart';

import '../support/view.dart';

void main() {
  const codec = StandardMethodCodec();
  const methodChannel = MethodChannel('liquid_prism/color_picker');
  const eventsChannel = 'liquid_prism/color_picker/events';

  late MethodChannelColorPicker channel;
  late TestDefaultBinaryMessenger messenger;

  setUp(() {
    PrismTesting.reset();
    channel = MethodChannelColorPicker();
    ColorPickerPlatform.instance = channel;
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(methodChannel, null)
      ..setMockMessageHandler(eventsChannel, null);
    PrismTesting.reset();
  });

  void mockEventChannel() {
    messenger.setMockMessageHandler(eventsChannel, (message) async {
      final call = codec.decodeMethodCall(message);
      if (call.method == 'listen' || call.method == 'cancel') {
        return codec.encodeSuccessEnvelope(null);
      }
      return null;
    });
  }

  Future<void> emitEvent(ByteData? payload) async {
    await messenger.handlePlatformMessage(eventsChannel, payload, (_) {});
  }

  testWidgets('isAvailable is false off iOS', (tester) async {
    expect(channel.isAvailable, isFalse);
  });

  testWidgets('isAvailable is true on iOS', (tester) async {
    expect(channel.isAvailable, isTrue);
  }, variant: iOS);

  testWidgets('present sends protocol envelope and decodes accepted/rejected', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    var accept = true;
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      return <String, Object?>{'accepted': accept};
    });

    final request = <String, Object?>{
      'color': <double>[0, 0.5, 1, 1],
      'supportsAlpha': true,
      'title': 'Accent',
    };
    expect(await channel.present('p1', request), isTrue);
    expect(calls.single.method, 'present');
    expect(calls.single.arguments, {
      'protocolVersion': MethodChannelColorPicker.protocolVersion,
      'pickerId': 'p1',
      ...request,
    });

    accept = false;
    expect(await channel.present('p2', request), isFalse);

    messenger.setMockMethodCallHandler(methodChannel, (_) async => null);
    expect(await channel.present('p3', request), isFalse);
  }, variant: iOS);

  testWidgets('dismiss sends protocol envelope and decodes dismissed status', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      return <String, Object?>{'dismissed': true};
    });

    expect(await channel.dismiss('p1'), isTrue);
    expect(calls.single.method, 'dismiss');
    expect(calls.single.arguments, {
      'protocolVersion': MethodChannelColorPicker.protocolVersion,
      'pickerId': 'p1',
    });

    messenger.setMockMethodCallHandler(
      methodChannel,
      (_) async => <String, Object?>{'dismissed': false},
    );
    expect(await channel.dismiss('p1'), isFalse);

    messenger.setMockMethodCallHandler(methodChannel, (_) async => null);
    expect(await channel.dismiss('p1'), isFalse);
  }, variant: iOS);

  testWidgets(
    'events decodes changed and dismissed events and ignores malformed data',
    (tester) async {
      mockEventChannel();
      final received = <ColorPickerEvent>[];
      final errors = <Object>[];
      final sub = channel.events.listen(received.add, onError: errors.add);
      addTearDown(sub.cancel);
      await tester.pump();

      await emitEvent(
        codec.encodeSuccessEnvelope(<String, Object?>{
          'event': 'changed',
          'pickerId': 'p1',
          'color': <double>[1, 0, 0, 1],
        }),
      );
      await emitEvent(codec.encodeSuccessEnvelope('invalid'));
      await emitEvent(
        codec.encodeSuccessEnvelope(<String, Object?>{
          'event': 'unknown',
          'pickerId': 'p1',
          'color': <double>[0, 0, 0, 1],
        }),
      );
      await emitEvent(
        codec.encodeSuccessEnvelope(<String, Object?>{
          'event': 'dismissed',
          'pickerId': 'p1',
          'color': <double>[1.1, -0.05, 0.2, 0.8],
        }),
      );
      await emitEvent(
        codec.encodeErrorEnvelope(
          code: 'picker_error',
          message: 'native failure',
        ),
      );
      await tester.pump();

      expect(received, hasLength(2));
      expect(
        received[0],
        const ColorPickerEvent(
          kind: ColorPickerEventKind.changed,
          pickerId: 'p1',
          color: Color.from(alpha: 1, red: 1, green: 0, blue: 0),
        ),
      );
      expect(received[1].kind, ColorPickerEventKind.dismissed);
      expect(received[1].pickerId, 'p1');
      expect(received[1].color.colorSpace, ColorSpace.extendedSRGB);
      expect(received[1].color.r, closeTo(1.1, 1e-6));
      expect(received[1].color.g, closeTo(-0.05, 1e-6));
      expect(errors.single, isA<PlatformException>());
    },
    variant: iOS,
  );

  testWidgets(
    'present and dismiss surface plugin errors and engine falls back cleanly',
    (tester) async {
      messenger.setMockMethodCallHandler(methodChannel, (_) async {
        throw MissingPluginException('No native color picker plugin');
      });
      await expectLater(
        channel.present('p1', const {}),
        throwsA(isA<MissingPluginException>()),
      );
      await expectLater(
        channel.dismiss('p1'),
        throwsA(isA<MissingPluginException>()),
      );

      messenger.setMockMethodCallHandler(methodChannel, (_) async {
        throw PlatformException(code: 'unavailable', message: 'busy');
      });
      await expectLater(
        channel.present('p1', const {}),
        throwsA(isA<PlatformException>()),
      );

      mockEventChannel();
      var fallbacks = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(),
            child: PrismTheme(
              child: Center(
                child: PrismColorWell(
                  color: const Color(0xFF0088FF),
                  onChanged: (_) {},
                  onFallback: () => fallbacks++,
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(PrismColorWell));
      await tester.pump();
      expect(fallbacks, 1);
      expect(ColorPickerEngine.instance.isPresented, isFalse);
      expect(tester.takeException(), isNull);
    },
    variant: iOS,
  );
}
