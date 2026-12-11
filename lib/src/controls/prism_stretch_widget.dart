import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';

/// Builder receiving the live [PrismStretchTransform] for custom layouts.
typedef PrismStretchBuilder = Widget Function(
  BuildContext context,
  PrismStretchTransform transform,
  Widget? child,
);

/// Applies reusable iOS rubber-band stretch physics to any widget.
class PrismStretch extends StatefulWidget {
  /// Creates an interactive stretch wrapper driven by pointer drag.
  const new({
    super.key,
    required this.child,
    this.physics = PrismStretchPhysics.native,
    this.alignment = Alignment.center,
    this.enabled = true,
    this.pressGrowth = false,
    this.allowLeft = true,
    this.allowRight = true,
    this.allowUp = true,
    this.allowDown = true,
    this.onStretchChanged,
    this.builder,
  }) : drag = null,
       pressed = false,
       _driven = false;

  /// Creates a stretch wrapper driven externally by a [drag] offset.
  const new driven({
    super.key,
    required Offset this.drag,
    required this.child,
    this.physics = PrismStretchPhysics.sheet,
    this.alignment = Alignment.center,
    this.pressed = false,
    this.enabled = true,
    this.allowLeft = true,
    this.allowRight = true,
    this.allowUp = true,
    this.allowDown = true,
    this.onStretchChanged,
    this.builder,
  }) : pressGrowth = false,
       _driven = true;

  /// Child widget transformed by the stretch physics.
  final Widget child;

  /// Physics model evaluating scales, drift, and springs.
  final PrismStretchPhysics physics;

  /// Anchor point that remains fixed while scaling, resolved for the text.
  final AlignmentGeometry alignment;

  /// Whether stretch deformation is active.
  final bool enabled;

  /// Whether initial pointer contact applies press scale growth.
  final bool pressGrowth;

  /// Whether a drag toward the physical left stretches the child.
  ///
  /// The stretch follows the finger on screen, so [allowLeft] and
  /// [allowRight] name physical sides in every text direction.
  final bool allowLeft;

  /// Whether a drag toward the physical right stretches the child.
  final bool allowRight;

  /// Whether upward drag stretches the child.
  final bool allowUp;

  /// Whether downward drag stretches the child.
  final bool allowDown;

  /// External drag offset for [PrismStretch.driven].
  final Offset? drag;

  /// External pressed state for [PrismStretch.driven].
  final bool pressed;

  /// Called whenever the animated [PrismStretchTransform] updates.
  final ValueChanged<PrismStretchTransform>? onStretchChanged;

  /// Optional custom builder replacing the default [Transform].
  final PrismStretchBuilder? builder;

  final bool _driven;

  @override
  State<PrismStretch> createState() => _PrismStretchState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismStretchPhysics>('physics', physics))
      ..add(DiagnosticsProperty<AlignmentGeometry>('alignment', alignment))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(DiagnosticsProperty<Offset>('drag', drag, defaultValue: null));
  }
}

