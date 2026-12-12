import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/layer_transform.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  ContainerLayer tree(List<Layer> children) {
    final root = ContainerLayer();
    children.forEach(root.append);
    return root;
  }

  test('surfaces share a backdrop across layers that draw nothing', () {
    final a = ContainerLayer();
    final b = ContainerLayer();
    tree([
      a,
      ClipRectLayer(clipRect: Rect.largest)..append(ContainerLayer()),
      OffsetLayer()..append(TransformLayer()..append(b)),
    ]);
    expect(sameBackdropBetween(a, b), isTrue);
  });

  test('content between two surfaces ends the shared backdrop', () {
    final a = ContainerLayer();
    final b = ContainerLayer();
    tree([a, OffsetLayer()..append(PictureLayer(Rect.zero)), b]);
    expect(sameBackdropBetween(a, b), isFalse);
  });

  test('a saveLayer around either surface ends the shared backdrop', () {
    var a = ContainerLayer();
    var b = ContainerLayer();
    tree([OpacityLayer(alpha: 128)..append(a), b]);
    expect(sameBackdropBetween(a, b), isFalse);

    a = ContainerLayer();
    b = ContainerLayer();
    tree([a, OpacityLayer(alpha: 128)..append(b)]);
    expect(sameBackdropBetween(a, b), isFalse);

    a = ContainerLayer();
    b = ContainerLayer();
    tree([
      a,
      ClipRectLayer(
        clipRect: Rect.largest,
        clipBehavior: Clip.antiAliasWithSaveLayer,
      )..append(b),
    ]);
    expect(sameBackdropBetween(a, b), isFalse);
  });

  test('a surface that does not follow the last one starts a new scene', () {
    final a = ContainerLayer();
    final b = ContainerLayer();
    tree([a, b]);
    expect(sameBackdropBetween(b, a), isNull);
    expect(sameBackdropBetween(a, a), isNull);
  });

  group('composited glass', () {
    late ui.FragmentProgram program;
    setUpAll(() async {
      program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    });

    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      Brightness.light,
      PrismRole.surface,
      customOptics: false,
    );
    const sigma = 12.0;

    Widget glass(Key key) => SizedBox(
      width: 60,
      height: 48,
      child: PrismSurfaceRenderWidget(
        key: key,
        shader: program.fragmentShader(),
        style: recipe.optics,
        shape: PrismShape.capsule,
        recipe: recipe,
        frost: const [FrostPass.fill(sigma, .5)],
        bleed: 0,
        sizedLens: false,
        press: 0,
        held: PrismStretchTransform.identity,
        geometry: null,
        presence: null,
        group: null,
        pixelRatio: 3,
      ),
    );

    Widget row(List<Widget> children) => Directionality(
      textDirection: TextDirection.ltr,
      child: Transform.translate(
        offset: const Offset(0, 4000),
        child: Align(
          alignment: Alignment.topLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: children,
          ),
        ),
      ),
    );

    Future<(List<BackdropKey>, Layer?)> frame(
      WidgetTester tester,
      List<Key> keys,
    ) async {
      final surfaces = [
        for (final key in keys)
          tester.renderObject<RenderPrismSurface>(find.byKey(key)),
      ];
      late (List<BackdropKey>, Layer?) composed;
      tester.binding.scheduleFrameCallback((_) {
        final shared = [
          for (final surface in surfaces)
            PrismFillShare.keyFor(
              surface,
              surface.frostLayer!,
              sigma,
              compositedTransform(surface.frostLayer!),
            ),
        ];
        composed = (shared, PrismFillShare.debugLastLayer);
      });
      await tester.pump();
      return composed;
    }

    testWidgets('adjacent glass shares a fill key in every frame', (
      tester,
    ) async {
      const keys = [ValueKey('a'), ValueKey('b'), ValueKey('c')];
      await tester.pumpWidget(
        row([
          glass(keys[0]),
          glass(keys[1]),
          const SizedBox(
            width: 10,
            height: 10,
            child: ColoredBox(color: Color(0xFF00FF00)),
          ),
          glass(keys[2]),
        ]),
      );

      final (first, _) = await frame(tester, keys);
      expect(first[1], same(first[0]));
      expect(first[2], isNot(same(first[1])));
      final (second, _) = await frame(tester, keys);
      expect(second, first);
    });

    testWidgets('fill sharing follows scale changes on either axis', (
      tester,
    ) async {
      const keys = [ValueKey('a'), ValueKey('b'), ValueKey('c')];
      for (final (x, y) in [
        (1.0, 1.0),
        (.5, .5),
        (1.0, .5),
        (.5, 1.0),
        (1.0, 1.0),
      ]) {
        await tester.pumpWidget(
          row([
            Transform.scale(scaleX: x, scaleY: y, child: glass(keys[0])),
            Transform.translate(
              offset: const Offset(1, 2),
              child: glass(keys[1]),
            ),
            glass(keys[2]),
          ]),
        );
        final (shared, _) = await frame(tester, keys);
        expect(shared[0] == shared[1], x == 1 && y == 1);
        expect(shared[1], same(shared[2]));
      }
    });

    testWidgets('equally scaled neighbors still share across translations', (
      tester,
    ) async {
      const keys = [ValueKey('a'), ValueKey('b')];
      await tester.pumpWidget(
        row([
          for (final key in keys) Transform.scale(scale: .5, child: glass(key)),
        ]),
      );
      final (shared, _) = await frame(tester, keys);
      expect(shared.first, same(shared.last));
    });

    testWidgets('fill sharing holds no layer once its frame ends', (
      tester,
    ) async {
      final navigator = GlobalKey<NavigatorState>();
      const keys = [ValueKey('a'), ValueKey('b')];
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Navigator(
            key: navigator,
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const SizedBox.expand(),
            ),
          ),
        ),
      );
      navigator.currentState!.push(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => row([glass(keys[0]), glass(keys[1])]),
        ),
      );
      await tester.pumpAndSettle();

      final last = tester
          .renderObject<RenderPrismSurface>(find.byKey(keys.last))
          .frostLayer;
      final (_, during) = await frame(tester, keys);
      expect(during, same(last));
      expect(PrismFillShare.debugLastLayer, isNull);

      await frame(tester, keys);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(keys.last), findsNothing);
      expect(PrismFillShare.debugLastLayer, isNull);
    });
  });
}
