import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_platform.dart';

void main() {
  late FakeMenuBridge platform;
  late BuildContext context;

  Future<Object?> show(PrismMenu menu, {PrismMenuAnchor? anchor}) {
    return PrismMenuEngine.instance.show(
      context: context,
      menu: menu,
      anchor: anchor ?? const PrismMenuPointAnchor(Offset(100, 200)),
    );
  }

  setUp(() {
    PrismTesting.reset();
    PrismMenuPlatform.instance = platform = FakeMenuBridge();
  });

  Future<void> mount(WidgetTester tester) async {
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
  }

  group('wire serialization', () {
    testWidgets('action serializes static fields and a minted id', (t) async {
      await mount(t);
      const menu = PrismMenu(
        children: [
          PrismMenuAction<Object?>(
            title: 'Delete',
            icon: PrismMenuSfSymbol('trash'),
            destructive: true,
            enabled: false,
            hidden: true,
            keepsMenuPresented: true,
            discoverabilityTitle: 'Del',
            state: .mixed,
          ),
        ],
      );
      unawaited(show(menu));
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items.single, {
        'type': 'action',
        'id': startsWith('lm_'),
        'title': 'Delete',
        'icon': {'kind': 'sfSymbol', 'name': 'trash'},
        'state': 'mixed',
        'destructive': true,
        'disabled': true,
        'hidden': true,
        'keepsMenuPresented': true,
        'discoverabilityTitle': 'Del',
      });
    });

    testWidgets('only SF Symbols and images reach the wire as icons', (
      t,
    ) async {
      await mount(t);
      unawaited(
        show(
          const PrismMenu(
            children: [
              PrismMenuAction<Object?>(
                title: 'Delete',
                icon: PrismMenuSfSymbol('trash', fallback: Icons.delete),
              ),
              PrismMenuAction<Object?>(
                title: 'Share',
                icon: PrismMenuIconData(Icons.share),
              ),
              PrismSubmenu(title: 'More', icon: PrismMenuIconData(Icons.add)),
            ],
          ),
        ),
      );
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items[0]['icon'], {'kind': 'sfSymbol', 'name': 'trash'});
      expect(items[1].containsKey('icon'), isFalse);
      expect(
        (items[2]['menu']! as Map<String, Object?>).containsKey('image'),
        isFalse,
      );
    });

    testWidgets('bitmap icons send pixelRatio and compare by value', (t) async {
      await mount(t);
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final a = PrismMenuImage(bytes, templated: true, pixelRatio: 2);
      final b = PrismMenuImage(
        Uint8List.fromList([1, 2, 3, 4]),
        templated: true,
        pixelRatio: 2,
      );
      final c = PrismMenuImage(bytes, templated: true, pixelRatio: 3);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      for (final ratio in [0.5, 0.0, double.nan, double.infinity]) {
        expect(
          () => PrismMenuImage(bytes, pixelRatio: ratio),
          throwsAssertionError,
        );
      }

      unawaited(
        show(
          PrismMenu(
            children: [
              PrismMenuAction<Object?>(
                title: 'Default',
                icon: PrismMenuImage(bytes),
              ),
              PrismMenuAction<Object?>(title: 'Retina', icon: a),
            ],
          ),
        ),
      );
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items[0]['icon'], {
        'kind': 'image',
        'bytes': bytes,
        'templated': false,
        'pixelRatio': 1.0,
      });
      expect(items[1]['icon'], {
        'kind': 'image',
        'bytes': bytes,
        'templated': true,
        'pixelRatio': 2.0,
      });
    });

    testWidgets('explicit action id is preserved on the wire', (t) async {
      await mount(t);
      unawaited(
        show(
          const PrismMenu(
            children: [PrismMenuAction<Object?>(id: 'save', title: 'Save')],
          ),
        ),
      );
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items.single['id'], 'save');
    });

    testWidgets('divider, section and submenu shapes', (t) async {
      await mount(t);
      const menu = PrismMenu(
        children: [
          PrismMenuAction<Object?>(title: 'A'),
          PrismMenuDivider(),
          PrismMenuSection(
            title: 'Group',
            singleSelection: true,
            children: [PrismMenuAction<Object?>(title: 'B', state: .on)],
          ),
          PrismSubmenu(
            title: 'More',
            icon: PrismMenuSfSymbol('ellipsis'),
            children: [PrismMenuAction<Object?>(title: 'C')],
          ),
        ],
      );
      unawaited(show(menu));
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items[1], {'type': 'divider'});
      expect(items[2]['type'], 'section');
      final section = items[2]['menu']! as Map<String, Object?>;
      final sectionItems = section['items']! as List<Object?>;
      expect(section['options'], {'singleSelection': true});
      expect((sectionItems.single! as Map<String, Object?>)['state'], 'on');
      expect(items[3]['type'], 'submenu');
      final submenu = items[3]['menu']! as Map<String, Object?>;
      expect(submenu['title'], 'More');
      expect(submenu['image'], {'kind': 'sfSymbol', 'name': 'ellipsis'});
      final submenuItems = submenu['items']! as List<Object?>;
      expect((submenuItems.single! as Map<String, Object?>)['title'], 'C');
    });

    testWidgets('nested actions inside sections join the registry', (t) async {
      await mount(t);
      var fired = false;
      final menu = PrismMenu(
        children: [
          PrismMenuSection(
            children: [
              PrismMenuAction<Object?>(
                title: 'Nested',
                onSelected: () => fired = true,
              ),
            ],
          ),
        ],
      );
      final future = show(menu);
      await t.pump();
      final menuId = platform.shows.single.menuId;
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final section = items.single['menu']! as Map<String, Object?>;
      final sectionItems = section['items']! as List<Object?>;
      final nestedId =
          (sectionItems.single! as Map<String, Object?>)['id']! as String;
      expect(nestedId, startsWith('lm_'));
      platform.emit(PrismMenuActionEvent(menuId: menuId, actionId: nestedId));
      await t.pump();
      expect(fired, isTrue);
      platform.emit(PrismMenuDismissed(menuId: menuId));
      await future;
    });

    testWidgets('deferred mints an id and registers its loader', (t) async {
      await mount(t);
      unawaited(
        show(
          PrismMenu(
            children: [
              PrismMenuDeferred(
                loader: () async => [
                  const PrismMenuAction<Object?>(title: 'Late'),
                ],
              ),
            ],
          ),
        ),
      );
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items.single['type'], 'deferred');
      expect(items.single['id'], startsWith('lm_'));

      final resolved = await platform.deferredResolver!(
        platform.shows.single.menuId,
        items.single['id']! as String,
      );
      expect(resolved!.single, isA<Map<Object?, Object?>>());
      expect((resolved.single! as Map<String, Object?>)['title'], 'Late');
    });

    testWidgets('subtitles reach the wire for rows, submenus and deferred', (
      t,
    ) async {
      await mount(t);
      unawaited(
        show(
          PrismMenu(
            children: [
              const PrismMenuAction<Object?>(title: 'A', subtitle: 'Row'),
              const PrismMenuAction<Object?>(title: 'B'),
              const PrismSubmenu(title: 'More', subtitle: 'Nested'),
              PrismMenuDeferred(subtitle: 'Loading', loader: () => const []),
            ],
          ),
        ),
      );
      await t.pump();
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(items[0]['subtitle'], 'Row');
      expect(items[1].containsKey('subtitle'), isFalse);
      expect((items[2]['menu']! as Map<String, Object?>)['subtitle'], 'Nested');
      expect(items[3], {
        'type': 'deferred',
        'id': startsWith('lm_'),
        'subtitle': 'Loading',
      });
    });

    test('subtitle takes part in equality and hashing', () {
      List<PrismMenuElement> loader() => const [];
      const action = PrismMenuAction<Object?>(title: 'A', subtitle: 'x');
      const submenu = PrismSubmenu(title: 'M', subtitle: 'x');
      final deferred = PrismMenuDeferred(loader: loader, subtitle: 'x');
      expect(action, const PrismMenuAction<Object?>(title: 'A', subtitle: 'x'));
      expect(
        action.hashCode,
        const PrismMenuAction<Object?>(title: 'A', subtitle: 'x').hashCode,
      );
      expect(action, isNot(const PrismMenuAction<Object?>(title: 'A')));
      expect(submenu, const PrismSubmenu(title: 'M', subtitle: 'x'));
      expect(
        submenu.hashCode,
        const PrismSubmenu(title: 'M', subtitle: 'x').hashCode,
      );
      expect(submenu, isNot(const PrismSubmenu(title: 'M')));
      expect(deferred, PrismMenuDeferred(loader: loader, subtitle: 'x'));
      expect(
        deferred.hashCode,
        PrismMenuDeferred(loader: loader, subtitle: 'x').hashCode,
      );
      expect(deferred, isNot(PrismMenuDeferred(loader: loader)));
    });

    testWidgets('anchor maps', (t) async {
      await mount(t);
      unawaited(show(const PrismMenu(), anchor: const .point(Offset(10, 20))));
      await t.pump();
      expect(platform.shows.single.anchor, {
        'type': 'point',
        'x': 10.0,
        'y': 20.0,
      });

      unawaited(
        show(
          const PrismMenu(),
          anchor: const .rect(Rect.fromLTWH(1, 2, 30, 40)),
        ),
      );
      await t.pump();
      expect(platform.shows.last.anchor, {
        'type': 'rect',
        'x': 1.0,
        'y': 2.0,
        'width': 30.0,
        'height': 40.0,
      });
    });

    testWidgets(
      'sf symbol icon serializes weight/scale/renderingMode/palette',
      (t) async {
        await mount(t);
        unawaited(
          show(
            const PrismMenu(
              children: [
                PrismMenuAction<Object?>(
                  title: 'A',
                  icon: PrismMenuSfSymbol(
                    'star.fill',
                    weight: .bold,
                    scale: .large,
                    renderingMode: .palette,
                    palette: [Color(0xFFFF0000), Color(0xFF00FF00)],
                  ),
                ),
              ],
            ),
          ),
        );
        await t.pump();
        final items = (platform.shows.single.menu['items']! as List<Object?>)
            .cast<Map<String, Object?>>();
        expect(items.single['icon'], {
          'kind': 'sfSymbol',
          'name': 'star.fill',
          'weight': 'bold',
          'scale': 'large',
          'renderingMode': 'palette',
          'palette': [0xFFFF0000, 0xFF00FF00],
        });
      },
    );
  });

  test('mapValues rewrites values at every depth and keeps every field', () {
    void tap() {}
    const icon = PrismMenuSfSymbol('star');
    final mapped = PrismMenuSection(
      title: 'Group',
      icon: icon,
      singleSelection: true,
      palette: true,
      preferredElementSize: .small,
      children: [
        PrismMenuAction<int>(
          id: 'a',
          title: 'A',
          value: 1,
          subtitle: 'First',
          icon: icon,
          state: .mixed,
          destructive: true,
          enabled: false,
          hidden: true,
          keepsMenuPresented: true,
          discoverabilityTitle: 'Tap A',
          onSelected: tap,
        ),
        const PrismMenuDivider(),
        const PrismSubmenu(
          title: 'More',
          subtitle: 'Extra',
          icon: icon,
          destructive: true,
          singleSelection: true,
          preferredElementSize: .large,
          children: [PrismMenuAction<int>(title: 'B', value: 2)],
        ),
      ],
    ).mapValues((value) => 'v$value');
    expect(
      mapped,
      PrismMenuSection(
        title: 'Group',
        icon: icon,
        singleSelection: true,
        palette: true,
        preferredElementSize: .small,
        children: [
          PrismMenuAction<Object?>(
            id: 'a',
            title: 'A',
            value: 'v1',
            subtitle: 'First',
            icon: icon,
            state: .mixed,
            destructive: true,
            enabled: false,
            hidden: true,
            keepsMenuPresented: true,
            discoverabilityTitle: 'Tap A',
            onSelected: tap,
          ),
          const PrismMenuDivider(),
          const PrismSubmenu(
            title: 'More',
            subtitle: 'Extra',
            icon: icon,
            destructive: true,
            singleSelection: true,
            preferredElementSize: .large,
            children: [PrismMenuAction<Object?>(title: 'B', value: 'v2')],
          ),
        ],
      ),
    );
  });

  group('session lifecycle', () {
    testWidgets('show completes with the selected action value on dismiss', (
      t,
    ) async {
      await mount(t);
      const menu = PrismMenu(
        children: [
          PrismMenuAction<Object?>(title: 'One', value: 'one'),
          PrismMenuAction<Object?>(title: 'Two', value: 'two'),
        ],
      );
      final result = show(menu);
      await t.pump();
      final menuId = platform.shows.single.menuId;
      final items = (platform.shows.single.menu['items']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final secondId = items.last['id']! as String;

      platform
        ..emit(PrismMenuActionEvent(menuId: menuId, actionId: secondId))
        ..emit(PrismMenuDismissed(menuId: menuId));
      expect(await result, 'two');
    });

    testWidgets('an error on the event stream leaves the session open', (
      t,
    ) async {
      await mount(t);
      final result = show(const PrismMenu());
      await t.pump();
      platform.emitError(StateError('bridge hiccup'));
      await t.pump();
      expect(prismMenus.isPresented, isTrue);
      platform.emit(PrismMenuDismissed(menuId: platform.shows.single.menuId));
      expect(await result, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('bare dismissal completes null', (t) async {
      await mount(t);
      final result = show(const PrismMenu());
      await t.pump();
      platform.emit(PrismMenuDismissed(menuId: platform.shows.single.menuId));
      expect(await result, isNull);
    });

    testWidgets('events for a stale menuId are ignored', (t) async {
      await mount(t);
      final result = show(const PrismMenu());
      await t.pump();
      platform.emit(const PrismMenuDismissed(menuId: 'lm_stale-0000'));
      var completed = false;
      unawaited(result.then((_) => completed = true));
      await t.pump();
      expect(completed, isFalse);
      platform.emit(PrismMenuDismissed(menuId: platform.shows.single.menuId));
      expect(await result, isNull);
    });

    testWidgets('a second show supersedes the first session', (t) async {
      await mount(t);
      final first = show(const PrismMenu());
      await t.pump();
      final second = show(const PrismMenu());
      await t.pump();
      expect(await first, isNull);
      platform.emit(PrismMenuDismissed(menuId: platform.shows.last.menuId));
      expect(await second, isNull);
      expect(platform.shows, hasLength(2));
    });

    testWidgets('keepsMenuPresented actions fire onSelected repeatedly', (
      t,
    ) async {
      await mount(t);
      var taps = 0;
      final menu = PrismMenu(
        children: [
          PrismMenuAction<Object?>(
            title: 'Pin',
            keepsMenuPresented: true,
            onSelected: () => taps++,
          ),
        ],
      );
      final result = show(menu);
      await t.pump();
      final menuId = platform.shows.single.menuId;
      final actionId =
          ((platform.shows.single.menu['items']! as List<Object?>).single!
                  as Map<String, Object?>)['id']!
              as String;
      platform
        ..emit(PrismMenuActionEvent(menuId: menuId, actionId: actionId))
        ..emit(PrismMenuActionEvent(menuId: menuId, actionId: actionId));
      await t.pump();
      expect(taps, 2);
      platform.emit(PrismMenuDismissed(menuId: menuId));
      expect(await result, isNull);
    });

    testWidgets('rejected show falls through to the Flutter fallback', (
      t,
    ) async {
      await mount(t);
      platform.acceptShow = false;
      final result = show(const PrismMenu());
      await t.pumpAndSettle();

      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(await result, isNull);
    });

    testWidgets('an unexpected show error is reported and falls back', (
      t,
    ) async {
      await mount(t);
      platform.showError = TypeError();
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      try {
        final result = show(const PrismMenu());
        await t.pumpAndSettle();
        expect(find.byType(ModalBarrier), findsWidgets);
        await t.tapAt(const Offset(10, 10));
        await t.pumpAndSettle();
        expect(await result, isNull);
      } finally {
        FlutterError.onError = previous;
      }
      expect(errors.single.exception, isA<TypeError>());
      expect(errors.single.library, 'liquid_prism');
    });

    testWidgets(
      'a failed handshake falls back and is retried by the next show',
      (t) async {
        await mount(t);
        platform.handshakeError = ArgumentError('bad reply');
        final errors = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = errors.add;
        try {
          final first = show(const PrismMenu());
          await t.pumpAndSettle();
          expect(platform.shows, isEmpty);
          await t.tapAt(const Offset(10, 10));
          await t.pumpAndSettle();
          expect(await first, isNull);
        } finally {
          FlutterError.onError = previous;
        }
        expect(errors.single.exception, isA<ArgumentError>());

        platform.handshakeError = null;
        unawaited(show(const PrismMenu()));
        await t.pump();
        expect(platform.handshakeCalls, 2);
        expect(platform.shows, hasLength(1));
      },
    );

    testWidgets(
      'dismiss skips platform channel when native menus are unsupported',
      (t) async {
        platform.nativeMenu = false;
        await PrismMenuEngine.instance.dismiss();
        expect(platform.dismissCalls, 0);
      },
    );

    testWidgets(
      'MethodChannelPrismMenu binds lazily, cleans up on swap, and guards args',
      (t) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        const codec = StandardMethodCodec();
        final messenger = t.binding.defaultBinaryMessenger;

        final channels = MethodChannelPrismMenu();
        final beforeHandshake = await messenger.handlePlatformMessage(
          channels.methodChannel.name,
          codec.encodeMethodCall(
            const MethodCall('resolveDeferred', {'menuId': 'm', 'id': 'd'}),
          ),
          (data) {},
        );
        expect(beforeHandshake, isNull);

        messenger.setMockMethodCallHandler(
          channels.methodChannel,
          (call) async => <String, Object?>{
            'capabilities': {'nativeMenu': true},
          },
        );
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(channels.methodChannel, null),
        );

        PrismMenuPlatform.instance = channels;
        final resolved = <(String, String)>[];
        channels.deferredResolver = (menuId, id) async {
          resolved.add((menuId, id));
          return const <Object?>[];
        };

        await channels.handshake('session-1');

        ByteData? invalidReply;
        await messenger.handlePlatformMessage(
          channels.methodChannel.name,
          codec.encodeMethodCall(const MethodCall('resolveDeferred', 'bad')),
          (data) => invalidReply = data,
        );
        expect(codec.decodeEnvelope(invalidReply!), isEmpty);
        expect(resolved, isEmpty);

        ByteData? validReply;
        await messenger.handlePlatformMessage(
          channels.methodChannel.name,
          codec.encodeMethodCall(
            const MethodCall('resolveDeferred', {'menuId': 'm1', 'id': 'd1'}),
          ),
          (data) => validReply = data,
        );
        expect(codec.decodeEnvelope(validReply!), isEmpty);
        expect(resolved, [('m1', 'd1')]);

        PrismMenuPlatform.instance = FakeMenuBridge();
        ByteData? afterSwap;
        await messenger.handlePlatformMessage(
          channels.methodChannel.name,
          codec.encodeMethodCall(
            const MethodCall('resolveDeferred', {'menuId': 'm2', 'id': 'd2'}),
          ),
          (data) => afterSwap = data,
        );
        expect(afterSwap, isNull);
        expect(resolved, [('m1', 'd1')]);
      },
    );
  });
}
