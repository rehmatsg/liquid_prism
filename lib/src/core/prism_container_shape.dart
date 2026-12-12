import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';

export 'package:liquid_prism/src/core/prism_glass.dart'
    show PrismContainer, PrismContainerBox;

/// Publishes the shape that concentric shapes inside [child] follow.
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

  PrismContainer? get _source => PrismContainer.sourceOf(_shape, _container);

  void _follow(PrismShape shape, PrismContainer? container) {
    if (attached) _source?.removeDependant(this);
    _shape = shape;
    _container = container;
    if (attached) _source?.addDependant(this);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _source?.addDependant(this);
  }

  @override
  void detach() {
    _source?.removeDependant(this);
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
