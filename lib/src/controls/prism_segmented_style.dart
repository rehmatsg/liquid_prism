import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Sizing behavior for `PrismSegmentedControl`.
///
/// {@category Controls}
enum PrismSegmentedSizing {
  /// Uses the preferred width for equal segment slots.
  fixed,

  /// Sizes equal segment slots to fit the widest label.
  fitLabels,
}

/// Track material for `PrismSegmentedControl`.
///
/// {@category Controls}
enum PrismSegmentedVariant {
  /// A tinted track with an opaque selection that lifts into a lens.
  plain,

  /// A glass capsule with a tinted selection, for controls over content.
  glass,
}

/// Track, typography, and selection overrides for `PrismSegmentedControl`.
///
/// {@category Theming & Styles}
@immutable
class PrismSegmentedStyle with Diagnosticable {
  /// Creates a partial segmented control style override.
  const new({
    this.variant,
    this.glass,
    this.width,
    this.sizing,
    this.labelPadding,
    this.scale,
    this.hitHeight,
    this.trackHeight,
    this.thumbHeight,
    this.selectionInset,
    this.liftInset,
    this.labelStyle,
    this.backgroundColor,
    this.thumbColor,
    this.foregroundColor,
    this.selectedForegroundColor,
    this.trackShape,
    this.lens,
    this.refractContent,
    this.contentRefraction,
    this.contentDepth,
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
         thumbHeight == null || thumbHeight > 0,
         'Thumb height must be positive.',
       ),
       assert(
         selectionInset == null || selectionInset >= 0,
         'Selection inset must be non-negative.',
       ),
       assert(
         contentRefraction == null ||
             (contentRefraction >= 0 && contentRefraction <= 64),
         'Content refraction must be between 0 and 64.',
       ),
       assert(
         contentDepth == null || contentDepth > 0,
         'Content depth must be positive.',
       );

  /// Track material; defaults to [PrismSegmentedVariant.plain].
  final PrismSegmentedVariant? variant;

  /// Glass recipe for the track of the glass variant.
  final PrismGlass? glass;

  /// Preferred width before scaling.
  final double? width;

  /// Horizontal sizing strategy.
  final PrismSegmentedSizing? sizing;

  /// Padding around labels when [sizing] is [PrismSegmentedSizing.fitLabels].
  final EdgeInsetsGeometry? labelPadding;

  /// Proportional geometry scale multiplier.
  final double? scale;

  /// Minimum touch target height before scaling.
  final double? hitHeight;

  /// Track height before scaling.
  final double? trackHeight;

  /// Resting selection thumb height before scaling.
  final double? thumbHeight;

  /// Inset between track and resting selection.
  final double? selectionInset;

  /// Extra expansion around the lifted selection lens.
  final Size? liftInset;

  /// Label text style override.
  final TextStyle? labelStyle;

  /// Track background fill color.
  final Color? backgroundColor;

  /// Resting selection fill color.
  final Color? thumbColor;

  /// Unselected label foreground color.
  final Color? foregroundColor;

  /// Selected label foreground color.
  final Color? selectedForegroundColor;

  /// Contour shape of the track.
  final PrismShape? trackShape;

  /// Lifted lens overrides.
  final PrismLensStyle? lens;

  /// Whether labels refract near the held selection rim.
  final bool? refractContent;

  /// Foreground refraction displacement magnitude.
  final double? contentRefraction;

  /// Foreground refraction rim depth.
  final double? contentDepth;

  /// Spring motion overrides.
  final PrismControlMotion? motion;

  /// Returns a copy with specified fields replaced.
  PrismSegmentedStyle copyWith({
    PrismSegmentedVariant? variant,
    PrismGlass? glass,
    double? width,
    PrismSegmentedSizing? sizing,
    EdgeInsetsGeometry? labelPadding,
    double? scale,
    double? hitHeight,
    double? trackHeight,
    double? thumbHeight,
    double? selectionInset,
    Size? liftInset,
    TextStyle? labelStyle,
    Color? backgroundColor,
    Color? thumbColor,
    Color? foregroundColor,
    Color? selectedForegroundColor,
    PrismShape? trackShape,
    PrismLensStyle? lens,
    bool? refractContent,
    double? contentRefraction,
    double? contentDepth,
    PrismControlMotion? motion,
  }) => PrismSegmentedStyle(
    variant: variant ?? this.variant,
    glass: glass ?? this.glass,
    width: width ?? this.width,
    sizing: sizing ?? this.sizing,
    labelPadding: labelPadding ?? this.labelPadding,
    scale: scale ?? this.scale,
    hitHeight: hitHeight ?? this.hitHeight,
    trackHeight: trackHeight ?? this.trackHeight,
    thumbHeight: thumbHeight ?? this.thumbHeight,
    selectionInset: selectionInset ?? this.selectionInset,
    liftInset: liftInset ?? this.liftInset,
    labelStyle: labelStyle ?? this.labelStyle,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    thumbColor: thumbColor ?? this.thumbColor,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    selectedForegroundColor:
        selectedForegroundColor ?? this.selectedForegroundColor,
    trackShape: trackShape ?? this.trackShape,
    lens: lens ?? this.lens,
    refractContent: refractContent ?? this.refractContent,
    contentRefraction: contentRefraction ?? this.contentRefraction,
    contentDepth: contentDepth ?? this.contentDepth,
    motion: motion ?? this.motion,
  );

  /// Merges non-null fields from [other] over this style.
  PrismSegmentedStyle merge(PrismSegmentedStyle? other) => other == null
      ? this
      : PrismSegmentedStyle(
          variant: other.variant ?? variant,
          glass: other.glass ?? glass,
          width: other.width ?? width,
          sizing: other.sizing ?? sizing,
          labelPadding: other.labelPadding ?? labelPadding,
          scale: other.scale ?? scale,
          hitHeight: other.hitHeight ?? hitHeight,
          trackHeight: other.trackHeight ?? trackHeight,
          thumbHeight: other.thumbHeight ?? thumbHeight,
          selectionInset: other.selectionInset ?? selectionInset,
          liftInset: other.liftInset ?? liftInset,
          labelStyle: labelStyle?.merge(other.labelStyle) ?? other.labelStyle,
          backgroundColor: other.backgroundColor ?? backgroundColor,
          thumbColor: other.thumbColor ?? thumbColor,
          foregroundColor: other.foregroundColor ?? foregroundColor,
          selectedForegroundColor:
              other.selectedForegroundColor ?? selectedForegroundColor,
          trackShape: other.trackShape ?? trackShape,
          lens: lens == null && other.lens == null
              ? null
              : (lens ?? const PrismLensStyle()).merge(other.lens),
          refractContent: other.refractContent ?? refractContent,
          contentRefraction: other.contentRefraction ?? contentRefraction,
          contentDepth: other.contentDepth ?? contentDepth,
          motion: motion == null && other.motion == null
              ? null
              : (motion ?? const PrismControlMotion()).merge(other.motion),
        );

  /// Linearly interpolates between [a] and [b].
  static PrismSegmentedStyle? lerp(
    PrismSegmentedStyle? a,
    PrismSegmentedStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismSegmentedStyle(
      variant: t < 0.5 ? a?.variant : b?.variant,
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      width: prismLerpDouble(a?.width, b?.width, t, min: double.minPositive),
      sizing: t < 0.5 ? a?.sizing : b?.sizing,
      labelPadding: prismLerpInsets(a?.labelPadding, b?.labelPadding, t),
      scale: prismLerpDouble(a?.scale, b?.scale, t, min: double.minPositive),
      hitHeight: prismLerpDouble(a?.hitHeight, b?.hitHeight, t, min: 44),
      trackHeight: prismLerpDouble(
        a?.trackHeight,
        b?.trackHeight,
        t,
        min: double.minPositive,
      ),
      thumbHeight: prismLerpDouble(
        a?.thumbHeight,
        b?.thumbHeight,
        t,
        min: double.minPositive,
      ),
      selectionInset: prismLerpDouble(
        a?.selectionInset,
        b?.selectionInset,
        t,
        min: 0,
      ),
      liftInset: prismLerpSize(a?.liftInset, b?.liftInset, t),
      labelStyle: prismLerpWhenSet(
        a?.labelStyle,
        b?.labelStyle,
        t,
        TextStyle.lerp,
      ),
      backgroundColor: prismLerpWhenSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      thumbColor: prismLerpWhenSet(a?.thumbColor, b?.thumbColor, t, Color.lerp),
      foregroundColor: prismLerpWhenSet(
        a?.foregroundColor,
        b?.foregroundColor,
        t,
        Color.lerp,
      ),
      selectedForegroundColor: prismLerpWhenSet(
        a?.selectedForegroundColor,
        b?.selectedForegroundColor,
        t,
        Color.lerp,
      ),
      trackShape: PrismShape.lerp(a?.trackShape, b?.trackShape, t),
      lens: PrismLensStyle.lerp(a?.lens, b?.lens, t),
      refractContent: t < 0.5 ? a?.refractContent : b?.refractContent,
      contentRefraction: prismLerpDouble(
        a?.contentRefraction,
        b?.contentRefraction,
        t,
        min: 0,
        max: 64,
      ),
      contentDepth: prismLerpDouble(
        a?.contentDepth,
        b?.contentDepth,
        t,
        min: double.minPositive,
      ),
      motion: PrismControlMotion.lerp(a?.motion, b?.motion, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<PrismSegmentedVariant>(
          'variant',
          variant,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(DiagnosticsProperty<double>('width', width, defaultValue: null))
      ..add(
        EnumProperty<PrismSegmentedSizing>(
          'sizing',
          sizing,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'labelPadding',
          labelPadding,
          defaultValue: null,
        ),
      )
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
        DiagnosticsProperty<double>(
          'thumbHeight',
          thumbHeight,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'selectionInset',
          selectionInset,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>('liftInset', liftInset, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'labelStyle',
          labelStyle,
          defaultValue: null,
        ),
      )
      ..add(
        ColorProperty('backgroundColor', backgroundColor, defaultValue: null),
      )
      ..add(ColorProperty('thumbColor', thumbColor, defaultValue: null))
      ..add(
        ColorProperty('foregroundColor', foregroundColor, defaultValue: null),
      )
      ..add(
        ColorProperty(
          'selectedForegroundColor',
          selectedForegroundColor,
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
      ..add(
        DiagnosticsProperty<bool>(
          'refractContent',
          refractContent,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'contentRefraction',
          contentRefraction,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'contentDepth',
          contentDepth,
          defaultValue: null,
        ),
      )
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
      other is PrismSegmentedStyle &&
          other.variant == variant &&
          other.glass == glass &&
          other.width == width &&
          other.sizing == sizing &&
          other.labelPadding == labelPadding &&
          other.scale == scale &&
          other.hitHeight == hitHeight &&
          other.trackHeight == trackHeight &&
          other.thumbHeight == thumbHeight &&
          other.selectionInset == selectionInset &&
          other.liftInset == liftInset &&
          other.labelStyle == labelStyle &&
          other.backgroundColor == backgroundColor &&
          other.thumbColor == thumbColor &&
          other.foregroundColor == foregroundColor &&
          other.selectedForegroundColor == selectedForegroundColor &&
          other.trackShape == trackShape &&
          other.lens == lens &&
          other.refractContent == refractContent &&
          other.contentRefraction == contentRefraction &&
          other.contentDepth == contentDepth &&
          other.motion == motion;

  @override
  int get hashCode => Object.hashAll([
    variant,
    glass,
    width,
    sizing,
    labelPadding,
    scale,
    hitHeight,
    trackHeight,
    thumbHeight,
    selectionInset,
    liftInset,
    labelStyle,
    backgroundColor,
    thumbColor,
    foregroundColor,
    selectedForegroundColor,
    trackShape,
    lens,
    refractContent,
    contentRefraction,
    contentDepth,
    motion,
  ]);
}

@internal
extension PrismSegmentedStyleColors on PrismSegmentedStyle {
  PrismSegmentedStyle resolve(PrismColorResolver colors) => copyWith(
    labelStyle: colors.text(labelStyle),
    backgroundColor: colors.maybe(backgroundColor),
    thumbColor: colors.maybe(thumbColor),
    foregroundColor: colors.maybe(foregroundColor),
    selectedForegroundColor: colors.maybe(selectedForegroundColor),
  );
}
