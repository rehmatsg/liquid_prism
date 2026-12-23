import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
class PrismToolbarFlightGlyph extends StatelessWidget {
  const new({
    super.key,
    required this.identity,
    required this.child,
    this.glyphId,
  });

  final Key identity;
  final Object? glyphId;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

@internal
class PrismToolbarFlightSymbol extends StatelessWidget {
  const new({super.key, required this.child, this.glyphId});

  final Object? glyphId;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

@internal
class PrismToolbarFlightBadge extends StatelessWidget {
  const new({
    super.key,
    required this.identity,
    required this.badge,
    required this.child,
  });

  final Key identity;
  final PrismBadge badge;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

@internal
enum PrismToolbarFlightSlot { rail, railBottom, leading, trailing, bottom }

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

Widget _flightPlaceholder(
  PrismToolbarFlightSlot slot,
  Size size,
  Widget child,
) {
  final hidden = Visibility(
    visible: false,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: child,
  );
  final alignment = switch (slot) {
    PrismToolbarFlightSlot.trailing => AlignmentDirectional.centerEnd,
    PrismToolbarFlightSlot.leading => AlignmentDirectional.centerStart,
    PrismToolbarFlightSlot.rail => Alignment.topCenter,
    PrismToolbarFlightSlot.railBottom => Alignment.bottomCenter,
    PrismToolbarFlightSlot.bottom => null,
  };
  if (alignment == null) return hidden;
  final vertical =
      slot == PrismToolbarFlightSlot.rail ||
      slot == PrismToolbarFlightSlot.railBottom;
  return LayoutBuilder(
    builder: (context, constraints) => SizedBox.fromSize(
      size: size,
      child: OverflowBox(
        alignment: alignment,
        minWidth: 0,
        minHeight: 0,
        maxWidth: vertical && size.width > 0
            ? size.width
            : constraints.maxWidth,
        maxHeight: !vertical && size.height > 0
            ? size.height
            : constraints.maxHeight,
        child: hidden,
      ),
    ),
  );
}

@internal
Widget prismToolbarRouteFlight({
  required PrismToolbarFlightSlot slot,
  required double spacing,
  required bool flies,
  required Widget child,
}) => HeroMode(
  enabled: flies,
  child: Hero(
    tag: slot,
    transitionOnUserGestures: true,
    curve: Curves.linear,
    createRectTween: (_, _) => RectTween(begin: Rect.zero, end: Rect.zero),
    placeholderBuilder: (context, size, child) =>
        _flightPlaceholder(slot, size, child),
    flightShuttleBuilder: (context, animation, direction, from, to) {
      final pushing = direction == HeroFlightDirection.push;
      final route = ModalRoute.of(pushing ? to : from)!;
      return _ToolbarFlight(
        slot: slot,
        from: _captureToolbar(from),
        to: _captureToolbar(to),
        toContext: to,
        progress: pushing ? animation : ReverseAnimation(animation),
        controller: _controllerOf(route.animation),
        gesture: route.navigator!.userGestureInProgressNotifier,
        interactive: route.navigator!.userGestureInProgress,
        reduced: prismReducedMotionOf(to),
        destination: ModalRoute.of(to),
        spacing: spacing,
        theme: PrismTheme.of(to),
      );
    },
    child: _FlightCover(slot: slot, flies: flies, child: child),
  ),
);

AnimationController? _controllerOf(Animation<double>? animation) =>
    switch (animation) {
      final AnimationController controller => controller,
      ProxyAnimation(:final parent) => _controllerOf(parent),
      CurvedAnimation(:final parent) => _controllerOf(parent),
      _ => null,
    };

typedef _Glyph = ({Key key, Rect rect, Object? symbol, Widget child});
typedef _Badge = ({Rect rect, PrismBadge badge, Widget child});
typedef _Capsule = ({
  Rect rect,
  RawPrismSurface surface,
  List<_Glyph> glyphs,
  Map<Key, _Badge> badges,
});
typedef _Toolbar = List<_Capsule>;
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
  void visit(
    Element element,
    List<_Glyph>? glyphs,
    Key? inheritedIdentity,
    Object? inheritedGlyphId,
  ) {
    final widget = element.widget;
    final identity = widget is PrismToolbarFlightGlyph
        ? widget.identity
        : inheritedIdentity;
    final glyphId = switch (widget) {
      PrismToolbarFlightGlyph(:final glyphId?) => glyphId,
      PrismToolbarFlightSymbol(:final glyphId?) => glyphId,
      _ => inheritedGlyphId,
    };
    if (widget is PrismToolbarFlightBadge) {
      final rect = frame(element);
      if (rect == null || rect.isEmpty) return;
      final owner = capsules.reversed
          .where(
            (capsule) =>
                capsule.glyphs.any((glyph) => glyph.key == widget.identity),
          )
          .firstOrNull;
      owner?.badges[widget.identity] = (
        rect: rect,
        badge: widget.badge,
        child: SizedBox.fromSize(
          size: rect.size,
          child: InheritedTheme.captureAll(element, widget.child),
        ),
      );
      return;
    }
    if (widget is RawPrismSurface && widget.role == PrismRole.toolbar) {
      final rect = frame(element);
      if (rect == null || rect.isEmpty) return;
      final contents = <_Glyph>[];
      capsules.add((rect: rect, surface: widget, glyphs: contents, badges: {}));
      element.visitChildren((child) => visit(child, contents, null, null));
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
              symbol: glyphId ?? widget.icon,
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
              symbol: glyphId ?? data,
              child: Text(
                data,
                style: DefaultTextStyle.of(element).style.merge(widget.style),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ));
            return;
          case PrismToolbarFlightSymbol(child: final glyph)
              when glyph is! Icon &&
                  (glyph is! Text || glyph.data == null) &&
                  !_marksDeeper(element):
            glyphs.add((
              key: identity,
              rect: rect,
              symbol:
                  glyphId ??
                  (glyph.key == null
                      ? (glyph.runtimeType, item: identity)
                      : (glyph.runtimeType, glyph.key)),
              child: SizedBox.fromSize(
                size: rect.size,
                child: InheritedTheme.captureAll(element, glyph),
              ),
            ));
            return;
          default:
            break;
        }
      }
    }
    element.visitChildren((child) => visit(child, glyphs, identity, glyphId));
  }

  (context as Element).visitChildren((child) => visit(child, null, null, null));
  return capsules;
}

