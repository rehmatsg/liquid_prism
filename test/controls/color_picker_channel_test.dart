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

  tearDown(() async {
    PrismTesting.reset();
    await Future<void>.delayed(Duration.zero);
    messenger
      ..setMockMethodCallHandler(methodChannel, null)
      ..setMockMessageHandler(eventsChannel, null);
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

  const blue = Color(0xFF0088FF);

  Widget well({VoidCallback? onFallback}) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(),
      child: PrismTheme(
        data: const PrismThemeData(brightness: Brightness.dark),
        child: Center(
          child: PrismColorWell(
            color: blue,
            title: 'Accent',
            supportsAlpha: false,
            onChanged: (_) {},
            onFallback: onFallback,
          ),
        ),
      ),
    ),
  );

  testWidgets('a color well presents and dismisses in the wire envelope', (
    tester,
  ) async {
    mockEventChannel();
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'present' => <String, Object?>{'accepted': true},
        _ => <String, Object?>{'dismissed': true},
      };
    });

    await tester.pumpWidget(well());
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();

    final present = calls.single;
    expect(present.method, 'present');
    final arguments = present.arguments as Map<Object?, Object?>;
    final pickerId = arguments['pickerId']! as String;
    final swatch = tester.getRect(
      find.descendant(
        of: find.byType(PrismColorWell),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(arguments, {
      'protocolVersion': MethodChannelColorPicker.protocolVersion,
      'pickerId': pickerId,
      'color': colorToWire(blue),
      'supportsAlpha': false,
      'title': 'Accent',
      'anchor': {
        'type': 'rect',
        'x': swatch.left,
        'y': swatch.top,
        'width': swatch.width,
        'height': swatch.height,
      },
      'appearance': 'dark',
    });
    expect(ColorPickerEngine.instance.isPresented, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(calls.last.method, 'dismiss');
    expect(calls.last.arguments, {
      'protocolVersion': MethodChannelColorPicker.protocolVersion,
      'pickerId': pickerId,
    });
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
    'a color well falls back when native refuses, answers nothing or throws',
    (tester) async {
      mockEventChannel();
      var fallbacks = 0;
      await tester.pumpWidget(well(onFallback: () => fallbacks++));

      for (final handler in <Future<Object?> Function(MethodCall)>[
        (_) async => <String, Object?>{'accepted': false},
        (_) async => null,
        (_) async => throw PlatformException(code: 'unavailable'),
      ]) {
        messenger.setMockMethodCallHandler(methodChannel, handler);
        await tester.tap(find.byType(PrismColorWell));
        await tester.pump();
        expect(ColorPickerEngine.instance.isPresented, isFalse);
      }
      expect(fallbacks, 3);
      expect(tester.takeException(), isNull);
    },
    variant: iOS,
  );
}
