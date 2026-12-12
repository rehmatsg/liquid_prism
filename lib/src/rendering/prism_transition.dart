import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Enter and exit animation mode for [PrismVisibility].
///
/// {@category Surfaces & Glass}
enum PrismTransition {
  /// Shows or hides content immediately.
  identity,

  /// Fades glass in where it sits, settling from a slightly larger size.
  materialize,

  /// Grows glass out of the nearest glass in the same [PrismGroup].
  matchedGeometry,
}

/// Timing, blur and geometry overrides for [PrismVisibility].
///
/// {@category Surfaces & Glass}
@immutable
class PrismTransitionStyle with Diagnosticable {
  /// Creates a partial transition style override.
  const new({
    this.enterSpring,
    this.exitSpring,
    this.contentBlur,
    this.materializeScale,
    this.matchedScale,
    this.pulse,
  }) : assert(
         contentBlur == null || contentBlur >= 0,
         'contentBlur must be null or nonnegative',
       ),
       assert(
         materializeScale == null || materializeScale > 0,
         'materializeScale must be null or positive',
       ),
       assert(
         matchedScale == null || matchedScale > 0,
         'matchedScale must be null or positive',
       ),
       assert(pulse == null || pulse >= 0, 'pulse must be null or nonnegative');

  /// Spring animating material entry.
  final PrismSpring? enterSpring;

  /// Spring animating material exit.
  final PrismSpring? exitSpring;

  /// Foreground content blur sigma when presence is zero.
  final double? contentBlur;

  /// Scale materializing glass starts from and leaves at.
  final double? materializeScale;

  /// Scale matched glass has on its neighbour's centre.
  final double? matchedScale;

  /// Peak fraction the neighbour swells by as matched glass leaves or joins.
  final double? pulse;

  /// Returns a copy with specified fields replaced.
  PrismTransitionStyle copyWith({
    PrismSpring? enterSpring,
    PrismSpring? exitSpring,
    double? contentBlur,
    double? materializeScale,
    double? matchedScale,
    double? pulse,
  }) => PrismTransitionStyle(
    enterSpring: enterSpring ?? this.enterSpring,
    exitSpring: exitSpring ?? this.exitSpring,
    contentBlur: contentBlur ?? this.contentBlur,
    materializeScale: materializeScale ?? this.materializeScale,
    matchedScale: matchedScale ?? this.matchedScale,
    pulse: pulse ?? this.pulse,
  );

