import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/ids.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart';

import '../support/view.dart';
import 'fake_platform.dart';

void main() {
  const codec = StandardMethodCodec();
  const eventsChannel = 'liquid_prism/menus/events';
  const envelope = {'protocolVersion': MethodChannelPrismMenu.protocolVersion};
  const copyMenu = PrismMenu(
    children: [
      PrismMenuAction<String>(id: 'copy', title: 'Copy', value: 'copied'),
    ],
  );

  late MethodChannelPrismMenu channel;
  late TestDefaultBinaryMessenger messenger;
  late List<MethodCall> calls;

  setUp(() {
    PrismTesting.reset();
    channel = MethodChannelPrismMenu();
    PrismMenuPlatform.instance = channel;
    messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    calls = [];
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

  Future<void> emitEvent(Map<String, Object?> event) =>
      emitRawEvent(codec.encodeSuccessEnvelope(event));

  void mockEventChannel() {
    messenger.setMockMessageHandler(eventsChannel, (message) async {
      final call = codec.decodeMethodCall(message);
      if (call.method == 'listen' || call.method == 'cancel') {
        return codec.encodeSuccessEnvelope(null);
      }
      return null;
    });
  }

  void mockNative({Object? showReply = const {'accepted': true}}) {
    mockEventChannel();
    messenger.setMockMethodCallHandler(channel.methodChannel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'handshake' => <String, Object?>{
          'capabilities': <String, Object?>{'nativeMenu': true},
        },
        'show' => showReply,
        'dismiss' => <String, Object?>{'dismissed': true},
        _ => null,
      };
    });
  }

  Future<Object?> invokeFromNative(String method, Object? args) async {
    ByteData? response;
    await messenger.handlePlatformMessage(
      channel.methodChannel.name,
      codec.encodeMethodCall(MethodCall(method, args)),
      (data) => response = data,
    );
    return response == null ? null : codec.decodeEnvelope(response!);
  }

  Map<Object?, Object?> argumentsOf(String method) =>
      calls.singleWhere((c) => c.method == method).arguments
          as Map<Object?, Object?>;

  Future<BuildContext> pumpHost(WidgetTester tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              context = ctx;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return context;
  }

  testWidgets('off iOS menus never reach the native channel', (tester) async {
    mockNative();

    expect(await prismMenus.supportsNativeMenu, isFalse);
    expect(calls, isEmpty);
  });

  testWidgets(
    'a native menu goes out in the wire envelope and resolves from events',
    (tester) async {
      mockNative();
      final context = await pumpHost(tester);
      final publicEvents = <PrismMenuEvent>[];
      final sub = prismMenus.events.listen(publicEvents.add);
      addTearDown(sub.cancel);

      final result = prismMenus.showAt<String>(
        const Offset(88, 144),
        context: context,
        menu: copyMenu,
      );
      await tester.pump();

      expect(argumentsOf('handshake'), {
        ...envelope,
        'session': MenuIds.session,
      });
      final show = argumentsOf('show');
      final menuId = show['menuId']! as String;
      expect(show, {
        ...envelope,
        'menuId': menuId,
        'menu': allOf(
          containsPair('items', [
            {'type': 'action', 'id': 'copy', 'title': 'Copy'},
          ]),
          containsPair('appearance', 'light'),
        ),
        'anchor': {'type': 'point', 'x': 88.0, 'y': 144.0},
      });

      await emitEvent({'event': 'presented', 'menuId': menuId});
      await emitEvent({
        'event': 'action',
        'menuId': menuId,
        'actionId': 'copy',
      });
      await emitEvent({'event': 'dismissed', 'menuId': menuId});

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

  testWidgets('selecting and dismissing send the wire envelope', (
    tester,
  ) async {
    mockNative();
    final context = await pumpHost(tester);
    final result = prismMenus.showAt<String>(
      Offset.zero,
      context: context,
      menu: copyMenu,
    );
    await tester.pump();

    await PrismTesting.selectMenuAction('copy');
    expect(argumentsOf('debugSelect'), {...envelope, 'actionId': 'copy'});

    await prismMenus.dismiss();
    expect(argumentsOf('dismiss'), envelope);
    expect(await result, isNull);
  }, variant: iOS);

  testWidgets(
    'a refused or unanswered native show falls back to the Flutter menu',
    (tester) async {
      for (final reply in const [
        {'accepted': false},
        null,
      ]) {
        calls.clear();
        mockNative(showReply: reply);
        final context = await pumpHost(tester);
        final result = prismMenus.showAt<String>(
          Offset.zero,
          context: context,
          menu: copyMenu,
        );
        await tester.pumpAndSettle();

        expect(calls.where((c) => c.method == 'show'), hasLength(1));
        await tester.tap(find.text('Copy'));
        await tester.pumpAndSettle();
        expect(await result, 'copied');
      }
    },
    variant: iOS,
  );

  testWidgets(
    'events stream decodes presented, action, dismissed and ignores invalid',
    (tester) async {
      mockEventChannel();
      final received = <PrismMenuEvent>[];
      final sub = channel.events.listen(received.add);
      addTearDown(sub.cancel);
      await tester.pump();

      await emitEvent({'event': 'presented', 'menuId': 'm1'});
      await emitEvent({'event': 'action', 'menuId': 'm1', 'actionId': 'a7'});
      await emitRawEvent(codec.encodeSuccessEnvelope('not-a-map'));
      await emitEvent({'event': 'unknown', 'menuId': 'm1'});
      await emitEvent({'event': 'dismissed'});
      await emitEvent({'event': 'dismissed', 'menuId': 'm1'});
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
    'native resolveDeferred calls load the deferred children of the open menu',
    (tester) async {
      mockNative();
      final context = await pumpHost(tester);
      unawaited(
        prismMenus.showAt<String>(
          Offset.zero,
          context: context,
          menu: PrismMenu(
            children: [
              PrismMenuDeferred(
                id: 'later',
                loader: () => const [
                  PrismMenuAction<String>(id: 'late', title: 'Late'),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      final menuId = argumentsOf('show')['menuId']! as String;

      expect(
        await invokeFromNative('resolveDeferred', {
          'menuId': menuId,
          'id': 'later',
        }),
        [
          {'type': 'action', 'id': 'late', 'title': 'Late'},
        ],
      );
      expect(
        await invokeFromNative('resolveDeferred', {
          'menuId': menuId,
          'id': 'unknown',
        }),
        isEmpty,
      );
      expect(
        await invokeFromNative('resolveDeferred', {
          'menuId': 'closed',
          'id': 'later',
        }),
        isEmpty,
      );
      expect(await invokeFromNative('unhandledMethod', null), isNull);
    },
    variant: iOS,
  );

  testWidgets(
    'the native call handler binds with the handshake, guards its arguments '
    'and unbinds when the platform is replaced',
    (tester) async {
      const request = {'menuId': 'm', 'id': 'd'};
      expect(await invokeFromNative('resolveDeferred', request), isNull);

      mockNative();
      final resolved = <(String, String)>[];
      channel.deferredResolver = (menuId, id) async {
        resolved.add((menuId, id));
        return const <Object?>[];
      };
      await channel.handshake('session-1');
      expect(await invokeFromNative('resolveDeferred', 'bad'), isEmpty);
      expect(resolved, isEmpty);
      expect(await invokeFromNative('resolveDeferred', request), isEmpty);
      expect(resolved, [('m', 'd')]);

      PrismMenuPlatform.instance = FakeMenuBridge();
      expect(await invokeFromNative('resolveDeferred', request), isNull);
      expect(resolved, [('m', 'd')]);
    },
    variant: iOS,
  );
}
