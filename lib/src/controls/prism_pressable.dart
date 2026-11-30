import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/touch_glow.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Interactive press wrapper with velocity-preserving spring feedback.
class PrismPressable extends StatefulWidget {
  /// Creates a pressable control that scales its child directly.
  const new({
    super.key,
    required this.child,
    required this.onPressed,
    required this.label,
    this.onLongPress,
    this.selected = false,
    this.motion,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : _glass = false,
       _feedbackOnly = false;

  /// Creates a pressable that publishes stretch and glow to descendant glass.
  const new glass({
    super.key,
    required this.child,
    required this.onPressed,
    required this.label,
    this.onLongPress,
    this.selected = false,
    this.motion,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : _glass = true,
       _feedbackOnly = false;

  /// Creates a visual-only feedback wrapper that leaves gestures to its child.
  const new feedback({super.key, required this.child, this.motion})
    : onPressed = null,
      onLongPress = null,
      label = '',
      selected = false,
      focusNode = null,
      autofocus = false,
      onFocusChange = null,
      mouseCursor = null,
      _glass = true,
      _feedbackOnly = true;

  /// Content wrapped by this pressable control.
  final Widget child;

  /// Callback invoked on tap or keyboard activation; null disables activation.
  final FutureOr<void> Function()? onPressed;

  /// Callback invoked on long press when enabled.
  final VoidCallback? onLongPress;

  /// Accessible button label.
  final String label;

  /// Whether this control reports selected semantics.
  final bool selected;

  /// Optional press, stretch, and release spring motion override.
  final PrismMotion? motion;

  /// Optional focus node for keyboard focus.
  final FocusNode? focusNode;

  /// Whether this control requests focus on mount.
  final bool autofocus;

  /// Called when keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// Optional pointer cursor override.
  final MouseCursor? mouseCursor;

  final bool _glass;
  final bool _feedbackOnly;

  @override
  State<PrismPressable> createState() => _PrismPressableState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(
        ObjectFlagProperty<FutureOr<void> Function()>.has(
          'onPressed',
          onPressed,
        ),
      );
  }
}

class _PrismPressableState extends State<PrismPressable>
    with TickerProviderStateMixin {
  late final _press = RetargetablePrismSpring(vsync: this)..value = 0;
  late final _glow = RetargetablePrismSpring(vsync: this)..value = 0;
  late final _scaleX = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _scaleY = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _driftX = RetargetablePrismSpring(vsync: this)..value = 0;
  late final _driftY = RetargetablePrismSpring(vsync: this)..value = 0;
  late final _spread = RetargetablePrismSpring(vsync: this)..value = 1;
  Offset? _touch;

  bool _reduceMotion = false;
  bool _attached = true;
  bool _suppressTap = false;
  final Set<int> _contacts = <int>{};
  int? _pointer;
  Offset? _downPosition;
  double _pixelRatio = 1;
  ScrollPosition? _scrollPosition;
  double _scrollOrigin = 0;

  bool get _enabled => widget._feedbackOnly || widget.onPressed != null;

  PrismMotion _motion() =>
      widget.motion ?? PrismTheme.of(context).motion ?? const PrismMotion();

  Size _size() {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size : Size.zero;
  }

  void _detachScroll() {
    _scrollPosition?.removeListener(_onScrollChanged);
    _scrollPosition = null;
  }

  void _attachScroll() {
    _detachScroll();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null) return;
    _scrollPosition = position;
    _scrollOrigin = position.pixels;
    position.addListener(_onScrollChanged);
  }

  void _onScrollChanged() {
    final position = _scrollPosition;
    if (position == null || _pointer == null) return;
    if ((position.pixels - _scrollOrigin).abs() > 1) {
      _suppressTap = true;
      _pointer = null;
      _downPosition = null;
      _detachScroll();
      _target(false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    if (_reduceMotion) {
      _press.value = _pointer == null || _suppressTap ? 0 : 1;
      _glow.value = _press.value;
      _scaleX.value = 1;
      _scaleY.value = 1;
      _driftX.value = 0;
      _driftY.value = 0;
    }
  }

  @override
  void didUpdateWidget(PrismPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled || widget._glass != oldWidget._glass) {
      _detachScroll();
      _pointer = null;
      _downPosition = null;
      _suppressTap = true;
      _press.value = 0;
      _glow.value = 0;
      _scaleX.value = 1;
      _scaleY.value = 1;
      _driftX.value = 0;
      _driftY.value = 0;
    }
  }

  @override
  void deactivate() {
    _attached = false;
    _detachScroll();
    _contacts.clear();
    _pointer = null;
    _downPosition = null;
    _suppressTap = true;
    _press.stop();
    _glow.stop();
    _scaleX.stop();
    _scaleY.stop();
    _driftX.stop();
    _driftY.stop();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _attached = true;
    _press.value = 0;
    _glow.value = 0;
    _scaleX.value = 1;
    _scaleY.value = 1;
    _driftX.value = 0;
    _driftY.value = 0;
  }

  void _target(bool held, {Offset drag = Offset.zero}) {
    if (!_attached || !mounted) return;
    if (_reduceMotion) {
      _press.value = held ? 1 : 0;
      _glow.value = _press.value;
      _scaleX.value = 1;
      _scaleY.value = 1;
      _driftX.value = 0;
      _driftY.value = 0;
      return;
    }
    final motion = _motion();
    springPrism(
      _glow,
      held ? 1 : 0,
      held ? NativeMotion.buttonGlowIn : NativeMotion.buttonGlowOut,
      precision: _glowPrecision,
    );
    if (!widget._glass) {
      springPrism(
        _press,
        held ? 1 : 0,
        held ? motion.pressSpring : motion.releaseSpring,
        precision: _nonGlassPrecision(),
      );
      return;
    }
    final size = _size();
    final physics = motion.resolveStretch();
    final effectiveSize = size.isEmpty ? const Size.square(80) : size;
    final transform = held
        ? physics.evaluate(effectiveSize, drag)
        : PrismStretchTransform.identity;
    final spring = held
        ? physics.trackingSpringFor(effectiveSize).description
        : physics.releaseSpringFor(effectiveSize).description;
    final reach =
        (size.isEmpty ? 40.0 : size.center(Offset.zero).distance) + _badgeReach;
    final scalePrecision = PrismSettle.precision(
      pixelsPerUnit: reach * _pixelRatio,
    );
    final driftPrecision = PrismSettle.precision(pixelsPerUnit: _pixelRatio);
    springPrism(_scaleX, transform.scaleX, spring, precision: scalePrecision);
    springPrism(_scaleY, transform.scaleY, spring, precision: scalePrecision);
    springPrism(
      _driftX,
      transform.offset.dx,
      spring,
      precision: driftPrecision,
    );
    springPrism(
      _driftY,
      transform.offset.dy,
      spring,
      precision: driftPrecision,
    );
  }

  double? _nonGlassPrecision() {
    final size = _size();
    if (size.isEmpty) return null;
    final reach = size.center(Offset.zero).distance + _badgeReach;
    return PrismSettle.precision(pixelsPerUnit: .04 * reach * _pixelRatio);
  }

  static const double _badgeReach = 16;

  static final double? _glowPrecision = PrismSettle.precision(
    alphaPerUnit: .9 * .2,
  );

  void _longPress() {
    _suppressTap = true;
    if (_attached && mounted) widget.onLongPress?.call();
  }

  void _invoke() {
    if (_attached && mounted && widget.onPressed != null) {
      unawaited(Future<void>.value(widget.onPressed!()));
    }
  }

  void _down(PointerDownEvent event) {
    _contacts.add(event.pointer);
    if (!_enabled) {
      _suppressTap = true;
    }
    if (!_enabled || _pointer != null || _contacts.length != 1) return;
    _suppressTap = false;
    _pointer = event.pointer;
    _downPosition = event.position;
    _touch = event.position;
    _spread.value = 1;
    if (widget._glass) _attachScroll();
    _target(true);
  }

  void _move(PointerMoveEvent event) {
    if (_pointer != event.pointer || _downPosition == null) return;
    final delta = event.position - _downPosition!;
    if (delta.distance > kTouchSlop) {
      _suppressTap = true;
      if (!widget._glass) {
        _release(event);
        return;
      }
    }
    if (widget._glass) {
      _touch = event.position;
      _spreadTo(_inside(event.position) ? 1 : 2, NativeMotion.touchGlowSpread);
      _target(true, drag: delta);
    }
  }

  bool _inside(Offset position) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return true;
    return (Offset.zero & box.size).contains(box.globalToLocal(position));
  }

  void _spreadTo(double target, SpringDescription spring) {
    if (!widget._glass || _reduceMotion) return;
    springPrism(_spread, target, spring, precision: _spreadPrecision);
  }

  static final double? _spreadPrecision = PrismSettle.precision(
    alphaPerUnit: .5,
  );

  void _release(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      _contacts.remove(event.pointer);
    }
    if (_pointer != event.pointer) return;
    if (event is PointerCancelEvent || event is PointerMoveEvent) {
      _suppressTap = true;
    }
    _detachScroll();
    _pointer = null;
    _downPosition = null;
    _spreadTo(NativeMotion.haloReleaseScale, NativeMotion.buttonGlowOut);
    _target(false);
  }

  @override
  void dispose() {
    _detachScroll();
    _press.dispose();
    _glow.dispose();
    _spread.dispose();
    _scaleX.dispose();
    _scaleY.dispose();
    _driftX.dispose();
    _driftY.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visual = AnimatedBuilder(
      animation: Listenable.merge([
        _press,
        _glow,
        _scaleX,
        _scaleY,
        _driftX,
        _driftY,
        _spread,
      ]),
      builder: (context, child) {
        if (widget._glass) {
          final stretch = _reduceMotion
              ? PrismStretchTransform.identity
              : PrismStretchTransform(
                  scaleX: _scaleX.value,
                  scaleY: _scaleY.value,
                  offset: Offset(_driftX.value, _driftY.value),
                );
          final level = _glow.value.clamp(0.0, 1.0);
          final touch = _touch;
          return PrismPressFeedback(
            progress: level * PrismTouchGlow.fillOpacity(_size()),
            scale: stretch.averageScale,
            stretch: stretch,
            glow: touch == null || level <= 0
                ? null
                : PrismTouchGlow(
                    position: touch,
                    level: level,
                    spread: _reduceMotion ? 1 : _spread.value,
                  ),
            child: child!,
          );
        }
        final scale = _reduceMotion ? 1.0 : 1 - .04 * _press.value;
        return Transform.scale(
          scale: scale,
          child: PrismPressFeedback(progress: 0, child: child!),
        );
      },
      child: widget.child,
    );
    final listener = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: widget._feedbackOnly
          ? visual
          : GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTapCancel: () {
                _suppressTap = true;
                if (!widget._glass || _pointer == null) {
                  _target(false);
                }
              },
              onTap: !_enabled
                  ? null
                  : () {
                      if (!_suppressTap) _invoke();
                    },
              onLongPress: !_enabled || widget.onLongPress == null
                  ? null
                  : _longPress,
              child: visual,
            ),
    );
    if (widget._feedbackOnly) return listener;
    return Semantics(
      button: true,
      label: widget.label,
      selected: widget.selected,
      enabled: _enabled,
      onTap: _enabled ? _invoke : null,
      onLongPress: _enabled && widget.onLongPress != null ? _longPress : null,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onFocusChange: widget.onFocusChange,
        mouseCursor: widget.mouseCursor ?? MouseCursor.defer,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _invoke();
              return null;
            },
          ),
        },
        child: listener,
      ),
    );
  }
}

