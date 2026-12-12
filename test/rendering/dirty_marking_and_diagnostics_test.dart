import 'dart:async';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism.dart' show PrismShaderCache;
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';
import 'package:liquid_prism/testing.dart';

void main() {
  tearDown(PrismTesting.reset);

  testWidgets('RenderPrismSurface setters mark needsPaint on changes', (
    tester,
  ) async {
    final program = (await tester.runAsync(
      () => ui.FragmentProgram.fromAsset('shaders/glass.frag'),
    ))!;
    final shaderA = program.fragmentShader();
    final shaderB = program.fragmentShader();
    addTearDown(() {
      shaderA.dispose();
      shaderB.dispose();
    });

    final lightRecipe = PrismRecipe.resolve(
      PrismGlass.regular,
      Brightness.light,
      PrismRole.button,
      customOptics: false,
    );
    final darkRecipe = PrismRecipe.resolve(
      PrismGlass.regular,
      Brightness.dark,
      PrismRole.button,
      customOptics: false,
    );
    final groupA = PrismGroupData();
    addTearDown(groupA.dispose);

    await tester.pumpWidget(
      Transform.translate(
        offset: const Offset(-5000, 0),
        child: Center(
          child: SizedBox(
            width: 100,
            height: 44,
            child: PrismSurfaceRenderWidget(
              shader: shaderA,
              style: lightRecipe.optics,
              shape: PrismShape.capsule,
              recipe: lightRecipe,
              frost: const [FrostPass(4)],
              bleed: 0,
              sizedLens: false,
              press: 0,
              held: PrismStretchTransform.identity,
              geometry: null,
              presence: null,
              group: null,
              pixelRatio: 2,
            ),
          ),
        ),
      ),
    );

    final ro = tester.renderObject<RenderPrismSurface>(
      find.byType(PrismSurfaceRenderWidget),
    );
    expect(ro.debugNeedsPaint, isFalse);

    Future<void> verifyDirty(String label, void Function() mutate) async {
      mutate();
      expect(ro.debugNeedsPaint, isTrue, reason: label);
      await tester.pump();
      expect(ro.debugNeedsPaint, isFalse, reason: '$label settled');
    }

    await verifyDirty('shader', () => ro.shader = shaderB);
    await verifyDirty(
      'style',
      () => ro.style = lightRecipe.optics.copyWith(refraction: 22),
    );
    await verifyDirty('sizedLens', () => ro.sizedLens = true);
    await verifyDirty('press', () => ro.press = 0.5);
    await verifyDirty(
      'isolatedFace',
      () => ro.isolatedFace = const Color(0x88112233),
    );
    await verifyDirty('pixelRatio', () => ro.pixelRatio = 3);
    await verifyDirty('union', () => ro.union = 'u1');
    await verifyDirty('recipe', () => ro.recipe = darkRecipe);
    await verifyDirty('frost', () => ro.frost = const [FrostPass(12)]);

    ro.group = groupA;
    expect(ro.debugNeedsPaint, isTrue, reason: 'group');
    ro.group = null;
    await tester.pump();
    expect(ro.debugNeedsPaint, isFalse, reason: 'group settled');

    ro
      ..shader = shaderB
      ..sizedLens = true
      ..press = 0.5
      ..pixelRatio = 3
      ..union = 'u1'
      ..group = null
      ..recipe = darkRecipe
      ..frost = const [FrostPass(12)];
    expect(ro.debugNeedsPaint, isFalse, reason: 'unchanged setters stay clean');
  });

  testWidgets('PrismEdgeBlur marks paint dirty when pixelRatio changes', (
    tester,
  ) async {
    Future<void> pumpWithDpr(double dpr) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(devicePixelRatio: dpr),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: PrismEdgeBlur(
            edges: [
              PrismEdgeBlurStrip(
                edge: PrismEdge.top,
                extent: 40,
                sigma: 8,
                fadeColor: Color(0x22000000),
              ),
            ],
            child: SizedBox(width: 200, height: 200),
          ),
        ),
      ),
    );

    await pumpWithDpr(2);
    final edgeBlurElement = find.byType(PrismEdgeBlur);
    RenderObject? edgeRender;
    tester.element(edgeBlurElement).visitChildElements((element) {
      void walk(Element node) {
        if (node.renderObject?.runtimeType.toString() == '_RenderEdgeBlur') {
          edgeRender = node.renderObject;
          return;
        }
        node.visitChildElements(walk);
      }

      walk(element);
    });
    expect(edgeRender, isNotNull);
    expect(
      edgeRender!.toDiagnosticsNode().getProperties().map((p) => p.name),
      containsAll(['specs', 'pixelRatio', 'hasProgram', 'isolated']),
    );

    await pumpWithDpr(3);
    final pixelProp = edgeRender!
        .toDiagnosticsNode()
        .getProperties()
        .firstWhere((p) => p.name == 'pixelRatio');
    expect(pixelProp.value, 3.0);
  });

  testWidgets('deferred menu loader errors are reported in native engine', (
    tester,
  ) async {
    final platform = PrismFakeMenuPlatform();
    PrismTesting.setMenuPlatform(platform);

    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () {
              unawaited(
                PrismMenus.instance.show<Object?>(
                  context: context,
                  anchor: const PrismMenuPointAnchor(Offset(20, 20)),
                  menu: PrismMenu(
                    children: [
                      PrismMenuDeferred(
                        loader: () => throw StateError('deferred native boom'),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pump();

    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await expectLater(platform.select('Missing'), throwsStateError);
    } finally {
      FlutterError.onError = previous;
    }

    expect(errors, hasLength(1));
    expect(errors.single.library, 'liquid_prism');
    expect(errors.single.exception, isA<StateError>());
  });

  testWidgets('deferred menu loader errors are reported in fallback menu', (
    tester,
  ) async {
    final platform = PrismFakeMenuPlatform(nativeMenus: false);
    PrismTesting.setMenuPlatform(platform);

    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => CupertinoButton(
            onPressed: () {
              unawaited(
                PrismMenus.instance.show<Object?>(
                  context: context,
                  anchor: const PrismMenuPointAnchor(Offset(20, 20)),
                  menu: PrismMenu(
                    children: [
                      PrismMenuDeferred(
                        loader: () =>
                            throw StateError('deferred fallback boom'),
                      ),
                      const PrismMenuAction<String>(title: 'Keep', value: 'ok'),
                    ],
                  ),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    try {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = previous;
    }

    expect(errors, hasLength(1));
    expect(errors.single.library, 'liquid_prism');
    expect(errors.single.exception, isA<StateError>());
    expect(find.text('Keep'), findsOneWidget);
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
  });

  testWidgets('diagnostics describe value types, widgets, and render objects', (
    tester,
  ) async {
    const version = PrismOSVersion(26, 1, 2);
    expect(version, isA<Diagnosticable>());
    expect(version.toString(), '26.1.2');
    expect(
      version.toDiagnosticsNode().getProperties().map((p) => p.name),
      containsAll(['major', 'minor', 'patch']),
    );

    const divider = PrismMenuDivider();
    const presented = PrismMenuPresented(menuId: 'm1');
    const dismissed = PrismMenuDismissed(menuId: 'm1');
    expect(divider, isA<Diagnosticable>());
    expect(presented, isA<Diagnosticable>());
    expect(dismissed, isA<Diagnosticable>());
    expect(
      presented.toDiagnosticsNode().getProperties().map((p) => p.name),
      contains('menuId'),
    );
    expect(
      dismissed.toDiagnosticsNode().getProperties().map((p) => p.name),
      contains('menuId'),
    );

    const group = PrismGroup(spacing: 12, child: SizedBox.shrink());
    expect(
      group.toDiagnosticsNode().getProperties().map((p) => p.name),
      contains('spacing'),
    );

    const chrome = PrismSystemChrome(child: SizedBox.shrink());
    expect(
      chrome.toDiagnosticsNode().getProperties().map((p) => p.name),
      contains('chrome'),
    );

    const sliver = PrismSliverEdgeToEdge(sliver: SliverToBoxAdapter());
    expect(
      sliver.toDiagnosticsNode().getProperties().map((p) => p.name),
      contains('sliver'),
    );

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrismGroup(
          spacing: 10,
          child: PrismSurface(child: SizedBox(width: 80, height: 40)),
        ),
      ),
    );
    final renderNames = <String, List<String>>{};
    void collect(RenderObject object) {
      renderNames[object.runtimeType.toString()] = object
          .toDiagnosticsNode()
          .getProperties()
          .map((p) => p.name ?? '')
          .toList();
      object.visitChildren(collect);
    }

    collect(tester.renderObject(find.byType(PrismGroup)));
    expect(
      renderNames['_RenderPrismGroup'],
      containsAll(['spacing', 'members', 'batched', 'merged', 'shared']),
    );
    expect(
      renderNames['_RenderPrismContainer'],
      containsAll(['shape', 'hasOuter']),
    );
    expect(
      renderNames['RenderPrismShapeClip'],
      containsAll(['shape', 'hasContainer']),
    );
    expect(
      renderNames['RenderPrismStretchBox'],
      containsAll(['held', 'stretch']),
    );
  });

  testWidgets(
    'PrismTesting.reset clears shader cache, fill share, and platform version',
    (tester) async {
      final program = (await tester.runAsync(
        () => ui.FragmentProgram.fromAsset('shaders/glass.frag'),
      ))!;
      PrismShaderCache.debugInstall(program, null);
      PrismShaderCache.debugShaderSupported = true;
      PrismTesting.setIOSVersion(const PrismOSVersion(27, 1));
      expect(PrismPlatform.iosVersion.value, const PrismOSVersion(27, 1));
      expect(PrismShaderCache.program, same(program));

      PrismTesting.reset();

      expect(PrismShaderCache.program, isNull);
      expect(PrismShaderCache.debugShaderSupported, isNull);
      expect(PrismFillShare.debugLastLayer, isNull);
      expect(PrismPlatform.iosVersion.value, isNull);
    },
  );
}
