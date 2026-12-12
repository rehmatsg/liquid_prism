import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('plain tints reach the glass uniform packet unchanged', () async {
    final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    List<double> uniforms(
      PrismGlass glass,
      PrismOptics optics,
      ui.Brightness brightness,
    ) {
      final recipe = PrismRecipe.resolve(
        glass,
        brightness,
        PrismRole.button,
        customOptics: true,
      );
      return (RenderPrismSurface(
        program.fragmentShader(),
        optics,
        PrismShape.capsule,
        recipe,
        const [],
        0,
        false,
        0,
        1,
        null,
      )..layout(BoxConstraints.tight(const Size(60, 48)))).uniforms(
        Matrix4.identity(),
      );
    }

    final glasses = [
      PrismGlass.regular,
      PrismGlass.regular.tint(const Color(0xFF0091FF)),
      PrismGlass.clear.tint(const Color(0x80FF2D55)),
    ];
    const optics = [PrismOptics.clear, PrismOptics(tint: Color(0x33102030))];
    for (final dark in [false, true]) {
      for (final highContrast in [false, true]) {
        for (final elevated in [false, true]) {
          final colors = PrismColorResolver(
            dark: dark,
            highContrast: highContrast,
            elevated: elevated,
          );
          for (final glass in glasses) {
            for (final packet in optics) {
              final resolvedGlass = glass.resolve(colors);
              final resolvedOptics = packet.resolve(colors);
              expect(
                identical(resolvedGlass.tintColor, glass.tintColor),
                isTrue,
              );
              expect(identical(resolvedOptics.tint, packet.tint), isTrue);
              for (final brightness in ui.Brightness.values) {
                expect(
                  uniforms(resolvedGlass, resolvedOptics, brightness),
                  uniforms(glass, packet, brightness),
                );
              }
            }
          }
        }
      }
    }
  });
}
