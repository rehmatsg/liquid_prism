import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

import '../support/rendering.dart';

late ui.FragmentProgram _program;

List<double> _packet(
  PrismShape shape,
  Size size,
  PrismRecipe recipe, {
  double pixelRatio = 3,
}) {
  final style = resolveSurfaceOptics(
    recipe.optics(shape.radius),
    cornerRadius: shape.radius,
  );
  final surface = RenderPrismSurface(
    _program.fragmentShader(),
    style,
    shape,
    recipe,
    const [],
    0,
    false,
    0,
    pixelRatio,
    null,
  )..layout(BoxConstraints.tight(size));
  return surface.uniforms(Matrix4.translationValues(12, 20, 0));
}

const _sizes = [Size(60, 48), Size(160, 80), Size(44, 44), Size(300, 120)];

final _recipes = [
  PrismRecipe.resolve(
    PrismGlass.regular,
    ui.Brightness.light,
    PrismRole.surface,
    customOptics: false,
  ),
  PrismRecipe.resolve(
    PrismGlass.clear,
    ui.Brightness.dark,
    PrismRole.button,
    customOptics: false,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  test('existing shapes send the packets they sent before shape kinds', () {
    const shapes = {
      'capsule': PrismShape.capsule,
      'circle': PrismShape.circle,
      'rect0': PrismShape.rect(cornerRadius: 0),
      'rect12': PrismShape.rect(cornerRadius: 12),
      'rect30': PrismShape.rect(cornerRadius: 30),
      'rounded0': PrismShape.roundedRect(cornerRadius: 0),
      'rounded12': PrismShape.roundedRect(cornerRadius: 12),
    };
    expect(
      {
        for (final MapEntry(:key, :value) in shapes.entries)
          key: uniformDigest([
            for (final size in _sizes)
              for (final recipe in _recipes) _packet(value, size, recipe),
          ]),
      },
      {
        'capsule': 'c29c10a6',
        'circle': 'c6db869e',
        'rect0': '2cd1ab4a',
        'rect12': 'ea2fa2be',
        'rect30': '6e110a6a',
        'rounded0': '2cd1ab4a',
        'rounded12': '95f95162',
      },
    );
  });
}
