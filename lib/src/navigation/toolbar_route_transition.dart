import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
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
enum PrismToolbarFlightSlot { rail, leading, trailing }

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
      duration: pushing
          ? route.transitionDuration
          : route.reverseTransitionDuration,
      interactive: route.navigator!.userGestureInProgress,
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

class _ToolbarFlight extends StatelessWidget {
  const new({
    required this.slot,
    required this.from,
    required this.to,
    required this.progress,
    required this.duration,
    required this.interactive,
    required this.spacing,
    required this.theme,
  });

  final PrismToolbarFlightSlot slot;
  final _Toolbar from;
  final _Toolbar to;
  final Animation<double> progress;
  final Duration duration;
  final bool interactive;
  final double spacing;

  double _springProgress(
    SpringSimulation spring,
    double elapsed,
    double fraction,
  ) =>
      1 +
      (spring.x(math.max(0, elapsed - .035)) - 1) * _settlingWeight(fraction);

  double _settlingWeight(double fraction) =>
      1 - Curves.easeInOut.transform(((fraction - .75) / .25).clamp(0.0, 1.0));
  final PrismThemeData theme;

  @override
  Widget build(BuildContext context) {
    final pairs = _pair(
      from.capsules,
      to.capsules,
      (a, b) =>
          _sameGlass(a, b) &&
          a.glyphs.any((old) => b.glyphs.any((next) => old.key == next.key)),
      fallback: _sameGlass,
    );
    final anchorPairs = [
      for (final (:from, :to) in pairs)
        if (from != null && to != null)
          -1
        else
          _nearestAnchor((from ?? to)!, pairs, appearing: from == null),
    ];
    final pulsing = anchorPairs.where((index) => index >= 0).toSet();
    final materializing = from.capsules.isEmpty || to.capsules.isEmpty;
    final materializeScale = pairs.length > 1
        ? 1.0
        : NativeGlassTransition.materializeScale;
    return ExcludeSemantics(
      child: PrismTheme(
        data: theme,
        child: PrismGroup(
          key: ValueKey(slot),
          spacing: materializing ? 0 : spacing,
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              final fraction = progress.value.clamp(0.0, 1.0);
              final elapsed =
                  fraction *
                  duration.inMicroseconds /
                  Duration.microsecondsPerSecond;
              final t = interactive
                  ? fraction
                  : Curves.fastOutSlowIn.transform(fraction);
              final origin = Offset.lerp(from.origin, to.origin, fraction)!;
              final pulse = interactive || pulsing.isEmpty
                  ? 0.0
                  : prismNeighbourPulse(elapsed, NativeGlassTransition.pulse) *
                        _settlingWeight(fraction);
              final boxes = [
                for (final (:from, :to) in pairs)
                  Rect.lerp(from?.rect ?? to!.rect, to?.rect ?? from!.rect, t)!,
              ];
              final glass = <Widget>[];
              final glyphs = <Widget>[];
              for (var index = 0; index < pairs.length; index++) {
                final (:from, :to) = pairs[index];
                final capsule = (to ?? from)!;
                final appearing = from == null;
                final moving = from != null && to != null;
                final presence = appearing ? t : 1 - t;
                final anchorIndex = anchorPairs[index];
                final anchor = anchorIndex < 0
                    ? null
                    : boxes[anchorIndex].center;
                final matched = anchor != null;
                final travel = !matched || interactive
                    ? presence
                    : appearing
                    ? _springProgress(_splitTravel, elapsed, fraction)
                    : 1 - _springProgress(_rejoin, elapsed, fraction);
                final size = !matched || interactive
                    ? presence
                    : appearing
                    ? _springProgress(_splitScale, elapsed, fraction)
                    : travel;
                final symbols = _pair(
                  from?.glyphs ?? const <_Glyph>[],
                  to?.glyphs ?? const <_Glyph>[],
                  (a, b) => a.key == b.key,
                  fallback: from?.glyphs.length == to?.glyphs.length
                      ? (_, _) => true
                      : null,
                );
                final unchanged = symbols.every(
                  (pair) =>
                      pair.from != null &&
                      pair.to != null &&
                      pair.from!.symbol == pair.to!.symbol,
                );
                final box = boxes[index];
                final target = moving
                    ? _centered(
                        box,
                        box.center,
                        1 +
                            (pulsing.contains(index)
                                ? pulse
                                : unchanged
                                ? 0
                                : .18 * math.sin(math.pi * t)),
                      )
                    : _centered(
                        box,
                        Offset.lerp(anchor ?? box.center, box.center, travel)!,
                        matched
                            ? NativeGlassTransition.matchedScale +
                                  (1 - NativeGlassTransition.matchedScale) *
                                      size
                            : 1 + (materializeScale - 1) * (1 - presence),
                      );
                final amount = moving
                    ? 1.0
                    : matched
                    ? (4 * size).clamp(0.0, 1.0)
                    : presence;
                final lens = capsule.surface;
                glass.add(
                  Positioned.fromRect(
                    key: ValueKey(index),
                    rect: target.shift(-origin),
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
                  ),
                );
                void addGlyph(_Glyph glyph, Rect rect, double visibility) {
                  glyphs.add(
                    Positioned.fromRect(
                      rect: rect.shift(-origin),
                      child: PrismContentPresence(
                        presence: visibility,
                        blur: 4,
                        child: Transform.scale(
                          scale: moving ? .4 + .6 * visibility : 1,
                          child: FittedBox(child: glyph.child),
                        ),
                      ),
                    ),
                  );
                }

                final glyphTarget = materializing ? box : target;
                for (final pair in symbols) {
                  final old = pair.from;
                  final next = pair.to;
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
                    addGlyph(
                      old,
                      _project(old.rect, from!.rect, glyphTarget),
                      1 - t,
                    );
                  } else if (next != null) {
                    addGlyph(
                      next,
                      _project(next.rect, to!.rect, glyphTarget),
                      t,
                    );
                  }
                }
              }
              return SizedBox.expand(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [...glass, ...glyphs],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
