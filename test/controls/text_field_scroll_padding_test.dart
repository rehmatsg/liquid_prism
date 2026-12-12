import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/view.dart';

void main() {
  testWidgets(
    'a growing multiline PrismTextField keeps its caret above bottomBar '
    'and keyboard',
    (tester) async {
      phone(tester, keyboard: 328);
      const barKey = ValueKey<String>('bottom-bar');
      const notesKey = ValueKey<String>('notes');
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);

      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Compose'),
            scrollController: scroll,
            bottomBar: const SizedBox(
              key: barKey,
              height: 50,
              width: double.infinity,
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList.list(
                  children: [
                    for (var i = 1; i <= 5; i++) ...[
                      PrismTextField(placeholder: 'Field $i'),
                      const SizedBox(height: 16),
                    ],
                    PrismTextField(
                      key: notesKey,
                      controller: controller,
                      maxLines: 8,
                      placeholder: 'Notes',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(notesKey));
      await tester.pumpAndSettle();

      final editableFinder = find.descendant(
        of: find.byKey(notesKey),
        matching: find.byType(EditableText),
      );
      final editable = tester.state<EditableTextState>(editableFinder);
      final lines = <String>[];
      for (var i = 1; i <= 8; i++) {
        lines.add('Line $i of multiline notes');
        final text = lines.join('\n');
        editable.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
        await tester.pumpAndSettle();
      }

      final barTop = tester.getRect(find.byKey(barKey)).top;
      final localCaret = editable.renderEditable.getLocalRectForCaret(
        controller.selection.extent,
      );
      final caretBottom = editable.renderEditable
          .localToGlobal(localCaret.bottomRight)
          .dy;

      expect(scroll.offset, greaterThan(0));
      expect(caretBottom, lessThanOrEqualTo(barTop));
      expect(caretBottom, lessThanOrEqualTo(874 - 328));
    },
    variant: iOS,
  );

  testWidgets('text, form, and search fields expose scrollPadding and add '
      'the enclosing scaffold bottom inset reactively', (tester) async {
    const custom = EdgeInsets.fromLTRB(8, 12, 8, 32);

    await tester.pumpWidget(
      CupertinoApp(
        home: Column(
          children: [
            const PrismTextField(scrollPadding: custom),
            PrismTextFormField(scrollPadding: custom),
            const PrismSearchField(scrollPadding: custom),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final editable in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(editable.scrollPadding, custom);
    }

    const constSliver = SliverToBoxAdapter(
      child: Column(
        children: [
          PrismTextField(scrollPadding: custom),
          PrismSearchField(scrollPadding: custom),
        ],
      ),
    );

    Widget page() => const CupertinoApp(
      home: PrismScaffold(
        title: Text('Form'),
        bottomBar: SizedBox(height: 50, width: double.infinity),
        slivers: [constSliver],
      ),
    );

    phone(tester);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    final restBottom = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .first
        .scrollPadding
        .bottom;
    expect(restBottom, closeTo(custom.bottom + 28 + 50, .01));

    phone(tester, keyboard: 300);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    for (final editable in tester.widgetList<EditableText>(
      find.byType(EditableText),
    )) {
      expect(
        editable.scrollPadding.bottom,
        closeTo(custom.bottom + 300 + 10 + 50, .01),
      );
    }
  }, variant: iOS);
}
