import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/testing.dart';

import '../support/navigation.dart';
import '../support/view.dart';

typedef _Request = PrismSearchSuggestionsRequest;

class _App extends StatefulWidget {
  const new({
    super.key,
    this.suggestions,
    this.controller,
    this.submitted,
    this.changed,
    this.direction = TextDirection.ltr,
    this.onState,
    this.scale = 1,
  });

  final PrismSearchSuggestions<Object>? suggestions;
  final TextEditingController? controller;
  final List<String>? submitted;
  final List<String>? changed;
  final TextDirection direction;
  final ValueChanged<PrismSearchState?>? onState;
  final double scale;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  int selected = 0;

  @override
  Widget build(BuildContext context) => CupertinoApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(widget.scale)),
      child: Directionality(textDirection: widget.direction, child: child!),
    ),
    home: PrismScaffold(
      title: const Text('Page'),
      tabBarSearch: PrismTabBarSearch(
        controller: widget.controller,
        onSubmitted: widget.submitted?.add,
        onChanged: widget.changed?.add,
        suggestions: widget.suggestions,
      ),
      tabBar: PrismTabBar(
        tabs: sizedTabs(search: true),
        selectedIndex: selected,
        onSelected: (index) => setState(() => selected = index),
      ),
      body: Builder(
        builder: (context) {
          widget.onState?.call(PrismSearchState.maybeOf(context));
          return ListView(children: const [SizedBox(height: 3000)]);
        },
      ),
    ),
  );
}

final Finder _panel = find.descendant(
  of: find.byWidgetPredicate((widget) => widget is SearchSuggestionsPanel),
  matching: find.byType(ChromeMaterial),
);

Future<void> _open(WidgetTester tester, {double keyboard = 328}) async {
  await tester.tap(find.byKey(searchTabKey));
  await tester.pump();
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  await tester.pumpAndSettle();
}

EditableText _editor(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText));

