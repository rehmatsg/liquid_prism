import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart' show PrismCornerRadii;
import 'package:liquid_prism/src/rendering/contour.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

import '../support/rendering.dart';

const ValueKey<String> _probe = ValueKey('probe');

Widget _app(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(alignment: Alignment.topLeft, child: child),
);

Widget _container(
  PrismShape shape,
  Widget child, {
  Size size = const Size(200, 200),
}) => SizedBox.fromSize(
  size: size,
  child: PrismContainerShape(shape: shape, child: child),
);

Widget _inset(EdgeInsets padding, Size size, Widget child) => Padding(
  padding: padding,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox.fromSize(size: size, child: child),
  ),
);

PrismCornerRadii _drawn(WidgetTester tester, [Finder? finder]) {
  final clip = tester.renderObject<RenderPrismShapeClip>(
    finder ?? find.byKey(_probe),
  );
  return PrismContainer.resolve(
    clip.shape,
    clip.container,
    clip,
  ).cornerRadii(clip.size);
}

Widget _concentric({double minimum = 0, PrismShape? fallback}) =>
    PrismShapeClip(
      key: _probe,
      shape: PrismShape.concentric(minimum: minimum, fallback: fallback),
      child: const SizedBox.expand(),
    );

void main() {
  testWidgets('a corner near its container corner shares its centre', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        _container(
          const PrismShape.rect(cornerRadius: 30),
          _inset(
            const EdgeInsets.fromLTRB(10, 16, 0, 0),
            const Size(100, 60),
            _concentric(minimum: 4),
          ),
        ),
      ),
    );
    expect(
      _drawn(tester),
      (14.0, 4.0, 4.0, 4.0),
      reason:
          'the top left corner keeps the container radius minus its larger '
          'gap; corners far from a container corner take the minimum',
    );
  });

  testWidgets(
    'concentric surfaces nest inside glass that publishes its shape',
    (tester) async {
      final card = GlobalKey();
      final button = GlobalKey();
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 300,
            height: 100,
            child: PrismSurface(
              shape: PrismShape.capsule,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: PrismSurface(
                  key: card,
                  shape: const PrismShape.concentric(),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: PrismSurface(
                      key: button,
                      shape: const PrismShape.concentric(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Finder clipOf(GlobalKey key) => find
          .descendant(
            of: find.byKey(key),
            matching: find.byType(PrismShapeClip),
          )
          .first;
      expect(_drawn(tester, clipOf(card)), (42.0, 42.0, 42.0, 42.0));
      expect(_drawn(tester, clipOf(button)), (34.0, 34.0, 34.0, 34.0));
    },
  );

  testWidgets('an explicit container shape overrides the glass around it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 200,
          height: 200,
          child: PrismSurface(
            shape: PrismShape.capsule,
            child: PrismContainerShape(
              shape: const PrismShape.rect(cornerRadius: 20),
              child: _inset(
                const EdgeInsets.all(6),
                const Size(80, 80),
                _concentric(),
              ),
            ),
          ),
        ),
      ),
    );
    expect(_drawn(tester), (14.0, 0.0, 0.0, 0.0));
  });

  testWidgets('without a container the minimum or the fallback applies', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(SizedBox.square(dimension: 80, child: _concentric(minimum: 12))),
    );
    expect(_drawn(tester), (12.0, 12.0, 12.0, 12.0));
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 120,
          height: 40,
          child: _concentric(minimum: 12, fallback: PrismShape.capsule),
        ),
      ),
    );
    expect(_drawn(tester), (20.0, 20.0, 20.0, 20.0));
  });

  testWidgets('the radius follows the corner as the inner box moves', (
    tester,
  ) async {
    Future<PrismCornerRadii> at(double left) async {
      await tester.pumpWidget(
        _app(
          _container(
            const PrismShape.roundedRect(cornerRadius: 40),
            _inset(
              EdgeInsets.only(left: left, top: 4),
              const Size(60, 60),
              _concentric(),
            ),
          ),
        ),
      );
      return _drawn(tester);
    }

    expect((await at(4)).$1, 36);
    expect((await at(20)).$1, 20);
    expect((await at(60)).$1, 0);
  });

  testWidgets('concentric glass clips its content to the resolved corners', (
    tester,
  ) async {
    final imageKey = GlobalKey();
    final points = [
      for (var y = 41; y < 119; y += 2)
        for (var x = 41; x < 199; x += 2) Offset(x.toDouble(), y.toDouble()),
    ];
    Future<List<bool>> mask(Widget child) async {
      await tester.pumpWidget(glassHarness(imageKey: imageKey, child: child));
      return (await pixelsAt(tester, imageKey, points))
          .map((pixel) => pixel[0] == 0 && pixel[1] == 255 && pixel[2] == 0)
          .toList();
    }

    const green = ColoredBox(color: Color(0xFF00FF00));
    final reference = await mask(
      SizedBox(
        width: 160,
        height: 80,
        child: ClipPath(
          clipper: ShapeBorderClipper(
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
          child: green,
        ),
      ),
    );
    expect(
      await mask(
        SizedBox(
          width: 200,
          height: 120,
          child: PrismContainerShape(
            shape: const PrismShape.rect(cornerRadius: 46),
            child: _inset(
              const EdgeInsets.all(20),
              const Size(160, 80),
              const PrismSurface(shape: PrismShape.concentric(), child: green),
            ),
          ),
        ),
      ),
      reference,
    );
  });

  testWidgets('a resolved concentric surface sends the uniform packet', (
    tester,
  ) async {
    final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      ui.Brightness.light,
      PrismRole.surface,
      customOptics: false,
    );
    final own = PrismContainer();
    const concentric = PrismShape.concentric();
    await tester.pumpWidget(
      _app(
        Transform.translate(
          offset: const Offset(0, 4000),
          child: _container(
            const PrismShape.rect(cornerRadius: 30),
            _inset(
              const EdgeInsets.all(10),
              const Size(180, 180),
              PrismContainerBox(
                container: own,
                shape: concentric,
                child: PrismSurfaceRenderWidget(
                  key: _probe,
                  shader: program.fragmentShader(),
                  style: recipe.optics(0),
                  shape: concentric.bind(own),
                  recipe: recipe,
                  frost: const [],
                  bleed: 0,
                  sizedLens: false,
                  press: 0,
                  held: PrismStretchTransform.identity,
                  geometry: null,
                  presence: null,
                  group: null,
                  pixelRatio: 3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final surface = tester.renderObject<RenderPrismSurface>(find.byKey(_probe));
    expect(surface.shape, const PrismShape.rect(cornerRadius: 20));
    final packet = surface.uniforms(Matrix4.identity());
    expect(packet[43], ContourCode.superellipse);
    expect(packet[22], 20);
  });

  testWidgets('a new container shape repaints concentric shapes behind a '
      'repaint boundary', (tester) async {
    final imageKey = GlobalKey();
    const inner = ValueKey('inner');
    const green = ColoredBox(color: Color(0xFF00FF00));
    Future<bool> cornerIsGreen(double radius, Widget concentric) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: imageKey,
          child: SizedBox(
            width: 200,
            height: 120,
            child: PrismContainerShape(
              shape: PrismShape.rect(cornerRadius: radius),
              child: RepaintBoundary(
                child: _inset(
                  const EdgeInsets.all(20),
                  const Size(160, 80),
                  KeyedSubtree(key: inner, child: concentric),
                ),
              ),
            ),
          ),
        ),
      );
      final corner =
          tester.getTopLeft(find.byKey(inner)) -
          tester.getTopLeft(find.byKey(imageKey));
      final pixel = (await pixelsAt(tester, imageKey, [
        corner + const Offset(1, 1),
      ])).single;
      return pixel[0] == 0 && pixel[1] == 255 && pixel[2] == 0;
    }

    for (final concentric in const [
      PrismShapeClip(shape: PrismShape.concentric(), child: green),
      PrismSurface(shape: PrismShape.concentric(), child: green),
      PrismSurface(
        shape: PrismShape.concentric(),
        child: RepaintBoundary(
          child: PrismShapeClip(shape: PrismShape.concentric(), child: green),
        ),
      ),
    ]) {
      expect(await cornerIsGreen(46, concentric), isFalse);
      expect(await cornerIsGreen(4, concentric), isTrue);
      expect(await cornerIsGreen(46, concentric), isFalse);
    }
  });

  testWidgets('a container keeps only the concentric shapes attached to it', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget rows(int count) => _app(
      _container(
        const PrismShape.rect(cornerRadius: 30),
        ListView.builder(
          controller: controller,
          itemCount: count,
          itemBuilder: (context, index) => const SizedBox(
            height: 40,
            child: PrismShapeClip(
              shape: PrismShape.concentric(),
              child: SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(rows(500));
    final container = PrismContainer.maybeOf(
      tester.element(find.byType(ListView)),
    )!;
    Set<RenderObject> attached() =>
        tester.allRenderObjects.whereType<RenderPrismShapeClip>().toSet();

    for (var page = 0; page < 40; page++) {
      controller.jumpTo(page * 400);
      await tester.pump();
      expect(container.debugDependants, attached());
    }
    expect(container.debugDependants.length, lessThan(20));

    await tester.pumpWidget(rows(0));
    expect(container.debugDependants, isEmpty);
  });
}
