import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart';

import '../support/view.dart';

void main() {
  final rows = [
    for (var i = 0; i < 30; i++) SizedBox(key: ValueKey(i), height: 100),
  ];
  final pages = {
    'body': PrismScaffold(
      title: const Text('Form'),
      body: ListView(children: rows),
    ),
    'slivers': PrismScaffold(
      title: const Text('Form'),
      slivers: [SliverList.list(children: rows)],
    ),
  };

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('reveals a $name row between the top bars and the keyboard, '
        'and stays put once there', (tester) async {
      phone(tester, keyboard: 300);
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      final padding = MediaQuery.paddingOf(
        tester.element(find.byType(Scrollable)),
      );
      expect(padding.top, greaterThan(0));
      expect(padding.bottom, greaterThanOrEqualTo(300));
      final row = find.byKey(const ValueKey(7));

      final revealed = PrismScaffold.ensureVisible(
        tester.element(row),
        duration: const Duration(milliseconds: 200),
      );
      await tester.pumpAndSettle();
      await revealed;
      expect(tester.getRect(row).top, moreOrLessEquals(padding.top));

      await PrismScaffold.ensureVisible(tester.element(row), alignment: 1);
      await tester.pump();
      expect(
        tester.getRect(row).bottom,
        moreOrLessEquals(tester.view.physicalSize.height - padding.bottom),
      );

      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      final pixels = position.pixels;
      var done = false;
      unawaited(
        PrismScaffold.ensureVisible(
          tester.element(row),
          alignment: 1,
          duration: const Duration(milliseconds: 200),
        ).then((_) => done = true),
      );
      await tester.pump();
      expect(done, isTrue);
      expect(position.pixels, pixels);
    });
  }

  testWidgets('reveals below the compact bar once a large title collapses', (
    tester,
  ) async {
    phone(tester);
    await tester.pumpWidget(MaterialApp(home: pages['body']));
    await tester.pumpAndSettle();
    final compactTop = MediaQuery.paddingOf(
      tester.element(find.byType(Scrollable)),
    ).top;

    await tester.pumpWidget(
      MaterialApp(
        home: PrismScaffold(
          title: const Text('Form'),
          largeTitle: const Text('Form'),
          body: ListView(children: rows),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(
      MediaQuery.paddingOf(scrollable.context).top,
      greaterThan(compactTop),
    );
    scrollable.position.jumpTo(800);
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey(12));
    await PrismScaffold.ensureVisible(tester.element(row));
    await tester.pumpAndSettle();
    expect(tester.getRect(row).top, moreOrLessEquals(compactTop));
  });
}
