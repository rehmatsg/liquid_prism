import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

import 'support.dart';

void main() {
  group('PageLayout.resolve', () {
    test('a phone fills its safe area in either column', () {
      for (final column in PageColumn.values) {
        final layout = PageLayout.resolve(
          size: phone,
          insets: phonePadding,
          column: column,
        );
        expect(layout.pane, const Rect.fromLTRB(0, 62, 402, 840));
        expect(layout.column, layout.pane);
      }
    });

    test('a wide window fills, or centres a readable column', () {
      const size = Size(1180, 820);
      const insets = EdgeInsets.only(top: 24, bottom: 20);
      final fill = PageLayout.resolve(size: size, insets: insets);
      expect(fill.column, const Rect.fromLTRB(0, 24, 1180, 800));
      final readable = PageLayout.resolve(
        size: size,
        insets: insets,
        column: PageColumn.readable,
      );
      expect(readable.column, const Rect.fromLTRB(250, 24, 930, 800));
      expect(
        readable.columnMargins,
        const EdgeInsets.symmetric(horizontal: 250),
      );
    });

    test('a split window keeps to the wider side of the hinge', () {
      final layout = PageLayout.resolve(
        size: duo,
        insets: duoPadding,
        displayFeatures: [halfOpen(duoHinge)],
        column: PageColumn.readable,
      );
      expect(layout.bounds, const Rect.fromLTRB(0, 0, 867, 635));
      expect(layout.pane, const Rect.fromLTRB(0, 0, 455.5, 635));
      expect(layout.column, layout.pane);
      expect(layout.verticalHinge, duoHinge);
      expect(layout.horizontalHinge, isNull);
    });

    test('an even split keeps to the reading edge', () {
      for (final (direction, left) in [
        (TextDirection.ltr, 0.0),
        (TextDirection.rtl, 495.5),
      ]) {
        final layout = PageLayout.resolve(
          size: duo,
          insets: EdgeInsets.zero,
          displayFeatures: [halfOpen(duoHinge)],
          textDirection: direction,
        );
        expect(layout.pane.left, left);
        expect(layout.pane.width, 455.5);
      }
    });
  });

  testWidgets('a component page keeps its column off the hinge', (
    tester,
  ) async {
    tester.view.displayFeatures = [halfOpen(duoHinge)];
    await pumpApp(tester, size: duo, padding: duoPadding);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-buttons')));
    final preview = tester.getRect(find.byKey(DemoPage.previewKey));
    expect(preview.left, Space.page);
    expect(preview.right, 455.5 - Space.page);
    final section = tester.getRect(find.byType(PrismFormSection).first);
    expect(section.left, 0);
    expect(section.right, 455.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('page content sees none of the side padding the column used', (
    tester,
  ) async {
    await pumpApp(tester, size: duo, padding: duoPadding);
    await openTab(tester, 'Components');
    await tapVisible(
      tester,
      find.byKey(const ValueKey('catalogue-scroll-edges')),
    );
    final fade = find.byKey(const ValueKey('scroll-fade'));
    while (fade.evaluate().isEmpty) {
      await tester.dragFrom(const Offset(200, 600), const Offset(0, -300));
      await settle(tester);
    }
    expect(MediaQuery.paddingOf(tester.element(fade)), EdgeInsets.zero);
    expect(tester.takeException(), isNull);
  });
}
