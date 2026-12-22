import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/features/components/pages/title_search_page.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

import 'support.dart';

void main() {
  for (final (name, size, padding) in [
    ('phone', phone, const EdgeInsets.only(top: 62, bottom: 34)),
    (
      'shut Duo',
      const Size(466, 678),
      const EdgeInsets.only(right: 84, bottom: 34),
    ),
  ]) {
    testWidgets('$name: search in the title suggests, then lists results', (
      tester,
    ) async {
      await pumpApp(tester, size: size, padding: padding);
      Navigator.of(tester.element(find.byKey(Shell.tabBarKey)))
          .push<void>(PrismPageRoute(builder: (_) => const TitleSearchPage()))
          .ignore();
      await settle(tester);
      final field = find.byKey(const ValueKey('title-search-field'));
      expect(
        tester.getRect(field).right,
        greaterThan(size.width - padding.right - 40),
        reason: 'the field takes the whole title',
      );
      final editor = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      await tester.tap(editor);
      await tester.enterText(editor, 'slider');
      await settle(tester);
      await tester.tap(find.text('Sliders').last);
      await settle(tester);
      expect(find.text('Results for “Sliders”'), findsOneWidget);
      expect(find.widgetWithText(LinkRow, 'Sliders'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
