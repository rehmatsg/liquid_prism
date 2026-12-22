import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

double? _capturePixelRatio;

@internal
T prismWithCapturePixelRatio<T>(double? pixelRatio, T Function() body) {
  final previous = _capturePixelRatio;
  _capturePixelRatio = pixelRatio;
  try {
    return body();
  } finally {
    _capturePixelRatio = previous;
  }
}

@internal
Matrix4 compositedTransform(Layer layer) {
  final path = <Layer>[layer];
  for (Layer? ancestor = layer.parent; ancestor != null;) {
    path.add(ancestor);
    ancestor = ancestor.parent;
  }
  final captureScale = _capturePixelRatio;
  final transform = captureScale != null && path.last is! TransformLayer
      ? Matrix4.diagonal3Values(captureScale, captureScale, 1)
      : Matrix4.identity();
  for (var index = path.length - 1; index > 0; index--) {
    (path[index] as ContainerLayer).applyTransform(path[index - 1], transform);
  }
  return transform;
}

/// The path [layer] clips its children to, or null if it clips nothing.
@internal
Path? clipOf(Layer layer) => switch (layer) {
  ClipRectLayer(:final clipRect?) => Path()..addRect(clipRect),
  ClipRRectLayer(:final clipRRect?) => Path()..addRRect(clipRRect),
  ClipRSuperellipseLayer(:final clipRSuperellipse?) =>
    Path()..addRSuperellipse(clipRSuperellipse),
  ClipPathLayer(:final clipPath?) => clipPath,
  _ => null,
};

@internal
Path? compositedAncestorClip(Layer layer) {
  final toLocal = Matrix4.tryInvert(compositedTransform(layer));
  if (toLocal == null) return Path();
  Path? result;
  var shaped = false;
  for (
    Layer? ancestor = layer.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    final path = clipOf(ancestor);
    if (path != null) {
      shaped |= ancestor is! ClipRectLayer;
      final transform = toLocal.clone()
        ..multiply(compositedTransform(ancestor));
      final local = path.transform(transform.storage);
      result = result == null
          ? local
          : Path.combine(PathOperation.intersect, result, local);
    }
    if (isolates(ancestor)) break;
  }
  return shaped ? result : null;
}

@internal
Layer? isolatingAncestor(Layer layer) {
  for (
    Layer? ancestor = layer.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    if (isolates(ancestor)) return ancestor;
  }
  return null;
}

/// Whether glass at [layer] has no usable backdrop in the pass it draws into.
///
/// A layer that opens its own pass still gives glass a backdrop when the
/// page behind the glass is painted inside that pass first. The glass is cut
/// off only when nothing is painted before it there, or when the pass is
/// moved after it is drawn ([movedAfterRaster]). A fade that another glass
/// surface puts around its own content never cuts glass off.
@internal
bool isolatedFromBackdrop(
  Layer layer, {
  required Rect root,
  required bool movedAfterRaster,
  required bool Function(Layer layer) isGlass,
  required bool Function(Layer layer) isGlassContent,
}) {
  for (
    Layer? ancestor = layer.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    if (!isolates(ancestor)) continue;
    for (var above = ancestor.parent; above != null; above = above.parent) {
      if (isGlassContent(above)) return false;
    }
    if (movedAfterRaster) return true;
    final painted = _paintedBefore(layer, ancestor as ContainerLayer, isGlass);
    if (painted == null) return true;
    if (ancestor is! ImageFilterLayer && !_covers(painted, root)) return true;
  }
  return false;
}

bool _covers(Rect painted, Rect root) =>
    painted.left <= root.left + 1 &&
    painted.top <= root.top + 1 &&
    painted.right >= root.right - 1 &&
    painted.bottom >= root.bottom - 1;

Rect? _paintedBefore(
  Layer target,
  ContainerLayer within,
  bool Function(Layer layer) isGlass,
) {
  Rect? bounds;
  void collect(Layer layer) {
    if (isGlass(layer)) return;
    if (layer is PictureLayer) {
      final rect = MatrixUtils.transformRect(
        compositedTransform(layer),
        layer.canvasBounds,
      );
      bounds = bounds?.expandToInclude(rect) ?? rect;
    } else if (layer is ContainerLayer) {
      for (
        var child = layer.firstChild;
        child != null;
        child = child.nextSibling
      ) {
        collect(child);
      }
    }
  }

  var node = target;
  while (node != within) {
    for (
      var sibling = node.previousSibling;
      sibling != null;
      sibling = sibling.previousSibling
    ) {
      collect(sibling);
    }
    final parent = node.parent;
    if (parent == null) break;
    node = parent;
  }
  return bounds;
}

/// Whether [layer] opens its own pass, which hides the backdrop from glass.
@internal
bool isolates(Layer layer) => switch (layer) {
  OpacityLayer(:final alpha) => alpha != null && alpha < 255,
  ImageFilterLayer() ||
  ShaderMaskLayer() ||
  ColorFilterLayer() ||
  BackdropFilterLayer() => true,
  ClipRectLayer(:final clipBehavior) ||
  ClipRRectLayer(:final clipBehavior) ||
  ClipRSuperellipseLayer(:final clipBehavior) ||
  ClipPathLayer(
    :final clipBehavior,
  ) => clipBehavior == Clip.antiAliasWithSaveLayer,
  _ => false,
};

@internal
bool transformedAfterRaster({
  required Matrix4 composited,
  required Offset paintOffset,
  required Matrix4 global,
  required double pixelRatio,
  required Rect bounds,
  double tolerance = 0.5,
}) {
  for (final corner in [
    bounds.topLeft,
    bounds.topRight,
    bounds.bottomLeft,
    bounds.bottomRight,
  ]) {
    final raster = MatrixUtils.transformPoint(composited, corner + paintOffset);
    final laidOut = MatrixUtils.transformPoint(global, corner) * pixelRatio;
    if ((raster - laidOut).distance > tolerance) return true;
  }
  return false;
}

/// Shrinks [rect] to the whole device pixels it covers under [toDevice].
@internal
Rect? pixelAlignedInterior(Rect rect, Matrix4 toDevice) {
  final m = toDevice.storage;
  if (m[1] != 0 || m[4] != 0 || m[3] != 0 || m[7] != 0 || m[15] != 1) {
    return null;
  }
  final sx = m[0];
  final sy = m[5];
  if (sx <= 0 || sy <= 0) return null;
  const slack = 1e-3;
  final left = (rect.left * sx + m[12] - slack).ceilToDouble();
  final top = (rect.top * sy + m[13] - slack).ceilToDouble();
  final right = (rect.right * sx + m[12] + slack).floorToDouble();
  final bottom = (rect.bottom * sy + m[13] + slack).floorToDouble();
  if (right <= left || bottom <= top) return null;
  return Rect.fromLTRB(
    (left - m[12]) / sx,
    (top - m[13]) / sy,
    (right - m[12]) / sx,
    (bottom - m[13]) / sy,
  );
}

/// Moves a vertical split at [x] onto the nearest device pixel boundary.
@internal
double pixelAlignedSplit(double x, Matrix4 toDevice) {
  final m = toDevice.storage;
  final sx = m[0];
  if (m[1] != 0 || m[4] != 0 || sx <= 0) return x;
  return ((x * sx + m[12]).roundToDouble() - m[12]) / sx;
}
