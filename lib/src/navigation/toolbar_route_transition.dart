import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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
enum PrismToolbarFlightSlot { rail, trailing }

@internal
Widget prismToolbarRouteFlight({
  required PrismToolbarFlightSlot slot,
  required double spacing,
  required Widget child,
}) => Hero(
  tag: slot,
  transitionOnUserGestures: true,
  placeholderBuilder: (context, size, child) => Visibility(
    visible: false,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: child,
  ),
  flightShuttleBuilder: (context, animation, direction, from, to) =>
      _ToolbarFlight(
        from: _captureToolbar(from),
        to: _captureToolbar(to),
        progress: direction == HeroFlightDirection.push
            ? animation
            : ReverseAnimation(animation),
        spacing: spacing,
        theme: PrismTheme.of(to),
      ),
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
  required bool pairRemaining,
}) {
  final remaining = to.toList();
  final pairs = <_Pair<T>>[];
  for (final before in from) {
    final index = remaining.indexWhere((after) => matches(before, after));
    pairs.add((from: before, to: index < 0 ? null : remaining.removeAt(index)));
  }
  if (pairRemaining) {
    for (var i = 0; i < pairs.length && remaining.isNotEmpty; i++) {
      if (pairs[i].to == null) {
        pairs[i] = (from: pairs[i].from, to: remaining.removeAt(0));
      }
    }
  }
  return [...pairs, for (final capsule in remaining) (from: null, to: capsule)];
}

Offset? _nearest(Offset position, List<_Capsule> capsules) {
  Offset? nearest;
  var distance = double.infinity;
  for (final capsule in capsules) {
    final candidate = capsule.rect.center;
    final strength = (candidate - position).distanceSquared;
    if (strength < distance) {
      nearest = candidate;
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

class _ToolbarFlight extends StatelessWidget {
  const new({
    required this.from,
    required this.to,
    required this.progress,
    required this.spacing,
    required this.theme,
  });

  final _Toolbar from;
  final _Toolbar to;
  final Animation<double> progress;
  final double spacing;
  final PrismThemeData theme;

  @override
  Widget build(BuildContext context) {
    final pairs = _pair(
      from.capsules,
      to.capsules,
      (a, b) =>
          a.glyphs.any((old) => b.glyphs.any((next) => old.key == next.key)),
      pairRemaining: true,
    );
    final materializing = from.capsules.isEmpty || to.capsules.isEmpty;
    final materializeScale = pairs.length > 1
        ? 1.0
        : NativeGlassTransition.materializeScale;
    return ExcludeSemantics(
      child: PrismTheme(
        data: theme,
        child: PrismGroup(
          spacing: materializing ? 0 : spacing,
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              final t = progress.value.clamp(0.0, 1.0);
              final origin = Offset.lerp(from.origin, to.origin, t)!;
              final glass = <Widget>[];
              final glyphs = <Widget>[];
              for (var index = 0; index < pairs.length; index++) {
                final (:from, :to) = pairs[index];
                final capsule = (to ?? from)!;
                final appearing = from == null;
                final moving = from != null && to != null;
                final presence = appearing ? t : 1 - t;
                final anchor = moving
                    ? null
                    : _nearest(
                        capsule.rect.center,
                        appearing ? this.from.capsules : this.to.capsules,
                      );
                final matched = anchor != null;
                final symbols = _pair(
                  from?.glyphs ?? const <_Glyph>[],
                  to?.glyphs ?? const <_Glyph>[],
                  (a, b) => a.key == b.key,
                  pairRemaining: from?.glyphs.length == to?.glyphs.length,
                );
                final unchanged = symbols.every(
                  (pair) =>
                      pair.from != null &&
                      pair.to != null &&
                      pair.from!.symbol == pair.to!.symbol,
                );
                final box = moving
                    ? Rect.lerp(from.rect, to.rect, t)!
                    : capsule.rect;
                final target = moving
                    ? _centered(
                        box,
                        box.center,
                        unchanged &&
                                this.from.capsules.length ==
                                    this.to.capsules.length
                            ? 1
                            : 1 + .18 * math.sin(math.pi * t),
                      )
                    : _centered(
                        box,
                        Offset.lerp(
                          anchor ?? box.center,
                          box.center,
                          presence,
                        )!,
                        matched
                            ? NativeGlassTransition.matchedScale +
                                  (1 - NativeGlassTransition.matchedScale) *
                                      presence
                            : 1 + (materializeScale - 1) * (1 - presence),
                      );
                final amount = moving
                    ? 1.0
                    : matched
                    ? math.min<double>(1, 4 * presence)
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
