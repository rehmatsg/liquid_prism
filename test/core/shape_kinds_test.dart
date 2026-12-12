import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart'
    show PrismShapeClip;
import 'package:liquid_prism/src/core/prism_glass.dart' show PrismContour;
import 'package:liquid_prism/src/rendering/contour.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

import '../support/rendering.dart';

const _green = Color(0xFF00FF00);
const ValueKey<String> _childKey = ValueKey('shaped-child');
const _content = SizedBox(
  key: _childKey,
  width: 160,
  height: 80,
  child: ColoredBox(color: _green),
);
final List<Offset> _points = [
  for (var y = 41; y < 119; y += 2)
    for (var x = 41; x < 199; x += 2) Offset(x.toDouble(), y.toDouble()),
];

class _PathClip extends CustomClipper<Path> {
  const new(this.build);
  final Path Function(Rect rect) build;
  @override
  Path getClip(Size size) => build(Offset.zero & size);
  @override
  bool shouldReclip(_PathClip oldClipper) => true;
}

Path _superellipse(Rect rect, double tl, double tr, double br, double bl) =>
    Path()..addRSuperellipse(
      RSuperellipse.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(tl),
        topRight: Radius.circular(tr),
        bottomRight: Radius.circular(br),
        bottomLeft: Radius.circular(bl),
      ),
    );

Path _rrect(Rect rect, double tl, double tr, double br, double bl) =>
    Path()..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: Radius.circular(tl),
        topRight: Radius.circular(tr),
        bottomRight: Radius.circular(br),
        bottomLeft: Radius.circular(bl),
      ),
    );

late ui.FragmentProgram _program;

List<double> _packet(PrismShape shape, Size size) {
  final recipe = PrismRecipe.resolve(
    PrismGlass.regular,
    ui.Brightness.light,
    PrismRole.surface,
    customOptics: false,
  );
  return (RenderPrismSurface(
    _program.fragmentShader(),
    resolveSurfaceOptics(
      recipe.optics(shape.radius),
      cornerRadius: shape.radius,
    ),
    shape,
    recipe,
    const [],
    0,
    false,
    0,
    3,
    null,
  )..layout(BoxConstraints.tight(size))).uniforms(Matrix4.identity());
}