@internal
class PrismPressFeedback extends InheritedWidget {
  const new({
    super.key,
    required this.progress,
    required super.child,
    this.scale = 1,
    this.stretch,
    this.glow,
  });

  final double progress;
  final double scale;
  final PrismStretchTransform? stretch;
  final PrismTouchGlow? glow;

  static PrismTouchGlow? glowOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismPressFeedback>()?.glow;

  PrismStretchTransform get effectiveStretch =>
      stretch ?? PrismStretchTransform(scaleX: scale, scaleY: scale);

  double get effectiveScale => stretch?.averageScale ?? scale;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismPressFeedback>()
          ?.progress ??
      0;

  static double scaleOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismPressFeedback>()
          ?.effectiveScale ??
      1;

  static PrismStretchTransform stretchOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismPressFeedback>()
          ?.effectiveStretch ??
      PrismStretchTransform.identity;

  @override
  bool updateShouldNotify(PrismPressFeedback oldWidget) =>
      progress != oldWidget.progress ||
      effectiveStretch != oldWidget.effectiveStretch ||
      glow != oldWidget.glow;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('progress', progress))
      ..add(DoubleProperty('scale', effectiveScale, defaultValue: 1))
      ..add(
        DiagnosticsProperty<PrismStretchTransform>(
          'stretch',
          effectiveStretch,
          defaultValue: PrismStretchTransform.identity,
        ),
      );
  }
}
