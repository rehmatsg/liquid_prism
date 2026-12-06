import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

late ui.FragmentProgram _program;

final _recipe = PrismRecipe.resolve(
  PrismGlass.regular,
  ui.Brightness.light,
  PrismRole.surface,
  customOptics: false,
);

Widget _glass(
  Key key, {
  Object? union,
  PrismShape shape = PrismShape.capsule,
}) => PrismSurfaceRenderWidget(
  key: key,
  shader: _program.fragmentShader(),
  style: _recipe.optics(shape.radius),
  shape: shape,
  recipe: _recipe,
  frost: const [],
  bleed: 0,
  sizedLens: false,
  press: 0,
  held: PrismStretchTransform.identity,
  geometry: null,
  presence: null,
  group: null,
  pixelRatio: 3,
  union: union,
  child: const SizedBox(width: 60, height: 48),
);

Widget _row(List<Widget> children) => Directionality(
  textDirection: TextDirection.ltr,
  child: Transform.translate(
    offset: const Offset(0, 4000),
    child: Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 20, 0, 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 40,
          children: children,
        ),
      ),
    ),
  ),
);

List<PrismMergePiece> _unions(WidgetTester tester, List<Key> keys) {
  final surfaces = [
    for (final key in keys)
      tester.renderObject<RenderPrismSurface>(find.byKey(key)),
  ];
  return PrismGroupData.unionsOf(surfaces, {
    for (final surface in surfaces) surface: const <Path>[],
  });
}

void main() {
  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  testWidgets('two unioned surfaces 40 points apart draw as one box', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    const c = ValueKey('c');
    await tester.pumpWidget(
      _row([_glass(a, union: 'format'), _glass(c), _glass(b, union: 'format')]),
    );
    final unions = _unions(tester, [a, b, c]);
    expect(unions, hasLength(1));
    final union = unions.single;
    expect(union.members, [
      tester.renderObject(find.byKey(a)),
      tester.renderObject(find.byKey(b)),
    ]);
    expect(union.extent, const Size(260, 48));
    expect(
      union.bounds,
      const Rect.fromLTWH(10, 4020, 260, 48),
      reason: 'the box spans both members and the gap between them',
    );
    expect(union.shape, PrismShape.capsule);
  });

  testWidgets('surfaces without a shared id keep their own shapes', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    const c = ValueKey('c');
    await tester.pumpWidget(
      _row([_glass(a, union: 1), _glass(b, union: 2), _glass(c)]),
    );
    expect(_unions(tester, [a, b, c]), isEmpty);
  });

  testWidgets('a union of circles draws one capsule over its box', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    await tester.pumpWidget(
      _row([
        _glass(a, union: 'pair', shape: PrismShape.circle),
        _glass(b, union: 'pair', shape: PrismShape.circle),
      ]),
    );
    final union = _unions(tester, [a, b]).single;
    expect(union.shape, const PrismShape.roundedRect(cornerRadius: 10000));
    expect(
      union.bounds,
      const Rect.fromLTWH(16, 4020, 148, 48),
      reason: 'circles are inscribed, so the box starts at the first circle',
    );
  });

  test('a union packet is the packet of one surface of the union size', () {
    RenderPrismSurface surface(Size size) => RenderPrismSurface(
      _program.fragmentShader(),
      resolveSurfaceOptics(
        _recipe.optics(PrismShape.capsule.radius),
        cornerRadius: PrismShape.capsule.radius,
      ),
      PrismShape.capsule,
      _recipe,
      const [],
      0,
      true,
      0,
      3,
      null,
    )..layout(BoxConstraints.tight(size));
    final transform = Matrix4.translationValues(10, 20, 0);
    expect(
      surface(const Size(60, 48)).uniforms(transform, const Size(260, 48)),
      surface(const Size(260, 48)).uniforms(transform),
    );
  });

  testWidgets('a union piece writes every slot of its packet in place', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    await tester.pumpWidget(
      _row([_glass(a, union: 'format'), _glass(b, union: 'format')]),
    );
    final union = _unions(tester, [a, b]).single;
    final scratch = Float32List(glassUniformCount)
      ..fillRange(0, glassUniformCount, double.nan);
    union.writeUniforms(scratch);
    expect(
      scratch.buffer.asUint32List(),
      Float32List.fromList(
        union.surface.uniforms(union.transform, union.extent),
      ).buffer.asUint32List(),
    );
    expect(scratch[4], 160, reason: 'the packet spans the whole union box');
  });

  testWidgets('only the outermost glass in a union joins it', (tester) async {
    Object? inside = 'unset';
    Object? outside = 'unset';
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: PrismUnion(
          id: 'menu',
          child: Builder(
            builder: (context) {
              outside = PrismUnionScope.of(context);
              return PrismSurface(
                child: Builder(
                  builder: (context) {
                    inside = PrismUnionScope.of(context);
                    return const SizedBox(width: 40, height: 40);
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
    expect(outside, 'menu');
    expect(inside, isNull);
  });
}