void main() {
  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  Future<List<bool>> mask(
    WidgetTester tester,
    Widget child, {
    TextDirection direction = TextDirection.ltr,
  }) async {
    final imageKey = GlobalKey();
    await tester.pumpWidget(
      glassHarness(
        imageKey: imageKey,
        child: Directionality(textDirection: direction, child: child),
      ),
    );
    return (await pixelsAt(tester, imageKey, _points))
        .map((pixel) => pixel[0] == 0 && pixel[1] == 255 && pixel[2] == 0)
        .toList();
  }

  Widget reference(Path Function(Rect rect) build) =>
      ClipPath(clipper: _PathClip(build), child: _content);

  testWidgets('uneven corners clip to the SDK contour of their style', (
    tester,
  ) async {
    final smooth = await mask(
      tester,
      reference((rect) => _superellipse(rect, 40, 12, 0, 24)),
    );
    final circular = await mask(
      tester,
      reference((rect) => _rrect(rect, 40, 12, 0, 24)),
    );
    expect(smooth, isNot(circular));
    expect(
      await mask(
        tester,
        const PrismSurface(
          shape: PrismShape.uneven(
            topLeading: 40,
            topTrailing: 12,
            bottomLeading: 24,
          ),
          child: _content,
        ),
      ),
      smooth,
    );
    expect(
      await mask(
        tester,
        const PrismSurface(
          shape: PrismShape.uneven(
            topLeading: 40,
            topTrailing: 12,
            bottomLeading: 24,
            smooth: false,
          ),
          child: _content,
        ),
      ),
      circular,
    );
  });

  testWidgets('right-to-left text mirrors leading and trailing corners', (
    tester,
  ) async {
    const shape = PrismShape.uneven(topLeading: 40, bottomTrailing: 30);
    final mirrored = await mask(
      tester,
      reference((rect) => _superellipse(rect, 0, 40, 0, 30)),
    );
    expect(
      await mask(
        tester,
        reference((rect) => _superellipse(rect, 40, 0, 30, 0)),
      ),
      isNot(mirrored),
    );
    expect(
      await mask(
        tester,
        const PrismSurface(shape: shape, child: _content),
        direction: TextDirection.rtl,
      ),
      mirrored,
    );
    expect(
      await mask(
        tester,
        const PrismShapeClip(shape: shape, child: _content),
        direction: TextDirection.rtl,
      ),
      mirrored,
    );
  });

  testWidgets('ellipse and custom borders clip to their own paths', (
    tester,
  ) async {
    const star = StarBorder(points: 5, innerRadiusRatio: .5);
    expect(
      await mask(
        tester,
        const PrismSurface(shape: PrismShape.ellipse, child: _content),
      ),
      await mask(tester, reference((rect) => Path()..addOval(rect))),
    );
    expect(
      await mask(
        tester,
        const PrismSurface(shape: PrismShape.custom(star), child: _content),
      ),
      await mask(tester, reference(star.getOuterPath)),
    );
  });

  testWidgets('the exterior shadow follows each corner of an uneven shape', (
    tester,
  ) async {
    final imageKey = GlobalKey();
    Future<int> shadeBeyondBottomRight(PrismShape shape) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: imageKey,
          background: const Color(0xFFFFFFFF),
          child: PrismSurface(shape: shape, child: _content),
        ),
      );
      return (await pixelsAt(tester, imageKey, const [
        Offset(203, 123),
      ])).single.first;
    }

    final sharp = await shadeBeyondBottomRight(
      const PrismShape.uneven(topLeading: 40),
    );
    final rounded = await shadeBeyondBottomRight(
      const PrismShape.rect(cornerRadius: 40),
    );
    expect(sharp, lessThan(rounded - 2));
  });

  test('equal uneven corners resolve to the uniform shape and its packet', () {
    const uneven = PrismShape.uneven(
      topLeading: 18,
      topTrailing: 18,
      bottomLeading: 18,
      bottomTrailing: 18,
    );
    expect(
      uneven.resolve(TextDirection.rtl),
      const PrismShape.rect(cornerRadius: 18),
    );
    expect(
      const PrismShape.uneven(
        topLeading: 9,
        topTrailing: 9,
        bottomLeading: 9,
        bottomTrailing: 9,
        smooth: false,
      ).resolve(TextDirection.ltr),
      const PrismShape.roundedRect(cornerRadius: 9),
    );
    expect(
      _packet(uneven.resolve(TextDirection.ltr), const Size(120, 60)),
      _packet(const PrismShape.rect(cornerRadius: 18), const Size(120, 60)),
    );
  });

  test('new shape kinds reach the shader as their own contour codes', () {
    const size = Size(160, 80);
    final unevenBox = _packet(
      const PrismShape.uneven(
        topLeading: 50,
        bottomLeading: 70,
        smooth: false,
      ).resolve(TextDirection.ltr),
      size,
    );
    expect(unevenBox[43], ContourCode.unevenBox);
    expect(unevenBox.sublist(50, 54), [
      closeTo(50 * 80 / 120, 1e-9),
      0,
      0,
      closeTo(70 * 80 / 120, 1e-9),
    ], reason: 'radii scale so each side holds its two corners');
    final unevenSmooth = _packet(
      const PrismShape.uneven(
        topLeading: 30,
        bottomTrailing: 10,
      ).resolve(TextDirection.ltr),
      size,
    );
    expect(unevenSmooth[43], ContourCode.unevenSuperellipse);
    expect(unevenSmooth.sublist(50, 54), [30, 0, 10, 0]);
    expect(unevenSmooth[62 + 12], greaterThan(2), reason: 'top left degree');
    expect(unevenSmooth[62 + 28], 0, reason: 'a sharp corner has no curve');
    expect(_packet(PrismShape.ellipse, size)[43], ContourCode.ellipse);
    final custom = _packet(
      const PrismShape.custom(StarBorder(points: 5)).resolve(TextDirection.ltr),
      size,
    );
    expect(custom[43], ContourCode.polygon);
    expect(custom[62], inInclusiveRange(4, contourMaxPoints));
  });

  test('custom paths pack closed contours with the inside on the left', () {
    final path = Path()
      ..addRect(const Rect.fromLTWH(0, 0, 100, 50))
      ..addOval(const Rect.fromLTWH(200, 0, 40, 40));
    final values = polygonUniforms(path);
    final count = values[16].toInt();
    final points = [
      for (var i = 0; i < count; i++)
        Offset(values[20 + i * 2], values[21 + i * 2]),
    ];
    expect(count, lessThanOrEqualTo(contourMaxPoints));
    final breaks = [
      for (var i = 0; i < count; i++)
        if (points[i].dx > 1e8) i,
    ];
    expect(breaks, hasLength(2));
    final rect = points.sublist(0, breaks.first);
    expect(rect.first, rect.last);
    expect(rect.toSet(), {
      Offset.zero,
      const Offset(100, 0),
      const Offset(100, 50),
      const Offset(0, 50),
    }, reason: 'straight edges simplify to their corners');
    for (var i = 0; i + 1 < rect.length; i++) {
      final edge = rect[i + 1] - rect[i];
      final left = Offset(edge.dy, -edge.dx) / edge.distance;
      expect(
        path.contains((rect[i] + rect[i + 1]) / 2 + left),
        isTrue,
        reason: 'edge $i keeps the inside on its left',
      );
    }
  });

  test('uneven shapes compare by value and resolve once', () {
    const a = PrismShape.uneven(topLeading: 12, bottomTrailing: 4);
    expect(a, const PrismShape.uneven(topLeading: 12, bottomTrailing: 4));
    expect(
      a.hashCode,
      const PrismShape.uneven(topLeading: 12, bottomTrailing: 4).hashCode,
    );
    expect(a, isNot(const PrismShape.uneven(topTrailing: 12)));
    expect(a.radius, 12);
    final rtl = a.resolve(TextDirection.rtl);
    expect(rtl.resolve(TextDirection.rtl), same(rtl));
    expect(rtl.cornerRadii(const Size(100, 100)), (0.0, 12.0, 0.0, 4.0));
    expect(PrismShape.ellipse.contour, PrismContour.ellipse);
    expect(
      const PrismShape.custom(StarBorder()),
      const PrismShape.custom(StarBorder()),
    );
  });

  test('path places leading corners for the text direction it is given', () {
    const size = Size(200, 100);
    const uneven = PrismShape.uneven(topLeading: 40, smooth: false);
    const topLeft = Offset(4, 4);
    const topRight = Offset(196, 4);
    expect(uneven.path(size).contains(topLeft), isFalse);
    expect(uneven.path(size).contains(topRight), isTrue);
    final rtl = uneven.path(size, textDirection: TextDirection.rtl);
    expect(rtl.contains(topLeft), isTrue);
    expect(rtl.contains(topRight), isFalse);
    expect(
      uneven
          .resolve(TextDirection.ltr)
          .path(size, textDirection: TextDirection.rtl)
          .contains(topLeft),
      isFalse,
      reason: 'a resolved shape keeps its own direction',
    );

    const directional = PrismShape.custom(
      RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(40),
        ),
      ),
    );
    expect(
      directional
          .path(size, textDirection: TextDirection.rtl)
          .contains(topRight),
      isFalse,
    );
    expect(
      directional
          .path(size, textDirection: TextDirection.rtl)
          .contains(topLeft),
      isTrue,
    );
  });
}