bool _marksDeeper(Element element) {
  var found = false;
  void search(Element child) {
    if (found) return;
    found = child.widget is PrismToolbarFlightSymbol;
    if (!found) child.visitChildren(search);
  }

  element.visitChildren(search);
  return found;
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

/// Whether one glass can turn into the other by fading its tint.
bool _sameMaterial(_Capsule a, _Capsule b) =>
    a.surface.glass?.variant == b.surface.glass?.variant;

bool _shareItem(_Capsule a, _Capsule b) =>
    a.glyphs.any((old) => b.glyphs.any((next) => old.key == next.key));

/// Pairs capsules that share an item, then the ones nearest to each other.
List<_Pair<_Capsule>> _pairCapsules(_Toolbar from, _Toolbar to) {
  final candidates =
      [
        for (final before in from)
          for (final after in to)
            if (_sameMaterial(before, after))
              (
                before: before,
                after: after,
                rank: _shareItem(before, after) ? 0 : 1,
                distance:
                    (before.rect.center - after.rect.center).distanceSquared,
              ),
      ]..sort(
        (a, b) => a.rank != b.rank
            ? a.rank.compareTo(b.rank)
            : a.distance.compareTo(b.distance),
      );
  final joined = <_Capsule, _Capsule>{};
  for (final (:before, :after, rank: _, distance: _) in candidates) {
    if (joined.containsKey(before) || joined.containsValue(after)) continue;
    joined[before] = after;
  }
  return [
    for (final before in from) (from: before, to: joined[before]),
    for (final after in to)
      if (!joined.containsValue(after)) (from: null, to: after),
  ];
}

/// The glass [t] of the way from [a] to [b], whose tints fade through none.
PrismGlass? _fadeTint(PrismGlass? a, PrismGlass? b, double t) {
  if (a == null || b == null || a == b) return b;
  final faded = t.clamp(0.0, 1.0);
  final (tint, strength) = switch ((a.tintColor, b.tintColor)) {
    (final before, null) => (before, 1 - faded),
    (null, final after) => (after, faded),
    (final before, final after) =>
      faded < .5 ? (before, 1 - 2 * faded) : (after, 2 * faded - 1),
  };
  return b.tint(tint?.withValues(alpha: tint.a * strength));
}

bool _sameToolbar(_Toolbar a, _Toolbar b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    final left = a[i];
    final right = b[i];
    if (left.rect != right.rect ||
        left.surface.glass != right.surface.glass ||
        left.glyphs.length != right.glyphs.length ||
        left.badges.length != right.badges.length) {
      return false;
    }
    for (final MapEntry(:key, :value) in left.badges.entries) {
      final badge = right.badges[key];
      if (badge == null ||
          badge.badge != value.badge ||
          badge.rect != value.rect) {
        return false;
      }
    }
    for (var j = 0; j < left.glyphs.length; j++) {
      if (left.glyphs[j].key != right.glyphs[j].key ||
          left.glyphs[j].symbol != right.glyphs[j].symbol ||
          left.glyphs[j].rect != right.glyphs[j].rect) {
        return false;
      }
    }
  }
  return true;
}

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
    if (capsule == null || !_sameMaterial(capsule, moving)) continue;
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
const _tail = .9;
const _return = NativeTimedSpring(.375, .78);

