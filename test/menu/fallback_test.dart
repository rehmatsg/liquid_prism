import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/fallback_menu.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_platform.dart';

void main() {
  late FakePrismMenuPlatform platform;

  setUp(() {
    platform = FakePrismMenuPlatform()..nativeMenu = false;
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = .android;
  });

  tearDown(() {
    PrismMenuEngine.debugTargetPlatformOverride = null;
  });

  Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

  Finder barrierLabelled(String label) => find.byWidgetPredicate(
    (widget) => widget is ModalBarrier && widget.semanticsLabel == label,
  );

  testWidgets('fallback works when no native plugin channels are installed', (
    t,
  ) async {
    final channels = MethodChannelPrismMenu();
    PrismMenuPlatform.instance = channels;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channels.methodChannel, (_) async {
            throw MissingPluginException('No native menu plugin');
          });
    var eventSubscriptions = 0;
    messenger.setMockMessageHandler('liquid_prism/menus/events', (_) async {
      eventSubscriptions++;
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(channels.methodChannel, null)
        ..setMockMessageHandler('liquid_prism/menus/events', null);
    });
    PrismMenuEngine.instance.resetForTests();
    Object? selected;
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await prismMenus.show<Object?>(
                context: context,
                menu: const PrismMenu(
                  children: [
                    PrismMenuAction<String>(
                      title: 'No plugin needed',
                      value: 'works',
                    ),
                  ],
                ),
              );
            },
            child: const Text('Open fallback'),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open fallback'));
    await t.pumpAndSettle();
    await t.tap(find.text('No plugin needed'));
    await t.pumpAndSettle();
    expect(selected, 'works');
    expect(eventSubscriptions, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'fallback opens in a CupertinoApp without Material localizations',
    (t) async {
      Object? selected;
      await t.pumpWidget(
        CupertinoApp(
          home: Builder(
            builder: (context) => GestureDetector(
              onTap: () async {
                selected = await prismMenus.show<Object?>(
                  context: context,
                  menu: const PrismMenu(
                    children: [
                      PrismMenuAction<String>(title: 'Cupertino', value: 'ok'),
                    ],
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byType(Localizations), findsNWidgets(2));
      expect(barrierLabelled('Dismiss menu'), findsOneWidget);
      await t.tap(find.text('Cupertino'));
      await t.pumpAndSettle();
      expect(selected, 'ok');
      expect(find.byType(Localizations), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('fallback uses the app Material localizations when present', (
    t,
  ) async {
    await t.pumpWidget(
      CupertinoApp(
        localizationsDelegates: const [_CustomMaterialLocalizations.delegate],
        home: Builder(
          builder: (context) => GestureDetector(
            onTap: () => prismMenus.show<Object?>(
              context: context,
              menu: const PrismMenu(
                children: [PrismMenuAction<Object?>(title: 'Custom')],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Custom'), findsOneWidget);
    expect(barrierLabelled('Close custom menu'), findsOneWidget);
    expect(find.byType(Localizations), findsOneWidget);
  });

  testWidgets('fallback completes with null when its host never builds', (
    t,
  ) async {
    late BuildContext caller;
    await t.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) {
            caller = context;
            return const SizedBox();
          },
        ),
      ),
    );
    var done = false;
    Object? selected = 'pending';
    unawaited(
      FallbackMenu.show(
        caller,
        const PrismMenu(children: [PrismMenuAction<Object?>(title: 'Gone')]),
        const .point(.zero),
      ).then((value) {
        done = true;
        selected = value;
      }),
    );
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(done, isTrue);
    expect(selected, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('fallback skips the menu when its caller unmounts first', (
    t,
  ) async {
    final showCaller = ValueNotifier(true);
    addTearDown(showCaller.dispose);
    late BuildContext caller;
    await t.pumpWidget(
      CupertinoApp(
        home: ValueListenableBuilder(
          valueListenable: showCaller,
          builder: (_, visible, _) => visible
              ? Builder(
                  builder: (context) {
                    caller = context;
                    return const SizedBox();
                  },
                )
              : const SizedBox(),
        ),
      ),
    );
    var done = false;
    Object? selected = 'pending';
    unawaited(
      FallbackMenu.show(
        caller,
        const PrismMenu(children: [PrismMenuAction<Object?>(title: 'Late')]),
        const .point(.zero),
      ).then((value) {
        done = true;
        selected = value;
      }),
    );
    showCaller.value = false;
    await t.pumpAndSettle();
    expect(done, isTrue);
    expect(selected, isNull);
    expect(find.text('Late'), findsNothing);
    expect(find.byType(Localizations), findsOneWidget);
  });

  testWidgets('fallback renders actions; tapping returns the value', (t) async {
    Object? selected;
    Object? callbackValue;
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await prismMenus.show<Object?>(
                context: context,
                menu: PrismMenu(
                  children: [
                    PrismMenuAction<Object?>(
                      title: 'First',
                      value: 'first',
                      onSelected: () => callbackValue = 'cb',
                    ),
                    const PrismMenuDivider(),
                    const PrismMenuAction<Object?>(
                      title: 'Gone',
                      destructive: true,
                      enabled: false,
                    ),
                  ],
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Gone'), findsOneWidget);

    await t.tap(find.text('First'));
    await t.pumpAndSettle();
    expect(selected, 'first');
    expect(callbackValue, 'cb');
  });

  testWidgets('fallback renders sections with headers and a divider', (
    t,
  ) async {
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => prismMenus.show<Object?>(
              context: context,
              menu: const PrismMenu(
                children: [
                  PrismMenuAction<Object?>(title: 'Top'),
                  PrismMenuSection(
                    title: 'Section Title',
                    children: [
                      PrismMenuAction<Object?>(title: 'Inside', state: .on),
                    ],
                  ),
                ],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Section Title'), findsOneWidget);
    expect(find.text('Inside'), findsOneWidget);
    expect(find.byType(PopupMenuDivider), findsWidgets);

    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('fallback submenu opens a second popup', (t) async {
    Object? selected;
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await prismMenus.show<Object?>(
                context: context,
                menu: const PrismMenu(
                  children: [
                    PrismSubmenu(
                      title: 'More',
                      children: [
                        PrismMenuAction<Object?>(title: 'Deep', value: 'deep'),
                      ],
                    ),
                  ],
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('More'), findsOneWidget);

    await t.tap(find.text('More'));
    await t.pumpAndSettle();
    expect(find.text('Deep'), findsOneWidget);

    await t.tap(find.text('Deep'));
    await t.pumpAndSettle();
    expect(selected, 'deep');
  });

  testWidgets('fallback resolves deferred elements eagerly', (t) async {
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => prismMenus.show<Object?>(
              context: context,
              menu: PrismMenu(
                children: [
                  PrismMenuDeferred(
                    loader: () async => [
                      const PrismMenuAction<Object?>(title: 'Loaded'),
                    ],
                  ),
                ],
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Loaded'), findsOneWidget);
  });

  testWidgets('barrier tap dismisses with null', (t) async {
    Object? selected = 'unset';
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              selected = await prismMenus.show<Object?>(
                context: context,
                menu: const PrismMenu(
                  children: [PrismMenuAction<Object?>(title: 'A')],
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(selected, isNull);
  });
}

final class _CustomMaterialLocalizations extends DefaultMaterialLocalizations {
  const new();

  static const LocalizationsDelegate<MaterialLocalizations> delegate =
      _CustomMaterialLocalizationsDelegate();

  @override
  String get menuDismissLabel => 'Close custom menu';
}

final class _CustomMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const new();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(const _CustomMaterialLocalizations());

  @override
  bool shouldReload(_CustomMaterialLocalizationsDelegate old) => false;
}
