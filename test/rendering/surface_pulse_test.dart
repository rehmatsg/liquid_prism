import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<RenderPrismSurface> surface() async {
    final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      ui.Brightness.dark,
      PrismRole.surface,
      customOptics: false,
    );
    return RenderPrismSurface(
      program.fragmentShader(),
      recipe.optics(24),
      PrismShape.capsule,
      recipe,
      const [],
      0,
      false,
      0,
      PrismStretchTransform.identity,
      1,
      null,
    )..layout(BoxConstraints.tight(const ui.Size(60, 48)));
  }

  double scale(RenderPrismSurface surface) =>
      surface.glassTransform(Matrix4.identity()).storage[0];

  test('neighbour pulses add up within the largest single pulse', () async {
    final glass = await surface();
    final owner = PipelineOwner();
    glass.attach(owner);
    final first = Object();
    final second = Object();

    glass.setPulse(first, .2);
    expect(scale(glass), closeTo(1.2, 1e-9));
    glass.setPulse(second, .1);
    expect(scale(glass), closeTo(1.2, 1e-9));
    glass.setPulse(second, -.05);
    expect(scale(glass), closeTo(1.15, 1e-9));
    glass.setPulse(first, .02);
    expect(scale(glass), closeTo(.97, 1e-9));
    glass.setPulse(second, -.3);
    expect(scale(glass), closeTo(.72, 1e-9));
    glass
      ..setPulse(second, 0)
      ..setPulse(first, 0);
    expect(scale(glass), 1);
  });

  test('a pulse is dropped on detach and ignored while detached', () async {
    final glass = await surface();
    final source = Object();
    glass.setPulse(source, .2);
    expect(scale(glass), 1);

    final owner = PipelineOwner();
    glass
      ..attach(owner)
      ..setPulse(source, .2);
    expect(scale(glass), closeTo(1.2, 1e-9));
    glass.detach();
    expect(scale(glass), 1);
    glass
      ..setPulse(source, 0)
      ..attach(owner);
    expect(scale(glass), 1);
  });
}
