import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

import '../support/rendering.dart';

final Finder backdrop = find.byWidgetPredicate(
  (widget) => widget is BackdropFilter || widget is PrismSurfaceRenderWidget,
);

void main() {
  Future<void> pumpLens(
    WidgetTester tester, {
    required double lift,
    PrismLensStyle? style,
    double rim = 0,
  }) => tester.pumpWidget(
    glassHarness(
      imageKey: GlobalKey(),
      child: SizedBox(
        width: 37,
        height: 24,
        child: ControlLens(
          lift: lift,
          role: PrismRole.controlThumb,
          restingColor: const Color(0xFFFFFFFF),
          style: style,
          rim: rim,
        ),
      ),
    ),
  );

  testWidgets('a resting thumb paints its fill without a backdrop pass', (
    tester,
  ) async {
    await pumpLens(tester, lift: 0);
    expect(backdrop, findsNothing);
    final fill = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(ControlLens),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(fill.color, const Color(0xFFFFFFFF));

    await pumpLens(tester, lift: .01);
    expect(backdrop, findsOneWidget);
  });

  testWidgets('custom optics, frost and the tab glint keep the glass at rest', (
    tester,
  ) async {
    await pumpLens(tester, lift: 0, style: const PrismLensStyle(blur: 2));
    expect(backdrop, findsOneWidget);
    await pumpLens(
      tester,
      lift: 0,
      style: const PrismLensStyle(optics: PrismOptics.clear),
    );
    expect(backdrop, findsOneWidget);
    await pumpLens(tester, lift: 0, rim: 1);
    expect(backdrop, findsOneWidget);
  });

  testWidgets('a switch adds its lens only while held', (tester) async {
    await tester.pumpWidget(
      glassHarness(
        imageKey: GlobalKey(),
        child: Center(child: PrismSwitch(value: false, onChanged: (_) {})),
      ),
    );
    final lens = find.descendant(
      of: find.byType(PrismSwitch),
      matching: backdrop,
    );
    expect(lens, findsNothing);
    final pointer = await tester.startGesture(
      tester.getCenter(find.byType(ControlThumb)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(lens, findsOneWidget);
    await pointer.cancel();
    await tester.pumpAndSettle();
    expect(lens, findsNothing);
  });

  testWidgets(
    'held selection lens paints an unclipped inset ring scaled by shortestSide',
    (tester) async {
      Future<CustomPainter> painterFor({
        required Size size,
        PrismLensStyle? style,
      }) async {
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: Center(
              child: SizedBox.fromSize(
                size: size,
                child: ControlLens(
                  lift: 1,
                  role: PrismRole.tabLens,
                  rim: 1,
                  style: style,
                ),
              ),
            ),
          ),
        );
        final paint = tester.widget<CustomPaint>(
          find.descendant(
            of: find.byType(ControlLens),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is CustomPaint && widget.foregroundPainter != null,
            ),
          ),
        );
        return paint.foregroundPainter!;
      }

      List<Paint> record(CustomPainter painter, Size size) {
        final draws = <Paint>[];
        final recorder = ui.PictureRecorder();
        final canvas = _RecordingCanvas(Canvas(recorder), draws);
        painter.paint(canvas, size);
        recorder.endRecording().dispose();
        return draws;
      }

      final horizontal = await painterFor(size: const Size(114, 70));
      final horizontalDraws = record(horizontal, const Size(114, 70));
      final stroked = horizontalDraws
          .where((p) => p.style == PaintingStyle.stroke)
          .toList();
      final filled = horizontalDraws
          .where((p) => p.style == PaintingStyle.fill)
          .toList();
      expect(stroked, hasLength(1));
      expect(stroked.single.strokeWidth, closeTo(2.15 * (70 / 37.2), 1e-4));
      expect(filled, hasLength(1));
      expect(filled.single.color.a, closeTo(.028, 1e-3));

      final vertical = await painterFor(size: const Size(70, 114));
      final verticalDraws = record(vertical, const Size(70, 114));
      final verticalStroke = verticalDraws.singleWhere(
        (p) => p.style == PaintingStyle.stroke,
      );
      expect(
        verticalStroke.strokeWidth,
        closeTo(stroked.single.strokeWidth, 1e-6),
      );

      final disabled = await painterFor(
        size: const Size(114, 70),
        style: const PrismLensStyle(shadow: false),
      );
      expect(record(disabled, const Size(114, 70)), isEmpty);

      final ambient = await painterFor(
        size: const Size(114, 70),
        style: const PrismLensStyle(shadowOpacity: .12),
      );
      final ambientFilled = record(
        ambient,
        const Size(114, 70),
      ).where((p) => p.style == PaintingStyle.fill).toList();
      expect(ambientFilled, hasLength(1));
      expect(ambientFilled.single.color.a, closeTo(.12, 1e-3));
    },
  );
}

class _RecordingCanvas implements Canvas {
  new(this._inner, this.draws);
  final Canvas _inner;
  final List<Paint> draws;

  @override
  void drawPath(Path path, Paint paint) {
    draws.add(paint);
    _inner.drawPath(path, paint);
  }

  @override
  void noSuchMethod(Invocation invocation) =>
      Function.apply(_inner.noSuchMethod, [invocation]);

  @override
  void save() => _inner.save();

  @override
  void restore() => _inner.restore();

  @override
  void clipPath(Path path, {bool doAntiAlias = true}) =>
      _inner.clipPath(path, doAntiAlias: doAntiAlias);
}