class _ToolbarFlight extends StatefulWidget {
  const new({
    required this.slot,
    required this.from,
    required this.to,
    required this.toContext,
    required this.progress,
    required this.controller,
    required this.gesture,
    required this.interactive,
    required this.reduced,
    required this.destination,
    required this.spacing,
    required this.theme,
  });

  final PrismToolbarFlightSlot slot;
  final _Toolbar from;
  final _Toolbar to;
  final BuildContext toContext;
  final Animation<double> progress;
  final AnimationController? controller;
  final ValueListenable<bool> gesture;
  final bool interactive;
  final bool reduced;
  final ModalRoute<Object?>? destination;
  final double spacing;
  final PrismThemeData theme;

  @override
  State<_ToolbarFlight> createState() => _ToolbarFlightState();
}

class _FlightPlan {
  new(this.flight) : to = flight.to {
    _plan();
  }

  final _ToolbarFlight flight;
  _Toolbar to;
  late List<_Pair<_Capsule>> _pairs;
  late List<int> _anchors;
  late Set<int> _pulsing;
  late List<Size> _swell;
  Duration? _start;
  double? _reversedAt;
  ({double at, double frame})? _release;
  bool _cancelled = false;

  /// Follows the destination toolbar; returns whether the plan changed.
  bool syncTarget() {
    final context = flight.toContext;
    if (!context.mounted) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final next = _captureToolbar(context);
    if (_sameToolbar(to, next)) return false;
    to = next;
    _plan();
    return true;
  }

  void _plan() {
    _pairs = _pairCapsules(flight.from, to);
    _anchors = [
      for (final (:from, :to) in _pairs)
        if ((from != null && to != null) || flight.reduced)
          -1
        else
          _nearestAnchor((from ?? to)!, _pairs, appearing: from == null),
    ];
    _pulsing = _anchors.where((index) => index >= 0).toSet();
    final rects = [
      for (final capsule in [...flight.from, ...to]) capsule.rect,
    ];
    _swell = [
      for (final (:from, :to) in _pairs)
        if (from != null && to != null)
          Size.zero
        else
          _swellRoom((from ?? to)!.rect, rects),
    ];
  }