class _PrismStretchState extends State<PrismStretch>
    with TickerProviderStateMixin {
  late final _scaleX = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _scaleY = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _driftX = RetargetablePrismSpring(vsync: this)..value = 0;
  late final _driftY = RetargetablePrismSpring(vsync: this)..value = 0;
  late final Listenable _animation = Listenable.merge([
    _scaleX,
    _scaleY,
    _driftX,
    _driftY,
  ]);

  bool _reduceMotion = false;
  double _pixelRatio = 1;
  int? _pointer;
  Offset? _downPosition;
  Offset _lastDrag = Offset.zero;
  VelocityTracker? _velocity;
  Size _lastSize = Size.zero;
  PrismStretchTransform _lastReported = PrismStretchTransform.identity;

  PrismStretchTransform get _current => _reduceMotion || !widget.enabled
      ? PrismStretchTransform.identity
      : PrismStretchTransform(
          scaleX: _scaleX.value,
          scaleY: _scaleY.value,
          offset: Offset(_driftX.value, _driftY.value),
        );

  @override
  void initState() {
    super.initState();
    _animation.addListener(_notify);
    _applyDrivenAfterLayout();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = prismReducedMotionOf(context);
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    if (_reduceMotion || !widget.enabled) {
      _resetImmediate();
    }
  }

  @override
  void didUpdateWidget(PrismStretch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _pointer = null;
      _downPosition = null;
      _velocity = null;
      _lastDrag = Offset.zero;
      _resetImmediate();
      return;
    }
    if (widget._driven &&
        (widget.drag != oldWidget.drag ||
            widget.pressed != oldWidget.pressed ||
            widget.physics != oldWidget.physics ||
            widget.allowLeft != oldWidget.allowLeft ||
            widget.allowRight != oldWidget.allowRight ||
            widget.allowUp != oldWidget.allowUp ||
            widget.allowDown != oldWidget.allowDown)) {
      _applyDriven();
    }
  }

  void _notify() {
    final callback = widget.onStretchChanged;
    if (callback == null) return;
    final value = _current;
    if (value != _lastReported) {
      _lastReported = value;
      callback(value);
    }
  }

  void _resetImmediate() {
    _scaleX.value = 1;
    _scaleY.value = 1;
    _driftX.value = 0;
    _driftY.value = 0;
  }

  void _setImmediate(PrismStretchTransform target) {
    _scaleX.value = target.scaleX;
    _scaleY.value = target.scaleY;
    _driftX.value = target.offset.dx;
    _driftY.value = target.offset.dy;
  }

  Offset _filterDirection(Offset raw) => Offset(
    raw.dx < 0
        ? (widget.allowLeft ? raw.dx : 0)
        : (widget.allowRight ? raw.dx : 0),
    raw.dy < 0
        ? (widget.allowUp ? raw.dy : 0)
        : (widget.allowDown ? raw.dy : 0),
  );

  Size _measureSize() {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize && !box.size.isEmpty) {
      _lastSize = box.size;
    }
    return _lastSize;
  }

  void _animateTo(
    PrismStretchTransform target, {
    required bool tracking,
    required Size size,
    Offset driftVelocity = Offset.zero,
  }) {
    if (!mounted) return;
    if (_reduceMotion || !widget.enabled) {
      _resetImmediate();
      return;
    }
    if (tracking && widget.physics.directTracking) {
      _setImmediate(target);
      return;
    }
    final spring = tracking
        ? widget.physics.trackingSpringFor(size).description
        : widget.physics.releaseSpringFor(size).description;
    final scalePrecision = PrismSettle.precision(
      pixelsPerUnit: (size.longestSide * 0.5 + 16) * _pixelRatio,
    );
    final driftPrecision = PrismSettle.precision(pixelsPerUnit: _pixelRatio);
    springPrism(_scaleX, target.scaleX, spring, precision: scalePrecision);
    springPrism(_scaleY, target.scaleY, spring, precision: scalePrecision);
    springPrism(
      _driftX,
      target.offset.dx,
      spring,
      velocity: tracking ? null : driftVelocity.dx,
      precision: driftPrecision,
    );
    springPrism(
      _driftY,
      target.offset.dy,
      spring,
      velocity: tracking ? null : driftVelocity.dy,
      precision: driftPrecision,
    );
  }

  void _applyDrivenAfterLayout() {
    if (!widget._driven) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.enabled && !_reduceMotion) {
        _applyDriven(immediate: true);
      }
    });
  }

  void _applyDriven({bool immediate = false}) {
    final size = _measureSize();
    if (size.isEmpty) return;
    final filtered = _filterDirection(widget.drag ?? Offset.zero);
    final active = widget.pressed || filtered != Offset.zero;
    final target = widget.physics.evaluate(
      size,
      filtered,
      pressed: widget.pressed,
    );
    if (immediate) {
      _setImmediate(target);
    } else {
      _animateTo(target, tracking: active, size: size);
    }
  }

  void _onDown(PointerDownEvent event) {
    if (!widget.enabled || widget._driven || _pointer != null) return;
    _pointer = event.pointer;
    _downPosition = event.position;
    _lastDrag = Offset.zero;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    if (widget.pressGrowth) {
      final size = _measureSize();
      if (!size.isEmpty) {
        final target = widget.physics.evaluate(size, Offset.zero);
        _animateTo(target, tracking: true, size: size);
      }
    }
  }

  void _onMove(PointerMoveEvent event) {
    if (_pointer != event.pointer || _downPosition == null) return;
    if (!event.synthesized) {
      _velocity?.addPosition(event.timeStamp, event.position);
    }
    final size = _measureSize();
    if (size.isEmpty) return;
    final filtered = _filterDirection(event.position - _downPosition!);
    _lastDrag = filtered;
    final target = widget.physics.evaluate(
      size,
      filtered,
      pressed: widget.pressGrowth,
    );
    _animateTo(target, tracking: true, size: size);
  }

  void _onEnd(PointerEvent event) {
    if (_pointer != event.pointer) return;
    final rawVel = _velocity?.getVelocity().pixelsPerSecond ?? Offset.zero;
    final curve = widget.physics.rubberBand ?? PrismRubberBand.sheet;
    final driftVel = widget.physics.directTracking
        ? Offset(
            (widget.physics.axes == PrismStretchAxes.vertical
                    ? 0
                    : rawVel.dx * curve.slope(_lastDrag.dx)) *
                widget.physics.driftFactor,
            (widget.physics.axes == PrismStretchAxes.horizontal
                    ? 0
                    : rawVel.dy * curve.slope(_lastDrag.dy)) *
                widget.physics.driftFactor,
          )
        : Offset(_driftX.velocity, _driftY.velocity);
    _pointer = null;
    _downPosition = null;
    _velocity = null;
    _lastDrag = Offset.zero;
    final size = _measureSize();
    _animateTo(
      PrismStretchTransform.identity,
      tracking: false,
      size: size.isEmpty ? const Size.square(80) : size,
      driftVelocity: driftVel,
    );
  }

  @override
  void deactivate() {
    _pointer = null;
    _downPosition = null;
    _velocity = null;
    _lastDrag = Offset.zero;
    _scaleX.stop();
    _scaleY.stop();
    _driftX.stop();
    _driftY.stop();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _resetImmediate();
    _applyDrivenAfterLayout();
  }

  @override
  void dispose() {
    _animation.removeListener(_notify);
    _scaleX.dispose();
    _scaleY.dispose();
    _driftX.dispose();
    _driftY.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animated = AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final transform = _current;
        if (widget.builder case final builder?) {
          return builder(context, transform, child);
        }
        if (transform.isIdentity) return child!;
        final alignment = widget.alignment.resolve(
          Directionality.maybeOf(context),
        );
        final box = context.findRenderObject();
        final size = box is RenderBox && box.hasSize ? box.size : _lastSize;
        if (size.isEmpty) {
          return Transform.translate(
            offset: transform.offset,
            child: Transform(
              alignment: alignment,
              transform: Matrix4.diagonal3Values(
                transform.scaleX,
                transform.scaleY,
                1,
              ),
              child: child,
            ),
          );
        }
        return Transform(
          transform: transform.matrixFor(size, alignment: alignment),
          child: child,
        );
      },
      child: widget.child,
    );
    if (widget._driven || !widget.enabled) return animated;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerMove: _onMove,
      onPointerUp: _onEnd,
      onPointerCancel: _onEnd,
      child: animated,
    );
  }
}
