import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Where a callout sits relative to its target.
@internal
enum CalloutSide { above, below, left, right }

/// Places a callout beside its target and points its arrow at it.
///
/// Everything follows from the size of the body, so the outline, the position
/// and the point it grows from agree in the frame the body is laid out in.
@internal
@immutable
class CalloutGeometry {
  const new({
    required this.target,
    required this.bounds,
    required this.arrow,
    required this.radius,
    this.gap = 0,
    this.preferred,
  });

  static const double _leastRadius = 14;

  /// Reach of the arrow's curved shoulders past its base.
  static const double shoulder = 5;

  /// Target and room, in the same coordinates.
  final Rect target;
  final Rect bounds;

  /// Base and height of the arrow; [Size.zero] for none.
  final Size arrow;
  final double radius;
  final double gap;
  final CalloutSide? preferred;

  /// Space the arrow takes on whichever side it is on.
  double get inset => arrow.height;

  double get _reach => arrow.height + gap;
  double get _roomAbove => target.top - _reach - bounds.top;
  double get _roomBelow => bounds.bottom - target.bottom - _reach;
  double get _roomLeft => target.left - _reach - bounds.left;
  double get _roomRight => bounds.right - target.right - _reach;

  /// The most a body may take.
  Size get room => Size(
    math.max(0, bounds.width),
    math.max(0, math.max(_roomAbove, _roomBelow)),
  );

  bool _fits(CalloutSide side, Size body) => switch (side) {
    CalloutSide.above => body.height <= _roomAbove,
    CalloutSide.below => body.height <= _roomBelow,
    CalloutSide.left => body.width <= _roomLeft && body.height <= bounds.height,
    CalloutSide.right =>
      body.width <= _roomRight && body.height <= bounds.height,
  };

  CalloutSide sideOf(Size body) {
    for (final side in [
      ?preferred,
      CalloutSide.below,
      CalloutSide.above,
      CalloutSide.right,
      CalloutSide.left,
    ]) {
      if (_fits(side, body)) return side;
    }
    return _roomBelow >= _roomAbove ? CalloutSide.below : CalloutSide.above;
  }