  static double _bulgeWidth(double width) => math.min(
    width * NativeMotion.barItemBulge,
    NativeMotion.barItemBulgeMaxWidth,
  );

  static Size _swellRoom(Rect rect, List<Rect> others) {
    var width = _bulgeWidth(rect.width);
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

  double clock() {
    final now = SchedulerBinding.instance.currentFrameTimeStamp;
    final start = _start ??= now;
    return (now - start).inMicroseconds / Duration.microsecondsPerSecond;
  }

  Widget _glass(
    int index,
    _Capsule capsule,
    PrismGlass? glass,
    Rect rect,
    double amount,
  ) {
    final lens = capsule.surface;
    return Positioned.fromRect(
      key: ValueKey(index),
      rect: rect,
      child: PrismPresence(
        progress: AlwaysStoppedAnimation(amount),
        child: RawPrismSurface(
          glass: glass,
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

  Widget _mark(Widget child, Rect rect, {required double opacity}) =>
      Positioned.fromRect(
        rect: rect,
        child: PrismContentPresence(
          presence: opacity,
          blur: 4,
          child: FittedBox(child: child),
        ),
      );

  void _badges(
    List<Widget> marks,
    _Badge? before,
    _Badge? after, {
    required _Capsule? from,
    required _Capsule? to,
    required bool moving,
    required Rect box,
    required Rect target,
    required double travelled,
    required double fadeOut,
    required double fadeIn,
  }) {
    Rect at(_Badge badge, _Capsule capsule) => moving
        ? Rect.fromCenter(
            center: _place(
              badge.rect.center - capsule.rect.center,
              box,
              target,
            ),
            width: badge.rect.width,
            height: badge.rect.height,
          )
        : _project(badge.rect, capsule.rect, target);
    if (moving &&
        before != null &&
        after != null &&
        before.badge == after.badge) {
      marks.add(
        _mark(
          travelled < .5 ? before.child : after.child,
          _between(
            before.rect.shift(-from!.rect.center),
            after.rect.shift(-to!.rect.center),
            travelled,
            box: box,
            target: target,
          ),
          opacity: 1,
        ),
      );
      return;
    }
    if (before != null) {
      marks.add(_mark(before.child, at(before, from!), opacity: fadeOut));
    }
    if (after != null) {
      marks.add(_mark(after.child, at(after, to!), opacity: fadeIn));
    }
  }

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

  /// A mark both capsules hold, [travelled] of the way from [before] to
  /// [after], which are relative to their own capsule's centre.
  static Rect _between(
    Rect before,
    Rect after,
    double travelled, {
    required Rect box,
    required Rect target,
  }) {
    final size = Size.lerp(before.size, after.size, travelled)!;
    return Rect.fromCenter(
      center: _place(
        Offset.lerp(before.center, after.center, travelled)!,
        box,
        target,
      ),
      width: size.width,
      height: size.height,
    );
  }

  static Offset _place(Offset offset, Rect box, Rect target) =>
      target.center +
      Offset(
        offset.dx * target.width / box.width,
        offset.dy * target.height / box.height,
      );

  double _tracked(double fraction) =>
      flight.reduced ? 0 : NativeMotion.barSwipeTracking * fraction;

  void follow(double fraction) {
    if (!flight.interactive || _release != null || _cancelled) return;
    final released = flight.controller?.isAnimating ?? !flight.gesture.value;
    if (!released) return;
    if (flight.progress.status == AnimationStatus.forward) {
      _release = (at: clock(), frame: _tracked(fraction));
    } else {
      _cancelled = true;
    }
  }

  bool get handsOff =>
      !_cancelled &&
      _reversedAt == null &&
      (!flight.interactive || _release != null);

  bool settledAt(double clock) => _morph(clock) >= _tail;

  double _morph(double clock) {
    final release = _release;
    return release == null
        ? clock
        : math.max<double>(
            0,
            clock - release.at - NativeMotion.barSwipeRelease,
          );
  }

  Widget frame(double fraction, {bool tail = false}) {
    final release = _release;
    final dragging = flight.interactive && release == null;
    final seconds = _morph(clock());
    if (!dragging &&
        !tail &&
        _reversedAt == null &&
        flight.progress.status == AnimationStatus.reverse) {
      _reversedAt = seconds;
    }
    final reversed = _reversedAt;
    final weight = reversed == null
        ? 1.0
        : Curves.easeInOut.transform((fraction / _settleSpan).clamp(0.0, 1.0));
    final reduced = flight.reduced;
    double run(double Function(double seconds) curve) {
      if (dragging) return 0;
      final value = reversed == null || seconds <= reversed
          ? curve(seconds)
          : curve(reversed) * (1 - _return.progress(seconds - reversed));
      final target = reversed == null ? 1.0 : 0.0;
      return target + (value - target) * weight;
    }

    double spring(NativeTimedSpring curve) => run(curve.progress);
    double matched(SpringSimulation curve) =>
        run((seconds) => curve.x(math.max(0, seconds - .035)));
    final travelled = spring(
      reduced ? NativeMotion.barReducedFrame : NativeMotion.barItemFrame,
    );
    final start = release?.frame ?? 0;
    final frame = dragging
        ? _tracked(fraction)
        : start + (1 - start) * travelled;
    final bulgeHeight = reduced || dragging
        ? 0.0
        : NativeMotion.barItemBulgeHeight.at(seconds) * weight;
    final bulgeWidth = reduced || dragging
        ? 0.0
        : NativeMotion.barItemBulgeWidth.at(seconds) * weight;
    final pulse = reduced || dragging
        ? 0.0
        : prismNeighbourPulse(seconds, NativeGlassTransition.pulse) * weight;
    final glyphIn = spring(
      reduced ? NativeMotion.barReducedIn : NativeMotion.barGlyphInOpacity,
    );
    final glyphOut = spring(
      reduced ? NativeMotion.barReducedOut : NativeMotion.barGlyphOutOpacity,
    );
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
    final badges = <Widget>[];
    for (var index = 0; index < _pairs.length; index++) {
      final (:from, :to) = _pairs[index];
      final capsule = (to ?? from)!;
      final appearing = from == null;
      final moving = from != null && to != null;
      final recolored = moving && !_sameGlass(from, to);
      final box = boxes[index];
      final anchorIndex = _anchors[index];
      final symbols = _symbols(from, to);
      final Rect target;
      final double amount;
      final double content;
      var material = capsule.surface.glass;
      if (moving) {
        material = _fadeTint(from.surface.glass, material, glyphIn);
        final changed =
            recolored || !_unchanged(symbols) || from.rect.size != to.rect.size;
        target = _pulsing.contains(index)
            ? _centered(box, box.center, 1 + pulse)
            : changed
            ? Rect.fromCenter(
                center: box.center,
                width: box.width + _bulgeWidth(box.width) * bulgeWidth,
                height:
                    box.height * (1 + NativeMotion.barItemBulge * bulgeHeight),
              )
            : box;
        amount = 1;
        content = 1;
      } else if (anchorIndex >= 0) {
        final anchor = boxes[anchorIndex].center;
        final rejoin = 1 - matched(_rejoin);
        final travel = appearing ? matched(_splitTravel) : (1 - start) * rejoin;
        final size = appearing
            ? matched(_splitScale)
            : dragging
            ? 1.0
            : rejoin;
        target = _centered(
          box,
          Offset.lerp(
            anchor,
            box.center,
            dragging && !appearing ? 1 - frame : travel,
          )!,
          NativeGlassTransition.matchedScale +
              (1 - NativeGlassTransition.matchedScale) * size,
        );
        final source = _pairs[anchorIndex];
        material = appearing
            ? _fadeTint(source.from!.surface.glass, material, glyphIn)
            : _fadeTint(material, source.to!.surface.glass, glyphIn);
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
      glass.add(_glass(index, capsule, material, target, amount));
      for (final (from: old, to: next) in symbols) {
        _badges(
          badges,
          old == null ? null : from?.badges[old.key],
          next == null ? null : to?.badges[next.key],
          from: from,
          to: to,
          moving: moving,
          box: box,
          target: target,
          travelled: travelled,
          fadeOut: moving ? 1 - glyphOut : content,
          fadeIn: moving ? glyphIn : content,
        );
        if (moving &&
            old != null &&
            next != null &&
            old.symbol == next.symbol) {
          final swell = math.min(
            target.width / box.width,
            target.height / box.height,
          );
          final between = _between(
            old.rect.shift(-from.rect.center),
            next.rect.shift(-to.rect.center),
            travelled,
            box: box,
            target: target,
          );
          final rect = _centered(between, between.center, swell);
          if (recolored) {
            glyphs
              ..add(_mark(old.child, rect, opacity: 1 - glyphOut))
              ..add(_mark(next.child, rect, opacity: glyphIn));
          } else if (flight.slot != PrismToolbarFlightSlot.bottom) {
            glyphs.add(
              _mark((travelled < .5 ? old : next).child, rect, opacity: 1),
            );
          } else {
            const same = NativeMotion.barSameGlyphScale;
            glyphs
              ..add(
                _mark(
                  old.child,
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
                _mark(
                  next.child,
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
          final rect = _project(old.rect, from!.rect, target);
          final centre = _place(
            old.rect.center - from.rect.center,
            box,
            target,
          );
          glyphs.add(
            moving
                ? _mark(
                    old.child,
                    _centered(old.rect, centre, shrinkOut),
                    opacity: 1 - glyphOut,
                  )
                : _mark(old.child, rect, opacity: content),
          );
        }
        if (next != null) {
          final rect = _project(next.rect, to!.rect, target);
          glyphs.add(
            moving
                ? _mark(
                    next.child,
                    _centered(next.rect, rect.center, growIn),
                    opacity: glyphIn,
                  )
                : _mark(next.child, rect, opacity: content),
          );
        }
      }
    }
    return SizedBox.expand(
      child: Stack(
        clipBehavior: Clip.none,
        children: [...glass, ...glyphs, ...badges],
      ),
    );
  }
}

class _ToolbarFlightState extends State<_ToolbarFlight> {
  late _FlightPlan _flight = _FlightPlan(widget);
  OverlayState? _overlay;
  bool _handedOff = false;
  bool _syncScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.progress.addStatusListener(_status);
  }

  void _scheduleTargetSync() {
    if (_syncScheduled || _handedOff || !widget.toContext.mounted) return;
    _syncScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      if (!mounted || _handedOff) return;
      if (_flight.syncTarget()) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _overlay = Overlay.maybeOf(context);
  }

  @override
  void didUpdateWidget(_ToolbarFlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeStatusListener(_status);
      widget.progress.addStatusListener(_status);
    }
    if (!identical(oldWidget.from, widget.from) ||
        !identical(oldWidget.to, widget.to)) {
      _flight = _FlightPlan(widget);
    }
  }

  @override
  void dispose() {
    widget.progress.removeStatusListener(_status);
    super.dispose();
  }

  void _status(AnimationStatus status) {
    if (status != AnimationStatus.completed || _handedOff) return;
    final overlay = _overlay;
    final destination = widget.destination;
    if (overlay == null ||
        !_flight.handsOff ||
        _flight.settledAt(_flight.clock())) {
      return;
    }
    _handedOff = true;
    _FlightCover.hold(destination, widget.slot, held: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlightTail(
        flight: _flight,
        destination: destination,
        onDone: () {
          _FlightCover.hold(destination, widget.slot, held: false);
          entry
            ..remove()
            ..dispose();
        },
      ),
    );
    overlay.insert(entry);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => _handedOff
      ? const SizedBox.shrink()
      : _flightChrome(
          _flight,
          AnimatedBuilder(
            animation: widget.progress,
            builder: (context, _) {
              _scheduleTargetSync();
              final fraction = widget.progress.value.clamp(0.0, 1.0);
              _flight.follow(fraction);
              return _flight.frame(fraction);
            },
          ),
        );
}

Widget _flightChrome(_FlightPlan plan, Widget child) {
  final flight = plan.flight;
  final materializing = flight.from.isEmpty || plan.to.isEmpty;
  return ExcludeSemantics(
    child: PrismTheme(
      data: flight.theme,
      child: PrismGroup(
        key: ValueKey(flight.slot),
        spacing: materializing ? 0 : flight.spacing,
        child: child,
      ),
    ),
  );
}

class _FlightTail extends StatefulWidget {
  const new({
    required this.flight,
    required this.destination,
    required this.onDone,
  });

  final _FlightPlan flight;
  final ModalRoute<Object?>? destination;
  final VoidCallback onDone;

  @override
  State<_FlightTail> createState() => _FlightTailState();
}

class _FlightTailState extends State<_FlightTail>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  void _tick(Duration _) {
    if (_done) return;
    final route = widget.destination;
    if (widget.flight.settledAt(widget.flight.clock()) ||
        (route != null && !route.isCurrent)) {
      _done = true;
      _ticker.stop();
      widget.onDone();
      return;
    }
    widget.flight.syncTarget();
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: Rect.zero,
    child: IgnorePointer(
      child: _flightChrome(widget.flight, widget.flight.frame(1, tail: true)),
    ),
  );
}

class _FlightCover extends StatefulWidget {
  const new({required this.slot, required this.flies, required this.child});

  final PrismToolbarFlightSlot slot;
  final bool flies;
  final Widget child;

  static final Expando<Set<PrismToolbarFlightSlot>> _held = Expando();
  static final Expando<Map<PrismToolbarFlightSlot, _FlightCoverState>> _covers =
      Expando();

  static void hold(
    ModalRoute<Object?>? route,
    PrismToolbarFlightSlot slot, {
    required bool held,
  }) {
    if (route == null) return;
    final slots = _held[route] ??= {};
    if (held ? !slots.add(slot) : !slots.remove(slot)) return;
    _covers[route]?[slot]?._refresh();
  }

  @override
  State<_FlightCover> createState() => _FlightCoverState();
}

class _FlightCoverState extends State<_FlightCover> {
  ModalRoute<Object?>? _modal;
  ModalRoute<Object?>? _route;

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _modal = ModalRoute.of(context);
    _attach();
  }

  @override
  void didUpdateWidget(_FlightCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flies != widget.flies) _attach();
  }

  void _attach() {
    final route = widget.flies ? _modal : null;
    if (route == _route) return;
    _release();
    _route = route;
    if (route != null) {
      (_FlightCover._covers[route] ??= {})[widget.slot] = this;
    }
  }

  void _release() {
    final covers = _route == null ? null : _FlightCover._covers[_route!];
    if (covers != null && identical(covers[widget.slot], this)) {
      covers.remove(widget.slot);
    }
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    final held =
        route != null &&
        (_FlightCover._held[route]?.contains(widget.slot) ?? false);
    return Visibility(
      visible: !held,
      maintainState: true,
      maintainAnimation: true,
      maintainSize: true,
      maintainInteractivity: true,
      maintainSemantics: true,
      child: widget.child,
    );
  }
}
