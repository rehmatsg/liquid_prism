import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
class PrismToolbarFlightGlyph extends StatelessWidget {
  const new({super.key, required this.identity, required this.child});

  final Key identity;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

@internal
enum PrismToolbarFlightSlot { rail, leading, trailing, bottom }

/// Grants a route's toolbar flight to one owner, as Hero tags are per route.
@internal
abstract final class PrismToolbarFlightOwner {
  static final Expando<Object> _owners = Expando<Object>();

  static bool claim(ModalRoute<Object?> route, Object owner) =>
      identical(_owners[route] ??= owner, owner);

  static void release(ModalRoute<Object?>? route, Object owner) {
    if (route != null && identical(_owners[route], owner)) {
      _owners[route] = null;
    }
  }
}

@internal
Widget prismToolbarRouteFlight({
  required PrismToolbarFlightSlot slot,
  required double spacing,
  required Widget child,
}) => Hero(
  tag: slot,
  transitionOnUserGestures: true,
  curve: Curves.linear,
  placeholderBuilder: (context, size, child) => Visibility(
    visible: false,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: child,
  ),
  flightShuttleBuilder: (context, animation, direction, from, to) {
    final pushing = direction == HeroFlightDirection.push;
    final route = ModalRoute.of(pushing ? to : from)!;
    return _ToolbarFlight(
      slot: slot,
      from: _captureToolbar(from),
      to: _captureToolbar(to),
      progress: pushing ? animation : ReverseAnimation(animation),
      interactive: route.navigator!.userGestureInProgress,
      reduced: prismReducedMotionOf(to),
      spacing: spacing,
      theme: PrismTheme.of(to),
    );
  },
  child: child,
);

typedef _Glyph = ({Key key, Rect rect, Object? symbol, Widget child});
typedef _Capsule = ({Rect rect, RawPrismSurface surface, List<_Glyph> glyphs});
typedef _Toolbar = ({Offset origin, List<_Capsule> capsules});
typedef _Pair<T> = ({T? from, T? to});

_Toolbar _captureToolbar(BuildContext context) {
  final route = ModalRoute.of(context);
  final ancestor = route?.subtreeContext?.findRenderObject();
  Rect? frame(Element element) {
    final box = element.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(ancestor),
      Offset.zero & box.size,
    );
  }

