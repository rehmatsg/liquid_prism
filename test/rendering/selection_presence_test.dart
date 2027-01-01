import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface_content.dart';

import '../support/rendering.dart';

const _pill = SizedBox(width: 60, height: 40);
const _pillPoints = [Offset(64, 70), Offset(90, 80), Offset(150, 90)];

void main() {
  Future<List<int>> render(
    WidgetTester tester,
    GlobalKey imageKey,
    Widget child,
  ) async {
    await tester.pumpWidget(
      glassHarness(
        imageKey: imageKey,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2266CC), Color(0xFFEE8833)],
                ),
              ),
            ),
            Center(child: child),
          ],
        ),
      ),
    );
    return [
      for (final pixel in await pixelsAt(tester, imageKey, _pillPoints))
        ...pixel.take(3),
    ];
  }

  Widget pills({bool selected = true, Color? color}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 2; i++)
        Transform.translate(
          offset: const Offset(0, 2),
          child: PrismSelection(
            selected: selected,
            color: color,
            blur: 6,
            child: _pill,
          ),
        ),
    ],
  );

  testWidgets('a pill fades with the content of its surface and settles into '
      'the look it has at rest', (tester) async {
    final imageKey = GlobalKey();
    Future<List<int>> at(double presence, {bool selected = true}) => render(
      tester,
      imageKey,
      PrismSurfaceContent(
        frost: 0,
        child: PrismContentPresence(
          presence: presence,
          blur: 4,
          child: pills(selected: selected),
        ),
      ),
    );

    final none = await at(1, selected: false);
    final full = await at(1);
    expect(full, isNot(none));
    for (final presence in [.2, .7, .95]) {
      final faded = await at(presence);
      for (var i = 0; i < faded.length; i++) {
        expect(
          faded[i],
          closeTo(none[i] + (full[i] - none[i]) * presence, 2),
          reason: 'presence $presence, channel $i',
        );
      }
    }
    expect(await at(1), full);
    expect(await at(0), none);
  });

  testWidgets('a pill in a surface shows while PrismVisibility moves it in', (
    tester,
  ) async {
    final imageKey = GlobalKey();
    Future<List<int>> at(double presence, {required bool selected}) => render(
      tester,
      imageKey,
      PrismVisibility.driven(
        progress: AlwaysStoppedAnimation(presence),
        child: PrismSurface(
          shape: PrismShape.capsule,
          child: pills(selected: selected),
        ),
      ),
    );

    expect(await at(.7, selected: true), isNot(await at(.7, selected: false)));
  });

  testWidgets('pills that rest on a housing of their own stay above it', (
    tester,
  ) async {
    await tester.pumpWidget(
      glassHarness(
        imageKey: GlobalKey(),
        child: PrismSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismSegmentedControl<int>(
                style: const PrismSegmentedStyle(
                  variant: PrismSegmentedVariant.glass,
                ),
                selectedValue: 0,
                onValueChanged: (_) {},
                children: const {0: Text('A'), 1: Text('B')},
              ),
              PrismTabBar(
                selectedIndex: 0,
                onSelected: (_) {},
                tabs: const [
                  PrismTab(label: 'A', icon: SizedBox.shrink()),
                  PrismTab(label: 'B', icon: SizedBox.shrink()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final backdrops = tester.widgetList<PrismSelectionBackdrop>(
      find.byType(PrismSelectionBackdrop),
    );
    expect(backdrops, hasLength(2));
    expect(backdrops.any((backdrop) => backdrop.hoisted), isFalse);
  });
}
