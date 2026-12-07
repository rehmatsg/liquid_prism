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
  List<FrostPass> frost = const [],
  double width = 60,
}) => PrismSurfaceRenderWidget(
  key: key,
  shader: _program.fragmentShader(),
  style: _recipe.optics(shape.radius),
  shape: shape,
  recipe: _recipe,
  frost: frost,
  bleed: 0,
  sizedLens: false,
  press: 0,
  held: PrismStretchTransform.identity,
  geometry: null,
  presence: null,
  group: null,
  pixelRatio: 3,
  union: union,
  child: SizedBox(width: width, height: 48),
);

Widget _row(List<Widget> children, {Axis direction = Axis.horizontal}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Transform.translate(
        offset: const Offset(0, 4000),
        child: Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 20, 0, 0),
            child: Flex(
              direction: direction,
              mainAxisSize: MainAxisSize.min,
              spacing: 40,
              children: children,
            ),
          ),
        ),
      ),
    );

RenderPrismSurface _surface(Size size) => RenderPrismSurface(
  _program.fragmentShader(),
  resolveSurfaceOptics(
    _recipe.optics(PrismShape.capsule.radius),
    cornerRadius: PrismShape.capsule.radius,
  ),
  PrismShape.capsule,
  _recipe,
  const [FrostPass(16, depthFade: true)],
  0,
  true,
  0,
  3,
  null,
)..layout(BoxConstraints.tight(size));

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

  test('glass that drew a union writes its own contour again', () {
    final transform = Matrix4.translationValues(10, 20, 0);
    final joined = _surface(const Size(60, 48));
    final union = Float32List(glassUniformCount);
    joined.writeUniforms(union, transform, const Size(260, 48));
    final own = Float32List(glassUniformCount);
    joined.writeUniforms(own, transform);
    expect(own, isNot(union));
    expect(
      own.buffer.asUint32List(),
      Float32List.fromList(_surface(const Size(60, 48)).uniforms(transform))
          .buffer
          .asUint32List(),
    );
  });

  testWidgets('the first member in widget order leads the union', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    const c = ValueKey('c');
    await tester.pumpWidget(
      _row([
        _glass(a, union: 'u', shape: const PrismShape.rect(cornerRadius: 6)),
        _glass(b, union: 'u'),
        _glass(c, union: 'u'),
      ]),
    );
    for (final order in [
      [c, b, a],
      [b, a, c],
      [a, b, c],
    ]) {
      final union = _unions(tester, order).single;
      expect(union.surface, tester.renderObject(find.byKey(a)));
      expect(union.shape, const PrismShape.rect(cornerRadius: 6));
      expect(union.members, [
        for (final key in [a, b, c]) tester.renderObject(find.byKey(key)),
      ]);
    }
  });

  testWidgets('a union blurs its backdrop as deep glass of its box does', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    const frost = [FrostPass(16, depthFade: true)];
    await tester.pumpWidget(
      _row(direction: Axis.vertical, [
        _glass(a, union: 'u', frost: frost, width: 200),
        _glass(b, union: 'u', frost: frost, width: 200),
      ]),
    );
    final union = _unions(tester, [a, b]).single;
    expect(union.extent, const Size(200, 136));
    expect(union.surface.blurPass, isNull, reason: 'a 48-point member');
    final deep = _surface(const Size(200, 136));
    addTearDown(deep.dispose);
    expect(union.blurPass, isNotNull);
    expect(union.blurPass!.sigma, deep.blurPass!.sigma);
  });

  testWidgets('only one-radius glass joins a union', (tester) async {
    const keys = [
      ValueKey(0),
      ValueKey(1),
      ValueKey(2),
      ValueKey(3),
      ValueKey(4),
    ];
    await tester.pumpWidget(
      _row([
        _glass(keys[0], union: 'u'),
        _glass(keys[1], union: 'u', shape: PrismShape.ellipse),
        _glass(
          keys[2],
          union: 'u',
          shape: const PrismShape.uneven(topLeading: 20),
        ),
        _glass(
          keys[3],
          union: 'u',
          shape: const PrismShape.concentric(minimum: 10),
        ),
        _glass(keys[4], union: 'u', shape: PrismShape.circle),
      ]),
    );
    final union = _unions(tester, keys).single;
    expect(union.members, [
      for (final key in [keys[0], keys[3], keys[4]])
        tester.renderObject(find.byKey(key)),
    ]);
    expect(union.extent, const Size(454, 48));
    expect(_unions(tester, keys.take(2).toList()), isEmpty);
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