  final capsules = <_Capsule>[];
  void visit(Element element, List<_Glyph>? glyphs, Key? inheritedIdentity) {
    final widget = element.widget;
    final identity = widget is PrismToolbarFlightGlyph
        ? widget.identity
        : inheritedIdentity;
    if (widget is RawPrismSurface && widget.role == PrismRole.toolbar) {
      final rect = frame(element);
      if (rect == null || rect.isEmpty) return;
      final contents = <_Glyph>[];
      capsules.add((rect: rect, surface: widget, glyphs: contents));
      element.visitChildren((child) => visit(child, contents, null));
      return;
    }
    if (glyphs != null && identity != null) {
      final rect = frame(element);
      if (rect != null && !rect.isEmpty) {
        switch (widget) {
          case Icon():
            final theme = IconTheme.of(element);
            glyphs.add((
              key: identity,
              rect: rect,
              symbol: widget.icon,
              child: Icon(
                widget.icon,
                color: widget.color ?? theme.color,
                size: widget.size ?? theme.size,
                fill: widget.fill ?? theme.fill,
                weight: widget.weight ?? theme.weight,
                grade: widget.grade ?? theme.grade,
                opticalSize: widget.opticalSize ?? theme.opticalSize,
                textDirection:
                    widget.textDirection ?? Directionality.of(element),
              ),
            ));
            return;
          case Text(:final String data):
            glyphs.add((
              key: identity,
              rect: rect,
              symbol: data,
              child: Text(
                data,
                style: DefaultTextStyle.of(element).style.merge(widget.style),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ));
            return;
          default:
            break;
        }
      }
    }
    element.visitChildren((child) => visit(child, glyphs, identity));
  }

  final element = (context as Element)
    ..visitChildren((child) => visit(child, null, null));
  return (origin: frame(element)?.topLeft ?? Offset.zero, capsules: capsules);
}

List<_Pair<T>> _pair<T>(
  List<T> from,
  List<T> to,
  bool Function(T, T) matches, {
  bool Function(T, T)? fallback,
}) {
  final remaining = to.toList();
  final pairs = <_Pair<T>>[];
  for (final before in from) {
    final index = remaining.indexWhere((after) => matches(before, after));
    pairs.add((from: before, to: index < 0 ? null : remaining.removeAt(index)));
  }
  if (fallback != null) {
    for (var i = 0; i < pairs.length && remaining.isNotEmpty; i++) {
      if (pairs[i] case (from: final before?, to: null)) {
        final index = remaining.indexWhere((after) => fallback(before, after));
        if (index >= 0) {
          pairs[i] = (from: before, to: remaining.removeAt(index));
        }
      }
    }
  }
  return [...pairs, for (final capsule in remaining) (from: null, to: capsule)];
}

bool _sameGlass(_Capsule a, _Capsule b) => a.surface.glass == b.surface.glass;

int _nearestAnchor(
  _Capsule moving,
  List<_Pair<_Capsule>> pairs, {
  required bool appearing,
}) {
  var nearest = -1;
  var distance = double.infinity;
  final position = moving.rect.center;
  for (var i = 0; i < pairs.length; i++) {
    final capsule = appearing ? pairs[i].from : pairs[i].to;
    if (capsule == null || !_sameGlass(capsule, moving)) continue;
    final strength = (capsule.rect.center - position).distanceSquared;
    if (strength < distance) {
      nearest = i;
      distance = strength;
    }
  }
  return nearest;
}

Rect _centered(Rect shape, Offset center, double scale) => Rect.fromCenter(
  center: center,
  width: shape.width * scale,
  height: shape.height * scale,
);

Rect _project(Rect item, Rect from, Rect to) => Rect.fromLTWH(
  to.left + (item.left - from.left) * to.width / from.width,
  to.top + (item.top - from.top) * to.height / from.height,
  item.width * to.width / from.width,
  item.height * to.height / from.height,
);

final _splitTravel = SpringSimulation(
  SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 390),
    bounce: .36,
  ),
  0,
  1,
  0,
);
final _splitScale = SpringSimulation(
  NativeGlassTransition.matchedEnter,
  0,
  1,
  0,
);
final _rejoin = SpringSimulation(NativeGlassTransition.matchedExit, 0, 1, 0);

const _settleSpan = .1;
const _return = NativeTimedSpring(.375, .78);

class _ToolbarFlight extends StatefulWidget {
  const new({
    required this.slot,
    required this.from,
    required this.to,
    required this.progress,
    required this.interactive,
    required this.reduced,
    required this.spacing,
    required this.theme,
  });

  final PrismToolbarFlightSlot slot;
  final _Toolbar from;
  final _Toolbar to;
  final Animation<double> progress;
  final bool interactive;
  final bool reduced;
  final double spacing;
  final PrismThemeData theme;

  @override
  State<_ToolbarFlight> createState() => _ToolbarFlightState();
}

class _ToolbarFlightState extends State<_ToolbarFlight> {
  late List<_Pair<_Capsule>> _pairs;
  late List<int> _anchors;
  late Set<int> _pulsing;
  late List<Size> _swell;
  Duration? _start;
  double? _reversedAt;

  @override
  void initState() {
    super.initState();
    _plan();
  }

