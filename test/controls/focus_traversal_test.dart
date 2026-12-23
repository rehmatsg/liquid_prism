import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/view.dart';

const _frame = Duration(milliseconds: 16);

Widget _button(String label) => CupertinoButton(
  padding: EdgeInsets.zero,
  minimumSize: Size.zero,
  onPressed: () {},
  child: Text(label),
);

Widget _between(Widget child) => CupertinoApp(
  home: Center(
    child: SizedBox(
      width: 390,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [_button('before'), child, _button('after')],
      ),
    ),
  ),
);

/// Names the focused control, and marks one that is hidden.
String _focused() {
  final context = primaryFocus!.context!;
  String? name;
  var hidden = false;
  void visit(Widget widget) {
    switch (widget) {
      case EditableText():
        name ??= 'editor';
      case PrismSegmentedControl<int>():
        name = 'scopes';
      case CupertinoButton(child: Text(:final data)):
        name ??= data;
      case Semantics(properties: SemanticsProperties(:final label?)):
        name ??= label;
      case IgnorePointer(ignoring: true):
        hidden = true;
    }
  }

  visit(context.widget);
  context.visitAncestorElements((element) {
    visit(element.widget);
    return true;
  });
  return hidden ? 'hidden $name' : '$name';
}

Future<void> _tab(WidgetTester tester, {bool back = false}) async {
  if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  await tester.pump();
  await tester.pump(_frame);
}

/// Presses Tab through [stops], both at once and with every animation settled.
Future<void> _expectStops(
  WidgetTester tester,
  List<String> stops, {
  bool back = false,
}) async {
  for (final settle in [true, false]) {
    primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final first = back ? 'after' : 'before';
    Focus.of(tester.element(find.text(first))).requestFocus();
    await tester.pumpAndSettle();
    final visited = <String>[];
    for (var i = 0; i < stops.length; i++) {
      await _tab(tester, back: back);
      if (settle) await tester.pumpAndSettle();
      visited.add(_focused());
    }
    expect(visited, stops, reason: settle ? 'settled' : 'in quick succession');
  }
  await tester.pumpAndSettle();
}

