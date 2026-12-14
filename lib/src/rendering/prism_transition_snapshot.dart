import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart'
    show PrismGroupScope, PrismUnionScope;
import 'package:liquid_prism/src/rendering/layer_transform.dart'
    show prismWithCapturePixelRatio;

/// Paints [child] as one still image while [snapshotting], keeping Liquid Glass
/// surfaces aligned during whole-page scale, translation, or opacity
/// transitions.
///
/// Place plain animating ancestors (`Transform` without `filterQuality`,
/// `FractionalTranslation`, `Opacity`, clips) *above* this widget. While
/// [snapshotting] is true, [child] is captured once unscaled and the ancestors
/// move and scale that raster sampled at [filterQuality], keeping text glyphs
/// stable instead of re-hinting every frame while hit-testing follows the
/// ancestors live.
///
/// Liquid Glass shaders sample their backdrop in scene coordinates using
/// `getTransformTo(null)` and composited layer transforms. Because Flutter
/// captures a `SnapshotWidget` into a detached offscreen scene rooted at this
/// widget's top-left, [PrismTransitionSnapshot] reports itself as the transform
/// origin and supplies the capture's device pixel ratio while the raster is
/// taken, restoring full ancestor transforms for live painting, platform-view
/// fallbacks, and hit-testing.
///
/// Requires an ancestor `MediaQuery`. Outer `PrismGroup` and `PrismUnion`
/// scopes are shadowed at the snapshot boundary so glass surfaces inside
/// [child] capture independently of the surrounding scene; backdrops from
/// routes behind [child] are not included in the captured image. If [child]
/// contains a `PrismScaffold` whose toolbars participate in route Hero flights
/// during the same transition, wrap [child] in `HeroMode(enabled: false)` so
/// toolbars stay inside the snapshot.
///
/// ```dart
/// Transform.scale(
///   scale: scale,
///   child: PrismTransitionSnapshot(
///     snapshotting: isAnimating,
///     child: page,
///   ),
/// )
/// ```
///
/// {@category Surfaces & Glass}
class PrismTransitionSnapshot extends StatefulWidget {
  /// Creates a glass-safe snapshot wrapper around [child].
  const new({
    super.key,
    required this.snapshotting,
    required this.child,
    this.filterQuality = FilterQuality.medium,
  });

  /// Whether [child] is painted as a captured still image.
  ///
  /// Switching from false to true captures a fresh image; switching back to
  /// false discards the raster and resumes live painting.
  final bool snapshotting;

  /// Sampling quality used when ancestors scale or move the captured image.
  final FilterQuality filterQuality;

  /// Page or subtree to snapshot while [snapshotting] is true.
  final Widget child;

  @override
  State<PrismTransitionSnapshot> createState() =>
      _PrismTransitionSnapshotState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'snapshotting',
          value: snapshotting,
          ifTrue: 'snapshotting',
        ),
      )
      ..add(
        EnumProperty<FilterQuality>(
          'filterQuality',
          filterQuality,
          defaultValue: FilterQuality.medium,
        ),
      );
  }
}

class _CaptureState {
  bool capturing = false;
}

class _PrismTransitionSnapshotState extends State<PrismTransitionSnapshot> {
  final _captureState = _CaptureState();
  late final SnapshotController _controller = SnapshotController(
    allowSnapshotting: widget.snapshotting,
  );
  late final _SnapshotImagePainter _painter = _SnapshotImagePainter(
    widget.filterQuality,
    _captureState,
  );

  @override
  void didUpdateWidget(PrismTransitionSnapshot oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.allowSnapshotting = widget.snapshotting;
    _painter.filterQuality = widget.filterQuality;
  }

  @override
  void dispose() {
    _controller.dispose();
    _painter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return _CaptureOrigin(
      controller: _controller,
      captureState: _captureState,
      pixelRatio: pixelRatio,
      child: PrismGroupScope(
        data: null,
        child: PrismUnionScope(
          id: null,
          child: SnapshotWidget(
            controller: _controller,
            painter: _painter,
            mode: SnapshotMode.permissive,
            autoresize: true,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _CaptureOrigin extends SingleChildRenderObjectWidget {
  const new({
    required this.controller,
    required this.captureState,
    required this.pixelRatio,
    required super.child,
  });

  final SnapshotController controller;
  final _CaptureState captureState;
  final double pixelRatio;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderCaptureOrigin(controller, captureState, pixelRatio);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCaptureOrigin renderObject,
  ) {
    renderObject
      ..controller = controller
      ..captureState = captureState
      ..pixelRatio = pixelRatio;
  }
}

class _RenderCaptureOrigin extends RenderProxyBox {
  new(this._controller, this._captureState, this._pixelRatio);

  SnapshotController _controller;
  SnapshotController get controller => _controller;
  set controller(SnapshotController value) {
    if (identical(_controller, value)) return;
    _controller = value;
    markNeedsPaint();
  }

  _CaptureState _captureState;
  _CaptureState get captureState => _captureState;
  set captureState(_CaptureState value) {
    if (identical(_captureState, value)) return;
    _captureState = value;
    markNeedsPaint();
  }

  double _pixelRatio;
  double get pixelRatio => _pixelRatio;
  set pixelRatio(double value) {
    if (_pixelRatio == value) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_controller.allowSnapshotting) {
      super.paint(context, offset);
      return;
    }
    final previous = _captureState.capturing;
    _captureState.capturing = true;
    try {
      prismWithCapturePixelRatio(
        _pixelRatio,
        () => super.paint(context, offset),
      );
    } finally {
      _captureState.capturing = previous;
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_captureState.capturing) {
      transform.setIdentity();
      return;
    }
    super.applyPaintTransform(child, transform);
  }
}

class _SnapshotImagePainter extends SnapshotPainter {
  new(this._filterQuality, this._captureState);

  final _CaptureState _captureState;
  late final Paint _paint = Paint()..filterQuality = _filterQuality;

  FilterQuality _filterQuality;
  FilterQuality get filterQuality => _filterQuality;
  set filterQuality(FilterQuality value) {
    if (value == _filterQuality) return;
    _filterQuality = value;
    _paint.filterQuality = value;
    notifyListeners();
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) {
    final previous = _captureState.capturing;
    _captureState.capturing = false;
    try {
      prismWithCapturePixelRatio(null, () => painter(context, offset));
    } finally {
      _captureState.capturing = previous;
    }
  }

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) {
    context.canvas.drawImageRect(
      image,
      Offset.zero & sourceSize,
      offset & size,
      _paint,
    );
  }

  @override
  bool shouldRepaint(_SnapshotImagePainter oldPainter) =>
      oldPainter._filterQuality != _filterQuality;
}
