import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart'
    show
        PrismMergeCluster,
        PrismMergePiece,
        mergeHeaderUniformCount,
        mergeMaxMembers,
        mergeMemberStride,
        writeMergeMemberUniforms;
import 'package:liquid_prism/src/rendering/prism.dart' show PrismShaderCache;
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/superellipse.dart'
    show superellipseUniformCount;
import 'package:liquid_prism/src/rendering/surface_render.dart'
    show PrismSurfaceRenderWidget, RenderPrismSurface, glassUniformCount;

import '../support/rendering.dart';

void main() {
  test(
    'glass_merge.frag uniform ABI agrees with Dart merge packing constants',
    () {
      final source = File('shaders/glass_merge.frag').readAsStringSync();
      final uniformPattern = RegExp(
        r'uniform\s+(float|vec2|vec4)\s+\w+(?:\[(\d+)\])?;',
      );
      var totalFloats = 0;
      int? memberVec4s;
      for (final match in uniformPattern.allMatches(source)) {
        final type = match.group(1)!;
        final count = match.group(2) == null ? 1 : int.parse(match.group(2)!);
        final width = type == 'float' ? 1 : (type == 'vec2' ? 2 : 4);
        totalFloats += width * count;
        if (match.group(0)!.contains('u_members')) {
          memberVec4s = count;
        }
      }
      final strideMatch = RegExp(r'u_members\[i \* (\d+)').firstMatch(source);
      expect(strideMatch, isNotNull);
      final vec4Stride = int.parse(strideMatch!.group(1)!);
      expect(vec4Stride * 4, mergeMemberStride);
      expect(memberVec4s, mergeMaxMembers * vec4Stride);
      expect(
        totalFloats,
        mergeHeaderUniformCount + mergeMaxMembers * mergeMemberStride,
      );

      final scalar = [for (var i = 0; i < glassUniformCount; i++) i * 1.0];
      final out = List<double>.filled(mergeMemberStride + 2, -1);
      writeMergeMemberUniforms(out, 1, scalar);
      expect(out.first, -1, reason: 'nothing before the member');
      expect(out.last, -1, reason: 'nothing past the member');
      final packed = out.sublist(1, mergeMemberStride + 1);
      expect(packed.sublist(0, 4), [2, 3, 4, 5]);
      expect(packed.sublist(4, 8), [6, 7, 8, 9]);
      expect(packed.sublist(8, 12), [22, 43, 10, 11]);
      expect(packed.sublist(20, 24), [26, 27, 28, 29]);
      const derivedStart = 46 + superellipseUniformCount;
      expect(
        packed.sublist(40, 44),
        scalar.sublist(derivedStart + 16, derivedStart + 20),
      );
      expect(
        packed.sublist(44, 48),
        scalar.sublist(derivedStart + 20, derivedStart + 24),
      );
      expect(packed[48], 1 - scalar[44]);
      expect(packed[49], scalar[derivedStart + 9]);
      expect(packed[50], scalar[12]);
    },
  );

  testWidgets(
    'PrismGroup spacing defaults to 8, updates cleanly, and preserves taps',
    (tester) async {
      var taps = 0;
      Widget harness(double spacing) => glassHarness(
        imageKey: GlobalKey(),
        child: PrismGroup(
          spacing: spacing,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismButton(
                label: 'Left',
                onPressed: () => taps++,
                style: PrismButtonStyle(
                  glass: PrismGlass.regular.tint(const Color(0xFF007AFF)),
                ),
                child: const SizedBox(width: 48, height: 48),
              ),
              const SizedBox(width: 8),
              PrismButton(
                label: 'Right',
                onPressed: () => taps += 10,
                style: PrismButtonStyle(
                  glass: PrismGlass.regular.tint(const Color(0xFFFF2D55)),
                ),
                child: const SizedBox(width: 48, height: 48),
              ),
            ],
          ),
        ),
      );

      expect(const PrismGroup(child: SizedBox.shrink()).spacing, 8);

      await tester.pumpWidget(harness(40));
      await tester.tap(find.bySemanticsLabel('Left'));
      await tester.tap(find.bySemanticsLabel('Right'));
      await tester.pumpAndSettle();
      expect(taps, 11);

      await tester.pumpWidget(harness(0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a merged cluster unions its outline again only when a piece '
      'changes', (tester) async {
    final program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    final merge = await ui.FragmentProgram.fromAsset(
      'shaders/glass_merge.frag',
    );
    final sampler = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(1, 1);
      picture.dispose();
      return image;
    }))!;
    PrismShaderCache.debugInstall(program, sampler, mergeProgram: merge);
    addTearDown(() {
      PrismShaderCache.debugInstall(null, null);
      sampler.dispose();
    });

    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      Brightness.light,
      PrismRole.surface,
      customOptics: false,
    );
    Widget glass(Key key) => SizedBox(
      width: 48,
      height: 48,
      child: PrismSurfaceRenderWidget(
        key: key,
        shader: program.fragmentShader(),
        style: recipe.optics(24),
        shape: PrismShape.capsule,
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
    );
    const keys = [ValueKey('a'), ValueKey('b')];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Transform.translate(
          offset: const Offset(0, 4000),
          child: Align(
            alignment: Alignment.topLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [glass(keys[0]), glass(keys[1])],
            ),
          ),
        ),
      ),
    );
    final [a, b] = [
      for (final key in keys)
        tester.renderObject<RenderPrismSurface>(find.byKey(key)),
    ];

    final cluster = PrismMergeCluster()
      ..filter = ui.ImageFilter.blur(sigmaX: 1, sigmaY: 1)
      ..spacing = 8;
    addTearDown(cluster.dispose);
    PrismMergePiece piece(RenderPrismSurface surface, [double drop = 0]) =>
        PrismMergePiece(
          surface,
          Matrix4.translationValues(0, drop, 0)
            ..multiply(surface.glassTransform()),
          surface.shape,
          [surface],
        );
    Path paint(List<PrismMergePiece> pieces) {
      cluster.pieces = pieces;
      final builder = ui.SceneBuilder();
      cluster.paint(builder, a, a.paintOffset);
      builder.build().dispose();
      return cluster.debugSilhouette!;
    }

    final resting = paint([piece(a), piece(b)]);
    expect(resting.getBounds().size, const Size(98, 48));
    expect(paint([piece(a), piece(b)]), same(resting));

    final moved = paint([piece(a), piece(b, 10)]);
    expect(moved, isNot(same(resting)));
    expect(moved.getBounds().size, const Size(98, 58));

    cluster.spacing = 0;
    final apart = paint([piece(a), piece(b)]);
    expect(apart, isNot(same(resting)));
    expect(apart.getBounds(), resting.getBounds());
  });
}
