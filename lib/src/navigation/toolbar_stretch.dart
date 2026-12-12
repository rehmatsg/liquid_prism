import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';

@internal
Offset? toolbarCenter(GlobalKey? key) {
  final box = key?.currentContext?.findRenderObject();
  return box is RenderBox && box.attached && box.hasSize && !box.size.isEmpty
      ? box.localToGlobal(box.size.center(Offset.zero))
      : null;
}

@internal
typedef ToolbarMotion = ({
  GlobalKey? anchor,
  double progress,
  double initialScale,
  double pulse,
});

@internal
class ToolbarStretch extends SingleChildRenderObjectWidget {
  const new({required super.key, required this.motion, required super.child});

  final ToolbarMotion motion;

  @override
  RenderToolbarStretch createRenderObject(BuildContext context) =>
      RenderToolbarStretch(motion);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderToolbarStretch renderObject,
  ) {
    renderObject.updateMotion(motion);
  }
}

@internal
class RenderToolbarStretch extends RenderProxyBox {
  new(this._motion);

  ToolbarMotion _motion;
  Offset? _lastAnchor;

  void updateMotion(ToolbarMotion value) {
    if (value == _motion) return;
    if (value.anchor != _motion.anchor) _lastAnchor = null;
    _motion = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  bool get _identity =>
      _motion.anchor == null &&
      _motion.pulse == 0 &&
      (_motion.progress == 1 || _motion.initialScale == 1);

  Matrix4 _paintTransform() {
    final (:anchor, :progress, :initialScale, :pulse) = _motion;
    final center = size.center(Offset.zero);
    _lastAnchor = toolbarCenter(anchor) ?? _lastAnchor;
    final source = _lastAnchor;
    final stretch = anchor == null
        ? prismMaterializeStretch(progress, initialScale)
        : prismMatchedStretch(
            progress: progress,
            scale: initialScale,
            from: source == null ? center : globalToLocal(source),
            centre: center,
          );
    final scale = math.max(.01, stretch.scaleX * (1 + pulse));
    final shift = stretch.offset + center * (1 - scale);
    return Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(shift.dx, shift.dy, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_identity) {
      layer = null;
      super.paint(context, offset);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _paintTransform(),
        super.paint,
        oldLayer: layer as TransformLayer?,
      );
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (!_identity) transform.multiply(_paintTransform());
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _identity
      ? super.hitTestChildren(result, position: position)
      : result.addWithPaintTransform(
          transform: _paintTransform(),
          position: position,
          hitTest: (result, position) =>
              super.hitTestChildren(result, position: position),
        );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('progress', _motion.progress))
      ..add(DoubleProperty('initialScale', _motion.initialScale))
      ..add(DoubleProperty('pulse', _motion.pulse, defaultValue: 0))
      ..add(
        FlagProperty(
          'hasAnchor',
          value: _motion.anchor != null,
          ifTrue: 'matched',
        ),
      );
  }
}
