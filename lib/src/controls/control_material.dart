import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Springs and minimum tap-lift time that drive one control's interaction.
@internal
typedef ControlSprings = ({
  SpringDescription travel,
  SpringDescription tracking,
  SpringDescription lift,
  SpringDescription release,
  Duration hangTime,
});

/// Captured native control geometry and spring defaults.
@internal
abstract final class NativeControl {
  /// Native minimum side of a control's touch target.
  static const hitExtent = 44.0;

  /// Native resting small-control thumb size.
  static const thumbSize = Size(37, 24);

  /// Native switch thumb size while lifted.
  static const liftedThumbSize = Size(58, 115 / 3);

  /// Native switch track size.
  static const switchTrack = Size(63, 28);

  /// Native slider thumb enlargement while held.
  static const thumbHeldScale = 1.55;

  /// Native slider tick dot diameter.
  static const sliderTickDiameter = 3.0;

  /// Native gap between the slider track and its tick row.
  static const sliderTickGap = 4.0;

  /// Provisional gap beside a slider value label, from the 12-point search gap.
  static const sliderValueLabelGap = 12.0;

  /// Native minimum time a tapped switch or segment stays lifted.
  static const tapLiftDuration = Duration(milliseconds: 220);

  /// Touch height of a control asking for [height] before its [scale].
  static double hitHeight(double? height, double scale) =>
      math.max(hitExtent, (height ?? hitExtent) * scale);

  static SpringDescription _spring(int milliseconds, double ratio) =>
      SpringDescription.withDurationAndBounce(
        duration: Duration(milliseconds: milliseconds),
        bounce: 1 - ratio,
      );

  static final SpringDescription _smallLift = _spring(270, .625);
  static final SpringDescription _smallRelease = _spring(500, .7);
  static final SpringDescription _switchTravel = _spring(300, 1);
  static final SpringDescription _largeLift = _spring(250, 1);

  /// Native switch springs.
  static final ControlSprings switchSprings = (
    travel: _switchTravel,
    tracking: _switchTravel,
    lift: _smallLift,
    release: _smallRelease,
    hangTime: tapLiftDuration,
  );

  /// Native slider springs.
  static final ControlSprings sliderSprings = (
    travel: _spring(400, .8),
    tracking: _spring(400, 1),
    lift: _smallLift,
    release: _smallRelease,
    hangTime: Duration.zero,
  );

  /// Native segmented control springs.
  static final ControlSprings segmentSprings = (
    travel: _spring(400, .85),
    tracking: _spring(200, .85),
    lift: _largeLift,
    release: _largeLift,
    hangTime: tapLiftDuration,
  );
}

/// Widens [child] by [stretch] and flattens it by the same fraction.
@internal
class ControlStretch extends StatelessWidget {
  /// Creates a stretch around [child].
  const new({super.key, required this.stretch, required this.child});

  /// Fractional horizontal growth and vertical shrink.
  final double stretch;

  /// Content to deform.
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform(
    alignment: Alignment.center,
    transform: Matrix4.diagonal3Values(1 + stretch, 1 - stretch, 1),
    child: child,
  );
}

/// The theme's control motion under a control's own [overrides].
@internal
PrismControlMotion controlMotionOf(
  BuildContext context,
  PrismControlMotion? overrides,
) => (PrismTheme.of(context).controlMotion ?? const PrismControlMotion()).merge(
  overrides,
);

/// Hands [callback] the value that [valueAt] finds for a normalized position.
@internal
ValueChanged<double>? controlCallback<T>(
  ValueChanged<T>? callback,
  T Function(double position) valueAt,
) => callback == null ? null : (position) => callback(valueAt(position));

/// A callback dispatching [event], or null when not [enabled] or when off iOS
/// without a theme haptics hook.
@internal
VoidCallback? controlHaptic(
  BuildContext context,
  PrismHapticEvent event, {
  required bool enabled,
}) => enabled && (PrismTheme.of(context).haptics != null || PrismPlatform.isIOS)
    ? () => dispatchPrismHaptic(context, event)
    : null;

/// Dissolves a resting fill into the shared lifted lens.
@internal
class ControlThumb extends StatelessWidget {
  /// Creates a resting thumb that lifts into glass.
  const new({
    super.key,
    required this.lift,
    this.small = true,
    this.restingShadow = false,
    this.minifyUnderlay = true,
    this.color,
    this.style,
  });

  /// Normalized lift progress.
  final double lift;

  /// Whether to use the small lens family.
  final bool small;

  /// Whether to paint a shadow under the resting thumb.
  final bool restingShadow;

  /// Whether to minify content under the lifted lens.
  final bool minifyUnderlay;

  /// Resting thumb fill override.
  final Color? color;

  /// Shared lifted-lens overrides.
  final PrismLensStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    final fill = !small && colors.brightness == Brightness.dark
        ? colors.tertiaryLabel.withValues(alpha: .3)
        : colors.controlThumb;
    return ControlLens(
      lift: lift,
      role: !small
          ? PrismRole.segmentLens
          : minifyUnderlay
          ? PrismRole.controlThumb
          : PrismRole.sliderLens,
      restingColor: color ?? fill,
      restingShadow: restingShadow,
      style: style,
    );
  }
}

/// Clips track paint to its continuous contour.
@internal
class ControlTrack extends StatelessWidget {
  /// Creates a clipped control track.
  const new({
    super.key,
    required this.color,
    this.child,
    this.shape = PrismShape.capsule,
  });

  /// Track fill color.
  final Color color;

  /// Optional content clipped inside the track.
  final Widget? child;

  /// Track contour.
  final PrismShape shape;

  @override
  Widget build(BuildContext context) => PrismShapeClip(
    shape: shape,
    child: ColoredBox(
      color: color.withValues(alpha: color.a * PrismPresence.of(context)),
      child: child,
    ),
  );
}

/// Composites a disabled control's non-glass content at half opacity.
@internal
class ControlDisabled extends StatelessWidget {
  /// Creates a group that dims [child] while not [enabled].
  const new({super.key, required this.enabled, required this.child});

  /// Whether to paint the child at full opacity.
  final bool enabled;

  /// Control content without glass, dimmed as one group when disabled.
  final Widget child;

  /// Native opacity of a disabled control, composited as one group.
  static const opacity = .5;

  /// Whether [context] paints inside a dimmed group, which glass cannot sample.
  static bool dims(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DisabledGroup>()?.dims ??
      false;

  @override
  Widget build(BuildContext context) => _DisabledGroup(
    dims: !enabled,
    child: enabled
        ? child
        : ColorFiltered(
            colorFilter: const ui.ColorFilter.matrix([
              1,
              0,
              0,
              0,
              0,
              0,
              1,
              0,
              0,
              0,
              0,
              0,
              1,
              0,
              0,
              0,
              0,
              0,
              opacity,
              0,
            ]),
            child: child,
          ),
  );
}

class _DisabledGroup extends InheritedWidget {
  const new({required this.dims, required super.child});

  final bool dims;

  @override
  bool updateShouldNotify(_DisabledGroup oldWidget) => dims != oldWidget.dims;
}
