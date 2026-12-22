import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/testing.dart';

import '../support/view.dart';

final Finder _panel = find.descendant(
  of: find.byWidgetPredicate((widget) => widget is SearchSuggestionsPanel),
  matching: find.byType(ChromeMaterial),
);

Widget _app({
  double top = 120,
  PrismSearchSuggestions<Object>? suggestions = const PrismSearchSuggestions(
    items: ['Apple', 'Apricot', 'Banana'],
  ),
  ValueChanged<String>? onSubmitted,
  TapRegionCallback? onTapOutside,
  Object groupId = EditableText,
  TextDirection direction = TextDirection.ltr,
}) => CupertinoApp(
  builder: (context, child) =>
      Directionality(textDirection: direction, child: child!),
  home: Padding(
    padding: EdgeInsets.fromLTRB(20, top, 20, 0),
    child: Align(
      alignment: Alignment.topCenter,
      child: PrismSearchField(
        suggestions: suggestions,
        onSubmitted: onSubmitted,
        onTapOutside: onTapOutside,
        groupId: groupId,
      ),
    ),
  ),
);

Future<void> _focus(WidgetTester tester, {double keyboard = 0}) async {
  await tester.tap(find.byType(EditableText));
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  await tester.pumpAndSettle();
}

bool _editing(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

void main() {
  testWidgets('suggestions open under the field at its width', (tester) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app());
    expect(find.text('Apple'), findsNothing);
    await _focus(tester, keyboard: 336);
    final field = tester.getRect(find.byType(PrismSearchField));
    final panel = tester.getRect(_panel);
    expect(panel.top, field.bottom + 8);
    expect(panel.left, field.left);
    expect(
      panel.right,
      moreOrLessEquals(
        tester.getRect(find.byType(CupertinoTextField)).right,
        epsilon: .01,
      ),
    );
  }, variant: iOS);

  testWidgets('they open above when the keyboard leaves little room', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app(top: 400));
    await _focus(tester);
    final field = tester.getRect(find.byType(PrismSearchField));
    expect(tester.getRect(_panel).top, field.bottom + 8);
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();
    expect(tester.getRect(_panel).bottom, field.top - 8);
  }, variant: iOS);

  testWidgets('right to left they leave the cancel button on the left', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app(direction: TextDirection.rtl));
    await _focus(tester);
    final field = tester.getRect(find.byType(PrismSearchField));
    final panel = tester.getRect(_panel);
    expect(panel.right, field.right);
    expect(panel.left, greaterThan(field.left + 40));
  }, variant: iOS);

  testWidgets('they never change sides while the keyboard rises', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app(top: 400));
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    final field = tester.getRect(find.byType(PrismSearchField));
    for (var height = 12.0; height <= 336; height += 18) {
      tester.view.viewInsets = FakeViewPadding(bottom: height);
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(_panel).bottom, field.top - 8);
    }
    await tester.pumpAndSettle();
  }, variant: iOS);

  testWidgets('they stay on the field’s side of a level fold', (tester) async {
    window(tester, duoUnfoldedPortrait);
    PrismTesting.setSystemChrome(
      const PrismSystemChromeData(
        divisions: [PrismReservedRegion(frame: Rect.fromLTWH(0, 455, 669, 40))],
        hasHinge: true,
      ),
    );
    addTearDown(PrismTesting.reset);
    await tester.pumpWidget(
      _app(
        top: 240,
        suggestions: PrismSearchSuggestions(
          items: [for (var i = 0; i < 20; i++) 'Item $i'],
        ),
      ),
    );
    await _focus(tester);
    expect(tester.getRect(_panel).bottom, lessThanOrEqualTo(455));
  }, variant: iOS);

  testWidgets('choosing one searches for it, whatever the tap group', (
    tester,
  ) async {
    window(tester, iPhone);
    final submitted = <String>[];
    await tester.pumpWidget(
      _app(onSubmitted: submitted.add, groupId: 'search'),
    );
    await _focus(tester);
    await tester.tap(find.text('Apricot'));
    await tester.pumpAndSettle();
    expect(submitted, ['Apricot']);
    expect(_editing(tester), isFalse);
    expect(find.text('Banana'), findsNothing);
    await _focus(tester);
    expect(find.text('Banana'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(submitted, ['Apricot', 'Apple']);
  }, variant: iOS);

  testWidgets('tapping elsewhere ends editing, or does what the app says', (
    tester,
  ) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app());
    await _focus(tester);
    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    expect(_editing(tester), isFalse);
    expect(_panel, findsNothing);
    var outside = 0;
    await tester.pumpWidget(_app(onTapOutside: (_) => outside++));
    await _focus(tester);
    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    expect(outside, 1);
    expect(_panel, findsOneWidget);
  }, variant: iOS);

  testWidgets('they close when a page covers the field', (tester) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app());
    await _focus(tester);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          CupertinoPageRoute<void>(builder: (context) => const Text('Next')),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
  }, variant: iOS);

  testWidgets('adding and removing them keeps the editor', (tester) async {
    window(tester, iPhone);
    await tester.pumpWidget(_app(suggestions: null));
    await _focus(tester);
    final editor = tester.state(find.byType(EditableText));
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);
    await tester.pumpWidget(_app(suggestions: null));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(tester.state(find.byType(EditableText)), same(editor));
    expect(_editing(tester), isTrue);
  }, variant: iOS);
}
