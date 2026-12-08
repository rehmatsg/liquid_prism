import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

void main() {
  testWidgets('zero setup speaks Flutter English wording', (tester) async {
    expect(_strings(const PrismDefaultLocalizations()), [
      'Back',
      'Close',
      'Search',
      'Clear',
      'Cancel',
      'Clear',
      'More',
      'Show sidebar',
      'Hide sidebar',
      'Refreshing',
      'New activity',
      'Show menu',
      'Delete',
      'Search',
    ]);
    await _expectSpoken(
      tester,
      (home) => CupertinoApp(home: home),
      _strings(const PrismDefaultLocalizations()),
    );
  });

  testWidgets('Flutter-backed strings follow Cupertino localizations', (
    tester,
  ) async {
    await _expectSpoken(tester, _german, [
      'Zurück',
      'Close',
      'Suche',
      'Löschen',
      'Abbrechen',
      'Löschen',
      'More',
      'Show sidebar',
      'Hide sidebar',
      'Refreshing',
      'New activity',
    ]);
  });

  testWidgets('a registered delegate supplies every string', (tester) async {
    await _expectSpoken(
      tester,
      (home) => _german(home, prism: const _Custom()),
      _strings(const _Custom()),
    );
  });

  testWidgets('a subclass keeps Flutter strings it does not override', (
    tester,
  ) async {
    await _expectSpoken(
      tester,
      (home) => _german(home, prism: const _Two(_GermanCupertino())),
      [
        'Zurück',
        'Close',
        'Suche',
        'Löschen',
        'Abbrechen',
        'Löschen',
        'Mehr',
        'Show sidebar',
        'Hide sidebar',
        'Aktualisieren',
        'New activity',
      ],
    );
  });

  testWidgets('the documented delegate keeps Flutter translations', (
    tester,
  ) async {
    Widget host(Widget home) => CupertinoApp(
      locale: const Locale('fr'),
      supportedLocales: const [Locale('en'), Locale('fr')],
      localizationsDelegates: const [
        PrismLocalizationsDelegate(prismStrings),
        ...GlobalCupertinoLocalizations.delegates,
      ],
      home: home,
    );
    await tester.pumpWidget(host(_controls()));
    await tester.pumpAndSettle();
    final cupertino = CupertinoLocalizations.of(
      tester.element(find.byKey(_back)),
    );
    expect(cupertino.backButtonLabel, isNot('Back'));
    await _expectSpoken(
      tester,
      host,
      _strings(FrenchPrismLocalizations(cupertino)),
    );
  });

  testWidgets('the Prism delegate keeps the app Cupertino strings', (
    tester,
  ) async {
    await _expectSpoken(
      tester,
      (home) => _german(home, delegate: const PrismLocalizationsDelegate(_two)),
      [
        'Zurück',
        'Close',
        'Suche',
        'Löschen',
        'Abbrechen',
        'Löschen',
        'Mehr',
        'Show sidebar',
        'Hide sidebar',
        'Aktualisieren',
        'New activity',
      ],
    );
    final context = tester.element(find.byType(PrismScaffold));
    expect(
      Localizations.of<PrismLocalizations>(
        context,
        PrismLocalizations,
      )!.moreButtonLabel,
      'Mehr',
    );
  });

  testWidgets('Prism delegate strings beat Cupertino ones', (tester) async {
    await _expectSpoken(
      tester,
      (home) =>
          _german(home, delegate: const PrismLocalizationsDelegate(_custom)),
      _strings(const _Custom()),
    );
  });

  testWidgets('the Prism delegate works in a bare WidgetsApp', (tester) async {
    await _expectSpoken(
      tester,
      (home) => WidgetsApp(
        color: const Color(0xFF000000),
        locale: const Locale('de'),
        supportedLocales: const [Locale('de')],
        localizationsDelegates: const [PrismLocalizationsDelegate(_two)],
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: home,
      ),
      _strings(const _Two()),
    );
  });

  test('the Prism delegate supports the locales it is given', () {
    const all = PrismLocalizationsDelegate(_two);
    const french = PrismLocalizationsDelegate(_two, isSupported: _french);
    expect(all.isSupported(const Locale('de')), isTrue);
    expect(french.isSupported(const Locale('de')), isFalse);
    expect(french.isSupported(const Locale('fr', 'CA')), isTrue);
    expect(all.shouldReload(const PrismLocalizationsDelegate(_two)), isFalse);
    expect(french.shouldReload(all), isTrue);
  });

  testWidgets('a new Prism delegate builder reloads the labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      _german(_controls(), delegate: const PrismLocalizationsDelegate(_two)),
    );
    expect(_spoken(_search, 'Löschen'), findsOneWidget);
    await tester.pumpWidget(
      _german(_controls(), delegate: const PrismLocalizationsDelegate(_custom)),
    );
    expect(_spoken(_search, 'Custom clear search'), findsOneWidget);
    expect(_spoken(_toolbar, 'Inbox, Custom activity'), findsOneWidget);
  });

  testWidgets('per-widget overrides beat delegates and Flutter strings', (
    tester,
  ) async {
    await _expectSpoken(
      tester,
      (home) => _german(home, prism: const _Custom()),
      [for (final value in _strings(const _Custom())) 'Own $value'],
      local: true,
    );
  });

  testWidgets('a bare WidgetsApp speaks English without throwing', (
    tester,
  ) async {
    await _expectSpoken(
      tester,
      (home) => WidgetsApp(
        color: const Color(0xFF000000),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: home,
      ),
      _strings(const PrismDefaultLocalizations()),
    );
  });

  testWidgets('a minimized tab bar speaks the collapsed value', (tester) async {
    Future<String> spoken(_Host host) async {
      await tester.pumpWidget(
        host(
          Center(
            child: PrismTabBar(
              selectedIndex: 0,
              minimized: true,
              onExpand: () {},
              onSelected: (_) {},
              tabs: _tabs,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSemantics(find.bySemanticsLabel('Home')).value;
    }

    expect(const PrismDefaultLocalizations().collapsedTabBarValue, 'Collapsed');
    expect(await spoken((home) => CupertinoApp(home: home)), 'Collapsed');
    expect(
      await spoken((home) => _german(home, prism: const _Custom())),
      'Custom collapsed',
    );
    expect(
      await spoken(
        (home) =>
            _german(home, delegate: const PrismLocalizationsDelegate(_custom)),
      ),
      'Custom collapsed',
    );
    expect(
      await spoken(
        (home) =>
            _german(home, delegate: const PrismLocalizationsDelegate(_two)),
      ),
      'Collapsed',
    );
  });

  testWidgets('changing the locale updates the labels', (tester) async {
    final home = _controls();
    Future<void> show(String language, {bool registered = false}) =>
        tester.pumpWidget(
          CupertinoApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('de')],
            localizationsDelegates: [
              const _Delegate<CupertinoLocalizations>({
                'de': _GermanCupertino(),
              }),
              if (registered)
                const _Delegate<PrismLocalizations>({
                  'en': PrismDefaultLocalizations(),
                  'de': _Custom(),
                }),
            ],
            home: home,
          ),
        );

    await show('en');
    expect(_spoken(_back, 'Back'), findsOneWidget);
    await show('de');
    expect(_spoken(_back, 'Zurück'), findsOneWidget);
    expect(_spoken(_toolbar, 'Inbox, New activity'), findsOneWidget);

    await show('en', registered: true);
    expect(_spoken(_back, 'Back'), findsOneWidget);
    await show('de', registered: true);
    expect(_spoken(_back, 'Custom back'), findsOneWidget);
    expect(_spoken(_toolbar, 'Inbox, Custom activity'), findsOneWidget);
  });
}

typedef _Host = Widget Function(Widget home);

const _back = Key('back');
const _close = Key('close');
const _emptySearch = Key('empty search');
const _search = Key('search');
const _text = Key('text');
const _toolbar = Key('toolbar');
const _tabs = [
  PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
  PrismTab(label: 'Find', icon: Icon(CupertinoIcons.search)),
];

List<String> _strings(PrismLocalizations strings) => [
  strings.backButtonLabel,
  strings.closeButtonLabel,
  strings.searchFieldPlaceholder,
  strings.clearSearchButtonLabel,
  strings.cancelSearchButtonLabel,
  strings.clearTextButtonLabel,
  strings.moreButtonLabel,
  strings.showSidebarButtonLabel,
  strings.hideSidebarButtonLabel,
  strings.refreshingAnnouncement,
  strings.newActivityBadgeLabel,
  strings.showMenuActionLabel,
  strings.deleteSearchTokenActionLabel,
  strings.searchButtonLabel,
];

Widget _german(
  Widget home, {
  PrismLocalizations? prism,
  PrismLocalizationsDelegate? delegate,
}) => CupertinoApp(
  locale: const Locale('de'),
  supportedLocales: const [Locale('de')],
  localizationsDelegates: [
    const _Delegate<CupertinoLocalizations>({'de': _GermanCupertino()}),
    if (prism != null) _Delegate<PrismLocalizations>({'de': prism}),
    ?delegate,
  ],
  home: home,
);

PrismLocalizations _two(Locale locale, CupertinoLocalizations? cupertino) =>
    _Two(cupertino);

PrismLocalizations _custom(Locale locale, CupertinoLocalizations? cupertino) =>
    const _Custom();

bool _french(Locale locale) => locale.languageCode == 'fr';

TextEditingController _typed() {
  final controller = TextEditingController(text: 'Prism');
  addTearDown(controller.dispose);
  return controller;
}

Widget _controls([List<String>? own]) {
  String? label(int index) => own?[index];
  return Column(
    children: [
      PrismBackButton(key: _back, label: label(0), onPressed: () {}),
      PrismBackButton(
        key: _close,
        close: true,
        label: label(1),
        onPressed: () {},
      ),
      SizedBox(
        width: 360,
        child: PrismSearchField(key: _emptySearch, placeholder: label(2)),
      ),
      SizedBox(
        width: 360,
        child: PrismSearchField(
          key: _search,
          controller: _typed(),
          clearLabel: label(3),
          cancelLabel: label(4),
          style: const PrismSearchStyle(
            cancelVisibility: PrismSearchCancelVisibility.always,
          ),
        ),
      ),
      SizedBox(
        width: 360,
        child: PrismTextField(
          key: _text,
          controller: _typed(),
          autofocus: true,
          clearLabel: label(5),
          style: const PrismTextFieldStyle(showClearButton: true),
        ),
      ),
      PrismToolbar.group(
        key: _toolbar,
        items: [
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.tray),
            label: 'Inbox',
            badge: PrismBadge.dot(semanticLabel: label(10)),
            onPressed: () {},
          ),
        ],
      ),
    ],
  );
}

