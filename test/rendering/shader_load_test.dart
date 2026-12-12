import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/prism.dart' show PrismShaderCache;
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  testWidgets('a failed shader load is reported once and glass draws frosted', (
    tester,
  ) async {
    final sampler = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1, 1);
      picture.dispose();
      return image;
    }))!;
    PrismShaderCache.debugInstall(null, sampler);
    PrismShaderCache.debugShaderSupported = true;
    addTearDown(() {
      PrismShaderCache.debugShaderSupported = null;
      PrismShaderCache.debugInstall(null, null);
      sampler.dispose();
    });

    Widget page(int generation) => Directionality(
      textDirection: TextDirection.ltr,
      child: PrismTheme(
        data: PrismThemeData(shadow: generation.isEven),
        child: Column(
          children: [
            for (var i = 0; i < 5; i++)
              SizedBox(
                width: 120,
                height: 44,
                child: PrismSurface(blur: (generation % 3).toDouble()),
              ),
          ],
        ),
      ),
    );

    final errors = <FlutterErrorDetails>[];
    final onError = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      for (var generation = 0; generation < 6; generation++) {
        await tester.pumpWidget(page(generation));
        await tester.pump();
      }
    } finally {
      FlutterError.onError = onError;
    }

    expect(errors, hasLength(1));
    expect(errors.single.library, 'liquid_prism');
    expect(PrismShaderCache.loadable, isFalse);
    expect(find.byType(PrismSurfaceRenderWidget), findsNothing);
    expect(find.byType(BackdropFilter), findsNWidgets(5));
    expect(
      await PrismShaderCache.ensureLoaded().then((_) => errors),
      hasLength(1),
    );
  });
}