void main() {
  const fruit = ['Apple', 'Apricot', 'Banana'];

  group('with the app’s own items', () {
    testWidgets('they float above the field while it is edited', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        const _App(suggestions: PrismSearchSuggestions(items: fruit)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Apple'), findsNothing);
      await _open(tester);
      final field = tester.getRect(find.byKey(tabSearchFieldKey));
      final panel = tester.getRect(_panel);
      expect(panel.bottom, moreOrLessEquals(field.top - 8, epsilon: .01));
      expect(
        (panel.left, panel.right),
        (field.left, tester.getRect(find.byKey(tabSearchCloseKey)).right),
        reason: 'the close button is part of the width',
      );
      expect(
        tester.getTopLeft(find.text('Apple')).dy,
        lessThan(tester.getTopLeft(find.text('Banana')).dy),
        reason: 'the best match stays first',
      );
      _editor(tester).focusNode.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('Apple'), findsNothing);
      expect(find.byKey(tabSearchFieldKey), findsOneWidget);
    }, variant: iOS);

    testWidgets('they unroll from the field as the keyboard rises and fold '
        'back as it falls', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        const _App(suggestions: PrismSearchSuggestions(items: fruit)),
      );
      await tester.tap(find.byKey(searchTabKey));
      await tester.pump();
      for (var frame = 0; frame < 8; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_panel, findsNothing, reason: 'no keyboard yet');
      }
      final keyboard = SpringSimulation(NativeMotion.keyboard, 0, 1, 0);
      Rect field() => tester.getRect(find.byKey(tabSearchFieldKey));
      var height = 0.0;
      for (var frame = 1; frame < 30; frame++) {
        tester.view.viewInsets = FakeViewPadding(
          bottom: 328 * keyboard.x(frame / 60).clamp(0, 1),
        );
        await tester.pump(const Duration(milliseconds: 16));
        final panel = tester.getRect(_panel);
        expect(panel.bottom, moreOrLessEquals(field().top - 8, epsilon: .01));
        expect(panel.left, moreOrLessEquals(field().left, epsilon: .01));
        expect(panel.height, greaterThanOrEqualTo(height - 1));
        expect(panel.height - height, lessThan(frame == 1 ? 60 : 30));
        height = panel.height;
      }
      await tester.pumpAndSettle();
      height = tester.getSize(_panel).height;
      await tester.tap(find.byKey(tabSearchCloseKey));
      await tester.pump();
      for (var frame = 1; frame < 10; frame++) {
        tester.view.viewInsets = FakeViewPadding(
          bottom: 328 * (1 - keyboard.x(frame / 60)).clamp(0, 1),
        );
        await tester.pump(const Duration(milliseconds: 16));
        final next = tester.getSize(_panel).height;
        expect(next, lessThanOrEqualTo(height));
        height = next;
      }
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: iOS);

    testWidgets('choosing one fills the field, submits and reports it', (
      tester,
    ) async {
      window(tester, iPhone);
      final submitted = <String>[];
      final changed = <String>[];
      final chosen = <String>[];
      await tester.pumpWidget(
        _App(
          submitted: submitted,
          changed: changed,
          suggestions: PrismSearchSuggestions<String>(
            items: fruit,
            itemBuilder: (context, item) =>
                PrismSearchSuggestion(title: item, completion: '$item pie'),
            onSelected: chosen.add,
          ),
        ),
      );
      await _open(tester);
      await tester.tap(find.text('Apricot'));
      await tester.pumpAndSettle();
      expect(_editor(tester).controller.text, 'Apricot pie');
      expect(submitted, ['Apricot pie']);
      expect(changed, ['Apricot pie']);
      expect(chosen, ['Apricot']);
      expect(_editor(tester).focusNode.hasFocus, isFalse);
      expect(find.text('Banana'), findsNothing);
    }, variant: iOS);

    testWidgets('a trailing button acts alone and keeps the keyboard', (
      tester,
    ) async {
      window(tester, iPhone);
      final submitted = <String>[];
      var removed = 0;
      await tester.pumpWidget(
        _App(
          submitted: submitted,
          suggestions: PrismSearchSuggestions<PrismSearchSuggestion>(
            items: [
              const PrismSearchSuggestion(
                title: 'Fill me',
                trailing: PrismSearchSuggestionAction.fill(),
              ),
              PrismSearchSuggestion(
                title: 'Remove me',
                subtitle: 'Recent',
                leading: const Icon(CupertinoIcons.clock),
                trailing: PrismSearchSuggestionAction(
                  icon: const Icon(CupertinoIcons.xmark),
                  label: 'Remove',
                  onPressed: () => removed++,
                ),
              ),
            ],
          ),
        ),
      );
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Remove'));
      await tester.pump();
      expect(removed, 1);
      await tester.tap(find.bySemanticsLabel('Edit search'));
      await tester.pumpAndSettle();
      expect(_editor(tester).controller.text, 'Fill me');
      expect(_editor(tester).focusNode.hasFocus, isTrue);
      expect(submitted, isEmpty);
    }, variant: iOS);

    testWidgets('a row can keep the field and an item can add a token', (
      tester,
    ) async {
      window(tester, iPhone);
      final controller = PrismSearchController<String>();
      addTearDown(controller.dispose);
      var opened = 0;
      await tester.pumpWidget(
        _App(
          controller: controller,
          suggestions: PrismSearchSuggestions<PrismSearchSuggestion>(
            submits: false,
            items: [
              PrismSearchSuggestion(
                title: 'Open profile',
                onPressed: () => opened++,
              ),
              const PrismSearchSuggestion(
                title: 'Photos',
                token: PrismSearchToken<String>(value: 'p', label: 'Photos'),
              ),
            ],
          ),
        ),
      );
      await _open(tester);
      await tester.enterText(find.byType(EditableText), 'pho');
      await tester.pump();
      await tester.tap(find.text('Open profile'));
      await tester.pump();
      expect(opened, 1);
      expect(controller.text, 'pho');
      await tester.tap(find.text('Photos').first);
      await tester.pumpAndSettle();
      expect(controller.tokens.single.value, 'p');
      expect(controller.text, isEmpty);
      expect(_editor(tester).focusNode.hasFocus, isTrue);
    }, variant: iOS);

    testWidgets('dragging the list keeps the keyboard', (tester) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions(
            items: [for (var i = 0; i < 30; i++) 'Item $i'],
          ),
        ),
      );
      await _open(tester);
      final height = tester.getSize(_panel).height;
      expect(height, lessThan(300));
      await tester.drag(find.text('Item 2'), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(find.text('Item 0'), findsNothing);
      expect(_editor(tester).focusNode.hasFocus, isTrue);
    }, variant: iOS);

    testWidgets('nothing to show hides the panel unless it has an empty view', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        const _App(suggestions: PrismSearchSuggestions<String>(items: [])),
      );
      await _open(tester);
      expect(_panel, findsNothing);
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>(
            items: const [],
            emptyBuilder: (context) => const Text('Nothing yet'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nothing yet'), findsOneWidget);
    }, variant: iOS);

    testWidgets('arrow keys move through the rows and return chooses one', (
      tester,
    ) async {
      window(tester, iPhone);
      final submitted = <String>[];
      await tester.pumpWidget(
        _App(
          submitted: submitted,
          suggestions: const PrismSearchSuggestions(items: fruit),
        ),
      );
      await _open(tester, keyboard: 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(submitted, ['Apricot']);
    }, variant: iOS);
  });

  group('loaded', () {
    testWidgets('it loads on focus and after a pause, dropping old answers', (
      tester,
    ) async {
      window(tester, iPhone);
      final requests = <_Request>[];
      final answers = <Completer<PrismSearchSuggestionsPage<String>>>[];
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) {
              requests.add(request);
              answers.add(Completer());
              return answers.last.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      await _open(tester);
      expect(requests, [const _Request(query: '')]);
      answers[0].complete(const PrismSearchSuggestionsPage(['Recent']));
      await tester.pumpAndSettle();
      expect(find.text('Recent'), findsOneWidget);

      for (final text in ['a', 'ap', 'app']) {
        await tester.enterText(find.byType(EditableText), text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(requests, hasLength(1));
      await tester.pump(const Duration(milliseconds: 300));
      expect(requests.last, const _Request(query: 'app'));
      expect(requests, hasLength(2));
      expect(find.text('Recent'), findsOneWidget, reason: 'kept meanwhile');

      await tester.enterText(find.byType(EditableText), 'b ');
      await tester.pump(const Duration(milliseconds: 300));
      expect(requests.last.query, 'b');
      answers[2].complete(const PrismSearchSuggestionsPage(['Banana']));
      await tester.pumpAndSettle();
      answers[1].complete(const PrismSearchSuggestionsPage(['Apple']));
      await tester.pumpAndSettle();
      expect(find.text('Banana'), findsOneWidget);
      expect(find.text('Apple'), findsNothing, reason: 'typed past');
    }, variant: iOS);

    testWidgets(
      'what loads at once is there when the keyboard starts to rise',
      (tester) async {
        window(tester, iPhone);
        await tester.pumpWidget(
          _App(
            suggestions: PrismSearchSuggestions<String>.load(
              load: (request) async => const PrismSearchSuggestionsPage(fruit),
            ),
          ),
        );
        await tester.tap(find.byKey(searchTabKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 32));
        expect(_panel, findsNothing);
        tester.view.viewInsets = const FakeViewPadding(bottom: 12);
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.text('Apple'), findsOneWidget);
        await tester.pumpAndSettle();
      },
      variant: iOS,
    );

    testWidgets('pages load near the end, once each, until none is left', (
      tester,
    ) async {
      window(tester, iPhone);
      final cursors = <Object?>[];
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) async {
              cursors.add(request.cursor);
              final page = request.cursor as int? ?? 0;
              return PrismSearchSuggestionsPage([
                for (var i = 0; i < 10; i++) 'Item ${page * 10 + i}',
              ], next: page < 2 ? page + 1 : null);
            },
          ),
        ),
      );
      await _open(tester);
      expect(cursors, [null]);
      for (var i = 0; i < 8; i++) {
        await tester.drag(_panel, const Offset(0, -220));
        await tester.pumpAndSettle();
      }
      expect(cursors, [null, 1, 2]);
      expect(find.text('Item 29'), findsOneWidget);
    }, variant: iOS);

    testWidgets('a refresh replaces the rows for the same text', (
      tester,
    ) async {
      window(tester, iPhone);
      final recent = ValueNotifier(['One', 'Two']);
      addTearDown(recent.dispose);
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            refresh: recent,
            load: (request) => PrismSearchSuggestionsPage(recent.value),
          ),
        ),
      );
      await _open(tester);
      expect(find.text('One'), findsOneWidget);
      recent.value = ['Two'];
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsOneWidget);
    }, variant: iOS);

    testWidgets('short pages keep loading until the panel is full', (
      tester,
    ) async {
      window(tester, iPhone);
      var pages = 0;
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) =>
                PrismSearchSuggestionsPage(['Row ${pages++}'], next: pages),
          ),
        ),
      );
      await _open(tester);
      expect(pages, inInclusiveRange(6, 14));
    }, variant: iOS);

    testWidgets('failures offer to retry, on the first page and later ones', (
      tester,
    ) async {
      window(tester, iPhone);
      var fails = true;
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) async {
              if (fails) throw StateError('offline');
              if (request.cursor == null) {
                fails = true;
                return PrismSearchSuggestionsPage([
                  for (var i = 0; i < 4; i++) 'Item $i',
                ], next: 1);
              }
              return const PrismSearchSuggestionsPage(['Last']);
            },
          ),
        ),
      );
      await _open(tester);
      expect(find.text('Couldn’t load suggestions'), findsOneWidget);
      fails = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Item 0'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget, reason: 'the next page');
      fails = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Last'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    }, variant: iOS);

    testWidgets('placeholders wait for a slow load and closing drops it', (
      tester,
    ) async {
      window(tester, iPhone);
      final answer = Completer<PrismSearchSuggestionsPage<String>>();
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) => answer.future,
          ),
        ),
      );
      await tester.tap(find.byKey(searchTabKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_panel, findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      expect(_panel, findsOneWidget);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(tabSearchCloseKey));
      await tester.pumpAndSettle();
      answer.complete(const PrismSearchSuggestionsPage(['Late']));
      await tester.pumpAndSettle();
      expect(find.text('Late'), findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: iOS);
  });

  group('edges', () {
    testWidgets('a row the app draws from its own type reports the item', (
      tester,
    ) async {
      window(tester, iPhone);
      final chosen = <int>[];
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<int>(
            items: const [1, 2],
            rowBuilder: (context, item) => Text('Number $item'),
            onSelected: chosen.add,
          ),
        ),
      );
      await _open(tester);
      await tester.tap(find.text('Number 2'));
      await tester.pumpAndSettle();
      expect(chosen, [2]);
      expect(tester.takeException(), isNull);
    }, variant: iOS);

    testWidgets('submitting does not load for the text it leaves', (
      tester,
    ) async {
      window(tester, iPhone);
      final asked = <String>[];
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) {
              asked.add(request.query);
              return const PrismSearchSuggestionsPage(fruit);
            },
          ),
        ),
      );
      await _open(tester);
      await tester.tap(find.text('Banana'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(asked, ['']);
    }, variant: iOS);

    testWidgets('another controller loads for its own text', (tester) async {
      window(tester, iPhone);
      final asked = <String>[];
      final first = TextEditingController();
      final second = TextEditingController(text: 'kiwi');
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      Widget app(TextEditingController controller) => _App(
        controller: controller,
        suggestions: PrismSearchSuggestions<String>.load(
          load: (request) {
            asked.add(request.query);
            return PrismSearchSuggestionsPage(['${request.query}!']);
          },
        ),
      );
      await tester.pumpWidget(app(first));
      await _open(tester);
      await tester.pumpWidget(app(second));
      await tester.pumpAndSettle();
      expect(asked.last, 'kiwi');
      expect(find.text('kiwi!'), findsOneWidget);
    }, variant: iOS);

    testWidgets('an empty page ends the list', (tester) async {
      window(tester, iPhone);
      var loads = 0;
      await tester.pumpWidget(
        _App(
          suggestions: PrismSearchSuggestions<String>.load(
            load: (request) {
              loads++;
              return PrismSearchSuggestionsPage(
                request.cursor == null ? const ['Only'] : const [],
                next: 1,
              );
            },
          ),
        ),
      );
      await _open(tester);
      expect(loads, 2);
      expect(find.text('Only'), findsOneWidget);
    }, variant: iOS);

    testWidgets('an app is asked for more once until its items change', (
      tester,
    ) async {
      window(tester, iPhone);
      var asked = 0;
      Widget app(int count) => _App(
        suggestions: PrismSearchSuggestions(
          items: [for (var i = 0; i < count; i++) 'Item $i'],
          onLoadMore: () => asked++,
        ),
      );
      await tester.pumpWidget(app(4));
      await _open(tester);
      expect(asked, 1);
      await tester.pumpWidget(app(5));
      await tester.pumpAndSettle();
      expect(asked, 2);
    }, variant: iOS);

    testWidgets('arrow keys work after the list gets shorter', (tester) async {
      window(tester, iPhone);
      final submitted = <String>[];
      Widget app(List<String> items) => _App(
        submitted: submitted,
        suggestions: PrismSearchSuggestions(items: items),
      );
      await tester.pumpWidget(app([for (var i = 0; i < 30; i++) 'Item $i']));
      await _open(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(find.text('Item 29').hitTestable(), findsOneWidget);
      await tester.pumpWidget(app(const ['One', 'Two']));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(submitted, ['Two']);
    }, variant: iOS);
  });

  group('custom', () {
    testWidgets('a widget fills the panel, or the space without glass', (
      tester,
    ) async {
      window(tester, iPhone);
      for (final glass in [true, false]) {
        await tester.pumpWidget(
          _App(
            key: ValueKey(glass),
            suggestions: PrismSearchSuggestions<Object>.custom(
              glass: glass,
              builder: (context, search) => search.query == 'hide'
                  ? null
                  : SizedBox(height: 90, child: Text('“${search.query}”')),
            ),
          ),
        );
        await _open(tester);
        await tester.enterText(find.byType(EditableText), 'abc');
        await tester.pumpAndSettle();
        expect(find.text('“abc”'), findsOneWidget);
        expect(_panel, glass ? findsOneWidget : findsNothing);
        await tester.enterText(find.byType(EditableText), 'hide');
        await tester.pumpAndSettle();
        expect(find.textContaining('“'), findsNothing);
        tester.view.viewInsets = FakeViewPadding.zero;
      }
    }, variant: iOS);
  });

  group('state', () {
    testWidgets('the page knows whether search is open and can drive it', (
      tester,
    ) async {
      window(tester, iPhone);
      final submitted = <String>[];
      PrismSearchState? state;
      await tester.pumpWidget(
        _App(submitted: submitted, onState: (value) => state = value),
      );
      await tester.pumpAndSettle();
      expect((state!.isOpen, state!.isFocused), (false, false));
      expect(state!.fieldRect.value, isNull);
      await _open(tester);
      expect((state!.isOpen, state!.isFocused), (true, true));
      expect(
        state!.fieldRect.value,
        tester.getRect(find.byKey(tabSearchFieldKey)),
      );
      await tester.enterText(find.byType(EditableText), 'pear');
      await tester.pump();
      expect(state!.query, 'pear');
      state!.fill('plum', submit: true);
      await tester.pumpAndSettle();
      expect(submitted, ['plum']);
      expect((state!.isOpen, state!.isFocused), (true, false));
      state!.close();
      await tester.pumpAndSettle();
      expect(state!.isOpen, isFalse);
      expect(state!.fieldRect.value, isNull);
    }, variant: iOS);
  });

  group('placement', () {
    const chrome = PrismSystemChromeData(
      verticalBarEdge: AxisDirection.right,
      occlusions: [PrismReservedRegion(frame: Rect.fromLTWH(867, 0, 84, 124))],
      divisions: [PrismReservedRegion(frame: Rect.fromLTWH(455.5, 0, 40, 669))],
      hasHinge: true,
    );
    const landscape = (
      size: Size(874, 402),
      padding: FakeViewPadding(left: 62, right: 62, bottom: 20),
    );
    const shut = PrismSystemChromeData(
      verticalBarEdge: AxisDirection.right,
      hasHinge: true,
    );
    final cases = <(String, TestDevice, double, PrismSystemChromeData?)>[
      ('landscape iPhone', landscape, 224, null),
      ('half-folded Duo, sideways', duoUnfolded, 241, chrome),
      ('shut Duo', duo, 265, shut),
      ('open Duo, upright', duoUnfoldedPortrait, 327, null),
    ];
    for (final (name, device, keyboard, system) in cases) {
      for (final direction in TextDirection.values) {
        testWidgets('$name, ${direction.name}: inside the window and clear of '
            'the field and fold', (tester) async {
          window(tester, device);
          if (system != null) {
            PrismTesting.setSystemChrome(system);
            addTearDown(PrismTesting.reset);
          }
          await tester.pumpWidget(
            _App(
              direction: direction,
              suggestions: PrismSearchSuggestions(
                items: [for (var i = 0; i < 20; i++) 'Item $i'],
              ),
            ),
          );
          await _open(tester, keyboard: keyboard);
          final panel = tester.getRect(_panel);
          final field = tester.getRect(find.byKey(tabSearchFieldKey));
          expect(panel.height, greaterThan(90));
          expect(panel.top, greaterThanOrEqualTo(0));
          expect(panel.bottom, moreOrLessEquals(field.top - 8, epsilon: .01));
          final width = name == 'shut Duo' && direction == TextDirection.ltr
              ? field
              : field.expandToInclude(
                  tester.getRect(find.byKey(tabSearchCloseKey)),
                );
          expect(panel.left, moreOrLessEquals(width.left, epsilon: .01));
          expect(panel.right, moreOrLessEquals(width.right, epsilon: .01));
          for (final fold
              in system?.divisions ?? const <PrismReservedRegion>[]) {
            expect(panel.overlaps(fold.frame), isFalse);
          }
          expect(tester.takeException(), isNull);
        }, variant: iOS);
      }
    }

    testWidgets('large text grows the rows inside the same panel', (
      tester,
    ) async {
      window(tester, iPhone);
      await tester.pumpWidget(
        _App(
          scale: 2.5,
          suggestions: PrismSearchSuggestions<PrismSearchSuggestion>(
            items: [
              for (var i = 0; i < 9; i++)
                PrismSearchSuggestion(title: 'Title $i', subtitle: 'Subtitle'),
            ],
          ),
        ),
      );
      await _open(tester);
      expect(tester.getSize(_panel).height, lessThan(300));
      expect(tester.takeException(), isNull);
    }, variant: iOS);
  });

  testWidgets('rows are buttons and their actions are named', (tester) async {
    window(tester, iPhone);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const _App(
        suggestions: PrismSearchSuggestions<PrismSearchSuggestion>(
          items: [
            PrismSearchSuggestion(
              title: 'Paris',
              subtitle: 'France',
              trailing: PrismSearchSuggestionAction.fill(),
            ),
          ],
        ),
      ),
    );
    await _open(tester);
    expect(find.semantics.byLabel('Suggestions'), findsOne);
    expect(
      tester.getSemantics(find.text('Paris')),
      isSemantics(label: 'Paris\nFrance', isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Edit search')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  }, variant: iOS);

  test('value equality', () {
    PrismSearchSuggestion describe(BuildContext context, String item) =>
        PrismSearchSuggestion(title: item);
    PrismSearchSuggestions<String> suggestions(List<String> items) =>
        PrismSearchSuggestions(items: items, itemBuilder: describe);
    expect(suggestions(['a']), suggestions(['a']));
    expect(suggestions(['a']).hashCode, suggestions(['a']).hashCode);
    expect(suggestions(['a']), isNot(suggestions(['b'])));
    expect(
      PrismTabBarSearch(suggestions: suggestions(['a'])),
      const PrismTabBarSearch().copyWith(suggestions: suggestions(['a'])),
    );
    const page = PrismSearchSuggestionsPage(['a'], next: 2);
    expect(page, PrismSearchSuggestionsPage(['a'].toList(), next: 2));
    const style = PrismSearchSuggestionsStyle(gap: 4, rowMinHeight: 60);
    expect(style.merge(const PrismSearchSuggestionsStyle(gap: 6)).gap, 6);
    expect(
      PrismSearchSuggestionsStyle.lerp(
        style,
        const PrismSearchSuggestionsStyle(gap: 8, rowMinHeight: 44),
        .25,
      ),
      const PrismSearchSuggestionsStyle(gap: 5, rowMinHeight: 56),
    );
  });
}
