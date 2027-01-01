import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/rendering/layer_transform.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

@internal
class PrismSurfaceContent extends InheritedWidget {
  const new({super.key, required this.frost, required super.child});

  final double? frost;

  static double? frostOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismSurfaceContent>()?.frost;

  @override
  bool updateShouldNotify(PrismSurfaceContent oldWidget) =>
      frost != oldWidget.frost;
}

@internal
class PrismSelectionHoist extends SingleChildRenderObjectWidget {
  const new({super.key, required this.fading, super.child});

  final bool fading;

  @override
  RenderPrismSelectionPass createRenderObject(BuildContext context) =>
      RenderPrismSelectionPass(fading, PrismSelectionHoistLayer.new);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismSelectionPass renderObject,
  ) => renderObject.active = fading;
}

@internal
class PrismSelectionBackdrop extends SingleChildRenderObjectWidget {
  const new({super.key, required this.hoisted, super.child});

  final bool hoisted;

  @override
  RenderPrismSelectionPass createRenderObject(BuildContext context) =>
      RenderPrismSelectionPass(hoisted, PrismSelectionLayer.new);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismSelectionPass renderObject,
  ) => renderObject.active = hoisted;
}

@internal
class RenderPrismSelectionPass extends RenderProxyBox {
  new(this._active, this._createLayer);

  final ContainerLayer Function() _createLayer;

  bool get active => _active;
  bool _active;
  set active(bool value) {
    if (value == _active) return;
    _active = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _active && child != null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_active) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final pass = layer ??= _createLayer();
    context.pushLayer(pass, super.paint, offset);
  }
}

@internal
class PrismSelectionHoistLayer extends ContainerLayer {
  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    if (_hoistOf(this) == null) _hoistFrom(this, builder);
    addChildrenToScene(builder);
  }

  void _hoistFrom(ContainerLayer parent, ui.SceneBuilder builder) {
    for (
      var child = parent.firstChild;
      child != null;
      child = child.nextSibling
    ) {
      if (child is PrismSelectionLayer) {
        child._addBackdrop(builder, this);
      } else if (child is ContainerLayer && !_providesBackdrop(child)) {
        _hoistFrom(child, builder);
      }
    }
  }
}

@internal
class PrismSelectionLayer extends ContainerLayer {
  BackdropFilterLayer? get _backdrop => switch (firstChild) {
    final BackdropFilterLayer backdrop => backdrop,
    _ => null,
  };

  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    final backdrop = _backdrop;
    if (backdrop == null || _hoistOf(this) == null) {
      addChildrenToScene(builder);
      return;
    }
    backdrop
      ..markNeedsAddToScene()
      ..addChildrenToScene(builder);
  }

  void _addBackdrop(ui.SceneBuilder builder, PrismSelectionHoistLayer hoist) {
    final filter = _backdrop?.filter;
    if (filter == null) return;
    final path = <Layer>[this];
    while (path.last != hoist) {
      path.add(path.last.parent!);
    }
    final transform = Matrix4.identity();
    var opacity = 1.0;
    var clips = 0;
    for (var i = path.length - 1; i > 0; i--) {
      final layer = path[i] as ContainerLayer;
      if (layer is OpacityLayer) opacity *= layer.alpha! / 255;
      if (clipOf(layer) case final clip?) {
        builder.pushClipPath(clip.transform(transform.storage));
        clips++;
      }
      layer.applyTransform(path[i - 1], transform);
    }
    builder
      ..pushTransform(transform.storage)
      ..pushOpacity((opacity * 255).round())
      ..pushBackdropFilter(filter);
    for (var i = 0; i < clips + 3; i++) {
      builder.pop();
    }
  }
}

PrismSelectionHoistLayer? _hoistOf(Layer layer) {
  PrismSelectionHoistLayer? hoist;
  for (
    Layer? ancestor = layer.parent;
    ancestor != null && !_providesBackdrop(ancestor);
    ancestor = ancestor.parent
  ) {
    if (ancestor is PrismSelectionHoistLayer) hoist = ancestor;
  }
  return hoist;
}

bool _providesBackdrop(Layer layer) =>
    layer is PrismSurfaceContentLayer ||
    isolates(layer) && layer is! OpacityLayer && layer is! ImageFilterLayer;
