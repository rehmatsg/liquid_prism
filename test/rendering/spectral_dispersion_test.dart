import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/shader_uniforms.dart';
import 'package:liquid_prism/src/rendering/surface.dart' show RawPrismSurface;
import 'package:liquid_prism/src/rendering/surface_render.dart'
    show writeLensUnderlayUniform;
import 'package:liquid_prism/src/rendering/tab_content_lens.dart';

import '../support/rendering.dart';

void main() {
  test('lens dispersion inherits per field and retains explicit zero', () {
    const shared = PrismLensStyle(dispersion: 2, rimLight: .5);
    final local = shared.merge(const PrismLensStyle(dispersion: 0));
    expect(local.dispersion, 0);
    expect(local.rimLight, .5);
    expect(local.copyWith(dispersion: 1.5).dispersion, 1.5);
    expect(local.copyWith(shadow: false).dispersion, 0);
    expect(local, isNot(shared));
    expect(
      const PrismLensStyle(dispersion: 1).hashCode,
      const PrismLensStyle(dispersion: 1).hashCode,
    );
    final theme = const PrismThemeData(lens: shared)
        .merge(const PrismThemeData(lens: PrismLensStyle(rimLight: 0)));
    expect(theme.lens!.dispersion, 2);
    expect(theme.lens!.rimLight, 0);
  });

  testWidgets('every lifted lens disperses like glass, scaled by lift', (
    tester,
  ) async {
    for (final role in [
      PrismRole.segmentLens,
      PrismRole.tabLens,
      PrismRole.controlThumb,
      PrismRole.sliderLens,
    ]) {
      for (final lift in [0.0, .4, 1.0]) {
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: SizedBox(
              width: 110,
              height: 70,
              child: ControlLens(lift: lift, role: role, rim: 1),
            ),
          ),
        );
        final glass = tester.widget<RawPrismSurface>(
          find.byType(RawPrismSurface),
        );
        expect(glass.optics!.dispersion, closeTo(lift, 1e-9));
      }
    }
  });

  testWidgets('lens dispersion follows the style and stays in range', (
    tester,
  ) async {
    Future<double> dispersion(PrismLensStyle style, double rim) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: GlobalKey(),
          child: SizedBox(
            width: 110,
            height: 70,
            child: ControlLens(
              lift: 1,
              role: PrismRole.tabLens,
              rim: rim,
              style: style,
            ),
          ),
        ),
      );
      return tester
          .widget<RawPrismSurface>(find.byType(RawPrismSurface))
          .optics!
          .dispersion;
    }

    expect(await dispersion(const PrismLensStyle(dispersion: 1.4), 1), 1.4);
    expect(await dispersion(const PrismLensStyle(dispersion: 1.4), .5), .7);
    expect(await dispersion(const PrismLensStyle(dispersion: 2.5), 2), 3);
    expect(await dispersion(const PrismLensStyle(dispersion: 0), 2), 0);
  });

  test('underlay has its own slot, limited like the rim, lens only', () {
    for (final role in [PrismRole.tabLens, PrismRole.surface]) {
      final recipe = PrismRecipe.resolve(
        PrismGlass.clear,
        Brightness.light,
        role,
        customOptics: false,
      ).withUnderlay(9).withPresence(.5);

      expect(recipe.withLensRim(.7).underlay, 9);
      final packet = List<double>.filled(338, 0);
      writeLensUnderlayUniform(
        packet,
        recipe,
        const Rect.fromLTWH(0, 0, 110, 70),
      );
      expect(packet[61], role == PrismRole.tabLens ? 9 : 0);
      writeLensUnderlayUniform(
        packet,
        recipe,
        const Rect.fromLTWH(0, 0, 40, 12),
      );
      expect(packet[61], role == PrismRole.tabLens ? closeTo(6.6, 1e-9) : 0);
    }
  });

  testWidgets(
    'segment resolves shared, component and local lens for both passes',
    (tester) async {
      Future<void> check({PrismSegmentedStyle? style, double value = 2}) async {
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: PrismTheme(
              data: const PrismThemeData(
                lens: PrismLensStyle(dispersion: 2.5),
                segmentedControl: PrismSegmentedStyle(
                  lens: PrismLensStyle(dispersion: 2),
                ),
              ),
              child: PrismSegmentedControl<int>(
                children: const {0: Text('A'), 1: Text('B')},
                selectedValue: 0,
                onValueChanged: (_) {},
                style: style,
              ),
            ),
          ),
        );
        final finger = await tester.startGesture(
          tester.getCenter(find.text('A')),
        );
        await tester.pumpAndSettle();
        final glass = tester.widget<RawPrismSurface>(
          find.byType(RawPrismSurface),
        );
        final content = tester.widget<ContentLensWindow>(
          find.byType(ContentLensWindow),
        );
        expect(glass.optics!.dispersion, closeTo(value, 1e-9));
        expect(content.dispersion, value);
        await finger.up();
        await tester.pumpAndSettle();
      }

      await check();
      await check(
        style: const PrismSegmentedStyle(
          lens: PrismLensStyle(dispersion: 0, minifyUnderlay: false),
        ),
        value: 0,
      );
    },
  );

  testWidgets('tab multiplier scales both passes and the glint', (
    tester,
  ) async {
    Future<void> check(PrismTabBarStyle style, double value, double rim) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: GlobalKey(),
          child: PrismTheme(
            data: const PrismThemeData(
              tabBar: PrismTabBarStyle(rimRefraction: 2),
            ),
            child: PrismTabBar(
              tabs: const [
                PrismTab(label: 'A', icon: SizedBox(width: 22, height: 22)),
                PrismTab(label: 'B', icon: SizedBox(width: 22, height: 22)),
              ],
              style: style,
              selectedIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      );
      final finger = await tester.startGesture(
        tester.getCenter(find.bySemanticsLabel('A')),
      );
      await tester.pumpAndSettle();
      final glass = tester.widget<RawPrismSurface>(
        find.byWidgetPredicate(
          (w) => w is RawPrismSurface && w.role == PrismRole.tabLens,
        ),
      );
      final content = tester.widget<ContentLensWindow>(
        find.byType(ContentLensWindow),
      );
      expect(glass.optics!.dispersion, closeTo(value, 1e-9));
      expect(content.dispersion, value);
      expect(glass.lensRim, rim);
      await finger.up();
      await tester.pumpAndSettle();
    }

    await check(const PrismTabBarStyle(rimRefraction: 1), 1, 1);
    await check(const PrismTabBarStyle(rimRefraction: .5), .5, .5);
    await check(const PrismTabBarStyle(rimRefraction: 0), 0, 0);
    await check(
      const PrismTabBarStyle(lens: PrismLensStyle(dispersion: 0)),
      0,
      2,
    );
  });

  test('foreground packet carries the dispersion share of the bend', () {
    final values = contentLensEffectUniforms(
      refraction: 14,
      depth: 11.2,
      dispersion: 1.5,
      scale: 1.1,
    );
    expect(values, hasLength(4));
    expect(values[0], closeTo(15.4, 1e-9));
    expect(values[1], closeTo(12.32, 1e-9));
    expect(values[2], closeTo(.3, 1e-9));
    expect(values[3], 0);
  });

  testWidgets(
    'foreground shader splits bent glyphs into colours with valid alpha',
    (tester) async {
      Future<Uint8List> render(double dispersion) async {
        late Uint8List bytes;
        await tester.runAsync(() async {
          final program = await ui.FragmentProgram.fromAsset(
            'shaders/tab_content.frag',
          );
          final sourceRecorder = ui.PictureRecorder();
          Canvas(sourceRecorder).drawRect(
            const Rect.fromLTWH(14, 8, 3, 44),
            Paint()..color = const Color(0xFFFFFFFF),
          );
          final sourcePicture = sourceRecorder.endRecording();
          final source = await sourcePicture.toImage(64, 64);
          sourcePicture.dispose();
          final shader = program.fragmentShader();
          try {
            final uniforms = <double>[
              64,
              64,
              8,
              8,
              48,
              44,
              1,
              1,
              0,
              0,
              ...List<double>.filled(276, 0),
              ...contentLensEffectUniforms(
                refraction: 14,
                depth: 11.2,
                dispersion: dispersion,
                scale: 1,
              ),
              0,
              0,
            ];
            final slots = PrismUniforms(shader, PrismUniformLayout.tabContent);
            for (var i = 0; i < uniforms.length; i++) {
              slots.set(i, uniforms[i]);
            }
            shader.setImageSampler(0, source, filterQuality: FilterQuality.low);
            final recorder = ui.PictureRecorder();
            Canvas(recorder).drawRect(
              const Rect.fromLTWH(0, 0, 64, 64),
              Paint()..shader = shader,
            );
            final picture = recorder.endRecording();
            final image = await picture.toImage(64, 64);
            picture.dispose();
            try {
              bytes = (await image.toByteData())!.buffer.asUint8List();
            } finally {
              image.dispose();
            }
          } finally {
            shader.dispose();
            source.dispose();
          }
        });
        return bytes;
      }

      bool coloured(Uint8List bytes) {
        var found = false;
        for (var i = 0; i < bytes.length; i += 4) {
          for (var c = 0; c < 3; c++) {
            expect(bytes[i + c], lessThanOrEqualTo(bytes[i + 3]));
          }
          found |= bytes[i] != bytes[i + 2] && bytes[i + 3] > 0;
        }
        return found;
      }

      expect(coloured(await render(2)), isTrue);
      expect(coloured(await render(0)), isFalse);
    },
  );
}
