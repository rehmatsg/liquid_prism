import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';

import '../support/view.dart';

final Finder _field = find.byType(PrismSearchField);
final Finder _glass = find.descendant(
  of: _field,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is ChromeMaterial && widget.role == PrismRole.searchField,
  ),
);

Widget _app(
  ScrollController scroll, {
  Widget? title,
  List<PrismToolbarContent> toolbar = const [],
  ValueChanged<String>? onChanged,
}) => CupertinoApp(
  home: PrismScaffold(
    title: title,
    largeTitle: const Text('Search'),
    toolbar: toolbar,
    scrollController: scroll,
    accessory: PrismSearchBar(field: PrismSearchField(onChanged: onChanged)),
    body: ListView(
      controller: scroll,
      children: const [SizedBox(height: 3000)],
    ),
  ),
);

void main() {
  testWidgets('it scrolls with the title, sticks under the status bar and '
      'turns to glass', (tester) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_app(scroll));
    await tester.pumpAndSettle();
    final rest = tester.getRect(_field);
    expect(rest.height, 44);
    expect((rest.left, rest.right), (16, 386));
    expect(_glass, findsNothing);
    scroll.jumpTo(20);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(rest.top - 20));
    expect(_glass, findsNothing);
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, 62);
    expect(_glass, findsOneWidget);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field), rest);
    expect(_glass, findsNothing);
  }, variant: iOS);

  testWidgets('beside bar buttons it sticks under their row', (tester) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      _app(
        scroll,
        title: const Text('Search'),
        toolbar: [
          PrismToolbarItem(
            label: 'Add',
            icon: const Icon(CupertinoIcons.add),
            onPressed: () {},
          ),
        ],
      ),
    );
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, greaterThan(62 + 40));
    expect(_glass, findsOneWidget);
  }, variant: iOS);

  testWidgets('a tap turns it to glass with a cancel button, which puts the '
      'plain field back', (tester) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final typed = <String>[];
    await tester.pumpWidget(_app(scroll, onChanged: typed.add));
    await tester.pumpAndSettle();
    final cancel = find.descendant(
      of: _field,
      matching: find.bySemanticsLabel('Cancel'),
    );
    expect(cancel, findsNothing);
    final editor = tester.state(find.byType(EditableText));
    await tester.tap(_field);
    await tester.pumpAndSettle();
    expect(cancel, findsOneWidget);
    expect(_glass, findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'a');
    expect(typed, ['a']);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(typed, ['a', '']);
    expect(_glass, findsNothing);
    expect(cancel, findsNothing);
    expect(tester.state(find.byType(EditableText)), same(editor));
  }, variant: iOS);

  testWidgets('larger text stays inside its height', (tester) async {
    window(tester, iPhone);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_app(scroll));
    await tester.pumpAndSettle();
    expect(tester.getSize(_field).height, 44);
    expect(tester.takeException(), isNull);
  }, variant: iOS);
}