  @override
  void didUpdateWidget(_ToolbarFlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.from, widget.from) ||
        !identical(oldWidget.to, widget.to)) {
      _plan();
      _start = null;
      _reversedAt = null;
    }
  }

  void _plan() {
    _pairs = _pair(
      widget.from.capsules,
      widget.to.capsules,
      (a, b) =>
          _sameGlass(a, b) &&
          a.glyphs.any((old) => b.glyphs.any((next) => old.key == next.key)),
      fallback: _sameGlass,
    );
    _anchors = [
      for (final (:from, :to) in _pairs)
        if ((from != null && to != null) || widget.reduced)
          -1
        else
          _nearestAnchor((from ?? to)!, _pairs, appearing: from == null),
    ];
    _pulsing = _anchors.where((index) => index >= 0).toSet();
    final rects = [
      for (final capsule in [...widget.from.capsules, ...widget.to.capsules])
        capsule.rect,
    ];
    _swell = [
      for (final (:from, :to) in _pairs)
        if (from != null && to != null)
          Size.zero
        else
          _swellRoom((from ?? to)!.rect, rects),
    ];
  }

  static Size _swellRoom(Rect rect, List<Rect> others) {
    var width = math.min(
      rect.width * NativeMotion.barItemBulge,
      NativeMotion.barItemBulgeMaxWidth,
    );
    var height = rect.height * NativeMotion.barItemBulge;
    for (final other in others) {
      if (other == rect) continue;
      if (other.top < rect.bottom && rect.top < other.bottom) {
        final gap = math.max(other.left - rect.right, rect.left - other.right);
        if (gap >= 0) width = math.min(width, math.max(0, gap - 2));
      }
      if (other.left < rect.right && rect.left < other.right) {
        final gap = math.max(other.top - rect.bottom, rect.top - other.bottom);
        if (gap >= 0) height = math.min(height, math.max(0, gap - 2));
      }
    }
    return Size(width, height);
  }

  double _seconds() {
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    final start = _start ??= now;
    return (now - start).inMicroseconds / Duration.microsecondsPerSecond;
  }

  Widget _glass(int index, _Capsule capsule, Rect rect, double amount) {
    final lens = capsule.surface;
    return Positioned.fromRect(
      key: ValueKey(index),
      rect: rect,
      child: PrismPresence(
        progress: AlwaysStoppedAnimation(amount),
        child: RawPrismSurface(
          glass: lens.glass,
          blur: lens.blur,
          optics: lens.optics,
          shape: lens.shape,
          shadow: lens.shadow,
          role: lens.role,
          materialOptics: lens.materialOptics,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _glyph(
    _Glyph glyph,
    Rect rect, {
    required double opacity,
    double scale = 1,
  }) => Positioned.fromRect(
    rect: rect,
    child: PrismContentPresence(
      presence: opacity,
      blur: 4,
      child: Transform.scale(
        scale: scale,
        child: FittedBox(child: glyph.child),
      ),
    ),
  );

  List<_Pair<_Glyph>> _symbols(_Capsule? from, _Capsule? to) => _pair(
    from?.glyphs ?? const <_Glyph>[],
    to?.glyphs ?? const <_Glyph>[],
    (a, b) => a.key == b.key,
    fallback: from?.glyphs.length == to?.glyphs.length ? (_, _) => true : null,
  );

  static bool _unchanged(List<_Pair<_Glyph>> symbols) => symbols.every(
    (pair) =>
        pair.from != null &&
        pair.to != null &&
        pair.from!.symbol == pair.to!.symbol,
  );

  List<Widget> _timed(double fraction, Offset origin) {
    final seconds = _seconds();
    if (_reversedAt == null &&
        widget.progress.status == AnimationStatus.reverse) {
      _reversedAt = seconds;
    }
    final reversed = _reversedAt;
    final remaining = reversed == null ? 1 - fraction : fraction;
    final weight = Curves.easeInOut.transform(
      (remaining / _settleSpan).clamp(0.0, 1.0),
    );
    final reduced = widget.reduced;
    double run(double Function(double seconds) curve) {
      final value = reversed == null || seconds <= reversed
          ? curve(seconds)
          : curve(reversed) * (1 - _return.progress(seconds - reversed));
      final target = reversed == null ? 1.0 : 0.0;
      return target + (value - target) * weight;
    }

    double spring(NativeTimedSpring curve) => run(curve.progress);
    double matched(SpringSimulation curve) =>
        run((seconds) => curve.x(math.max(0, seconds - .035)));
    final frame = spring(
      reduced ? NativeMotion.barReducedFrame : NativeMotion.barItemFrame,
    );
    final bulgeHeight = reduced
        ? 0.0
        : NativeMotion.barItemBulgeHeight.at(seconds) * weight;
    final bulgeWidth = reduced
        ? 0.0
        : NativeMotion.barItemBulgeWidth.at(seconds) * weight;
    final pulse = reduced
        ? 0.0
        : prismNeighbourPulse(seconds, NativeGlassTransition.pulse) * weight;
    final glyphIn = reduced
        ? spring(NativeMotion.barReducedIn)
        : spring(NativeMotion.barGlyphInOpacity);
    final glyphOut = reduced
        ? spring(NativeMotion.barReducedOut)
        : spring(NativeMotion.barGlyphOutOpacity);
    const swap = NativeMotion.barGlyphSwapScale;
    final growIn = reduced
        ? 1.0
        : swap + (1 - swap) * spring(NativeMotion.barGlyphInSize);
    final shrinkOut = reduced
        ? 1.0
        : 1 - (1 - swap) * spring(NativeMotion.barGlyphOutSize);
    final boxes = [
      for (final (:from, :to) in _pairs)
        Rect.lerp(from?.rect ?? to!.rect, to?.rect ?? from!.rect, frame)!,
    ];
    final glass = <Widget>[];
    final glyphs = <Widget>[];
    for (var index = 0; index < _pairs.length; index++) {
      final (:from, :to) = _pairs[index];
      final capsule = (to ?? from)!;
      final appearing = from == null;
      final moving = from != null && to != null;
      final box = boxes[index];
      final anchorIndex = _anchors[index];
      final symbols = _symbols(from, to);
      final Rect target;
      final double amount;
      final double content;
      if (moving) {
        final changed = !_unchanged(symbols) || from.rect.size != to.rect.size;
        target = _pulsing.contains(index)
            ? _centered(box, box.center, 1 + pulse)
            : changed
            ? Rect.fromCenter(
                center: box.center,
                width:
                    box.width +
                    math.min(
                          box.width * NativeMotion.barItemBulge,
                          NativeMotion.barItemBulgeMaxWidth,
                        ) *
                        bulgeWidth,
                height:
                    box.height * (1 + NativeMotion.barItemBulge * bulgeHeight),
              )
            : box;
        amount = 1;
        content = 1;
      } else if (anchorIndex >= 0) {
        final anchor = boxes[anchorIndex].center;
        final travel = appearing ? matched(_splitTravel) : 1 - matched(_rejoin);
        final size = appearing ? matched(_splitScale) : travel;
        target = _centered(
          box,
          Offset.lerp(anchor, box.center, travel)!,
          NativeGlassTransition.matchedScale +
              (1 - NativeGlassTransition.matchedScale) * size,
        );
        amount = (4 * size).clamp(0.0, 1.0);
        content = appearing ? glyphIn : 1 - glyphOut;
      } else {
        final presence = reduced
            ? (appearing ? glyphIn : 1 - glyphOut)
            : appearing
            ? spring(NativeMotion.barCapsuleInOpacity)
            : 1 - spring(NativeMotion.barCapsuleOut);
        final swell = reduced
            ? 0.0
            : appearing
            ? 1 - spring(NativeMotion.barCapsuleInSize)
            : spring(NativeMotion.barCapsuleOut);
        final room = _swell[index];
        target = Rect.fromCenter(
          center: box.center,
          width: box.width + room.width * swell,
          height: box.height + room.height * swell,
        );
        amount = presence;
        content = presence;
      }
      glass.add(_glass(index, capsule, target.shift(-origin), amount));
      for (final (from: old, to: next) in symbols) {
        if (moving &&
            old != null &&
            next != null &&
            old.symbol == next.symbol) {
          final swell = math.min(
            target.width / box.width,
            target.height / box.height,
          );
          final size = Size.lerp(old.rect.size, next.rect.size, frame)! * swell;
          final rect = Rect.fromCenter(
            center: Offset.lerp(
              _project(old.rect, from.rect, target).center,
              _project(next.rect, to.rect, target).center,
              frame,
            )!,
            width: size.width,
            height: size.height,
          ).shift(-origin);
          if (widget.slot != PrismToolbarFlightSlot.bottom) {
            glyphs.add(_glyph(frame < .5 ? old : next, rect, opacity: 1));
          } else {
            const same = NativeMotion.barSameGlyphScale;
            glyphs
              ..add(
                _glyph(
                  old,
                  _centered(
                    rect,
                    rect.center,
                    reduced
                        ? 1
                        : 1 - (1 - same) * spring(NativeMotion.barSameOutSize),
                  ),
                  opacity: reduced
                      ? 1 - glyphOut
                      : 1 - spring(NativeMotion.barSameOutOpacity),
                ),
              )
              ..add(
                _glyph(
                  next,
                  _centered(
                    rect,
                    rect.center,
                    reduced
                        ? 1
                        : same +
                              (1 - same) * spring(NativeMotion.barSameInSize),
                  ),
                  opacity: reduced
                      ? glyphIn
                      : spring(NativeMotion.barSameInOpacity),
                ),
              );
          }
          continue;
        }
        if (old != null) {
          final rect = _project(old.rect, from!.rect, target).shift(-origin);
          glyphs.add(
            moving
                ? _glyph(
                    old,
                    _centered(old.rect, rect.center, shrinkOut),
                    opacity: 1 - glyphOut,
                  )
                : _glyph(old, rect, opacity: content),
          );
        }
        if (next != null) {
          final rect = _project(next.rect, to!.rect, target).shift(-origin);
          glyphs.add(
            moving
                ? _glyph(
                    next,
                    _centered(next.rect, rect.center, growIn),
                    opacity: glyphIn,
                  )
                : _glyph(next, rect, opacity: content),
          );
        }
      }
    }
    return [...glass, ...glyphs];
  }

  List<Widget> _interactive(double fraction, Offset origin) {
    final t = fraction;
    final reduced = widget.reduced;
    final boxes = [
      for (final (:from, :to) in _pairs)
        Rect.lerp(from?.rect ?? to!.rect, to?.rect ?? from!.rect, t)!,
    ];
    final materializeScale = _pairs.length > 1 || reduced
        ? 1.0
        : NativeGlassTransition.materializeScale;
    final glass = <Widget>[];
    final glyphs = <Widget>[];
    for (var index = 0; index < _pairs.length; index++) {
      final (:from, :to) = _pairs[index];
      final capsule = (to ?? from)!;
      final appearing = from == null;
      final moving = from != null && to != null;
      final presence = appearing ? t : 1 - t;
      final anchorIndex = _anchors[index];
      final anchor = anchorIndex < 0 ? null : boxes[anchorIndex].center;
      final matched = anchor != null;
      final symbols = _symbols(from, to);
      final unchanged = _unchanged(symbols);
      final box = boxes[index];
      final target = moving
          ? _centered(
              box,
              box.center,
              1 + (unchanged || reduced ? 0 : .18 * math.sin(math.pi * t)),
            )
          : _centered(
              box,
              Offset.lerp(anchor ?? box.center, box.center, presence)!,
              matched
                  ? NativeGlassTransition.matchedScale +
                        (1 - NativeGlassTransition.matchedScale) * presence
                  : 1 + (materializeScale - 1) * (1 - presence),
            );
      final amount = moving
          ? 1.0
          : matched
          ? (4 * presence).clamp(0.0, 1.0)
          : presence;
      glass.add(_glass(index, capsule, target.shift(-origin), amount));
      void addGlyph(_Glyph glyph, Rect rect, double visibility) => glyphs.add(
        _glyph(
          glyph,
          rect.shift(-origin),
          opacity: visibility,
          scale: moving && !reduced ? .4 + .6 * visibility : 1,
        ),
      );
      final glyphTarget =
          widget.from.capsules.isEmpty || widget.to.capsules.isEmpty
          ? box
          : target;
      for (final (from: old, to: next) in symbols) {
        if (old != null && next != null) {
          final frame = Rect.lerp(
            _project(old.rect, from!.rect, glyphTarget),
            _project(next.rect, to!.rect, glyphTarget),
            t,
          )!;
          if (old.symbol == next.symbol) {
            addGlyph(t < .5 ? old : next, frame, 1);
          } else {
            addGlyph(old, frame, 1 - t);
            addGlyph(next, frame, t);
          }
        } else if (old != null) {
          addGlyph(old, _project(old.rect, from!.rect, glyphTarget), 1 - t);
        } else if (next != null) {
          addGlyph(next, _project(next.rect, to!.rect, glyphTarget), t);
        }
      }
    }
    return [...glass, ...glyphs];
  }

  @override
  Widget build(BuildContext context) {
    final materializing =
        widget.from.capsules.isEmpty || widget.to.capsules.isEmpty;
    return ExcludeSemantics(
      child: PrismTheme(
        data: widget.theme,
        child: PrismGroup(
          key: ValueKey(widget.slot),
          spacing: materializing ? 0 : widget.spacing,
          child: AnimatedBuilder(
            animation: widget.progress,
            builder: (context, _) {
              final fraction = widget.progress.value.clamp(0.0, 1.0);
              final origin = Offset.lerp(
                widget.from.origin,
                widget.to.origin,
                fraction,
              )!;
              return SizedBox.expand(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: widget.interactive
                      ? _interactive(fraction, origin)
                      : _timed(fraction, origin),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
