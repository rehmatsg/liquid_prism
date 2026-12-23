import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

import '../support/rendering.dart';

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
      return glassSurface(
        program,
        recipe: recipe,
        style: optics,
        pixelRatio: 1,
      ).uniforms(Matrix4.identity());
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
