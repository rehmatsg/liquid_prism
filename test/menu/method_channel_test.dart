import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../support/view.dart';

void main() {
  const codec = StandardMethodCodec();
  const eventsChannel = 'liquid_prism/menus/events';

  late MethodChannelPrismMenu channel;
  late TestDefaultBinaryMessenger messenger;

  setUp(() {
    PrismTesting.reset();
    channel = MethodChannelPrismMenu();
    PrismMenuPlatform.instance = channel;
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(channel.methodChannel, null)
      ..setMockMessageHandler(eventsChannel, null);
    PrismTesting.reset();
  });

  Future<void> emitRawEvent(ByteData? payload) async {
    await messenger.handlePlatformMessage(eventsChannel, payload, (_) {});
  }

  void mockEventChannel() {
    messenger.setMockMessageHandler(eventsChannel, (message) async {
      final call = codec.decodeMethodCall(message);
      if (call.method == 'listen' || call.method == 'cancel') {
        return codec.encodeSuccessEnvelope(null);
      }
      return null;
    });
  }

  group('MethodChannelPrismMenu', () {
    testWidgets('handshake returns empty off iOS without calling channel', (
      tester,
    ) async {
      var called = false;
      messenger.setMockMethodCallHandler(channel.methodChannel, (_) async {
        called = true;
        return {
          'capabilities': {'nativeMenu': true},
        };
      });

      final caps = await channel.handshake('sess_1');
      expect(caps, isEmpty);
      expect(called, isFalse);
    });

    testWidgets(
      'handshake returns native capabilities map on iOS when supported',
      (tester) async {
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
          calls.add(call);
          return <String, Object?>{
            'capabilities': <String, Object?>{'nativeMenu': true},
          };
        });

        final caps = await channel.handshake('sess_supported');
        expect(caps, {
          'capabilities': {'nativeMenu': true},
        });
        expect(calls, hasLength(1));
        expect(calls.single.method, 'handshake');
        expect(calls.single.arguments, {
          'protocolVersion': MethodChannelPrismMenu.protocolVersion,
          'session': 'sess_supported',
        });
      },
      variant: iOS,
    );

    testWidgets(
      'handshake returns empty map when native returns null or unsupported',
      (tester) async {
        messenger.setMockMethodCallHandler(
          channel.methodChannel,
          (_) async => null,
        );
        expect(await channel.handshake('sess_null'), isEmpty);

        messenger.setMockMethodCallHandler(
          channel.methodChannel,
          (_) async => <String, Object?>{
            'capabilities': <String, Object?>{'nativeMenu': false},
          },
        );
        final unsupported = await channel.handshake('sess_false');
        expect(unsupported, {
          'capabilities': {'nativeMenu': false},
        });
      },
      variant: iOS,
    );

    testWidgets(
      'handshake propagates MissingPluginException when unregistered',
      (tester) async {
        messenger.setMockMethodCallHandler(channel.methodChannel, (_) async {
          throw MissingPluginException('No native menu plugin');
        });
        await expectLater(
          channel.handshake('sess_missing'),
          throwsA(isA<MissingPluginException>()),
        );
      },
      variant: iOS,
    );

    testWidgets(
      'show forwards protocol envelope and decodes accepted/rejected replies',
      (tester) async {
        final calls = <MethodCall>[];
        var accept = true;
        messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
          calls.add(call);
          if (call.method == 'show') {
            return <String, Object?>{'accepted': accept};
          }
          return null;
        });

        final menu = <String, Object?>{
          'title': 'Actions',
          'items': <Object?>[
            <String, Object?>{'type': 'action', 'id': 'a1', 'title': 'Edit'},
          ],
        };
        final anchor = <String, Object?>{'type': 'point', 'x': 24.0, 'y': 48.0};

        expect(await channel.show('m1', menu, anchor), isTrue);
        expect(calls.single.method, 'show');
        expect(calls.single.arguments, {
          'protocolVersion': MethodChannelPrismMenu.protocolVersion,
          'menuId': 'm1',
          'menu': menu,
          'anchor': anchor,
        });

        accept = false;
        expect(await channel.show('m2', menu, anchor), isFalse);

        messenger.setMockMethodCallHandler(
          channel.methodChannel,
          (_) async => null,
        );
        expect(await channel.show('m3', menu, anchor), isFalse);
      },
      variant: iOS,
    );

    testWidgets('dismiss forwards envelope and decodes dismissed status', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
        calls.add(call);
        return <String, Object?>{'dismissed': true};
      });

      expect(await channel.dismiss(), isTrue);
      expect(calls.single.method, 'dismiss');
      expect(calls.single.arguments, {
        'protocolVersion': MethodChannelPrismMenu.protocolVersion,
      });

      messenger.setMockMethodCallHandler(
        channel.methodChannel,
        (_) async => <String, Object?>{'dismissed': false},
      );
      expect(await channel.dismiss(), isFalse);

      messenger.setMockMethodCallHandler(
        channel.methodChannel,
        (_) async => null,
      );
      expect(await channel.dismiss(), isFalse);
    }, variant: iOS);

    testWidgets('debugSelect sends actionId with protocolVersion', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
        calls.add(call);
        return null;
      });

      await channel.debugSelect('act_42');
      expect(calls.single.method, 'debugSelect');
      expect(calls.single.arguments, {
        'protocolVersion': MethodChannelPrismMenu.protocolVersion,
        'actionId': 'act_42',
      });
    }, variant: iOS);

    testWidgets(
      'events stream decodes presented, action, dismissed and ignores invalid',
      (tester) async {
        mockEventChannel();
        final received = <PrismMenuEvent>[];
        final sub = channel.events.listen(received.add);
        addTearDown(sub.cancel);
        await tester.pump();

        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'presented',
            'menuId': 'm1',
          }),
        );
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'action',
            'menuId': 'm1',
            'actionId': 'a7',
          }),
        );
        await emitRawEvent(codec.encodeSuccessEnvelope('not-a-map'));
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'unknown',
            'menuId': 'm1',
          }),
        );
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{'event': 'dismissed'}),
        );
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'dismissed',
            'menuId': 'm1',
          }),
        );
        await tester.pump();

        expect(received, const [
          PrismMenuPresented(menuId: 'm1'),
          PrismMenuActionEvent(menuId: 'm1', actionId: 'a7'),
          PrismMenuDismissed(menuId: 'm1'),
        ]);
      },
      variant: iOS,
    );

    testWidgets(
      'incoming resolveDeferred delegates to deferredResolver or returns empty',
      (tester) async {
        Future<Object?> invokeFromNative(String method, Object? args) async {
          ByteData? response;
          await messenger.handlePlatformMessage(
            channel.methodChannel.name,
            codec.encodeMethodCall(MethodCall(method, args)),
            (data) => response = data,
          );
          if (response == null) return null;
          return codec.decodeEnvelope(response!);
        }

        expect(
          await invokeFromNative('resolveDeferred', <String, Object?>{
            'menuId': 'm1',
            'id': 'd1',
          }),
          isEmpty,
        );

        final requests = <(String, String)>[];
        channel.deferredResolver = (menuId, deferredId) async {
          requests.add((menuId, deferredId));
          return <Object?>[
            <String, Object?>{'type': 'action', 'id': 'late', 'title': 'Late'},
          ];
        };

        final resolved = await invokeFromNative(
          'resolveDeferred',
          <String, Object?>{'menuId': 'm1', 'id': 'd2'},
        );
        expect(requests, [('m1', 'd2')]);
        expect(resolved, [
          {'type': 'action', 'id': 'late', 'title': 'Late'},
        ]);

        expect(await invokeFromNative('unhandledMethod', null), isNull);
      },
      variant: iOS,
    );
  });

  group('prismMenus facade', () {
    testWidgets(
      'supportsNativeMenu, showAt, and events work through MethodChannel',
      (tester) async {
        mockEventChannel();
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'handshake' => <String, Object?>{
              'capabilities': <String, Object?>{'nativeMenu': true},
            },
            'show' => <String, Object?>{'accepted': true},
            'dismiss' => <String, Object?>{'dismissed': true},
            _ => null,
          };
        });

        expect(await prismMenus.supportsNativeMenu, isTrue);

        late BuildContext context;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) {
                context = ctx;
                return const SizedBox();
              },
            ),
          ),
        );

        final publicEvents = <PrismMenuEvent>[];
        final sub = prismMenus.events.listen(publicEvents.add);
        addTearDown(sub.cancel);

        final result = prismMenus.showAt<String>(
          const Offset(88, 144),
          context: context,
          menu: const PrismMenu(
            children: [
              PrismMenuAction<String>(
                id: 'copy',
                title: 'Copy',
                value: 'copied',
              ),
            ],
          ),
        );
        await tester.pump();

        final showCall = calls.firstWhere((c) => c.method == 'show');
        final args = (showCall.arguments as Map<Object?, Object?>)
            .cast<String, Object?>();
        final menuId = args['menuId']! as String;
        expect(args['anchor'], {'type': 'point', 'x': 88.0, 'y': 144.0});

        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'presented',
            'menuId': menuId,
          }),
        );
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'action',
            'menuId': menuId,
            'actionId': 'copy',
          }),
        );
        await emitRawEvent(
          codec.encodeSuccessEnvelope(<String, Object?>{
            'event': 'dismissed',
            'menuId': menuId,
          }),
        );

        expect(await result, 'copied');
        await tester.pump();
        expect(publicEvents, [
          PrismMenuPresented(menuId: menuId),
          PrismMenuActionEvent(menuId: menuId, actionId: 'copy'),
          PrismMenuDismissed(menuId: menuId),
        ]);
      },
      variant: iOS,
    );

    testWidgets('supportsNativeMenu returns false off iOS', (tester) async {
      expect(await prismMenus.supportsNativeMenu, isFalse);
    });
  });
}
