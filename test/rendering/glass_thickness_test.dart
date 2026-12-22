import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'tall glass of a small thickness has the small glass’s material',
    () async {
      final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
      final recipe = PrismRecipe.resolve(
        PrismGlass.regular,
        ui.Brightness.light,
        PrismRole.searchField,
        customOptics: false,
      );
      (double?, double) material(double height, [double? thickness]) {
        final surface = RenderPrismSurface(
          program.fragmentShader(),
          recipe.optics,
          const PrismShape.rect(cornerRadius: 24),
          recipe,
          const [FrostPass(16, depthFade: true)],
          1,
          false,
          0,
          3,
          null,
        )..layout(BoxConstraints.tight(Size(300, height)));
        if (thickness != null) surface.thickness = thickness;
        final result = (surface.blurPass?.sigma, surface.bleedOpacity);
        surface.dispose();
        return result;
      }

      expect(material(200), isNot(material(48)));
      expect(material(200, 48), material(48));
    },
  );
}
