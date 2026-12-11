import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/fallback_menu.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() {
    PrismTesting.reset();
    PrismTesting.setMenuPlatform(PrismFakeMenuPlatform(nativeMenus: false));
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
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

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

  testWidgets('fallback draws subtitles in the secondary label color', (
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
                  PrismMenuAction<Object?>(title: 'Copy', subtitle: 'As text'),
                  PrismSubmenu(title: 'Share', subtitle: 'Three apps'),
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
    final secondary = PrismColors.of(t.element(find.text('Copy')))
        .secondaryLabel;
    for (final subtitle in ['As text', 'Three apps']) {
      expect(find.text(subtitle), findsOneWidget);
      expect(t.widget<Text>(find.text(subtitle)).style?.color, secondary);
    }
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

  testWidgets('fallback rows report checked state to semantics', (t) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => prismMenus.show<Object?>(
              context: context,
              menu: const PrismMenu(
                children: [
                  PrismMenuAction<Object?>(title: 'Plain'),
                  PrismMenuAction<Object?>(title: 'Bold', state: .on),
                  PrismMenuAction<Object?>(title: 'Some', state: .mixed),
                  PrismMenuSection(
                    singleSelection: true,
                    children: [
                      PrismMenuAction<Object?>(title: 'Small', state: .on),
                      PrismMenuAction<Object?>(title: 'Large'),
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
    expect(
      t.getSemantics(find.text('Plain')),
      isSemantics(hasCheckedState: false),
    );
    expect(
      t.getSemantics(find.text('Bold')),
      isSemantics(
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: false,
      ),
    );
    expect(
      t.getSemantics(find.text('Some')),
      isSemantics(hasCheckedState: true, isCheckStateMixed: true),
    );
    expect(
      t.getSemantics(find.text('Small')),
      isSemantics(
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      t.getSemantics(find.text('Large')),
      isSemantics(
        hasCheckedState: true,
        isChecked: false,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('fallback opens above a nested navigator at the anchor', (
    t,
  ) async {
    final root = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: root,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.only(left: 450, top: 200),
            child: SizedBox(
              width: 300,
              height: 300,
              child: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => Align(
                    alignment: .topLeft,
                    child: Builder(
                      builder: (context) => TextButton(
                        onPressed: () => prismMenus.show<Object?>(
                          context: context,
                          menu: const PrismMenu(
                            children: [PrismMenuAction<Object?>(title: 'Item')],
                          ),
                        ),
                        child: const Text('open'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final trigger = t.getTopRight(find.byType(TextButton));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final item = find.text('Item');
    expect(Navigator.of(t.element(item)), root.currentState);
    final itemTopRight = t.getTopRight(
      find.ancestor(of: item, matching: find.byType(PopupMenuItem<Object?>)),
    );
    expect(itemTopRight.dx, closeTo(trigger.dx, 1));
    expect(itemTopRight.dy, closeTo(trigger.dy + 8, 1));
  });

  testWidgets('fallback opens at the anchor when the app is offset', (t) async {
    await t.pumpWidget(
      Padding(
        padding: const EdgeInsets.only(left: 120, top: 90),
        child: app(
          Align(
            alignment: .topLeft,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => prismMenus.show<Object?>(
                    context: context,
                    menu: const PrismMenu(
                      children: [PrismMenuAction<Object?>(title: 'Item')],
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final trigger = t.getTopLeft(find.byType(TextButton));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final itemTopLeft = t.getTopLeft(
      find.ancestor(
        of: find.text('Item'),
        matching: find.byType(PopupMenuItem<Object?>),
      ),
    );
    expect(itemTopLeft.dx, closeTo(trigger.dx, 1));
    expect(itemTopLeft.dy, closeTo(trigger.dy + 8, 1));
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

  testWidgets('removing the region closes its fallback popup', (t) async {
    final showRegion = ValueNotifier(true);
    addTearDown(showRegion.dispose);
    var reported = false;
    await t.pumpWidget(
      app(
        ValueListenableBuilder(
          valueListenable: showRegion,
          builder: (_, visible, _) => visible
              ? PrismMenuRegion(
                  menu: const PrismMenu(
                    children: [PrismMenuAction<Object?>(title: 'Owned')],
                  ),
                  onSelected: (_) => reported = true,
                  child: const Text('open'),
                )
              : const SizedBox(),
        ),
      ),
    );

    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Owned'), findsOneWidget);
    showRegion.value = false;
    await t.pumpAndSettle();
    expect(find.text('Owned'), findsNothing);
    expect(Navigator.of(t.element(find.byType(Scaffold))).canPop(), isFalse);
    expect(reported, isFalse);
    expect(t.takeException(), isNull);
  });

  late Future<Object?> shown;
  Future<void> open(WidgetTester t, PrismMenu menu) async {
    await t.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                shown = prismMenus.show<Object?>(context: context, menu: menu),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
  }

  Finder rowOf(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(PopupMenuItem<Object?>),
  );

  testWidgets(
    'fallback draws Flutter icons and no stand-in for a bare symbol',
    (t) async {
      await open(
        t,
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
            PrismMenuAction<Object?>(
              title: 'Pin',
              icon: PrismMenuSfSymbol('pin'),
            ),
          ],
        ),
      );
      expect(
        find.descendant(
          of: rowOf('Delete'),
          matching: find.byIcon(Icons.delete),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rowOf('Share'), matching: find.byIcon(Icons.share)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rowOf('Pin'), matching: find.byType(Icon)),
        findsNothing,
      );
    },
  );

  testWidgets('fallback heads the menu and an opened submenu with titles', (
    t,
  ) async {
    await open(
      t,
      const PrismMenu(
        title: 'Sort by',
        children: [
          PrismMenuAction<Object?>(title: 'Date'),
          PrismSubmenu(
            title: 'Size',
            children: [PrismMenuAction<Object?>(title: 'Largest first')],
          ),
        ],
      ),
    );
    expect(find.text('Sort by'), findsOneWidget);
    final header = t.widget<PopupMenuItem<Object?>>(rowOf('Sort by'));
    expect(header.enabled, isFalse);
    expect(
      t.getTopLeft(rowOf('Sort by')).dy,
      lessThan(t.getTopLeft(rowOf('Date')).dy),
    );

    await t.tap(find.text('Size'));
    await t.pumpAndSettle();
    expect(find.text('Size'), findsOneWidget);
    expect(t.widget<PopupMenuItem<Object?>>(rowOf('Size')).enabled, isFalse);
    expect(find.text('Largest first'), findsOneWidget);
  });

  testWidgets('fallback draws a destructive submenu like a destructive row', (
    t,
  ) async {
    await open(
      t,
      const PrismMenu(
        children: [
          PrismMenuAction<Object?>(title: 'Erase', destructive: true),
          PrismSubmenu(
            title: 'Remove',
            destructive: true,
            children: [PrismMenuAction<Object?>(title: 'All')],
          ),
          PrismSubmenu(
            title: 'Move',
            children: [PrismMenuAction<Object?>(title: 'Up')],
          ),
        ],
      ),
    );
    Color? colorOf(String title) =>
        t.widget<Text>(find.text(title)).style?.color;
    expect(colorOf('Erase'), isNotNull);
    expect(colorOf('Remove'), colorOf('Erase'));
    expect(colorOf('Move'), isNull);
  });

  testWidgets('dismiss closes the fallback menu that isPresented reports', (
    t,
  ) async {
    expect(prismMenus.isPresented, isFalse);
    await open(
      t,
      const PrismMenu(children: [PrismMenuAction<Object?>(title: 'Keep')]),
    );
    expect(prismMenus.isPresented, isTrue);

    await prismMenus.dismiss();
    await t.pumpAndSettle();
    expect(find.text('Keep'), findsNothing);
    expect(await shown, isNull);
    expect(prismMenus.isPresented, isFalse);
  });

  testWidgets('dismiss during deferred loading keeps the menu from opening', (
    t,
  ) async {
    final loading = Completer<List<PrismMenuElement>>();
    await open(
      t,
      PrismMenu(children: [PrismMenuDeferred(loader: () => loading.future)]),
    );
    expect(prismMenus.isPresented, isTrue);
    await prismMenus.dismiss();
    loading.complete(const [PrismMenuAction<Object?>(title: 'Late')]);
    await t.pumpAndSettle();
    expect(find.text('Late'), findsNothing);
    expect(await shown, isNull);
    expect(prismMenus.isPresented, isFalse);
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
