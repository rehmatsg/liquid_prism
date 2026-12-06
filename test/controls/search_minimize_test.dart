import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _slot = Key('slot');

Widget _app(
  Widget field, {
  bool reduceMotion = false,
  TextDirection direction = TextDirection.ltr,
}) => CupertinoApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(
            key: _slot,
            width: 360,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: field,
            ),
          ),
        ),
      ),
    ),
  ),
);

Finder get _field => find.byType(PrismSearchField);

Finder get _toolbarButton =>
    find.descendant(of: _field, matching: find.byType(PrismToolbar));

SemanticsFinder _button(String label) => find.semantics.byPredicate(
  (node) => node.label == label && node.flagsCollection.isButton,
);

SemanticsFinder get _textField =>
    find.semantics.byPredicate((node) => node.flagsCollection.isTextField);

double _width(WidgetTester tester) => tester.getSize(_field).width;

double _editorOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byType(EditableText),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('rests as a 48-point search button with the editor hidden', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const PrismSearchField(minimized: true)));
    await tester.pumpAndSettle();
    expect(tester.getSize(_field), const Size(48, 48));
    expect(tester.getSize(_toolbarButton), const Size(48, 48));
    expect(_button('Search'), findsOne);
    expect(_button('Cancel'), findsNothing);
    expect(_textField, findsNothing);
  });

  testWidgets('tap expands into the focused field and cancel collapses it', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var cancelled = 0;
    await tester.pumpWidget(
      _app(
        PrismSearchField(
          minimized: true,
          controller: controller,
          focusNode: focus,
          onCancel: () => cancelled++,
        ),
      ),
    );
    final editor = tester.state(find.byType(EditableText));
    await tester.tap(_toolbarButton);
    await tester.pump();
    expect(focus.hasFocus, isTrue);
    await tester.pump(const Duration(milliseconds: 100));
    expect(_width(tester), inExclusiveRange(48, 360));
    expect(_editorOpacity(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_width(tester), 360);
    expect(_editorOpacity(tester), 1);
    expect(_button('Search'), findsNothing);
    expect(_button('Cancel'), findsOne);
    expect(_textField, findsOne);
    expect(tester.state(find.byType(EditableText)), same(editor));

    await tester.enterText(find.byType(EditableText), 'glass');
    await tester.tap(_toolbarButton);
    await tester.pumpAndSettle();
    expect(cancelled, 1);
    expect(focus.hasFocus, isFalse);
    expect(controller.text, isEmpty);
    expect(_width(tester), 48);
    expect(_button('Search'), findsOne);
    expect(tester.state(find.byType(EditableText)), same(editor));
  });

  testWidgets('stays open over a query until the query clears', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        PrismSearchField(
          minimized: true,
          controller: controller,
          focusNode: focus,
        ),
      ),
    );
    await tester.tap(_toolbarButton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'glass');
    focus.unfocus();
    await tester.pumpAndSettle();
    expect(_width(tester), 360);

    controller.clear();
    await tester.pumpAndSettle();
    expect(_width(tester), 48);
  });

  testWidgets('reduced motion expands on the next frame', (tester) async {
    await tester.pumpWidget(
      _app(const PrismSearchField(minimized: true), reduceMotion: true),
    );
    await tester.tap(_toolbarButton);
    await tester.pump();
    await tester.pump();
    expect(_width(tester), 360);
  });

  testWidgets('sits at the end of a tight slot in either direction', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _app(
          const SizedBox(width: 300, child: PrismSearchField(minimized: true)),
          direction: direction,
        ),
      );
      await tester.pumpAndSettle();
      final slot = tester.getRect(find.byKey(_slot));
      final button = tester.getRect(_toolbarButton);
      expect(button.size, const Size(48, 48));
      if (direction == TextDirection.ltr) {
        expect(button.right, slot.right);
      } else {
        expect(button.left, slot.left);
      }
    }
  });

  testWidgets('a disabled minimized search cannot expand', (tester) async {
    await tester.pumpWidget(
      _app(const PrismSearchField(minimized: true, enabled: false)),
    );
    await tester.tap(_toolbarButton, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_width(tester), 48);
  });

  testWidgets('toggling minimized keeps the editor mounted', (tester) async {
    await tester.pumpWidget(_app(const PrismSearchField()));
    await tester.pumpAndSettle();
    expect(_width(tester), 360);
    final editor = tester.state(find.byType(EditableText));
    await tester.pumpWidget(_app(const PrismSearchField(minimized: true)));
    await tester.pumpAndSettle();
    expect(_width(tester), 48);
    expect(tester.state(find.byType(EditableText)), same(editor));
  });

  testWidgets('a pinned search never minimizes', (tester) async {
    await tester.pumpWidget(
      _app(
        const PrismSearchField(
          minimized: true,
          style: PrismSearchStyle(
            cancelVisibility: PrismSearchCancelVisibility.always,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_width(tester), 360);
    expect(_button('Search'), findsNothing);
  });
}