  /// Merges non-null fields from [other] over this style.
  PrismTransitionStyle merge(PrismTransitionStyle? other) => other == null
      ? this
      : PrismTransitionStyle(
          enterSpring: other.enterSpring ?? enterSpring,
          exitSpring: other.exitSpring ?? exitSpring,
          contentBlur: other.contentBlur ?? contentBlur,
          materializeScale: other.materializeScale ?? materializeScale,
          matchedScale: other.matchedScale ?? matchedScale,
          pulse: other.pulse ?? pulse,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTransitionStyle? lerp(
    PrismTransitionStyle? a,
    PrismTransitionStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTransitionStyle(
      enterSpring: PrismSpring.lerp(a?.enterSpring, b?.enterSpring, t),
      exitSpring: PrismSpring.lerp(a?.exitSpring, b?.exitSpring, t),
      contentBlur: prismLerpDouble(a?.contentBlur, b?.contentBlur, t, min: 0),
      materializeScale: prismLerpDouble(
        a?.materializeScale,
        b?.materializeScale,
        t,
        min: double.minPositive,
      ),
      matchedScale: prismLerpDouble(
        a?.matchedScale,
        b?.matchedScale,
        t,
        min: double.minPositive,
      ),
      pulse: prismLerpDouble(a?.pulse, b?.pulse, t, min: 0),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'enterSpring',
          enterSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'exitSpring',
          exitSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'contentBlur',
          contentBlur,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'materializeScale',
          materializeScale,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'matchedScale',
          matchedScale,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('pulse', pulse, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTransitionStyle &&
          other.enterSpring == enterSpring &&
          other.exitSpring == exitSpring &&
          other.contentBlur == contentBlur &&
          other.materializeScale == materializeScale &&
          other.matchedScale == matchedScale &&
          other.pulse == pulse;

  @override
  int get hashCode => Object.hash(
    enterSpring,
    exitSpring,
    contentBlur,
    materializeScale,
    matchedScale,
    pulse,
  );
}

/// Drives glass surface presence from an external [Animation].
///
/// {@category Primitives}
class PrismPresence extends StatefulWidget {
  /// Creates a presence scope driven by [progress] in `[0, 1]`.
  const new({
    super.key,
    required this.progress,
    required this.child,
    this.contentBlur = 4,
    this.materialize = true,
  }) : assert(contentBlur >= 0, 'contentBlur must be nonnegative');

  /// Presence progress animation clamped to `[0, 1]`.
  final Animation<double> progress;

  /// Foreground content blur sigma at zero presence.
  final double contentBlur;

  /// Whether lens geometry grows with presence in addition to fading.
  final bool materialize;

  /// Subtree whose glass surfaces observe this presence.
  final Widget child;

  /// Combined presence value for [context], or `1` outside any scope.
  static double of(BuildContext context) =>
      maybeData(context)?.progress.value.clamp(0.0, 1.0) ?? 1;

  /// Returns the nearest inherited presence scope, if any.
  @internal
  static PrismPresenceScope? maybeData(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismPresenceScope>();

  @override
  State<PrismPresence> createState() => _PrismPresenceState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Animation<double>>('progress', progress))
      ..add(
        DiagnosticsProperty<double>(
          'contentBlur',
          contentBlur,
          defaultValue: 4,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'materialize',
          materialize,
          defaultValue: true,
        ),
      );
  }
}

class _PrismPresenceState extends State<PrismPresence> {
  Animation<double>? _parent;
  Animation<double>? _combined;

  Animation<double> _resolve(Animation<double>? parent) {
    if (_combined == null ||
        parent != _parent ||
        (_combined is _PresenceProduct
            ? (_combined! as _PresenceProduct).next != widget.progress
            : _combined != widget.progress)) {
      _parent = parent;
      _combined = parent == null
          ? widget.progress
          : _PresenceProduct(parent, widget.progress);
    }
    return _combined!;
  }

  @override
  Widget build(BuildContext context) {
    final parent = PrismPresence.maybeData(context);
    return PrismPresenceScope(
      progress: _resolve(parent?.progress),
      contentBlur: widget.contentBlur,
      materialize: widget.materialize && (parent?.materialize ?? true),
      child: widget.child,
    );
  }
}

class _PresenceProduct extends CompoundAnimation<double> {
  new(Animation<double> first, Animation<double> next)
    : super(first: first, next: next);

  @override
  double get value => first.value.clamp(0.0, 1.0) * next.value.clamp(0.0, 1.0);
}

@internal
abstract interface class PrismPresenceGeometry {
  PrismStretchTransform stretchFor(RenderBox surface);

  double get contentScale;

  bool get materializes;
}

@internal
class PrismPresenceScope extends InheritedNotifier<Animation<double>> {
  const new({
    required Animation<double> progress,
    required this.contentBlur,
    required this.materialize,
    required super.child,
    super.key,
  }) : super(notifier: progress);

  Animation<double> get progress => notifier!;
  final double contentBlur;
  final bool materialize;

  @override
  bool updateShouldNotify(PrismPresenceScope oldWidget) =>
      super.updateShouldNotify(oldWidget) ||
      contentBlur != oldWidget.contentBlur ||
      materialize != oldWidget.materialize;
}

@internal
class PrismPresenceGeometryScope extends InheritedWidget {
  const new({required this.geometry, required super.child, super.key});

  final PrismPresenceGeometry? geometry;

  static PrismPresenceGeometry? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PrismPresenceGeometryScope>()
      ?.geometry;

  @override
  bool updateShouldNotify(PrismPresenceGeometryScope oldWidget) =>
      geometry != oldWidget.geometry;
}

/// Shows or hides glass content using a live materialize transition.
///
/// {@category Surfaces & Glass}
class PrismVisibility extends StatefulWidget {
  /// Creates a visibility transition driven by [visible].
  const new({
    super.key,
    required this.visible,
    required this.child,
    this.transition = PrismTransition.materialize,
    this.style,
    this.onEnd,
  }) : progress = null,
       contentBlur = 4,
       materialize = true;

  /// Creates a visibility transition driven directly by [progress] in `[0, 1]`.
  const new driven({
    super.key,
    required Animation<double> this.progress,
    required this.child,
    this.contentBlur = 4,
    this.materialize = true,
  }) : assert(contentBlur >= 0, 'contentBlur must be nonnegative'),
       visible = true,
       transition = PrismTransition.materialize,
       style = null,
       onEnd = null;

  /// Whether [child] is shown.
  final bool visible;

  /// Subtree to materialize in and out.
  final Widget child;

  /// Transition mode for visibility changes.
  final PrismTransition transition;

  /// Optional timing, blur and geometry overrides.
  final PrismTransitionStyle? style;

  /// Called when an enter or exit transition settles.
  final VoidCallback? onEnd;

  /// External presence animation for the driven constructor.
  final Animation<double>? progress;

  /// Foreground content blur sigma for the driven constructor.
  final double contentBlur;

  /// Whether lens geometry grows for the driven constructor.
  final bool materialize;

  @override
  State<PrismVisibility> createState() => _PrismVisibilityState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'visible',
          value: visible,
          ifTrue: 'visible',
          ifFalse: 'hidden',
        ),
      )
      ..add(
        EnumProperty<PrismTransition>(
          'transition',
          transition,
          defaultValue: PrismTransition.materialize,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTransitionStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onEnd', onEnd))
      ..add(
        DiagnosticsProperty<Animation<double>>(
          'progress',
          progress,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('contentBlur', contentBlur))
      ..add(DiagnosticsProperty<bool>('materialize', materialize));
  }
}

class _PrismVisibilityState extends State<PrismVisibility>
    with TickerProviderStateMixin
    implements PrismPresenceGeometry {
  static const _pulseSeconds = 1.1;
  static const _glassRate = 4.0;

  RetargetablePrismSpring? _presence;
  _GlassPresence? _glass;
  AnimationController? _pulse;
  PrismGroupData? _group;
  PrismPresenceGeometry? _outer;
  PrismTransitionStyle _style = const PrismTransitionStyle();
  bool _reduceMotion = false;
  RenderPrismSurface? _source;
  Offset? _origin;
  bool _matching = false;

  RetargetablePrismSpring _ensurePresence() =>
      _presence ??= RetargetablePrismSpring(vsync: this)
        ..value = widget.visible ? 1 : 0
        ..addStatusListener(_status);

  bool get _matched => _matching && !_reduceMotion;

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.completed ||
        status == AnimationStatus.dismissed) {
      if (mounted) setState(() {});
      widget.onEnd?.call();
    }
  }

  void _resolveStyle() {
    _style = (PrismTheme.of(context).transition ?? const PrismTransitionStyle())
        .merge(widget.style);
  }

  @override
  void initState() {
    super.initState();
    if (widget.progress == null) {
      _ensurePresence();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _group = PrismGroupScope.of(context);
    _outer = PrismPresenceGeometryScope.of(context);
    _reduceMotion = prismReducedMotionOf(context);
    _resolveStyle();
  }

  @override
  void didUpdateWidget(PrismVisibility oldWidget) {
    super.didUpdateWidget(oldWidget);
    _resolveStyle();
    if (widget.progress != null) return;
    final presence = _ensurePresence();
    if (oldWidget.visible == widget.visible && oldWidget.progress == null) {
      return;
    }
    final target = widget.visible ? 1.0 : 0.0;
    final held = presence.isAnimating && _matching ? _source : null;
    final heldOrigin = _origin;
    _release();
    if (widget.transition == PrismTransition.identity) {
      presence.value = target;
      widget.onEnd?.call();
      return;
    }
    final style = _style;
    if (widget.transition == PrismTransition.matchedGeometry &&
        !_reduceMotion) {
      if (held != null) {
        _source = held;
        _origin = heldOrigin;
        _matching = true;
      } else {
        final own = context.findRenderObject();
        _matching =
            _group?.members.any((member) => _eligible(member, own)) ?? false;
      }
    }
    final matched = _matching;
    if (matched && (style.pulse ?? NativeGlassTransition.pulse) > 0) {
      (_pulse ??= AnimationController(
        vsync: this,
        duration: Duration(milliseconds: (_pulseSeconds * 1000).round()),
      )..addListener(_applyPulse)).forward(from: 0);
    }
    springPrism(
      presence,
      target,
      _reduceMotion
          ? SpringDescription.withDurationAndBounce(
              duration: const Duration(milliseconds: 200),
            )
          : widget.visible
          ? style.enterSpring?.description ??
                (matched
                    ? NativeGlassTransition.matchedEnter
                    : NativeGlassTransition.materialize)
          : style.exitSpring?.description ??
                (matched
                    ? NativeGlassTransition.matchedExit
                    : NativeGlassTransition.materialize),
      precision: _precision(style),
    );
  }

  void _release() {
    _pulse?.stop();
    final source = _source;
    if (source != null && source.attached) source.setPulse(this, 0);
    _source = null;
    _origin = null;
    _matching = false;
  }

  void _applyPulse() {
    final source = _source;
    final pulse = _pulse;
    if (source == null || pulse == null || !source.attached) return;
    source.setPulse(
      this,
      pulse.isCompleted || _reduceMotion
          ? 0
          : prismNeighbourPulse(
              pulse.value * _pulseSeconds,
              _style.pulse ?? NativeGlassTransition.pulse,
            ),
    );
  }

  bool _eligible(RenderPrismSurface member, RenderObject? own) {
    for (RenderObject? node = member; node != null; node = node.parent) {
      if (node == own || (node is _RenderMatchSource && !node.available)) {
        return false;
      }
    }
    return member.attached &&
        !member.recipe.isLens &&
        member.recipe.presence >= 1;
  }

  void _locate() {
    final group = _group;
    if (_source != null || group == null) return;
    final own = context.findRenderObject()! as RenderBox;
    final centre = own.localToGlobal(own.size.center(Offset.zero));
    RenderPrismSurface? nearest;
    Offset? origin;
    var best = double.infinity;
    for (final member in group.members) {
      if (!member.hasSize || !_eligible(member, own)) continue;
      final at = member.localToGlobal(member.size.center(Offset.zero));
      final distance = (at - centre).distanceSquared;
      if (distance < best) {
        best = distance;
        nearest = member;
        origin = at;
      }
    }
    _source = nearest;
    _origin = origin;
  }

  PrismStretchTransform _stretchFor(RenderBox surface) {
    final presence = _presence;
    if (presence == null || _reduceMotion) {
      return PrismStretchTransform.identity;
    }
    final progress = presence.value;
    if (!_matched) {
      return prismMaterializeStretch(
        progress,
        _style.materializeScale ?? NativeGlassTransition.materializeScale,
      );
    }
    _locate();
    final source = _source;
    if (presence.isAnimating &&
        source != null &&
        source.attached &&
        source.hasSize) {
      _origin = source.localToGlobal(source.size.center(Offset.zero));
    }
    final origin = _origin;
    final centre = surface.size.center(Offset.zero);
    return prismMatchedStretch(
      progress: progress,
      scale: _style.matchedScale ?? NativeGlassTransition.matchedScale,
      from: origin == null ? centre : surface.globalToLocal(origin),
      centre: centre,
    );
  }

  @override
  PrismStretchTransform stretchFor(RenderBox surface) {
    final own = _stretchFor(surface);
    final outer = _outer?.stretchFor(surface);
    return outer == null || outer.isIdentity
        ? own
        : PrismStretchTransform(
            scaleX: outer.scaleX * own.scaleX,
            scaleY: outer.scaleY * own.scaleY,
            offset: outer.offset + own.offset,
          );
  }

  @override
  double get contentScale {
    final outer = _outer?.contentScale ?? 1;
    if (!_matched) return outer;
    final progress = (_presence?.value ?? 1).clamp(0.0, 1.0);
    return outer * (progress >= 1 / _glassRate ? progress : 1 / _glassRate);
  }

  @override
  bool get materializes => !_matched && (_outer?.materializes ?? true);

  double? _precision(PrismTransitionStyle style) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return null;
    final reach = math.max(style.contentBlur ?? 4, box.size.shortestSide * .55);
    return PrismSettle.precision(
      alphaPerUnit: 1,
      pixelsPerUnit: reach * (MediaQuery.maybeDevicePixelRatioOf(context) ?? 1),
    );
  }

  @override
  void dispose() {
    _release();
    _pulse?.dispose();
    _presence?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.progress case final progress?) {
      return PrismPresence(
        progress: progress,
        contentBlur: widget.contentBlur,
        materialize: widget.materialize,
        child: widget.child,
      );
    }
    final presence = _ensurePresence();
    if (!widget.visible && !presence.isAnimating && presence.value <= 0) {
      return const SizedBox.shrink();
    }
    return _MatchSource(
      available: widget.visible,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: ExcludeSemantics(
          excluding: !widget.visible,
          child: PrismPresence(
            progress: _glass ??= _GlassPresence(presence, () => _matched),
            contentBlur: _style.contentBlur ?? 4,
            materialize: !_reduceMotion,
            child: PrismPresenceGeometryScope(
              geometry: widget.transition == PrismTransition.identity
                  ? _outer
                  : this,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchSource extends SingleChildRenderObjectWidget {
  const new({required this.available, super.child});

  final bool available;

  @override
  _RenderMatchSource createRenderObject(BuildContext context) =>
      _RenderMatchSource()..available = available;

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMatchSource renderObject,
  ) {
    renderObject.available = available;
  }
}

class _RenderMatchSource extends RenderProxyBox {
  bool available = true;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      FlagProperty(
        'available',
        value: available,
        ifTrue: 'available',
        ifFalse: 'unavailable',
      ),
    );
  }
}

/// Fitted SwiftUI glass transition constants.
@internal
abstract final class NativeGlassTransition {
  static const materializeScale = 1.2;
  static const matchedScale = .2;
  static const pulse = .245;
  static const pulseDelay = .065;
  static const pulseDecay = 5.23;
  static const pulseRate = 10.85;
  static const pulsePeak = .5246;
  static final materialize = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 280),
  );
  static final matchedEnter = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 390),
    bounce: .46,
  );
  static final matchedExit = SpringDescription.withDurationAndBounce(
    bounce: .3,
  );
}

