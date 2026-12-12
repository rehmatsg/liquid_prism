part of 'surface_render.dart';

@internal
class PrismExteriorShadow extends CustomPainter {
  const new(
    this.shape, {
    required this.strength,
    required this.nativeControl,
    this.hdrSurface = false,
  });
  final PrismShape shape;
  final double strength;
  final bool nativeControl;
  final bool hdrSurface;

  static double _sigma(
    PrismShape shape,
    Size size,
    bool nativeControl,
    bool hdrSurface,
  ) => nativeControl
      ? NativeGlassShadow.control.radius * (2 / 3)
      : hdrSurface
      ? NativeGlassShadow.resolve(
              shape.rect(size).shortestSide,
              dark: false,
            ).radius *
            (2 / 3)
      : math.min(shape.rect(size).shortestSide * 0.1, 20);
  static double _drop(
    PrismShape shape,
    Size size,
    bool nativeControl,
    bool hdrSurface,
  ) => nativeControl || hdrSurface
      ? NativeGlassShadow.offset - (hdrSurface ? 1 / 3 : 0)
      : math.min(shape.rect(size).shortestSide * 0.1, 9);

  static double extent(
    PrismShape shape,
    Size size, {
    required bool nativeControl,
    bool hdrSurface = false,
  }) => math.max(
    48,
    _drop(shape, size, nativeControl, hdrSurface) +
        _sigma(shape, size, nativeControl, hdrSurface) * 3,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0) return;
    final rect = Offset.zero & size;
    final outline = shape.path(size);
    final extent = shape.rect(size).shortestSide;
    final sigma = _sigma(shape, size, nativeControl, hdrSurface);
    final drop = _drop(shape, size, nativeControl, hdrSurface);
    final opacity = nativeControl
        ? NativeGlassShadow.control.opacity * NativeGlassShadow.colorAlpha
        : hdrSurface
        ? NativeGlassShadow.resolve(extent, dark: false).opacity *
              NativeGlassShadow.colorAlpha
        : math.min(0.123 * math.pow(extent / 160, 2), 0.14);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(
            rect.inflate(
              PrismExteriorShadow.extent(
                shape,
                size,
                nativeControl: nativeControl,
                hdrSurface: hdrSurface,
              ),
            ),
          )
          ..addPath(outline, Offset.zero),
      );
    if (opacity > 0.002) {
      _drawOutline(
        canvas,
        rect,
        Offset(0, drop),
        Paint()
          ..color = Color.from(
            alpha: opacity * strength,
            red: 0,
            green: 0,
            blue: 0,
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }
    if (!nativeControl && !hdrSurface) {
      _drawOutline(
        canvas,
        rect,
        const Offset(0, 1),
        Paint()
          ..color = const Color(0x06000000)
              .withValues(alpha: (6 / 255) * strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      _drawOutline(
        canvas,
        rect,
        const Offset(0, 3),
        Paint()
          ..color = const Color(0x05000000)
              .withValues(alpha: (5 / 255) * strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.restore();
  }

  void _drawOutline(Canvas canvas, Rect rect, Offset shift, Paint paint) {
    final bounds = shape.rect(rect.size).shift(shift);
    if (shape.contour != PrismContour.box) {
      canvas.drawPath(shape.path(rect.size).shift(shift), paint);
    } else if (shape.isSmooth && shape.radius > 0) {
      canvas.drawRSuperellipse(
        BorderRadius.circular(shape.effectiveRadius(rect.size))
            .toRSuperellipse(bounds),
        paint,
      );
    } else if (shape.isSmooth) {
      canvas.drawRect(bounds, paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          bounds,
          Radius.circular(shape.radius),
        ).scaleRadii(),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PrismExteriorShadow oldDelegate) =>
      shape != oldDelegate.shape ||
      strength != oldDelegate.strength ||
      nativeControl != oldDelegate.nativeControl ||
      hdrSurface != oldDelegate.hdrSurface;
}

@internal
class PrismOpaqueRim extends CustomPainter {
  const new(this.shape, {required this.dark});
  final PrismShape shape;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = shape.rect(size);
    if (bounds.isEmpty) return;
    final (edge, side) = NativeOpaqueGlass.rim(dark: dark);
    final reach = (shape.effectiveRadius(size) / bounds.height).clamp(0.0, .5);
    canvas.drawPath(
      shape.path(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = NativeOpaqueGlass.rimWidth
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [edge, side, side, edge],
          stops: [0, reach, 1 - reach, 1],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(PrismOpaqueRim oldDelegate) =>
      shape != oldDelegate.shape || dark != oldDelegate.dark;
}

@internal
class PrismFace extends CustomPainter {
  const new(
    this.shape, {
    required this.color,
    required this.side,
    required this.textDirection,
  });
  final PrismShape shape;
  final Color color;
  final BorderSide side;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    ShapeDecoration(
        color: color,
        shape: shape.border(side),
      ).createBoxPainter(() {})
      ..paint(
        canvas,
        Offset.zero,
        ImageConfiguration(size: size, textDirection: textDirection),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(PrismFace oldDelegate) =>
      shape != oldDelegate.shape ||
      color != oldDelegate.color ||
      side != oldDelegate.side ||
      textDirection != oldDelegate.textDirection;
}

@internal
mixin PrismPaintStretch on RenderBox {
  PrismStretchTransform get stretch => _stretch;
  PrismStretchTransform _stretch = PrismStretchTransform.identity;

  PrismStretchTransform get held => _held;
  PrismStretchTransform _held = PrismStretchTransform.identity;
  set held(PrismStretchTransform value) {
    if (value == _held) return;
    _held = value;
    markNeedsPaint();
  }

  PrismPresenceGeometry? get geometry => _geometry;
  PrismPresenceGeometry? _geometry;
  set geometry(PrismPresenceGeometry? value) {
    if (value == _geometry) return;
    _geometry = value;
    markNeedsPaint();
  }

  Listenable? get presence => _presence;
  Listenable? _presence;
  set presence(Listenable? value) {
    if (value == _presence) return;
    if (attached) _presence?.removeListener(markNeedsPaint);
    _presence = value;
    if (attached) _presence?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _presence?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _presence?.removeListener(markNeedsPaint);
    super.detach();
  }

  void resolveStretch() {
    final entering = _geometry?.stretchFor(this);
    _stretch = entering == null
        ? _held
        : PrismStretchTransform(
            scaleX: _held.scaleX * entering.scaleX,
            scaleY: _held.scaleY * entering.scaleY,
            offset: _held.offset + entering.offset,
          );
  }
}

@internal
class PrismStretchBox extends SingleChildRenderObjectWidget {
  const new({
    super.key,
    required this.held,
    required this.geometry,
    required this.presence,
    super.child,
  });

  final PrismStretchTransform held;
  final PrismPresenceGeometry? geometry;
  final Listenable? presence;

  @override
  RenderPrismStretchBox createRenderObject(BuildContext context) =>
      RenderPrismStretchBox()
        ..held = held
        ..geometry = geometry
        ..presence = presence;

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismStretchBox renderObject,
  ) {
    renderObject
      ..held = held
      ..geometry = geometry
      ..presence = presence;
  }
}

@internal
class RenderPrismStretchBox extends RenderProxyBox with PrismPaintStretch {
  Matrix4? _matrix;

  @override
  void paint(PaintingContext context, Offset offset) {
    resolveStretch();
    final matrix = _matrix = _stretch.isIdentity
        ? null
        : _stretch.matrixFor(size);
    if (matrix == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      matrix,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final matrix = _matrix;
    if (matrix != null) transform.multiply(matrix);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _matrix,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismStretchTransform>(
          'held',
          held,
          defaultValue: PrismStretchTransform.identity,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismStretchTransform>(
          'stretch',
          stretch,
          defaultValue: PrismStretchTransform.identity,
        ),
      );
  }
}
