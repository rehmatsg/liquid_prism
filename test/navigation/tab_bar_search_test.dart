import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';

import '../support/navigation.dart';
import '../support/view.dart';

const _bodyKey = ValueKey<String>('body');

List<PrismTab> _tabs({bool prominent = false, bool searchFirst = false}) => [
  if (searchFirst)
    sizedTab('Search', role: PrismTabRole.search, selectedIcon: true),
  for (final label in tabLabels) sizedTab(label, selectedIcon: true),
  if (!searchFirst)
    sizedTab('Search', role: PrismTabRole.search, selectedIcon: true),
  if (prominent)
    sizedTab('Add', role: PrismTabRole.prominent, selectedIcon: true),
];

Rect _rect(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

Future<void> _keyboard(WidgetTester tester, double height) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height);
  await tester.pumpAndSettle();
}

class _App extends StatefulWidget {
  const new({
    this.tabs,
    this.selected = 0,
    this.search = const PrismTabBarSearch(placeholder: 'Find'),
    this.behavior = PrismTabBarMinimizeBehavior.never,
    this.placement = PrismTabBarPlacement.automatic,
    this.direction = TextDirection.ltr,
    this.maxWidth,
    this.scroll,
    this.body,
  });

  final List<PrismTab>? tabs;
  final int selected;
  final PrismTabBarSearch? search;
  final PrismTabBarMinimizeBehavior behavior;
  final PrismTabBarPlacement placement;
  final TextDirection direction;
  final double? maxWidth;
  final ScrollController? scroll;
  final Widget? body;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  late int selected = widget.selected;
  final selections = <int>[];

  @override
  Widget build(BuildContext context) => CupertinoApp(
    builder: (context, child) =>
        Directionality(textDirection: widget.direction, child: child!),
    home: PrismScaffold(
      style: widget.maxWidth == null
          ? null
          : PrismScaffoldStyle(tabBarMaxWidth: widget.maxWidth),
      scrollController: widget.scroll,
      tabBarMinimizeBehavior: widget.behavior,
      tabBarPlacement: widget.placement,
      tabBarSearch: widget.search,
      tabBar: PrismTabBar(
        tabs: widget.tabs ?? _tabs(),
        selectedIndex: selected,
        onSelected: (index) {
          selections.add(index);
          setState(() => selected = index);
        },
      ),
      body:
          widget.body ??
          (widget.scroll == null ? const SizedBox.expand(key: _bodyKey) : null),
      slivers: widget.scroll == null
          ? null
          : const [SliverToBoxAdapter(child: SizedBox(height: 4000))],
    ),
  );
}

_AppState _state(WidgetTester tester) =>
    tester.state<_AppState>(find.byType(_App));

bool _active(WidgetTester tester) =>
    find.byKey(tabSearchFieldKey).evaluate().isNotEmpty;

FocusNode _focus(WidgetTester tester) =>
    tester.widget<PrismSearchField>(find.byType(PrismSearchField)).focusNode!;

double _bodyInset(WidgetTester tester) =>
    MediaQuery.paddingOf(tester.element(find.byKey(_bodyKey))).bottom;

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byKey(searchTabKey));
  await tester.pumpAndSettle();
}

void _expectRect(Rect actual, Rect expected) {
  for (final (a, e) in [
    (actual.left, expected.left),
    (actual.top, expected.top),
    (actual.width, expected.width),
    (actual.height, expected.height),
  ]) {
    expect(a, moreOrLessEquals(e, epsilon: .01), reason: '$actual');
  }
}

