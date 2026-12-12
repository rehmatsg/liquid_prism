import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Layout a scaffold's tab bar accessory is shown in.
///
/// {@category Navigation & Chrome}
enum PrismTabBarAccessoryPlacement {
  /// Full width above the tab bar, or in the content column beside a rail.
  expanded,

  /// In the minimized tab bar's row, between its circles.
  inline;

  /// The placement of the enclosing tab bar accessory, or null outside one.
  static PrismTabBarAccessoryPlacement? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TabBarAccessoryScope>()
      ?.placement;

  /// The placement of the enclosing tab bar accessory; expanded outside one.
  static PrismTabBarAccessoryPlacement of(BuildContext context) =>
      maybeOf(context) ?? expanded;
}

@internal
class TabBarAccessoryScope extends InheritedWidget {
  const new({super.key, required this.placement, required super.child});

  final PrismTabBarAccessoryPlacement placement;

  @override
  bool updateShouldNotify(TabBarAccessoryScope oldWidget) =>
      placement != oldWidget.placement;
}

@internal
enum TabBarAccessoryState { expanded, inline, search }

@internal
enum TabBarAccessoryKind { bar, rail, detached }

@internal
final class TabBarAccessoryMotion extends ChangeNotifier {
  new({required TickerProvider vsync})
    : _span = RetargetablePrismSpring(vsync: vsync)..value = 1,
      _row = RetargetablePrismSpring(vsync: vsync)..value = 1 {
    _span.addListener(notifyListeners);
    _row.addListener(notifyListeners);
  }

  final RetargetablePrismSpring _span;
  final RetargetablePrismSpring _row;
  TabBarAccessoryState? _state;
  Rect? _from;
  Rect? _last;

  TabBarAccessoryState get state => _state ?? TabBarAccessoryState.expanded;

  void move(TabBarAccessoryState state, {required bool immediate}) {
    final first = _state == null;
    if (state == _state) {
      if (immediate) _settle();
      return;
    }
    final previous = this.state;
    _state = state;
    if (first || immediate || _last == null) {
      _settle();
      notifyListeners();
      return;
    }
    _from = _last;
    _span.value = 0;
    _row.value = 0;
    final collapsing =
        state == TabBarAccessoryState.inline ||
        (state == TabBarAccessoryState.search &&
            previous == TabBarAccessoryState.expanded);
    final spanSpring = collapsing
        ? NativeMotion.tabAccessoryLead
        : NativeMotion.tabAccessoryWiden;
    final rowSpring = collapsing
        ? NativeMotion.tabAccessoryDrop
        : NativeMotion.tabAccessoryLead;
    _span.retarget(
      1,
      spanSpring,
      velocity: 0,
      precision: _precision,
      delay: collapsing ? Duration.zero : NativeMotion.tabAccessoryWidenDelay,
    );
    _row.retarget(
      1,
      rowSpring,
      velocity: 0,
      precision: _precision,
      delay: collapsing ? NativeMotion.tabAccessoryDropDelay : Duration.zero,
    );
    notifyListeners();
  }

  static final double? _precision = PrismSettle.precision(pixelsPerUnit: 400);

  void _settle() {
    _span
      ..stop()
      ..value = 1;
    _row
      ..stop()
      ..value = 1;
    _from = null;
  }

  Rect place(Rect target) {
    final from = _from;
    final rect = from == null
        ? target
        : Rect.fromLTRB(
            lerpDouble(from.left, target.left, _span.value)!,
            lerpDouble(from.top, target.top, _row.value)!,
            lerpDouble(from.right, target.right, _span.value)!,
            lerpDouble(from.bottom, target.bottom, _row.value)!,
          );
    _last = rect;
    return rect;
  }

  @override
  void dispose() {
    _span.dispose();
    _row.dispose();
    super.dispose();
  }
}

@internal
class TabBarAccessory extends StatelessWidget {
  const new({
    super.key,
    required this.placement,
    required this.style,
    required this.child,
  });

  final PrismTabBarAccessoryPlacement placement;
  final PrismTabBarStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    final foreground = style.unselectedColor ?? colors.label;
    return TabBarAccessoryScope(
      placement: placement,
      child: RawPrismSurface(
        glass: style.glass,
        optics: style.optics,
        blur: style.blur,
        shape: PrismShape.capsule,
        role: PrismRole.tabBar,
        child: SizedBox.expand(
          child: ClipPath(
            clipper: const _CapsuleClipper(),
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: foreground),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleClipper extends CustomClipper<Path> {
  const new();

  @override
  Path getClip(Size size) => PrismShape.capsule.path(size);

  @override
  bool shouldReclip(_CapsuleClipper oldClipper) => false;
}
