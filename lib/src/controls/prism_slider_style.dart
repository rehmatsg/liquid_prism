import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Geometry, colors, and thumb overrides for `PrismSlider`.
///
/// {@category Theming & Styles}
@immutable
class PrismSliderStyle with Diagnosticable {
  /// Creates a partial slider style override.
  const new({
    this.width,
    this.scale,
    this.hitHeight,
    this.trackHeight,
    this.thumbSize,
    this.heldScale,
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
    this.tickColor,
    this.showTicks,
    this.valueLabelSpacing,
    this.trackShape,
    this.lens,
    this.haptics,
    this.motion,
  }) : assert(width == null || width > 0, 'Width must be positive.'),
       assert(scale == null || scale > 0, 'Scale must be positive.'),
       assert(
         hitHeight == null || hitHeight >= 44,
         'Hit height must be at least 44.',
       ),
       assert(
         trackHeight == null || trackHeight > 0,
         'Track height must be positive.',
       ),
       assert(
         heldScale == null || heldScale >= 1,
         'Held scale must be at least 1.',
       ),
       assert(
         valueLabelSpacing == null || valueLabelSpacing >= 0,
         'Value label spacing must not be negative.',
       );

  /// Preferred width before scaling.
  final double? width;

  /// Proportional geometry scale multiplier.
  final double? scale;

  /// Minimum touch target height before scaling.
  final double? hitHeight;

  /// Track thickness before scaling.
  final double? trackHeight;

  /// Resting thumb size before scaling.
  final Size? thumbSize;

  /// Thumb enlargement factor while held.
  final double? heldScale;

  /// Active track fill color.
  final Color? activeColor;

  /// Inactive track fill color.
  final Color? inactiveColor;

  /// Resting thumb fill color.
  final Color? thumbColor;

  /// Tick mark color; defaults to the palette's opaque separator.
  final Color? tickColor;

  /// Whether the slider draws ticks; null draws only explicit ticks.
  final bool? showTicks;

  /// Gap between the track and each value label before scaling.
  final double? valueLabelSpacing;

  /// Contour shape of the track.
  final PrismShape? trackShape;

  /// Lifted lens overrides.
  final PrismLensStyle? lens;

  /// Whether limit-reached haptics are enabled.
  final bool? haptics;

  /// Spring motion overrides.
  final PrismControlMotion? motion;

  /// Returns a copy with specified fields replaced.
  PrismSliderStyle copyWith({
    double? width,
    double? scale,
    double? hitHeight,
    double? trackHeight,
    Size? thumbSize,
    double? heldScale,
    Color? activeColor,
    Color? inactiveColor,
    Color? thumbColor,
    Color? tickColor,
    bool? showTicks,
    double? valueLabelSpacing,
    PrismShape? trackShape,
    PrismLensStyle? lens,
    bool? haptics,
    PrismControlMotion? motion,
  }) => PrismSliderStyle(
    width: width ?? this.width,
    scale: scale ?? this.scale,
    hitHeight: hitHeight ?? this.hitHeight,
    trackHeight: trackHeight ?? this.trackHeight,
    thumbSize: thumbSize ?? this.thumbSize,
    heldScale: heldScale ?? this.heldScale,
    activeColor: activeColor ?? this.activeColor,
    inactiveColor: inactiveColor ?? this.inactiveColor,
    thumbColor: thumbColor ?? this.thumbColor,
    tickColor: tickColor ?? this.tickColor,
    showTicks: showTicks ?? this.showTicks,
    valueLabelSpacing: valueLabelSpacing ?? this.valueLabelSpacing,
    trackShape: trackShape ?? this.trackShape,
    lens: lens ?? this.lens,
    haptics: haptics ?? this.haptics,
    motion: motion ?? this.motion,
  );

  /// Merges non-null fields from [other] over this style.
  PrismSliderStyle merge(PrismSliderStyle? other) => other == null
      ? this
      : PrismSliderStyle(
          width: other.width ?? width,
          scale: other.scale ?? scale,
          hitHeight: other.hitHeight ?? hitHeight,
          trackHeight: other.trackHeight ?? trackHeight,
          thumbSize: other.thumbSize ?? thumbSize,
          heldScale: other.heldScale ?? heldScale,
          activeColor: other.activeColor ?? activeColor,
          inactiveColor: other.inactiveColor ?? inactiveColor,
          thumbColor: other.thumbColor ?? thumbColor,
          tickColor: other.tickColor ?? tickColor,
          showTicks: other.showTicks ?? showTicks,
          valueLabelSpacing: other.valueLabelSpacing ?? valueLabelSpacing,
          trackShape: other.trackShape ?? trackShape,
          lens: lens == null && other.lens == null
              ? null
              : (lens ?? const PrismLensStyle()).merge(other.lens),
          haptics: other.haptics ?? haptics,
          motion: motion == null && other.motion == null
              ? null
              : (motion ?? const PrismControlMotion()).merge(other.motion),
        );

