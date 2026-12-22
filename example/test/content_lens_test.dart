import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/tab_content_lens.dart';

const _pixels = 3.0;
const _window = Size(100, 220);
const _content = Size(40, 159);
const _blue = Color(0xFF0060FF);

void main() {
  testWidgets(
    'content refracts out to the edge of a lens that reaches past it',
    (tester) async {
      tester.view
        ..devicePixelRatio = _pixels
        ..physicalSize = _window * _pixels;
      addTearDown(tester.view.reset);
      const lens = Rect.fromLTWH(-10, -6, 60, 66);
      final centre = _content.center(Offset.zero);
      const fill = Center(
        child: SizedBox(
          width: 27,
          height: double.infinity,
          child: ColoredBox(color: _blue),
        ),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: PrismTheme(
            data: const PrismThemeData(
              brightness: Brightness.light,
              materialBrightness: Brightness.light,
            ),
            child: Center(
              child: SizedBox.fromSize(
                size: _content,
                child: ContentLensWindow.selection(
                  path: PrismShape.capsule.path(lens.size).shift(lens.topLeft),
                  selected: fill,
                  lens: lens,
                  lift: 1,
                  shape: PrismShape.capsule,
                  refraction: 14,
                  depth: 11.2,
                  wrapper: 17.5,
                  scale: 1.08,
                  origin: centre,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump();
      }
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      final bytes = (await tester.runAsync(() async {
        final image = await layer.toImage(Offset.zero & _window * _pixels);
        final data = await image.toByteData();
        image.dispose();
        return data!;
      }))!;
      double coverage(Offset point) {
        final x = (point.dx * _pixels).round();
        final y = (point.dy * _pixels).round();
        final at = (y * (_window.width * _pixels).round() + x) * 4;
        return bytes.getUint8(at + 3) / 255;
      }

      final middle = _window.center(Offset.zero);
      final top = middle.dy + (lens.top - centre.dy) * 1.08;
      expect(coverage(Offset(middle.dx, top + 2)), greaterThan(.5));
      expect(coverage(Offset(middle.dx, top - 2)), 0);
    },
    skip: !ui.ImageFilter.isShaderFilterSupported,
    experimentalLeakTesting: LeakTesting.settings.withIgnored(
      classes: const ['Image'],
    ),
  );
}