  /// The body's place, its side, and the arrow's point.
  ({Rect body, CalloutSide side, Offset tip}) place(Size body) {
    final side = sideOf(body);
    double along(double centre, double extent, double least, double most) =>
        (centre - extent / 2).clamp(least, math.max(least, most - extent));
    final centre = target.center;
    final origin = switch (side) {
      CalloutSide.above => Offset(
        along(centre.dx, body.width, bounds.left, bounds.right),
        target.top - _reach - body.height,
      ),
      CalloutSide.below => Offset(
        along(centre.dx, body.width, bounds.left, bounds.right),
        target.bottom + _reach,
      ),
      CalloutSide.left => Offset(
        target.left - _reach - body.width,
        along(centre.dy, body.height, bounds.top, bounds.bottom),
      ),
      CalloutSide.right => Offset(
        target.right + _reach,
        along(centre.dy, body.height, bounds.top, bounds.bottom),
      ),
    };
    final rect = origin & body;
    double pointed(double centre, double start, double end) {
      final edge = _leastRadius + arrow.width / 2 + shoulder;
      final middle = (start + end) / 2;
      return centre.clamp(
        math.min(middle, start + edge),
        math.max(middle, end - edge),
      );
    }

    final tip = switch (side) {
      CalloutSide.above => Offset(
        pointed(centre.dx, rect.left, rect.right),
        rect.bottom + arrow.height,
      ),
      CalloutSide.below => Offset(
        pointed(centre.dx, rect.left, rect.right),
        rect.top - arrow.height,
      ),
      CalloutSide.left => Offset(
        rect.right + arrow.height,
        pointed(centre.dy, rect.top, rect.bottom),
      ),
      CalloutSide.right => Offset(
        rect.left - arrow.height,
        pointed(centre.dy, rect.top, rect.bottom),
      ),
    };
    return (body: rect, side: side, tip: tip);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalloutGeometry &&
          other.target == target &&
          other.bounds == bounds &&
          other.arrow == arrow &&
          other.radius == radius &&
          other.gap == gap &&
          other.preferred == preferred;

  @override
  int get hashCode =>
      Object.hash(target, bounds, arrow, radius, gap, preferred);
}

/// Outline of [body] with one arrow whose point is [tip].
@internal
Path calloutPath(
  Rect body, {
  required CalloutSide side,
  required Offset tip,
  required Size arrow,
  required double radius,
}) {
  final r = math.min(radius, body.shortestSide / 2);
  if (arrow.isEmpty) {
    return Path()..addRSuperellipse(
      RSuperellipse.fromRectAndRadius(body, Radius.circular(r)),
    );
  }
  final half = arrow.width / 2 + CalloutGeometry.shoulder;
  final horizontal = side == CalloutSide.above || side == CalloutSide.below;
  final at = horizontal ? tip.dx - body.left : tip.dy - body.top;
  final length = horizontal ? body.width : body.height;
  Radius near(double room) => Radius.circular(
    math.min(r, math.max(math.min(r, CalloutGeometry._leastRadius), room)),
  );
  final before = near(at - half);
  final after = near(length - at - half);
  final all = Radius.circular(r);
  final box = Path()
    ..addRSuperellipse(
      RSuperellipse.fromRectAndCorners(
        body,
        topLeft: switch (side) {
          CalloutSide.below || CalloutSide.right => before,
          _ => all,
        },
        topRight: switch (side) {
          CalloutSide.below => after,
          CalloutSide.left => before,
          _ => all,
        },
        bottomLeft: switch (side) {
          CalloutSide.above => before,
          CalloutSide.right => after,
          _ => all,
        },
        bottomRight: switch (side) {
          CalloutSide.above || CalloutSide.left => after,
          _ => all,
        },
      ),
    );
  final turn = switch (side) {
    CalloutSide.below => 0.0,
    CalloutSide.left => math.pi / 2,
    CalloutSide.above => math.pi,
    CalloutSide.right => -math.pi / 2,
  };
  final matrix = Matrix4.translationValues(tip.dx, tip.dy, 0)..rotateZ(turn);
  return Path.combine(
    PathOperation.union,
    box,
    _arrow(arrow).transform(matrix.storage),
  );
}

/// An arrow pointing up at the origin, with a soft point and curved shoulders.
///
/// It overlaps the body slightly so that the two join without a seam.
Path _arrow(Size arrow) {
  const overlap = 1.0;
  const shoulder = CalloutGeometry.shoulder;
  final half = arrow.width / 2;
  final height = arrow.height;
  final slope = Offset(half, height) / math.sqrt(half * half + height * height);
  final soft = math.min(3.5, height / 3);
  final sharp = -slope.dy * soft / 2;
  final point = slope * soft;
  final foot = Offset(half, height) - slope * shoulder;
  return Path()
    ..moveTo(-half - shoulder, height + overlap)
    ..lineTo(-half - shoulder, height)
    ..quadraticBezierTo(-half, height, -foot.dx, foot.dy)
    ..lineTo(-point.dx, point.dy + sharp)
    ..quadraticBezierTo(0, sharp, point.dx, point.dy + sharp)
    ..lineTo(foot.dx, foot.dy)
    ..quadraticBezierTo(half, height, half + shoulder, height)
    ..lineTo(half + shoulder, height + overlap)
    ..close();
}

/// Outline of a callout for a box that leaves [CalloutGeometry.inset] around
/// the body for the arrow.
@internal
@immutable
class CalloutBorder extends ShapeBorder {
  const new(this.geometry);

  final CalloutGeometry geometry;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final body = rect.deflate(geometry.inset);
    if (body.width <= 0 || body.height <= 0) return Path()..addRect(rect);
    final placed = geometry.place(body.size);
    return calloutPath(
      body,
      side: placed.side,
      tip: placed.tip - placed.body.topLeft + body.topLeft,
      arrow: geometry.arrow,
      radius: geometry.radius,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is CalloutBorder && other.geometry == geometry;

  @override
  int get hashCode => geometry.hashCode;
}

/// Outline of a card with an arrow at [alignment] along one side.
@internal
@immutable
class CalloutCardBorder extends ShapeBorder {
  const new({
    required this.side,
    required this.alignment,
    required this.arrow,
    required this.radius,
  });

  final CalloutSide side;

