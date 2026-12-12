import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/navigation.dart';
import '../support/view.dart';

PrismToolbarItem _item(
  String label, {
  VoidCallback? onPressed,
  bool keyed = true,
}) => PrismToolbarItem(
  key: keyed ? ValueKey(label) : null,
  icon: Icon(CupertinoIcons.star, key: ValueKey('icon-$label')),
  label: label,
  onPressed: onPressed ?? () {},
);

void main() {
  testWidgets('regrouping keeps one copy per action and animates on the rail', (
    tester,
  ) async {
    const labels = ['Mail', 'Filter', 'Search'];
    final glass = find.byType(RawPrismSurface);
    for (final axis in Axis.values) {
      for (final keyed in [true, false]) {
        await tester.pumpWidget(const SizedBox.shrink());
        final taps = <String, int>{};
        Widget toolbar(int partition, {bool reduceMotion = false}) {
          final items = [
            for (final label in labels)
              _item(
                label,
                keyed: keyed,
                onPressed: () =>
                    taps.update(label, (count) => count + 1, ifAbsent: () => 1),
              ),
          ];
          return CupertinoApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
            home: Align(
              alignment: Alignment.topLeft,
              child: PrismToolbar(
                axis: axis,
                content: [
                  if (partition == 0)
                    ...items
                  else ...[
                    PrismToolbarGroup(items: items.sublist(0, partition)),
                    PrismToolbarGroup(items: items.sublist(partition)),
                  ],
                ],
              ),
            ),
          );
        }

        Finder icon(String label) => find.byKey(ValueKey('icon-$label'));
        double presence(String label) =>
            PrismPresence.of(tester.element(icon(label)));
        double firstExtent() => switch (axis) {
          Axis.horizontal => tester.getSize(glass.first).width,
          Axis.vertical => tester.getSize(glass.first).height,
        };

        await tester.pumpWidget(toolbar(0));
        await tester.pumpAndSettle();
        final fullExtent = firstExtent();

        await tester.pumpWidget(toolbar(1));
        await tester.pump(const Duration(milliseconds: 80));
        expect(glass, findsNWidgets(2));
        final loneExtent = firstExtent();
        expect(loneExtent, lessThan(fullExtent));
        expect(presence('Mail'), 1);
        expect(
          presence('Filter'),
          axis == Axis.vertical ? inExclusiveRange(0, 1) : 1,
        );
        final targetSize = tester.getSize(glass.last).shortestSide;
        expect(
          tester.getRect(glass.last).size.shortestSide,
          axis == Axis.vertical ? inExclusiveRange(0, targetSize) : targetSize,
        );
        for (final label in labels) {
          expect(icon(label), findsOneWidget);
        }
        await tester.pumpAndSettle();

        await tester.pumpWidget(toolbar(2));
        await tester.pump(const Duration(milliseconds: 80));
        for (final label in labels) {
          expect(icon(label), findsOneWidget);
        }
        await tester.pumpAndSettle();

        final splitExtent = firstExtent();
        await tester.pumpWidget(toolbar(0));
        await tester.pump(const Duration(milliseconds: 80));
        expect(glass, findsOneWidget);
        expect(
          firstExtent(),
          axis == Axis.vertical
              ? inExclusiveRange(splitExtent, fullExtent)
              : fullExtent,
        );
        for (final label in labels) {
          expect(icon(label), findsOneWidget);
        }
        await tester.tapAt(tester.getCenter(icon('Mail')));
        expect(taps['Mail'], 1);
        await tester.pumpAndSettle();
        expect(firstExtent(), fullExtent);
        for (final label in labels) {
          await tester.tapAt(tester.getCenter(icon(label)));
        }
        expect(taps, {'Mail': 2, 'Filter': 1, 'Search': 1});

        await tester.pumpWidget(toolbar(1, reduceMotion: true));
        expect(presence('Filter'), 1);
        expect(firstExtent(), loneExtent);
        await tester.pumpWidget(toolbar(0, reduceMotion: true));
        expect(firstExtent(), fullExtent);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets(
    'a later capsule emerges from its neighbor and rejoins on removal',
    (tester) async {
      Widget toolbar(bool show) => CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: PrismToolbar(
            content: [
              if (show) PrismToolbarGroup(items: [_item('New')]),
              PrismToolbarGroup(items: [_item('Existing')]),
            ],
          ),
        ),
      );
      final resting = find.byKey(const ValueKey('icon-Existing'));
      final added = find.byKey(const ValueKey('icon-New'));
      double spacing() =>
          (tester.getCenter(added).dx - tester.getCenter(resting).dx).abs();

      await tester.pumpWidget(toolbar(false));
      await tester.pumpWidget(toolbar(true));
      await tester.pump(const Duration(milliseconds: 35));
      await tester.pump(const Duration(milliseconds: 15));
      expect(added, findsOneWidget);
      final enteringGap = spacing();
      final capsules = find.byType(RawPrismSurface);
      await tester.pump(const Duration(milliseconds: 150));
      final swollen = tester.getRect(capsules.last);
      final springGap = spacing();
      await tester.pumpAndSettle();
      final finalGap = spacing();
      expect(enteringGap, lessThan(finalGap / 2));
      expect(springGap, greaterThan(finalGap));
      expect(swollen.width, greaterThan(tester.getRect(capsules.last).width));

      await tester.pumpWidget(toolbar(false));
      await tester.pump(const Duration(milliseconds: 35));
      await tester.pump(const Duration(milliseconds: 40));
      expect(added, findsOneWidget);
      expect(spacing(), lessThan(finalGap));
      await tester.pumpAndSettle();
      expect(added, findsNothing);
      expect(resting, findsOneWidget);
    },
  );

  testWidgets(
    'explicit materialization keeps a new group beside its neighbor',
    (tester) async {
      Widget toolbar(bool show) => CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: PrismToolbar(
            style: const PrismToolbarStyle(
              groupSpacing: 0,
              itemTransition: PrismTransition.materialize,
            ),
            content: [
              PrismToolbarGroup(items: [_item('Existing')]),
              if (show) PrismToolbarGroup(items: [_item('New')]),
            ],
          ),
        ),
      );
      final glass = find.byType(RawPrismSurface);
      final icon = find.byKey(const ValueKey('icon-New'));
      await tester.pumpWidget(toolbar(false));
      await tester.pumpWidget(toolbar(true));
      await tester.pump(const Duration(milliseconds: 35));
      final entering = tester.getRect(icon);
      expect(PrismPresence.of(tester.element(icon)), inExclusiveRange(0, 1));
      expect(
        tester.getRect(glass.first).right,
        tester.getRect(glass.last).left,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(icon), entering);
      await tester.pumpWidget(toolbar(false));
      await tester.pump(const Duration(milliseconds: 35));
      expect(tester.getRect(icon), entering);
      expect(
        tester.getRect(glass.first).right,
        tester.getRect(glass.last).left,
      );
      await tester.pumpAndSettle();
      expect(icon, findsNothing);
    },
  );

  testWidgets('a capsule growing in keeps the bar row in place', (
    tester,
  ) async {
    phone(tester);
    Widget page(bool mail) => CupertinoApp(
      home: PrismScaffold(
        title: const Text('Applications'),
        toolbar: [
          PrismToolbarGroup(items: [if (mail) _item('Mail')]),
          PrismToolbarGroup(items: [_item('Filter'), _item('Search')]),
        ],
        slivers: rows(),
      ),
    );
    await tester.pumpWidget(page(false));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(true));

    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      final toolbar = tester.getRect(find.byType(PrismToolbar));
      expect(toolbar.top, 62);
      expect(toolbar.height, 44);
      if (i == 0) {
        expect(
          PrismPresence.of(
            tester.element(find.byKey(const ValueKey('icon-Mail'))),
          ),
          inExclusiveRange(0, 1),
        );
      }
    }
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(PrismToolbar)).height, 44);
    expect(
      PrismPresence.of(tester.element(find.byKey(const ValueKey('icon-Mail')))),
      1,
    );
  });

  testWidgets('a vertical toolbar keeps its width as a group grows in', (
    tester,
  ) async {
    Widget toolbar(bool mail) => CupertinoApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: PrismToolbar(
          axis: Axis.vertical,
          content: [
            PrismToolbarGroup(items: [if (mail) _item('Mail')]),
            PrismToolbarGroup(items: [_item('Filter')]),
          ],
        ),
      ),
    );
    await tester.pumpWidget(toolbar(false));
    await tester.pumpAndSettle();
    final width = tester.getSize(find.byType(PrismToolbar)).width;
    await tester.pumpWidget(toolbar(true));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getSize(find.byType(PrismToolbar)).width, width);
    }
  });

  testWidgets('an item entering a centred toolbar moves without jumping', (
    tester,
  ) async {
    Widget toolbar({required bool extra}) => CupertinoApp(
      home: Center(
        child: PrismToolbar(
          content: [
            PrismToolbarGroup(items: [if (extra) _item('Star')]),
            PrismToolbarGroup(
              items: [
                _item('Add'),
                _item('Share'),
                if (extra) _item('Compose'),
                _item('More'),
              ],
            ),
          ],
        ),
      ),
    );
    final compose = find.byKey(const ValueKey('icon-Compose'));
    for (final extra in [true, false, true]) {
      await tester.pumpWidget(toolbar(extra: extra));
      await tester.pump(const Duration(milliseconds: 8));
      await tester.pump(const Duration(milliseconds: 8));
      var last = tester.getCenter(compose).dx;
      for (
        var frame = 0;
        frame < 40 && compose.evaluate().isNotEmpty;
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 8));
        if (compose.evaluate().isEmpty) break;
        final x = tester.getCenter(compose).dx;
        expect((x - last).abs(), lessThan(8), reason: 'frame $frame');
        last = x;
      }
      await tester.pumpAndSettle();
    }
  });
}
