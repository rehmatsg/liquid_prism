import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';

/// Publishes the shape that concentric shapes inside [child] follow.
///
/// {@category Surfaces & Glass}
class PrismContainerShape extends StatefulWidget {
  /// Makes [shape] the container shape of [child].
  const new({super.key, required this.shape, required this.child});

  /// Container contour; a concentric one follows its own container.
  final PrismShape shape;

  /// Subtree whose concentric shapes follow [shape].
  final Widget child;

  @override
  State<PrismContainerShape> createState() => _PrismContainerShapeState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<PrismShape>('shape', shape));
  }
}

class _PrismContainerShapeState extends State<PrismContainerShape> {
  final _container = PrismContainer();

  @override
  Widget build(BuildContext context) => PrismContainerBox(
    container: _container,
    shape: widget.shape,
    child: widget.child,
  );
}

/// Geometry a container shares with the concentric shapes inside it.
@internal
class PrismContainer {
  PrismShape _shape = PrismShape.capsule;
  PrismContainer? _outer;
  RenderBox? _box;
  final _dependants = <RenderObject>{};

  /// The attached render objects that resolve a concentric shape against this.
  @visibleForTesting
  Set<RenderObject> get debugDependants => Set.of(_dependants);

  void _changed() {
    for (final dependant in _dependants) {
      dependant.markNeedsPaint();
      if (dependant is _RenderPrismContainer) dependant.container._changed();
    }
  }

  static PrismContainer? _source(PrismShape shape, PrismContainer? container) =>
      shape.contour == PrismContour.concentric
      ? shape.boundContainer ?? container
      : null;

  /// This container's contour as it is drawn now.
  PrismShape get contour {
    final box = _box;
    return box == null ? _shape.live : resolve(_shape, _outer, box);
  }

  /// The nearest container around [context], if any.
  static PrismContainer? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_PrismContainerScope>()
      ?.container;

  /// [shape] as drawn by [box] inside [container].
  static PrismShape resolve(
    PrismShape shape,
    PrismContainer? container,
    RenderBox box,
  ) {
    final outerBox = container?._box;
    if (shape.contour != PrismContour.concentric ||
        shape.boundContainer != null ||
        container == null ||
        outerBox == null ||
        !outerBox.attached ||
        !box.attached ||
        !outerBox.hasSize ||
        !box.hasSize) {
      return shape.live;
    }
    final outer = container.contour;
    final bounds = outer.rect(outerBox.size);
    final (topLeft, topRight, bottomRight, bottomLeft) = outer.cornerRadii(
      outerBox.size,
    );
    final transform = box.getTransformTo(outerBox);
    final m = transform.storage;
    final scale = math.sqrt((m[0] * m[5] - m[1] * m[4]).abs());
    if (!(scale > 0) || !scale.isFinite) return shape.live;
    final inner = MatrixUtils.transformRect(transform, Offset.zero & box.size);
    final left = inner.left - bounds.left;
    final top = inner.top - bounds.top;
    final right = bounds.right - inner.right;
    final bottom = bounds.bottom - inner.bottom;
    double corner(double radius, double dx, double dy) => math.max(
      math.max(radius - math.max(math.max(dx, dy), 0), 0) / scale,
      shape.radius,
    );
    return PrismShape.uneven(
      topLeading: corner(topLeft, left, top),
      topTrailing: corner(topRight, right, top),
      bottomTrailing: corner(bottomRight, right, bottom),
      bottomLeading: corner(bottomLeft, left, bottom),
      smooth: switch (outer.contour) {
        PrismContour.box || PrismContour.uneven => outer.isSmooth,
        _ => true,
      },
    ).resolve(TextDirection.ltr);
  }
}

/// Makes its box the container drawn with [shape] for the subtree.
@internal
class PrismContainerBox extends StatelessWidget {
  const new({
    super.key,
    required this.container,
    required this.shape,
    required this.child,
  });

  final PrismContainer container;

  final PrismShape shape;

  final Widget child;

  @override
  Widget build(BuildContext context) => _PrismContainerRender(
    container: container,
    shape: shape.resolve(Directionality.maybeOf(context) ?? TextDirection.ltr),
    outer: PrismContainer.maybeOf(context),
    child: _PrismContainerScope(container: container, child: child),
  );
}