void main() {
  group('resting', () {
    testWidgets('iPhone: the search tab is the trailing circle', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(319, 791, 62, 62),
      );
      expect(find.text('Search'), findsNothing, reason: 'icon only');
      expect(_active(tester), isFalse);
    }, variant: iOS);

    testWidgets('open Duo: the circle ends the centred 400 pt group', (
      tester,
    ) async {
      window(tester, duoUnfoldedPortrait);
      await tester.pumpWidget(const _App(maxWidth: 400));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(134.5, 868, 330, 62),
      );
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(464.5 + 8, 868, 62, 62),
      );
    }, variant: iOS);

    testWidgets('folded Duo rail: the circle sits under the rail', (
      tester,
    ) async {
      window(tester, duo);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(394, 382, 48, 212),
      );
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(394, 606, 48, 48),
      );
    }, variant: iOS);

    testWidgets('the search circle is excluded from the pill drag', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      final housing = tester.getRect(tabBarHousing());
      final gesture = await tester.startGesture(
        housing.centerLeft + const Offset(40, 0),
      );
      for (var i = 0; i < 40; i++) {
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_state(tester).selections.last, 3);
      expect(_active(tester), isFalse);
    }, variant: iOS);
  });

  group('activation', () {
    testWidgets('iPhone: the tab collapses, the field opens focused and '
        'rises 8 pt above the keyboard', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      expect(_state(tester).selections, [4]);
      expect(_focus(tester).hasFocus, isTrue);
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
      expect(
        tabBarHousing(),
        findsOneWidget,
        reason: 'contracted to the circle',
      );
      expect(tester.getRect(tabBarHousing()), _rect(tester, minimizedTabKey));
      expect(find.byKey(searchTabKey), findsNothing);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(88, 798, 230, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(326, 798, 48, 48),
      );
      await _keyboard(tester, 328);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(8, 490, 330, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(346, 490, 48, 48),
      );
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
      expect(_bodyInset(tester), 328);
    }, variant: iOS);

    testWidgets('open Duo: field and close button are a centred 548.58 pt '
        'group', (tester) async {
      window(tester, duoUnfoldedPortrait);
      await tester.pumpWidget(const _App(maxWidth: 400));
      await tester.pumpAndSettle();
      await _open(tester);
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(134.5, 875, 48, 48),
      );
      await _keyboard(tester, 327);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(60.21, 568, 492.58, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(560.79, 568, 48, 48),
      );
      expect(_bodyInset(tester), 327);
    }, variant: iOS);

    testWidgets('the field tracks the keyboard inset while it rises', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      for (final height in [40.0, 120.0, 200.0, 328.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pump();
        expect(
          _rect(tester, tabSearchFieldKey).bottom,
          moreOrLessEquals(
            (874 - height - 8).clamp(0, 846).toDouble(),
            epsilon: .01,
          ),
        );
      }
    }, variant: iOS);

    testWidgets('starting on the search tab returns to the first ordinary '
        'tab', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(_App(tabs: _tabs(searchFirst: true)));
      await tester.pumpAndSettle();
      expect(_active(tester), isTrue);
      expect(_focus(tester).hasFocus, isTrue);
      expect(tester.getSemantics(find.byKey(minimizedTabKey)).label, 'Home');
      await tester.tap(find.byKey(tabSearchCloseKey));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [1]);
    }, variant: iOS);

    testWidgets('activating from the minimized bar opens search directly', (
      tester,
    ) async {
      window(tester, iPhone);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _App(
          scroll: scroll,
          behavior: PrismTabBarMinimizeBehavior.onScrollDown,
        ),
      );
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(const Offset(200, 400));
      for (var i = 0; i < 100; i++) {
        await gesture.moveBy(const Offset(0, -1));
        await tester.pump(const Duration(milliseconds: 8));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_requested(tester), isTrue);
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(326, 798, 48, 48),
      );
      await _open(tester);
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isTrue);
      expect(_requested(tester), isFalse);
      expect(_focus(tester).hasFocus, isTrue);
    }, variant: iOS);
  });

  group('closing', () {
    testWidgets('the close button re-selects the previous tab', (tester) async {
      window(tester, iPhone);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _App(search: PrismTabBarSearch(controller: controller)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Browse'));
      await tester.pumpAndSettle();
      await _open(tester);
      expect(tester.getSemantics(find.byKey(minimizedTabKey)).label, 'Browse');
      await tester.enterText(find.byType(EditableText), 'query');
      await _keyboard(tester, 328);
      final focus = _focus(tester);
      await tester.tap(find.byKey(tabSearchCloseKey));
      await _keyboard(tester, 0);
      expect(_state(tester).selections, [2, 4, 2]);
      expect(focus.hasFocus, isFalse);
      expect(_active(tester), isFalse);
      expect(controller.text, 'query', reason: 'the app owns the text');
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(319, 791, 62, 62),
      );
    }, variant: iOS);

    testWidgets('tapping the collapsed tab closes search', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      await tester.tap(find.byKey(minimizedTabKey));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4, 0]);
      expect(_active(tester), isFalse);
      expect(find.byKey(minimizedTabKey), findsNothing);
    }, variant: iOS);

    testWidgets('lost focus leaves the field in the bar row with the close '
        'button', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      await _keyboard(tester, 328);
      _focus(tester).unfocus();
      await _keyboard(tester, 0);
      expect(_state(tester).selections, [4]);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(88, 798, 230, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(326, 798, 48, 48),
      );
      await tester.tap(find.byKey(tabSearchFieldKey));
      await tester.pumpAndSettle();
      expect(_focus(tester).hasFocus, isTrue);
    }, variant: iOS);
  });

  group('rail', () {
    for (final (keyboard, top) in [(304.0, 318.0), (265.0, 357.0)]) {
      testWidgets('keyboard $keyboard: field in the content column, close '
          'button in the rail column', (tester) async {
        window(tester, duo);
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(const _App());
        await tester.pumpAndSettle();
        await _open(tester);
        expect(_focus(tester).hasFocus, isTrue);
        _expectRect(
          _rect(tester, tabSearchFieldKey),
          const Rect.fromLTWH(24, 606, 362, 48),
        );
        _expectRect(
          _rect(tester, tabSearchCloseKey),
          const Rect.fromLTWH(394, 606, 48, 48),
        );
        await _keyboard(tester, keyboard);
        _expectRect(
          _rect(tester, tabSearchFieldKey),
          Rect.fromLTWH(24, top, 362, 48),
        );
        _expectRect(
          _rect(tester, tabSearchCloseKey),
          Rect.fromLTWH(394, top, 48, 48),
        );
        expect(
          tester.getRect(tabBarHousing()),
          const Rect.fromLTWH(394, 382, 48, 212),
          reason: 'the rail stays',
        );
        expect(find.byKey(const ValueKey('tab-selection')), findsNothing);
        expect(find.byKey(minimizedTabKey), findsNothing);
        expect(find.semantics.byLabel('Search'), findsNothing);
        expect(find.semantics.byLabel('Cancel'), findsOne);
        expect(_bodyInset(tester), keyboard);
        handle.dispose();
      }, variant: iOS);
    }

    testWidgets('closing re-selects the previous tab and the circle returns', (
      tester,
    ) async {
      window(tester, duo);
      await tester.pumpWidget(const _App(selected: 1));
      await tester.pumpAndSettle();
      await _open(tester);
      await _keyboard(tester, 304);
      await tester.tap(find.byKey(tabSearchCloseKey));
      await _keyboard(tester, 0);
      expect(_state(tester).selections, [4, 1]);
      expect(_active(tester), isFalse);
      expect(
        _rect(tester, searchTabKey),
        const Rect.fromLTWH(394, 606, 48, 48),
      );
      expect(find.byKey(const ValueKey('tab-selection')), findsOneWidget);
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
    }, variant: iOS);

    testWidgets('RTL keeps the close button in the rail column', (
      tester,
    ) async {
      window(tester, duo);
      await tester.pumpWidget(const _App(direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      await _open(tester);
      await _keyboard(tester, 304);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(24, 318, 362, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(394, 318, 48, 48),
      );
    }, variant: iOS);

    testWidgets('a prominent tab wins the rail circle', (tester) async {
      window(tester, duo);
      await tester.pumpWidget(_App(tabs: _tabs(prominent: true)));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(394, 332, 48, 262),
      );
      expect(
        _rect(tester, prominentTabKey),
        const Rect.fromLTWH(394, 606, 48, 48),
      );
      expect(find.byKey(searchTabKey), findsNothing);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isFalse);
    }, variant: iOS);
  });

  group('no bottom field', () {
    testWidgets('a prominent tab wins the circle on the bottom bar', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(_App(tabs: _tabs(prominent: true)));
      await tester.pumpAndSettle();
      expect(find.byKey(searchTabKey), findsNothing);
      expect(find.text('Search'), findsOneWidget, reason: 'a housing item');
      expect(
        _rect(tester, prominentTabKey),
        const Rect.fromLTWH(319, 791, 62, 62),
      );
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isFalse);
      expect(find.byKey(minimizedTabKey), findsNothing);
    }, variant: iOS);

    testWidgets('the sidebar ignores tabBarSearch', (tester) async {
      window(tester, (
        size: const Size(1024, 768),
        padding: FakeViewPadding.zero,
      ));
      await tester.pumpWidget(
        const _App(placement: PrismTabBarPlacement.sidebar),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PrismSidebar), findsOneWidget);
      await tester.tap(find.text('Search').first);
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isFalse);
    });

    testWidgets('a side dock ignores tabBarSearch', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        const _App(placement: PrismTabBarPlacement.leading),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(searchTabKey), findsNothing);
      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isFalse);
    }, variant: iOS);

    testWidgets('without tabBarSearch the search tab is an ordinary tab', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App(search: null));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 360, 62),
      );
      expect(find.byKey(searchTabKey), findsNothing);
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(_state(tester).selections, [4]);
      expect(_active(tester), isFalse);
      expect(find.byKey(minimizedTabKey), findsNothing);
      expect(find.byKey(const ValueKey('tab-selection')), findsOneWidget);
      await _keyboard(tester, 328);
      expect(find.byType(PrismTabBar), findsNothing, reason: 'as before');
    }, variant: iOS);
  });

  group('behaviour', () {
    testWidgets('a tap outside the field dismisses the keyboard and keeps '
        'search open', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      expect(_focus(tester).hasFocus, isTrue);

      await tester.tapAt(const Offset(200, 300));
      await tester.pumpAndSettle();

      expect(_focus(tester).hasFocus, isFalse);
      expect(_active(tester), isTrue);
    }, variant: iOS);

    testWidgets('a tap on content shown only while typing still lands', (
      tester,
    ) async {
      window(tester, iPhone);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var taps = 0;
      await tester.pumpWidget(
        _App(
          search: PrismTabBarSearch(focusNode: focus),
          body: ListenableBuilder(
            listenable: focus,
            builder: (context, _) => focus.hasFocus
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                    child: const SizedBox.expand(key: _bodyKey),
                  )
                : const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _open(tester);

      final gesture = await tester.startGesture(const Offset(200, 300));
      await tester.pump(const Duration(milliseconds: 80));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(focus.hasFocus, isFalse);
    }, variant: iOS);

    testWidgets('dragging a list in the page dismisses the keyboard and keeps '
        'search open', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        _App(body: ListView(children: const [SizedBox(height: 4000)])),
      );
      await tester.pumpAndSettle();
      await _open(tester);
      expect(_focus(tester).hasFocus, isTrue);

      await tester.drag(find.byType(ListView), const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(_focus(tester).hasFocus, isFalse);
      expect(_active(tester), isTrue);
    }, variant: iOS);

    testWidgets('minimize is suspended while search is active', (tester) async {
      window(tester, iPhone);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        _App(
          scroll: scroll,
          behavior: PrismTabBarMinimizeBehavior.onScrollDown,
        ),
      );
      await tester.pumpAndSettle();
      await _open(tester);
      _focus(tester).unfocus();
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(const Offset(200, 400));
      for (var i = 0; i < 100; i++) {
        await gesture.moveBy(const Offset(0, -1));
        await tester.pump(const Duration(milliseconds: 8));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, greaterThan(65));
      expect(_requested(tester), isFalse);
      expect(_active(tester), isTrue);
    }, variant: iOS);

    testWidgets('Reduce Motion switches states without the travel', (
      tester,
    ) async {
      window(tester, iPhone);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(searchTabKey));
      await tester.pump();
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
      expect(tester.getRect(tabBarHousing()), _rect(tester, minimizedTabKey));
      tester.view.viewInsets = const FakeViewPadding(bottom: 328);
      await tester.pump();
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(8, 490, 330, 48),
      );
      await tester.tap(find.byKey(tabSearchCloseKey));
      await tester.pump();
      expect(find.byKey(tabSearchFieldKey), findsNothing);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pump();
      expect(
        tester.getRect(tabBarHousing()),
        const Rect.fromLTWH(21, 791, 290, 62),
      );
    }, variant: iOS);

    testWidgets('RTL mirrors the bar row and the risen group', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App(direction: TextDirection.rtl));
      await tester.pumpAndSettle();
      expect(_rect(tester, searchTabKey), const Rect.fromLTWH(21, 791, 62, 62));
      await _open(tester);
      expect(
        _rect(tester, minimizedTabKey),
        const Rect.fromLTWH(402 - 28 - 48, 798, 48, 48),
      );
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(84, 798, 230, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(28, 798, 48, 48),
      );
      await _keyboard(tester, 328);
      _expectRect(
        _rect(tester, tabSearchFieldKey),
        const Rect.fromLTWH(64, 490, 330, 48),
      );
      _expectRect(
        _rect(tester, tabSearchCloseKey),
        const Rect.fromLTWH(8, 490, 48, 48),
      );
    }, variant: iOS);

    testWidgets('semantics: one search button at rest; the collapsed tab and '
        'the close button while active', (tester) async {
      window(tester, iPhone);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      final search = tester.getSemantics(find.byKey(searchTabKey));
      expect(search.label, 'Search');
      expect(search.flagsCollection.isButton, isTrue);
      expect(find.bySemanticsLabel('Search'), findsOneWidget);
      await _open(tester);
      final collapsed = tester.getSemantics(find.byKey(minimizedTabKey));
      expect(collapsed.label, 'Home');
      expect(collapsed.value, 'Collapsed');
      expect(collapsed.flagsCollection.isSelected, ui.Tristate.isFalse);
      expect(find.semantics.byLabel('Cancel'), findsOne);
      expect(find.semantics.byLabel('Search'), findsNothing);
      expect(find.semantics.byLabel('Home'), findsOne);
      for (final label in tabLabels.skip(1)) {
        expect(find.semantics.byLabel(label), findsNothing);
      }
      handle.dispose();
    }, variant: iOS);

    testWidgets('the field, close button and tab circle share the scaffold '
        'group', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(const _App());
      await tester.pumpAndSettle();
      await _open(tester);
      expect(find.byType(PrismGroup), findsNothing);
    }, variant: iOS);

    testWidgets('tabBarSearch without a search tab asserts', (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            tabBarSearch: const PrismTabBarSearch(),
            tabBar: PrismTabBar(
              tabs: [
                for (final label in tabLabels)
                  sizedTab(label, selectedIcon: true),
              ],
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      expect(
        tester.takeException(),
        isA<AssertionError>().having(
          (error) => error.message,
          'message',
          contains('PrismTabRole.search'),
        ),
      );
    });
  });

  group('PrismTabBarSearch', () {
    void onChanged(String _) {}
    final controller = TextEditingController();
    final focus = FocusNode();
    tearDownAll(() {
      controller.dispose();
      focus.dispose();
    });

    test('value equality', () {
      PrismTabBarSearch make({String placeholder = 'Find'}) =>
          PrismTabBarSearch(
            controller: controller,
            focusNode: focus,
            placeholder: placeholder,
            onChanged: onChanged,
            style: const PrismSearchStyle(height: 50),
          );
      expect(make(), make());
      expect(make().hashCode, make().hashCode);
      expect(make(), isNot(make(placeholder: 'Other')));
      expect(
        const PrismTabBarSearch(),
        isNot(const PrismTabBarSearch(style: PrismSearchStyle(height: 50))),
      );
    });

    test('diagnostics', () {
      final description = PrismTabBarSearch(
        controller: controller,
        placeholder: 'Find',
        onSubmitted: onChanged,
      ).toDiagnosticsNode().toStringDeep();
      expect(description, contains('placeholder: "Find"'));
      expect(description, contains('has onSubmitted'));
      expect(description, contains('controller'));
      expect(
        const PrismTabBarSearch().toString(),
        startsWith('PrismTabBarSearch'),
      );
    });

    test('the scaffold reports it', () {
      const scaffold = PrismScaffold(
        body: SizedBox(),
        tabBarSearch: PrismTabBarSearch(placeholder: 'Find'),
      );
      expect(
        scaffold.toDiagnosticsNode().toStringDeep(),
        contains('tabBarSearch'),
      );
    });
  });
}

bool _requested(WidgetTester tester) => tester
    .element(find.byType(PrismTabBar))
    .getInheritedWidgetOfExactType<PrismChrome>()!
    .tabBarMinimized;
