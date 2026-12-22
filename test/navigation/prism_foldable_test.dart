import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/testing.dart';

const _kVerticalFold = Rect.fromLTWH(456, 0, 40, 700);
const _kHorizontalFold = Rect.fromLTWH(0, 320, 700, 32);

void main() {
  tearDown(PrismTesting.reset);

  group('PrismFoldInfo & PrismFoldBuilder & PrismHingeAngleBuilder', () {
    testWidgets('reads iOS folds, posture, and hinge angle live', (
      tester,
    ) async {
      PrismFoldInfo? latestInfo;
      double? latestAngle;

      await tester.pumpWidget(
        CupertinoApp(
          builder: (context, child) => PrismSystemChrome(child: child!),
          home: Column(
            children: [
              PrismFoldBuilder(
                builder: (context, info, _) {
                  latestInfo = info;
                  return const SizedBox.shrink();
                },
              ),
              PrismHingeAngleBuilder(
                builder: (context, angle, _) {
                  latestAngle = angle;
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      );

      expect(latestInfo, const PrismFoldInfo());
      expect(latestAngle, isNull);

      PrismTesting.setSystemChrome(
        const PrismSystemChromeData(
          hasHinge: true,
          posture: PrismFoldPosture.partiallyOpen,
          divisions: [PrismReservedRegion(frame: _kVerticalFold)],
        ),
        hingeAngle: 115,
      );
      await tester.pump();

      expect(latestInfo?.hasHinge, isTrue);
      expect(latestInfo?.posture, PrismFoldPosture.partiallyOpen);
      expect(latestInfo?.folds, [_kVerticalFold]);
      expect(latestInfo?.primaryFold, _kVerticalFold);
      expect(latestInfo?.foldAxis, Axis.vertical);
      expect(latestInfo?.isBookMode, isTrue);
      expect(latestInfo?.isTabletop, isFalse);
      expect(latestAngle, 115);

      PrismTesting.setSystemChrome(
        const PrismSystemChromeData(
          hasHinge: true,
          posture: PrismFoldPosture.closed,
        ),
        hingeAngle: 0,
      );
      await tester.pump();
      expect(latestInfo?.isFolded, isTrue);
      expect(latestInfo?.isHalfOpened, isFalse);
      expect(latestInfo?.folds, isEmpty);
      expect(latestAngle, 0);
    });

    testWidgets('PrismFoldBuilder reacts without PrismSystemChrome mounted', (
      tester,
    ) async {
      PrismFoldInfo? latest;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: PrismFoldBuilder(
            builder: (context, info, _) {
              latest = info;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(latest?.hasHinge, isFalse);

      PrismTesting.setSystemChrome(
        const PrismSystemChromeData(
          hasHinge: true,
          posture: PrismFoldPosture.partiallyOpen,
          divisions: [PrismReservedRegion(frame: _kVerticalFold)],
        ),
      );
      await tester.pump();
      expect(latest?.isBookMode, isTrue);
      expect(latest?.folds, [_kVerticalFold]);
    });

    testWidgets(
      'distinguishes flat hinges from half-opened folds and prioritizes '
      'partiallyOpen posture',
      (tester) async {
        PrismFoldInfo? latest;

        Future<void> pump(List<DisplayFeature> features) => tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(700, 700),
              displayFeatures: features,
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: PrismFoldBuilder(
                builder: (context, info, _) {
                  latest = info;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        await pump(const [
          DisplayFeature(
            bounds: _kVerticalFold,
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ]);
        expect(latest?.hasHinge, isTrue);
        expect(latest?.posture, PrismFoldPosture.fullyOpen);
        expect(latest?.folds, [_kVerticalFold]);
        expect(latest?.isHalfOpened, isFalse);
        expect(latest?.isBookMode, isFalse);

        await pump(const [
          DisplayFeature(
            bounds: _kVerticalFold,
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.unknown,
          ),
        ]);
        expect(latest?.folds, isEmpty);
        expect(latest?.isHalfOpened, isFalse);

        await pump(const [
          DisplayFeature(
            bounds: _kVerticalFold,
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureFlat,
          ),
          DisplayFeature(
            bounds: _kHorizontalFold,
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
          DisplayFeature(
            bounds: Rect.fromLTWH(0, 0, 80, 30),
            type: DisplayFeatureType.cutout,
            state: DisplayFeatureState.unknown,
          ),
        ]);
        expect(latest?.posture, PrismFoldPosture.partiallyOpen);
        expect(latest?.folds, [_kHorizontalFold]);
        expect(latest?.isTabletop, isTrue);
      },
    );

    test('value equality, copyWith, hashCode, and fold queries', () {
      const a = PrismFoldInfo(
        hasHinge: true,
        posture: PrismFoldPosture.partiallyOpen,
        folds: [_kVerticalFold],
      );
      final b = a.copyWith();
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.copyWith(posture: PrismFoldPosture.closed).isFolded, isTrue);

      const zeroWidthVertical = Rect.fromLTWH(400, 0, 0, 700);
      expect(
        PrismFoldInfo.verticalFoldsAcross(const [
          zeroWidthVertical,
          _kHorizontalFold,
        ], const Rect.fromLTWH(350, 100, 100, 48)),
        [zeroWidthVertical],
      );
      expect(
        PrismFoldInfo.horizontalFoldsAcross(const [
          _kVerticalFold,
          _kHorizontalFold,
        ], const Rect.fromLTWH(100, 300, 100, 60)),
        [_kHorizontalFold],
      );
    });
  });

  group('PrismTwoPane', () {
    testWidgets(
      'splits across a vertical fold in LTR and RTL, strips inner padding, '
      'viewPadding, and displayFeatures, and renders hingeChild',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(952, 700);
        addTearDown(tester.view.reset);

        Future<void> pump(TextDirection dir) => tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(952, 700),
              padding: EdgeInsets.only(left: 16, right: 24),
              viewPadding: EdgeInsets.only(left: 16, right: 84),
              displayFeatures: [
                DisplayFeature(
                  bounds: _kVerticalFold,
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: dir,
              child: const PrismTwoPane(
                panePriority: PrismTwoPanePriority.start,
                hingeChild: ColoredBox(
                  key: ValueKey('hinge'),
                  color: Color(0xFF000000),
                ),
                startPane: SizedBox.expand(key: ValueKey('start')),
                endPane: SizedBox.expand(key: ValueKey('end')),
              ),
            ),
          ),
        );

        await pump(TextDirection.ltr);
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(0, 0, 456, 700),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('hinge'))),
          const Rect.fromLTWH(456, 0, 40, 700),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(496, 0, 456, 700),
        );
        final startCtx = tester.element(find.byKey(const ValueKey('start')));
        final endCtx = tester.element(find.byKey(const ValueKey('end')));
        expect(MediaQuery.paddingOf(startCtx), const EdgeInsets.only(left: 16));
        expect(
          MediaQuery.viewPaddingOf(startCtx),
          const EdgeInsets.only(left: 16),
        );
        expect(MediaQuery.displayFeaturesOf(startCtx), isEmpty);
        expect(MediaQuery.paddingOf(endCtx), const EdgeInsets.only(right: 24));
        expect(
          MediaQuery.viewPaddingOf(endCtx),
          const EdgeInsets.only(right: 84),
        );
        expect(MediaQuery.displayFeaturesOf(endCtx), isEmpty);

        await pump(TextDirection.rtl);
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(496, 0, 456, 700),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(0, 0, 456, 700),
        );
        final rtlStartCtx = tester.element(find.byKey(const ValueKey('start')));
        final rtlEndCtx = tester.element(find.byKey(const ValueKey('end')));
        expect(
          MediaQuery.paddingOf(rtlStartCtx),
          const EdgeInsets.only(right: 24),
        );
        expect(
          MediaQuery.paddingOf(rtlEndCtx),
          const EdgeInsets.only(left: 16),
        );
      },
    );

    testWidgets(
      'splits across a horizontal tabletop fold, strips keyboard viewInsets '
      'from top pane, and supports VerticalDirection.up',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(700, 700);
        addTearDown(tester.view.reset);

        Future<void> pump(VerticalDirection verticalDirection) =>
            tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(700, 700),
                  viewInsets: EdgeInsets.only(bottom: 240),
                  displayFeatures: [
                    DisplayFeature(
                      bounds: _kHorizontalFold,
                      type: DisplayFeatureType.fold,
                      state: DisplayFeatureState.postureHalfOpened,
                    ),
                  ],
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: PrismTwoPane(
                    verticalDirection: verticalDirection,
                    startPane: const SizedBox.expand(key: ValueKey('start')),
                    endPane: const SizedBox.expand(key: ValueKey('end')),
                  ),
                ),
              ),
            );

        await pump(VerticalDirection.down);
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(0, 0, 700, 320),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(0, 352, 700, 348),
        );
        expect(
          MediaQuery.viewInsetsOf(
            tester.element(find.byKey(const ValueKey('start'))),
          ),
          EdgeInsets.zero,
        );
        expect(
          MediaQuery.viewInsetsOf(
            tester.element(find.byKey(const ValueKey('end'))),
          ),
          const EdgeInsets.only(bottom: 240),
        );

        await pump(VerticalDirection.up);
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(0, 0, 700, 320),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(0, 352, 700, 348),
        );
      },
    );

    testWidgets(
      'accounts for non-zero screen offset when nested below header',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(700, 700);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(
              size: Size(700, 700),
              displayFeatures: [
                DisplayFeature(
                  bounds: _kHorizontalFold,
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  SizedBox(height: 100),
                  Expanded(
                    child: PrismTwoPane(
                      startPane: SizedBox.expand(key: ValueKey('top')),
                      endPane: SizedBox.expand(key: ValueKey('bottom')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.getRect(find.byKey(const ValueKey('top'))),
          const Rect.fromLTWH(0, 100, 700, 220),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('bottom'))),
          const Rect.fromLTWH(0, 352, 700, 348),
        );
      },
    );

    testWidgets(
      'respects panePriority, paneProportion (including 0 and 1), direction, '
      'and allowedBounds when unfolded',
      (tester) async {
        Future<void> pump({
          PrismTwoPanePriority priority = PrismTwoPanePriority.both,
          double proportion = 0.35,
          Axis direction = Axis.horizontal,
          PrismTwoPaneAllowedBounds allowed = PrismTwoPaneAllowedBounds.any,
          List<DisplayFeature> features = const [],
        }) => tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              displayFeatures: features,
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: PrismTwoPane(
                panePriority: priority,
                paneProportion: proportion,
                direction: direction,
                allowedBounds: allowed,
                startPane: const SizedBox.expand(key: ValueKey('start')),
                endPane: const SizedBox.expand(key: ValueKey('end')),
              ),
            ),
          ),
        );

        await pump();
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(0, 0, 280, 600),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(280, 0, 520, 600),
        );

        await pump(proportion: 0);
        expect(find.byKey(const ValueKey('start')), findsNothing);
        expect(
          MediaQuery.paddingOf(
            tester.element(find.byKey(const ValueKey('end'))),
          ),
          const EdgeInsets.symmetric(horizontal: 20),
        );

        await pump(proportion: 1);
        expect(find.byKey(const ValueKey('end')), findsNothing);
        expect(
          MediaQuery.paddingOf(
            tester.element(find.byKey(const ValueKey('start'))),
          ),
          const EdgeInsets.symmetric(horizontal: 20),
        );

        await pump(direction: Axis.vertical, proportion: 0.25);
        expect(
          tester.getRect(find.byKey(const ValueKey('start'))),
          const Rect.fromLTWH(0, 0, 800, 150),
        );
        expect(
          tester.getRect(find.byKey(const ValueKey('end'))),
          const Rect.fromLTWH(0, 150, 800, 450),
        );

        await pump(priority: PrismTwoPanePriority.start);
        expect(find.byKey(const ValueKey('start')), findsOneWidget);
        expect(find.byKey(const ValueKey('end')), findsNothing);

        await pump(priority: PrismTwoPanePriority.end);
        expect(find.byKey(const ValueKey('start')), findsNothing);
        expect(find.byKey(const ValueKey('end')), findsOneWidget);

        await pump(
          priority: PrismTwoPanePriority.start,
          allowed: PrismTwoPaneAllowedBounds.horizontal,
          features: const [
            DisplayFeature(
              bounds: Rect.fromLTWH(380, 0, 40, 600),
              type: DisplayFeatureType.hinge,
              state: DisplayFeatureState.postureHalfOpened,
            ),
          ],
        );
        expect(find.byKey(const ValueKey('start')), findsOneWidget);
        expect(find.byKey(const ValueKey('end')), findsNothing);
      },
    );

    for (final (name, fold, size, start, end) in const [
      (
        'shorter than a vertical fold is wide',
        Rect.fromLTWH(380, 0, 40, 600),
        Size(800, 30),
        Rect.fromLTWH(0, 0, 380, 30),
        Rect.fromLTWH(420, 0, 380, 30),
      ),
      (
        'narrower than a horizontal fold is tall',
        Rect.fromLTWH(0, 280, 800, 40),
        Size(30, 600),
        Rect.fromLTWH(0, 0, 30, 280),
        Rect.fromLTWH(0, 320, 30, 280),
      ),
    ]) {
      testWidgets('keeps both panes when it is $name', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(800, 600);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(800, 600),
              displayFeatures: [
                DisplayFeature(
                  bounds: fold,
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox.fromSize(
                  size: size,
                  child: const PrismTwoPane(
                    startPane: SizedBox.expand(key: ValueKey('start')),
                    endPane: SizedBox.expand(key: ValueKey('end')),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.getRect(find.byKey(const ValueKey('start'))), start);
        expect(tester.getRect(find.byKey(const ValueKey('end'))), end);
      });
    }
  });

  group('PrismClearOfFold', () {
    testWidgets(
      'shifts a crossing control off the crease with margin and aligns '
      'hit-testing',
      (tester) async {
        PrismTesting.setSystemChrome(
          const PrismSystemChromeData(
            hasHinge: true,
            posture: PrismFoldPosture.partiallyOpen,
            divisions: [
              PrismReservedRegion(frame: Rect.fromLTWH(380, 0, 40, 600)),
            ],
          ),
        );
        var taps = 0;

        await tester.pumpWidget(
          CupertinoApp(
            builder: (context, child) => PrismSystemChrome(child: child!),
            home: Center(
              child: PrismClearOfFold(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                  child: const SizedBox(
                    key: ValueKey('pill'),
                    width: 100,
                    height: 44,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final pillRect = tester.getRect(find.byKey(const ValueKey('pill')));
        expect(pillRect.left, closeTo(432, 0.01));

        await tester.tapAt(const Offset(400, 300));
        expect(taps, 0);

        await tester.tapAt(pillRect.center);
        expect(taps, 1);
      },
    );

    testWidgets(
      'clears the fold correctly under negative Transform.scale and zero scale',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              displayFeatures: [
                DisplayFeature(
                  bounds: Rect.fromLTWH(380, 0, 40, 600),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: Transform.scale(
                  scaleX: -1,
                  child: const PrismClearOfFold(
                    margin: 0,
                    child: SizedBox(
                      key: ValueKey('flipped'),
                      width: 100,
                      height: 44,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final flippedRect = tester.getRect(
          find.byKey(const ValueKey('flipped')),
        );
        expect(flippedRect.left, closeTo(420, 0.01));

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(800, 600),
              displayFeatures: [
                DisplayFeature(
                  bounds: Rect.fromLTWH(380, 0, 40, 600),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: Transform.scale(
                  scaleX: 0,
                  child: const PrismClearOfFold(
                    child: SizedBox(width: 100, height: 44),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'picks the side that stays within viewport bounds on an asymmetric fold',
      (tester) async {
        await tester.pumpWidget(
          const MediaQuery(
            data: MediaQueryData(
              size: Size(500, 600),
              displayFeatures: [
                DisplayFeature(
                  bounds: Rect.fromLTWH(420, 0, 20, 600),
                  type: DisplayFeatureType.hinge,
                  state: DisplayFeatureState.postureHalfOpened,
                ),
              ],
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.only(left: 390, top: 100),
                  child: PrismClearOfFold(
                    child: SizedBox(
                      key: ValueKey('pill'),
                      width: 100,
                      height: 44,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        final rect = tester.getRect(find.byKey(const ValueKey('pill')));
        expect(rect.right, closeTo(408, 0.01));
        expect(rect.left, greaterThanOrEqualTo(0));
      },
    );

    testWidgets(
      'PrismSystemChromeScope isolates preview from host folds without a '
      'manual MediaQuery wrapper',
      (tester) async {
        PrismTesting.setSystemChrome(
          const PrismSystemChromeData(
            hasHinge: true,
            posture: PrismFoldPosture.partiallyOpen,
            divisions: [
              PrismReservedRegion(frame: Rect.fromLTWH(380, 0, 40, 600)),
            ],
          ),
        );
        await tester.pumpWidget(
          CupertinoApp(
            builder: (context, child) => PrismSystemChrome(child: child!),
            home: const PrismSystemChromeScope(
              child: Center(
                child: PrismClearOfFold(
                  child: SizedBox(
                    key: ValueKey('pill'),
                    width: 100,
                    height: 44,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          tester.getRect(find.byKey(const ValueKey('pill'))).left,
          closeTo(350, 0.01),
        );
      },
    );
  });
}