class _PrismContainerScope extends InheritedWidget {
  const new({required this.container, required super.child});

  final PrismContainer container;

  @override
  bool updateShouldNotify(_PrismContainerScope oldWidget) =>
      !identical(container, oldWidget.container);
}

class _PrismContainerRender extends SingleChildRenderObjectWidget {
  const new({
    required this.container,
    required this.shape,
    required this.outer,
    super.child,
  });

  final PrismContainer container;

  final PrismShape shape;

  final PrismContainer? outer;

  @override
  _RenderPrismContainer createRenderObject(BuildContext context) =>
      _RenderPrismContainer(container)..configure(shape, outer);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPrismContainer renderObject,
  ) => renderObject.configure(shape, outer);
}

class _RenderPrismContainer extends RenderProxyBox {
  new(this.container);

  final PrismContainer container;

  PrismContainer? get _source =>
      PrismContainer._source(container._shape, container._outer);

  void configure(PrismShape shape, PrismContainer? outer) {
    if (shape == container._shape && identical(outer, container._outer)) {
      return;
    }
    if (attached) _source?._dependants.remove(this);
    container
      .._shape = shape
      .._outer = outer;
    if (attached) _source?._dependants.add(this);
    container._changed();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    container._box = this;
    _source?._dependants.add(this);
  }

  @override
  void detach() {
    _source?._dependants.remove(this);
    if (identical(container._box, this)) container._box = null;
    super.detach();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismShape>('shape', container._shape))
      ..add(
        FlagProperty(
          'hasOuter',
          value: container._outer != null,
          ifTrue: 'nested',
        ),
      );
  }
}

/// Clips its child to a [PrismShape] resolved where it is drawn.
@internal
class PrismShapeClip extends StatelessWidget {
  const new({super.key, required this.shape, this.child});

  final PrismShape shape;

  final Widget? child;

  @override
  Widget build(BuildContext context) => _PrismShapeClipRender(
    shape: shape.resolve(Directionality.maybeOf(context) ?? TextDirection.ltr),
    container: PrismContainer.maybeOf(context),
    child: child,
  );
}

class _PrismShapeClipRender extends SingleChildRenderObjectWidget {
  const new({required this.shape, required this.container, super.child});

  final PrismShape shape;

  final PrismContainer? container;

  @override
  RenderPrismShapeClip createRenderObject(BuildContext context) =>
      RenderPrismShapeClip(shape, container);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismShapeClip renderObject,
  ) {
    renderObject
      ..shape = shape
      ..container = container;
  }
}

/// Clips to a shape resolved at paint, as [ClipPath] would with its path.
@internal
class RenderPrismShapeClip extends RenderProxyBox {
  new(this._shape, this._container);

  PrismShape _shape;
  PrismShape get shape => _shape;
  set shape(PrismShape value) {
    if (value == _shape) return;
    _follow(value, _container);
  }

  PrismContainer? _container;
  PrismContainer? get container => _container;
  set container(PrismContainer? value) {
    if (identical(value, _container)) return;
    _follow(_shape, value);
  }

  PrismContainer? get _source => PrismContainer._source(_shape, _container);

  void _follow(PrismShape shape, PrismContainer? container) {
    if (attached) _source?._dependants.remove(this);
    _shape = shape;
    _container = container;
    if (attached) _source?._dependants.add(this);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _source?._dependants.add(this);
  }

  @override
  void detach() {
    _source?._dependants.remove(this);
    super.detach();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismShape>('shape', _shape))
      ..add(
        FlagProperty(
          'hasContainer',
          value: _container != null,
          ifTrue: 'bound',
        ),
      );
  }

  PrismShape? _clipShape;
  Size? _clipSize;
  Path? _clip;

  Path get clip {
    final shape = PrismContainer.resolve(_shape, _container, this);
    if (_clip == null || shape != _clipShape || size != _clipSize) {
      _clipShape = shape;
      _clipSize = size;
      _clip = shape.path(size);
    }
    return _clip!;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      clip.contains(position) && super.hitTest(result, position: position);

  @override
  Rect describeApproximatePaintClip(RenderObject child) => Offset.zero & size;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      layer = null;
      return;
    }
    layer = context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      clip,
      super.paint,
      oldLayer: layer as ClipPathLayer?,
    );
  }
}