  /// Linearly interpolates between [a] and [b].
  static PrismSliderStyle? lerp(
    PrismSliderStyle? a,
    PrismSliderStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismSliderStyle(
      width: prismLerpDouble(a?.width, b?.width, t, min: double.minPositive),
      scale: prismLerpDouble(a?.scale, b?.scale, t, min: double.minPositive),
      hitHeight: prismLerpDouble(a?.hitHeight, b?.hitHeight, t, min: 44),
      trackHeight: prismLerpDouble(
        a?.trackHeight,
        b?.trackHeight,
        t,
        min: double.minPositive,
      ),
      thumbSize: prismLerpSize(a?.thumbSize, b?.thumbSize, t),
      heldScale: prismLerpDouble(a?.heldScale, b?.heldScale, t, min: 1),
      activeColor: prismLerpWhenSet(
        a?.activeColor,
        b?.activeColor,
        t,
        Color.lerp,
      ),
      inactiveColor: prismLerpWhenSet(
        a?.inactiveColor,
        b?.inactiveColor,
        t,
        Color.lerp,
      ),
      thumbColor: prismLerpWhenSet(a?.thumbColor, b?.thumbColor, t, Color.lerp),
      tickColor: prismLerpWhenSet(a?.tickColor, b?.tickColor, t, Color.lerp),
      showTicks: t < 0.5 ? a?.showTicks : b?.showTicks,
      valueLabelSpacing: prismLerpDouble(
        a?.valueLabelSpacing,
        b?.valueLabelSpacing,
        t,
        min: 0,
      ),
      trackShape: PrismShape.lerp(a?.trackShape, b?.trackShape, t),
      lens: PrismLensStyle.lerp(a?.lens, b?.lens, t),
      haptics: t < 0.5 ? a?.haptics : b?.haptics,
      motion: PrismControlMotion.lerp(a?.motion, b?.motion, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('width', width, defaultValue: null))
      ..add(DiagnosticsProperty<double>('scale', scale, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('hitHeight', hitHeight, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'trackHeight',
          trackHeight,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>('thumbSize', thumbSize, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>('heldScale', heldScale, defaultValue: null),
      )
      ..add(ColorProperty('activeColor', activeColor, defaultValue: null))
      ..add(ColorProperty('inactiveColor', inactiveColor, defaultValue: null))
      ..add(ColorProperty('thumbColor', thumbColor, defaultValue: null))
      ..add(ColorProperty('tickColor', tickColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>('showTicks', showTicks, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'valueLabelSpacing',
          valueLabelSpacing,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismShape>(
          'trackShape',
          trackShape,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismLensStyle>('lens', lens, defaultValue: null),
      )
      ..add(DiagnosticsProperty<bool>('haptics', haptics, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismControlMotion>(
          'motion',
          motion,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSliderStyle &&
          other.width == width &&
          other.scale == scale &&
          other.hitHeight == hitHeight &&
          other.trackHeight == trackHeight &&
          other.thumbSize == thumbSize &&
          other.heldScale == heldScale &&
          other.activeColor == activeColor &&
          other.inactiveColor == inactiveColor &&
          other.thumbColor == thumbColor &&
          other.tickColor == tickColor &&
          other.showTicks == showTicks &&
          other.valueLabelSpacing == valueLabelSpacing &&
          other.trackShape == trackShape &&
          other.lens == lens &&
          other.haptics == haptics &&
          other.motion == motion;

  @override
  int get hashCode => Object.hash(
    width,
    scale,
    hitHeight,
    trackHeight,
    thumbSize,
    heldScale,
    activeColor,
    inactiveColor,
    thumbColor,
    tickColor,
    showTicks,
    valueLabelSpacing,
    trackShape,
    lens,
    haptics,
    motion,
  );
}

@internal
extension PrismSliderStyleColors on PrismSliderStyle {
  PrismSliderStyle resolve(PrismColorResolver colors) => copyWith(
    activeColor: colors.maybe(activeColor),
    inactiveColor: colors.maybe(inactiveColor),
    thumbColor: colors.maybe(thumbColor),
    tickColor: colors.maybe(tickColor),
  );
}