@internal
PrismStretchTransform prismMatchedStretch({
  required double progress,
  required double scale,
  required Offset from,
  required Offset centre,
}) {
  final size = ui.lerpDouble(scale, 1, progress)!;
  return PrismStretchTransform(
    scaleX: size,
    scaleY: size,
    offset: (from - centre) * (1 - progress),
  );
}

@internal
PrismStretchTransform prismMaterializeStretch(double progress, double scale) {
  final size = ui.lerpDouble(scale, 1, progress.clamp(0.0, 1.0))!;
  return PrismStretchTransform(scaleX: size, scaleY: size);
}

@internal
double prismNeighbourPulse(double seconds, double peak) {
  final time = seconds - NativeGlassTransition.pulseDelay;
  return time <= 0
      ? 0
      : peak /
            NativeGlassTransition.pulsePeak *
            math.exp(-NativeGlassTransition.pulseDecay * time) *
            math.sin(NativeGlassTransition.pulseRate * time);
}

class _GlassPresence extends Animation<double>
    with AnimationWithParentMixin<double> {
  new(this.parent, this.matched);

  @override
  final Animation<double> parent;
  final bool Function() matched;

  @override
  double get value =>
      (matched()
              ? parent.value * _PrismVisibilityState._glassRate
              : parent.value)
          .clamp(0.0, 1.0);
}

@internal
class PrismContentPresence extends StatelessWidget {
  const new({
    super.key,
    required this.presence,
    required this.blur,
    required this.child,
  });

  final double presence;
  final double blur;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = presence.clamp(0.0, 1.0);
    final sigma = (1 - p) * blur;
    return Opacity(
      opacity: p,
      child: ImageFiltered(
        enabled: sigma > .05,
        imageFilter: ui.ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: ui.TileMode.decal,
        ),
        child: child,
      ),
    );
  }
}