void main() {
  final scopes = PrismSearchScopes<int>(
    label: 'Scope',
    selectedValue: 0,
    onValueChanged: (_) {},
    children: const {0: Text('All'), 1: Text('Files')},
  );

  group('Tab passes a search field in both directions', () {
    testWidgets('at rest', (tester) async {
      await tester.pumpWidget(_between(const PrismSearchField()));
      await _expectStops(tester, ['editor', 'after']);
      await _expectStops(tester, ['editor', 'before'], back: true);
    });

    testWidgets('with scopes', (tester) async {
      await tester.pumpWidget(_between(PrismSearchField(scopes: scopes)));
      await _expectStops(tester, ['editor', 'after']);
      await _expectStops(tester, ['editor', 'before'], back: true);
    });

    testWidgets('with text', (tester) async {
      final text = TextEditingController(text: 'query');
      addTearDown(text.dispose);
      await tester.pumpWidget(_between(PrismSearchField(controller: text)));
      await _expectStops(tester, ['editor', 'Clear', 'after']);
      await _expectStops(tester, ['Clear', 'editor', 'before'], back: true);
    });

    testWidgets('with a cancel button and scopes that stay', (tester) async {
      await tester.pumpWidget(
        _between(
          PrismSearchField(
            scopes: scopes,
            style: const PrismSearchStyle(
              cancelVisibility: PrismSearchCancelVisibility.always,
            ),
          ),
        ),
      );
      await _expectStops(tester, ['editor', 'Cancel', 'scopes', 'after']);
      await _expectStops(tester, [
        'scopes',
        'Cancel',
        'editor',
        'before',
      ], back: true);
    });

    testWidgets('minimized', (tester) async {
      await tester.pumpWidget(
        _between(const PrismSearchField(minimized: true)),
      );
      Focus.of(tester.element(find.text('before'))).requestFocus();
      await tester.pumpAndSettle();
      final visited = <String>[];
      for (var i = 0; i < 3; i++) {
        await _tab(tester);
        await tester.pumpAndSettle();
        visited.add(_focused());
      }
      expect(visited, ['Search', 'editor', 'after']);
      await _tab(tester, back: true);
      await tester.pumpAndSettle();
      expect(_focused(), 'editor');
      await _tab(tester, back: true);
      expect(_focused(), 'before');
      await tester.pumpAndSettle();
    });

    for (final query in ['', 'query']) {
      testWidgets(
        'in a search bar ${query.isEmpty ? 'at rest' : 'with text'}',
        (tester) async {
          window(tester, iPhone);
          final text = TextEditingController(text: query);
          addTearDown(text.dispose);
          await tester.pumpWidget(
            CupertinoApp(
              home: PrismScaffold(
                largeTitle: const Text('Search'),
                accessory: PrismSearchBar(
                  field: PrismSearchField(controller: text),
                ),
                body: ListView(
                  children: [
                    _button('before'),
                    _button('after'),
                    const SizedBox(height: 3000),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final inside = [
            'editor',
            if (query.isNotEmpty) ...['Clear', 'Cancel'],
          ];
          tester
              .widget<EditableText>(find.byType(EditableText))
              .focusNode
              .requestFocus();
          await tester.pumpAndSettle();
          for (final stop in [...inside, 'before']) {
            expect(_focused(), stop);
            await _tab(tester);
            await tester.pumpAndSettle();
          }
          expect(_focused(), 'after');
          for (final stop in ['before', ...inside.reversed]) {
            await _tab(tester, back: true);
            await tester.pumpAndSettle();
            expect(_focused(), stop);
          }
          await _tab(tester, back: true);
          await tester.pumpAndSettle();
          expect(_focused(), 'after');
        },
      );
    }
  });

  testWidgets('a button inside a collapsed search field takes no focus', (
    tester,
  ) async {
    await tester.pumpWidget(
      _between(
        PrismSearchField(
          minimized: true,
          style: const PrismSearchStyle(showCancelButton: false),
          suffix: Semantics(
            label: 'inner',
            child: const Focus(child: SizedBox.shrink()),
          ),
        ),
      ),
    );
    Focus.of(tester.element(find.text('before'))).requestFocus();
    await tester.pumpAndSettle();
    for (final stop in ['Search', 'editor', 'after']) {
      await _tab(tester);
      await tester.pumpAndSettle();
      expect(_focused(), stop);
    }
  });

  testWidgets('a control takes no focus while PrismVisibility hides it', (
    tester,
  ) async {
    Widget app({required bool visible}) =>
        _between(PrismVisibility(visible: visible, child: _button('control')));
    await tester.pumpWidget(app(visible: true));
    Focus.of(tester.element(find.text('before'))).requestFocus();
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(visible: false));
    await tester.pump(_frame);
    expect(find.text('control'), findsOneWidget);
    await _tab(tester);
    expect(_focused(), 'after');
    await tester.pumpAndSettle();
  });

  testWidgets('PrismVisibility gives focus to a control it shows again', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    Widget app({required bool visible}) => _between(
      PrismVisibility(
        visible: visible,
        child: CupertinoTextField(focusNode: node),
      ),
    );
    await tester.pumpWidget(app(visible: true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(visible: false));
    await tester.pump(_frame);
    node.requestFocus();
    await tester.pumpWidget(app(visible: true));
    await tester.pumpAndSettle();
    expect(node.hasFocus, isTrue);
  });

  testWidgets('a toolbar item takes no focus while it leaves', (tester) async {
    PrismToolbarItem item(String label) => PrismToolbarItem(
      key: ValueKey(label),
      label: label,
      icon: const Icon(CupertinoIcons.add),
      onPressed: () {},
    );
    Widget app({required bool all}) => _between(
      PrismToolbar.group(
        items: [item('One'), if (all) item('Two'), item('Three')],
      ),
    );
    await tester.pumpWidget(app(all: true));
    Focus.of(tester.element(find.text('before'))).requestFocus();
    await tester.pumpAndSettle();
    await _tab(tester);
    expect(_focused(), 'One');
    await tester.pumpWidget(app(all: false));
    expect(find.byIcon(CupertinoIcons.add), findsNWidgets(3));
    await _tab(tester);
    expect(_focused(), 'Three');
    await tester.pumpAndSettle();
  });
}
