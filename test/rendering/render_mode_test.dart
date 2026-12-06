import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/prism.dart' show PrismShaderCache;
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  group('PrismThemeData.renderMode', () {
    test('merges, copies and compares by value', () {
      const frosted = PrismThemeData(renderMode: PrismRenderMode.frosted);
      expect(const PrismThemeData().renderMode, isNull);
      expect(
        frosted.merge(const PrismThemeData(blur: 2)).renderMode,
        PrismRenderMode.frosted,
      );
      expect(
        frosted
            .merge(const PrismThemeData(renderMode: PrismRenderMode.auto))
            .renderMode,
        PrismRenderMode.auto,
      );
      expect(frosted.copyWith(blur: 2).renderMode, PrismRenderMode.frosted);
      expect(
        frosted.copyWith(renderMode: PrismRenderMode.auto).renderMode,
        PrismRenderMode.auto,
      );
      expect(
        frosted,
        const PrismThemeData(renderMode: PrismRenderMode.frosted),
      );
      expect(
        frosted.hashCode,
        const PrismThemeData(renderMode: PrismRenderMode.frosted).hashCode,
      );
      expect(
        frosted,
        isNot(const PrismThemeData(renderMode: PrismRenderMode.auto)),
      );
    });
  });

  group('with the optical shader loaded', () {
    Future<void> install(WidgetTester tester) async {
      final (program, sampler) = (await tester.runAsync(() async {
        final program = await ui.FragmentProgram.fromAsset(
          'shaders/glass.frag',
        );
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
        final picture = recorder.endRecording();
        final sampler = await picture.toImage(1, 1);
        picture.dispose();
        return (program, sampler);
      }))!;
      PrismShaderCache.debugInstall(program, sampler);
      addTearDown(() {
        PrismShaderCache.debugInstall(null, null);
        sampler.dispose();
      });
    }

    Future<void> pump(
      WidgetTester tester, {
      PrismThemeData theme = const PrismThemeData(),
      PrismRenderMode? renderMode,
    }) => tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(devicePixelRatio: 3),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: PrismTheme(
            data: theme,
            child: Transform.translate(
              offset: const Offset(-5000, 0),
              child: Center(
                child: SizedBox(
                  width: 120,
                  height: 44,
                  child: PrismSurface(renderMode: renderMode),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final optical = find.byType(PrismSurfaceRenderWidget);
    final frosted = find.byType(BackdropFilter);

    List<double> packet(WidgetTester tester) => tester
        .renderObject<RenderPrismSurface>(optical)
        .uniforms(Matrix4.identity());

    testWidgets('auto keeps the optical packet bit for bit', (tester) async {
      await install(tester);
      await pump(tester);
      expect(frosted, findsNothing);
      final baseline = packet(tester);

      await pump(
        tester,
        theme: const PrismThemeData(renderMode: PrismRenderMode.auto),
      );
      expect(packet(tester), baseline);

      await pump(tester, renderMode: PrismRenderMode.auto);
      expect(packet(tester), baseline);

      await pump(
        tester,
        theme: const PrismThemeData(renderMode: PrismRenderMode.frosted),
        renderMode: PrismRenderMode.auto,
      );
      expect(packet(tester), baseline);
    });

    testWidgets('frosted replaces the optical pass with a backdrop blur', (
      tester,
    ) async {
      await install(tester);
      await pump(
        tester,
        theme: const PrismThemeData(renderMode: PrismRenderMode.frosted),
      );
      expect(optical, findsNothing);
      expect(frosted, findsOneWidget);

      await pump(tester, renderMode: PrismRenderMode.frosted);
      expect(optical, findsNothing);
      expect(frosted, findsOneWidget);
    });

    testWidgets('leaving frosted restores the optical packet', (tester) async {
      await install(tester);
      await pump(
        tester,
        theme: const PrismThemeData(renderMode: PrismRenderMode.frosted),
      );
      expect(optical, findsNothing);
      await pump(tester);
      final restored = packet(tester);

      await pump(tester, renderMode: PrismRenderMode.frosted);
      expect(optical, findsNothing);
      await pump(tester, renderMode: PrismRenderMode.auto);
      expect(packet(tester), restored);
    });

    testWidgets('Reduce Transparency takes precedence over frosted', (
      tester,
    ) async {
      await install(tester);
      await pump(
        tester,
        theme: const PrismThemeData(
          renderMode: PrismRenderMode.frosted,
          reduceTransparency: true,
        ),
      );
      expect(optical, findsNothing);
      expect(frosted, findsNothing);
    });
  });
}