void _window(WidgetTester tester, Size size, FakeViewPadding padding) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size
    ..padding = padding
    ..viewPadding = padding;
  addTearDown(tester.view.reset);
}

Finder _spoken(Key scope, String label) => find.descendant(
  of: find.byKey(scope),
  matching: find.bySemanticsLabel(label),
);

Future<void> _expectSpoken(
  WidgetTester tester,
  _Host host,
  List<String> expected, {
  bool local = false,
}) async {
  final own = local ? expected : null;
  String? label(int index) => own?[index];

  await tester.pumpWidget(host(_controls(own)));
  await tester.pump();
  expect(_spoken(_back, expected[0]), findsOneWidget);
  expect(_spoken(_close, expected[1]), findsOneWidget);
  expect(_spoken(_emptySearch, expected[2]), findsOneWidget);
  expect(_spoken(_search, expected[3]), findsOneWidget);
  expect(_spoken(_search, expected[4]), findsOneWidget);
  expect(_spoken(_text, expected[5]), findsOneWidget);
  expect(_spoken(_toolbar, 'Inbox, ${expected[10]}'), findsOneWidget);

  _window(
    tester,
    const Size(678, 380),
    const FakeViewPadding(right: 84, bottom: 21),
  );
  await tester.pumpWidget(
    host(
      PrismScaffold(
        overflowLabel: label(6),
        toolbar: [
          for (final name in ['Share', 'Star'])
            PrismToolbarItem(
              icon: const Icon(CupertinoIcons.star),
              label: name,
              onPressed: () {},
            ),
        ],
        tabBar: PrismTabBar(selectedIndex: 0, onSelected: (_) {}, tabs: _tabs),
        body: const SizedBox.expand(),
      ),
    ),
  );
  expect(find.bySemanticsLabel(expected[6]), findsOneWidget);

  _window(
    tester,
    const Size(951, 669),
    const FakeViewPadding(right: 84, bottom: 34),
  );
  await tester.pumpWidget(
    host(
      PrismScaffold(
        tabBarPlacement: PrismTabBarPlacement.sidebar,
        showSidebarLabel: label(7),
        hideSidebarLabel: label(8),
        tabBar: PrismTabBar(selectedIndex: 0, onSelected: (_) {}, tabs: _tabs),
        body: const SizedBox.expand(),
      ),
    ),
  );
  await tester.tap(find.bySemanticsLabel(expected[8]));
  await tester.pumpAndSettle();
  expect(find.bySemanticsLabel(expected[7]), findsOneWidget);

  _window(
    tester,
    const Size(402, 874),
    const FakeViewPadding(top: 62, bottom: 34),
  );
  final refresh = PrismRefreshController();
  addTearDown(refresh.dispose);
  final pending = Completer<void>();
  await tester.pumpWidget(
    host(
      PrismScaffold(
        title: const Text('Feed'),
        refreshController: refresh,
        refreshingAnnouncement: label(9),
        onRefresh: () => pending.future,
        slivers: const [SliverToBoxAdapter(child: SizedBox(height: 2000))],
      ),
    ),
  );
  unawaited(refresh.refresh());
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.bySemanticsLabel(expected[9]), findsOneWidget);
  pending.complete();
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