  /// Place of the arrow along its side, from -1 to 1.
  final double alignment;
  final Size arrow;
  final double radius;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final body = switch (side) {
      CalloutSide.below => EdgeInsets.only(top: arrow.height),
      CalloutSide.above => EdgeInsets.only(bottom: arrow.height),
      CalloutSide.left => EdgeInsets.only(right: arrow.height),
      CalloutSide.right => EdgeInsets.only(left: arrow.height),
    }.deflateRect(rect);
    if (body.width <= 0 || body.height <= 0) return Path()..addRect(rect);
    final edge = radius + arrow.width / 2 + CalloutGeometry.shoulder;
    double at(double start, double extent) {
      final room = math.max<double>(0, extent - 2 * edge);
      return start + (extent - room) / 2 + room * (alignment + 1) / 2;
    }

    return calloutPath(
      body,
      side: side,
      tip: switch (side) {
        CalloutSide.below => Offset(at(body.left, body.width), rect.top),
        CalloutSide.above => Offset(at(body.left, body.width), rect.bottom),
        CalloutSide.left => Offset(rect.right, at(body.top, body.height)),
        CalloutSide.right => Offset(rect.left, at(body.top, body.height)),
      },
      arrow: arrow,
      radius: radius,
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is CalloutCardBorder &&
      other.side == side &&
      other.alignment == alignment &&
      other.arrow == arrow &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(side, alignment, arrow, radius);
}

/// Lays a callout's box out in the room [geometry] has for it.
@internal
class CalloutLayout extends SingleChildLayoutDelegate {
  const new({required this.geometry, required this.maxWidth});

  final CalloutGeometry geometry;

  /// Widest body.
  final double maxWidth;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = geometry.room;
    final around = 2 * geometry.inset;
    return BoxConstraints(
      maxWidth: math.min(maxWidth, room.width) + around,
      maxHeight: room.height + around,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final inset = geometry.inset;
    final body = Size(
      math.max(0, childSize.width - 2 * inset),
      math.max(0, childSize.height - 2 * inset),
    );
    return geometry.place(body).body.topLeft - Offset(inset, inset);
  }

  @override
  bool shouldRelayout(CalloutLayout old) =>
      geometry != old.geometry || maxWidth != old.maxWidth;
}

/// Scales a callout's box from the point of its arrow.
@internal
class CalloutGrowth extends SingleChildRenderObjectWidget {
  const new({
    super.key,
    required this.geometry,
    required this.progress,
    required super.child,
  });

  final CalloutGeometry geometry;
  final Animation<double> progress;

  @override
  RenderCalloutGrowth createRenderObject(BuildContext context) =>
      RenderCalloutGrowth(geometry, progress);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderCalloutGrowth renderObject,
  ) => renderObject
    ..geometry = geometry
    ..progress = progress;
}

/// Paints and hit tests its child scaled from the arrow's point.
@internal
class RenderCalloutGrowth extends RenderProxyBox {
  new(this._geometry, this._progress);

  /// Scale below which glass has no size to draw.
  static const double _least = .02;

  CalloutGeometry get geometry => _geometry;
  CalloutGeometry _geometry;
  set geometry(CalloutGeometry value) {
    if (value == _geometry) return;
    _geometry = value;
    markNeedsPaint();
  }

  Animation<double> get progress => _progress;
  Animation<double> _progress;
  set progress(Animation<double> value) {
    if (value == _progress) return;
    if (attached) _progress.removeListener(_changed);
    _progress = value;
    if (attached) _progress.addListener(_changed);
    _changed();
  }

  void _changed() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _progress.addListener(_changed);
  }

  @override
  void detach() {
    _progress.removeListener(_changed);
    super.detach();
  }

  Matrix4? get _transform {
    final scale = math.max(_least, _progress.value);
    if (scale == 1) return null;
    final inset = _geometry.inset;
    final body = Size(
      math.max(0, size.width - 2 * inset),
      math.max(0, size.height - 2 * inset),
    );
    final placed = _geometry.place(body);
    final tip = placed.tip - placed.body.topLeft + Offset(inset, inset);
    return Matrix4.translationValues(tip.dx, tip.dy, 0)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-tip.dx, -tip.dy, 0, 1);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_transform case final local?) transform.multiply(local);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void paint(PaintingContext context, Offset offset) {
    final transform = _transform;
    if (transform == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      transform,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }
}

/// Paints a card's [shape] in one color.
@internal
class CalloutFill extends CustomPainter {
  const new({required this.shape, required this.color});

  final ShapeBorder shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    shape.getOuterPath(Offset.zero & size),
    ui.Paint()..color = color,
  );

  @override
  bool shouldRepaint(CalloutFill old) =>
      shape != old.shape || color != old.color;
}
