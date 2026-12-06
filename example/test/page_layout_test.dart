import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

import 'support.dart';

const _duo = Size(951, 669);
const _rail = EdgeInsets.only(right: 84, bottom: 34);
const _hinge = Rect.fromLTWH(455.5, 0, 40, 669);
const _fold = DisplayFeature(
  bounds: _hinge,
  type: DisplayFeatureType.fold,
  state: DisplayFeatureState.postureHalfOpened,
);

void main() {
  group('PageLayout.resolve', () {
    test('a phone fills its safe area in either column', () {
      for (final column in PageColumn.values) {
        final layout = PageLayout.resolve(
          size: phone,
          insets: const EdgeInsets.only(top: 62, bottom: 34),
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
        size: _duo,
        insets: _rail,
        displayFeatures: const [_fold],
        column: PageColumn.readable,
      );
      expect(layout.bounds, const Rect.fromLTRB(0, 0, 867, 635));
      expect(layout.pane, const Rect.fromLTRB(0, 0, 455.5, 635));
      expect(layout.column, layout.pane);
      expect(layout.verticalHinge, _hinge);
      expect(layout.horizontalHinge, isNull);
    });

    test('an even split keeps to the reading edge', () {
      for (final (direction, left) in [
        (TextDirection.ltr, 0.0),
        (TextDirection.rtl, 495.5),
      ]) {
        final layout = PageLayout.resolve(
          size: _duo,
          insets: EdgeInsets.zero,
          displayFeatures: const [_fold],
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
    tester.view.displayFeatures = const [_fold];
    await pumpApp(tester, size: _duo, padding: _rail);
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
    await pumpApp(tester, size: _duo, padding: _rail);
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