class _Delegate<T> extends LocalizationsDelegate<T> {
  const new(this.byLanguage);

  final Map<String, T> byLanguage;

  @override
  bool isSupported(Locale locale) =>
      byLanguage.containsKey(locale.languageCode);

  @override
  Future<T> load(Locale locale) =>
      SynchronousFuture(byLanguage[locale.languageCode] as T);

  @override
  bool shouldReload(_Delegate<T> old) => false;
}

class _GermanCupertino extends DefaultCupertinoLocalizations {
  const new();

  @override
  String get backButtonLabel => 'Zurück';

  @override
  String get searchTextFieldPlaceholderLabel => 'Suche';

  @override
  String get clearButtonLabel => 'Löschen';

  @override
  String get cancelButtonLabel => 'Abbrechen';
}

class _Custom extends PrismDefaultLocalizations {
  const new();

  @override
  String get backButtonLabel => 'Custom back';

  @override
  String get closeButtonLabel => 'Custom close';

  @override
  String get searchFieldPlaceholder => 'Custom search';

  @override
  String get clearSearchButtonLabel => 'Custom clear search';

  @override
  String get cancelSearchButtonLabel => 'Custom cancel search';

  @override
  String get clearTextButtonLabel => 'Custom clear text';

  @override
  String get moreButtonLabel => 'Custom more';

