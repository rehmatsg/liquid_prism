import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart'
    show PrismGroupScope, PrismUnionScope;
import 'package:liquid_prism/src/rendering/layer_transform.dart'
    show compositedTransform, transformedAfterRaster;

void main() {
  testWidgets('resets paint-time getTransformTo(null) to capture origin while '
      'snapshotting, preserves DPR in compositedTransform, and restores live '
      'transforms', (tester) async {
    final paintTransforms = <Matrix4>[];
    final layerTransforms = <Matrix4>[];
    final movedChecks = <bool>[];
    const dpr = 2.625;

    Widget buildTree({
      required bool snapshotting,
      FilterQuality filterQuality = FilterQuality.medium,
      VoidCallback? onTap,
    }) => MediaQuery(
      data: const MediaQueryData(size: Size(400, 800), devicePixelRatio: dpr),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: Transform.translate(
            offset: const Offset(40, 24),
            child: Transform.scale(
              scale: 0.9,
              alignment: Alignment.topLeft,
              child: PrismTransitionSnapshot(
                snapshotting: snapshotting,
                filterQuality: filterQuality,
                child: SizedBox(
                  width: 200,
                  height: 120,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16, top: 12),
                    child: _TransformProbe(
                      pixelRatio: dpr,
                      onPaint: paintTransforms.add,
                      onLayer: (composited, moved) {
                        layerTransforms.add(composited);
                        movedChecks.add(moved);
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTap,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(buildTree(snapshotting: false));
    expect(paintTransforms, isNotEmpty);
    final live = paintTransforms.last;
    expect(live.storage[0], closeTo(0.9, 1e-5));
    expect(live.storage[5], closeTo(0.9, 1e-5));
    expect(live.storage[12], closeTo(40 + 16 * 0.9, 1e-4));
    expect(live.storage[13], closeTo(24 + 12 * 0.9, 1e-4));

    paintTransforms.clear();
    layerTransforms.clear();
    movedChecks.clear();
    var taps = 0;
    await tester.pumpWidget(
      buildTree(
        snapshotting: true,
        filterQuality: FilterQuality.high,
        onTap: () => taps++,
      ),
    );
    expect(paintTransforms, isNotEmpty);
    final captured = paintTransforms.last;
    expect(captured.storage[0], closeTo(1.0, 1e-5));
    expect(captured.storage[5], closeTo(1.0, 1e-5));
    expect(captured.storage[12], closeTo(16, 1e-4));
    expect(captured.storage[13], closeTo(12, 1e-4));

    expect(layerTransforms, isNotEmpty);
    expect(layerTransforms.last.getMaxScaleOnAxis(), closeTo(dpr, 1e-5));
    expect(movedChecks.last, isFalse);

    await tester.tapAt(const Offset(40 + 50, 24 + 40));
    expect(taps, 1);

    paintTransforms.clear();
    await tester.pumpWidget(buildTree(snapshotting: false));
    expect(paintTransforms, isNotEmpty);
    final restored = paintTransforms.last;
    expect(restored.storage[0], closeTo(0.9, 1e-5));
    expect(restored.storage[12], closeTo(40 + 16 * 0.9, 1e-4));
  });

  testWidgets('shadows enclosing PrismGroup and PrismUnion scopes', (
    tester,
  ) async {
    Object? seenGroup = const Object();
    Object? seenUnion = const Object();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(400, 800)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: PrismGroup(
            child: PrismUnion(
              id: 'outer',
              child: PrismTransitionSnapshot(
                snapshotting: true,
                child: Builder(
                  builder: (context) {
                    seenGroup = PrismGroupScope.of(context);
                    seenUnion = PrismUnionScope.of(context);
                    return const SizedBox(width: 100, height: 100);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(seenGroup, isNull);
    expect(seenUnion, isNull);
  });

  testWidgets(
    'handles RepaintBoundary, zero-to-nonzero resize, and PrismScaffold '
    'without leaking',
    (tester) async {
      Future<void> pump({
        required bool snapshotting,
        required Size size,
        FilterQuality quality = FilterQuality.medium,
      }) => tester.pumpWidget(
        CupertinoApp(
          home: PrismTheme(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox.fromSize(
                size: size,
                child: Transform.scale(
                  scale: 0.92,
                  child: PrismTransitionSnapshot(
                    snapshotting: snapshotting,
                    filterQuality: quality,
                    child: const RepaintBoundary(
                      child: PrismScaffold(
                        title: Text('Snapshot Page'),
                        body: Center(
                          child: PrismSurface(
                            child: SizedBox(width: 120, height: 48),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await pump(snapshotting: true, size: Size.zero);
      await pump(snapshotting: true, size: const Size(390, 844));
      await pump(
        snapshotting: true,
        size: const Size(390, 844),
        quality: FilterQuality.low,
      );
      await pump(snapshotting: false, size: const Size(390, 844));
      expect(tester.takeException(), isNull);
    },
  );

  test('describes snapshotting and filterQuality in diagnostics', () {
    const widget = PrismTransitionSnapshot(
      snapshotting: true,
      filterQuality: FilterQuality.high,
      child: SizedBox.shrink(),
    );
    final descriptions = [
      for (final p in widget.toDiagnosticsNode().getProperties())
        if (!p.isFiltered(DiagnosticLevel.info)) p.toString(),
    ];
    expect(descriptions, contains('snapshotting'));
    expect(descriptions, contains('filterQuality: high'));
  });
}

class _TransformProbe extends SingleChildRenderObjectWidget {
  const new({
    required this.pixelRatio,
    required this.onPaint,
    required this.onLayer,
    super.child,
  });

  final double pixelRatio;
  final ValueChanged<Matrix4> onPaint;
  final void Function(Matrix4 composited, bool movedAfterRaster) onLayer;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTransformProbe(pixelRatio, onPaint, onLayer);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderTransformProbe renderObject,
  ) {
    renderObject
      ..pixelRatio = pixelRatio
      ..onPaint = onPaint
      ..onLayer = onLayer;
  }
}

class _RenderTransformProbe extends RenderProxyBox {
  new(this.pixelRatio, this.onPaint, this.onLayer);

  double pixelRatio;
  ValueChanged<Matrix4> onPaint;
  void Function(Matrix4 composited, bool movedAfterRaster) onLayer;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final global = getTransformTo(null);
    onPaint(global);
    context.pushLayer(
      _ProbeLayer(
        paintOffset: offset,
        global: global,
        pixelRatio: pixelRatio,
        bounds: Offset.zero & size,
        onLayer: onLayer,
      ),
      super.paint,
      offset,
    );
  }
}

class _ProbeLayer extends ContainerLayer {
  new({
    required this.paintOffset,
    required this.global,
    required this.pixelRatio,
    required this.bounds,
    required this.onLayer,
  });

  final Offset paintOffset;
  final Matrix4 global;
  final double pixelRatio;
  final Rect bounds;
  final void Function(Matrix4 composited, bool movedAfterRaster) onLayer;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final composited = compositedTransform(this);
    final moved = transformedAfterRaster(
      composited: composited,
      paintOffset: paintOffset,
      global: global,
      pixelRatio: pixelRatio,
      bounds: bounds,
    );
    onLayer(composited, moved);
    addChildrenToScene(builder);
  }
}