  @override
  String get showMenuActionLabel => 'Custom show menu';

  @override
  String get deleteSearchTokenActionLabel => 'Custom delete';

  @override
  String get searchButtonLabel => 'Custom search button';

  @override
  String get showSidebarButtonLabel => 'Custom show sidebar';

  @override
  String get hideSidebarButtonLabel => 'Custom hide sidebar';

  @override
  String get refreshingAnnouncement => 'Custom refreshing';

  @override
  String get newActivityBadgeLabel => 'Custom activity';

  @override
  String get collapsedTabBarValue => 'Custom collapsed';
}

class _Two extends PrismDefaultLocalizations {
  const new([super.cupertino]);

  @override
  String get moreButtonLabel => 'Mehr';

  @override
  String get refreshingAnnouncement => 'Aktualisieren';
}

class FrenchPrismLocalizations extends PrismDefaultLocalizations {
  const new([super.cupertino]);

  @override
  String get moreButtonLabel => 'Plus';

  @override
  String get refreshingAnnouncement => 'Actualisation';
}

PrismLocalizations prismStrings(
  Locale locale,
  CupertinoLocalizations? cupertino,
) => locale.languageCode == 'fr'
    ? FrenchPrismLocalizations(cupertino)
    : PrismDefaultLocalizations(cupertino);
