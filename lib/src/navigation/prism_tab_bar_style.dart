import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Visibility behavior for tab labels.
///
/// {@category Navigation & Chrome}
enum PrismTabLabelBehavior {
  /// Shows labels for every tab.
  always,

  /// Shows only the selected tab label.
  selected,

  /// Hides all tab labels.
  never,
}

/// Main-axis sizing behavior for `PrismTabBar`.
///
/// {@category Navigation & Chrome}
enum PrismTabBarSizing {
  /// Sizes the bar to fit its tabs.
  compact,

  /// Fills the available main-axis extent.
  fill,
}

/// Layout, typography, color, and lens overrides for `PrismTabBar`.
///
/// {@category Theming & Styles}
@immutable
class PrismTabBarStyle with Diagnosticable {
  /// Creates a partial tab bar style override.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.motion,
    this.labelBehavior,
    this.height,
    this.padding,
    this.iconSize,
    this.badgeColor,
    this.badgeTextStyle,
    this.labelStyle,
    this.selectedColor,
    this.unselectedColor,
    this.selectionColor,
    this.selectionBlur,
    this.shape,
    this.selectionShape,
    this.haptics,
    this.sizing,
    this.minimumTabWidth,
    this.labelPadding,
    this.lens,
    this.refractContent,
    this.contentRefraction,
    this.contentDepth,
    this.rimRefraction,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be >= 0 and <= $prismMaxBlur.',
       ),
       assert(height == null || height >= 44, 'height must be >= 44.'),
       assert(iconSize == null || iconSize > 0, 'iconSize must be > 0.'),
       assert(
         selectionBlur == null ||
             (selectionBlur >= 0 && selectionBlur <= prismMaxBlur),
         'selectionBlur must be >= 0 and <= $prismMaxBlur.',
       ),
       assert(
         minimumTabWidth == null || minimumTabWidth > 0,
         'minimumTabWidth must be > 0.',
       ),
       assert(
         labelPadding == null || labelPadding >= 0,
         'labelPadding must be >= 0.',
       ),
       assert(
         contentRefraction == null ||
             (contentRefraction >= 0 && contentRefraction <= 64),
         'contentRefraction must be >= 0 and <= 64.',
       ),
       assert(
         contentDepth == null || contentDepth > 0,
         'contentDepth must be > 0.',
       ),
       assert(
         rimRefraction == null || (rimRefraction >= 0 && rimRefraction <= 2),
         'rimRefraction must be >= 0 and <= 2.',
       );

  /// Housing surface glass recipe.
  final PrismGlass? glass;

  /// Complete optical override for the housing.
  final PrismOptics? optics;

  /// Housing backdrop frost sigma in logical pixels.
  final double? blur;

  /// Selection travel and press spring motion.
  final PrismMotion? motion;

  /// When tab text labels are displayed.
  final PrismTabLabelBehavior? labelBehavior;

  /// Tab bar height in logical pixels.
  final double? height;

  /// Default icon size.
  final double? iconSize;

  /// Inner housing padding around tabs.
  final EdgeInsetsGeometry? padding;

  /// Tab label text style override.
  final TextStyle? labelStyle;

  /// Badge background color.
  final Color? badgeColor;

  /// Badge text style.
  final TextStyle? badgeTextStyle;

  /// Foreground color for the selected tab.
  final Color? selectedColor;

  /// Foreground color for unselected tabs.
  final Color? unselectedColor;

  /// Fill color of the resting selection pill.
  final Color? selectionColor;

  /// Independent backdrop blur sigma for the resting selection pill.
  final double? selectionBlur;

  /// Contour shape of the bar housing.
  final PrismShape? shape;

  /// Contour shape of the selection pill.
  final PrismShape? selectionShape;

  /// Whether selection haptics are enabled.
  final bool? haptics;

  /// Compact or full-width sizing behavior.
  final PrismTabBarSizing? sizing;

  /// Minimum tab slot width before label measurement.
  final double? minimumTabWidth;

  /// Extra horizontal padding around measured tab labels.
  final double? labelPadding;

  /// Lifted selection lens overrides.
  final PrismLensStyle? lens;

  /// Whether tab icons and labels refract near the held pill rim.
  final bool? refractContent;

  /// Foreground refraction displacement magnitude.
  final double? contentRefraction;

  /// Foreground refraction rim depth.
  final double? contentDepth;

  /// Multiplier for the held pill's rim chromatic fringe and glint.
  final double? rimRefraction;

  /// Returns a copy with specified fields replaced.
  PrismTabBarStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    PrismMotion? motion,
    PrismTabLabelBehavior? labelBehavior,
    double? height,
    EdgeInsetsGeometry? padding,
    double? iconSize,
    Color? badgeColor,
    TextStyle? badgeTextStyle,
    TextStyle? labelStyle,
    Color? selectedColor,
    Color? unselectedColor,
    Color? selectionColor,
    double? selectionBlur,
    PrismShape? shape,
    PrismShape? selectionShape,
    bool? haptics,
    PrismTabBarSizing? sizing,
    double? minimumTabWidth,
    double? labelPadding,
    PrismLensStyle? lens,
    bool? refractContent,
    double? contentRefraction,
    double? contentDepth,
    double? rimRefraction,
  }) => PrismTabBarStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    motion: motion ?? this.motion,
    labelBehavior: labelBehavior ?? this.labelBehavior,
    height: height ?? this.height,
    padding: padding ?? this.padding,
    iconSize: iconSize ?? this.iconSize,
    badgeColor: badgeColor ?? this.badgeColor,
    badgeTextStyle: badgeTextStyle ?? this.badgeTextStyle,
    labelStyle: labelStyle ?? this.labelStyle,
    selectedColor: selectedColor ?? this.selectedColor,
    unselectedColor: unselectedColor ?? this.unselectedColor,
    selectionColor: selectionColor ?? this.selectionColor,
    selectionBlur: selectionBlur ?? this.selectionBlur,
    shape: shape ?? this.shape,
    selectionShape: selectionShape ?? this.selectionShape,
    haptics: haptics ?? this.haptics,
    sizing: sizing ?? this.sizing,
    minimumTabWidth: minimumTabWidth ?? this.minimumTabWidth,
    labelPadding: labelPadding ?? this.labelPadding,
    lens: lens ?? this.lens,
    refractContent: refractContent ?? this.refractContent,
    contentRefraction: contentRefraction ?? this.contentRefraction,
    contentDepth: contentDepth ?? this.contentDepth,
    rimRefraction: rimRefraction ?? this.rimRefraction,
  );

  /// Merges non-null fields from [other] over this style.
  PrismTabBarStyle merge(PrismTabBarStyle? other) => other == null
      ? this
      : PrismTabBarStyle(
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          motion: motion == null && other.motion == null
              ? null
              : (motion ?? const PrismMotion()).merge(other.motion),
          labelBehavior: other.labelBehavior ?? labelBehavior,
          height: other.height ?? height,
          padding: other.padding ?? padding,
          iconSize: other.iconSize ?? iconSize,
          badgeColor: other.badgeColor ?? badgeColor,
          badgeTextStyle:
              badgeTextStyle?.merge(other.badgeTextStyle) ??
              other.badgeTextStyle,
          labelStyle: labelStyle?.merge(other.labelStyle) ?? other.labelStyle,
          selectedColor: other.selectedColor ?? selectedColor,
          unselectedColor: other.unselectedColor ?? unselectedColor,
          selectionColor: other.selectionColor ?? selectionColor,
          selectionBlur: other.selectionBlur ?? selectionBlur,
          shape: other.shape ?? shape,
          selectionShape: other.selectionShape ?? selectionShape,
          haptics: other.haptics ?? haptics,
          sizing: other.sizing ?? sizing,
          minimumTabWidth: other.minimumTabWidth ?? minimumTabWidth,
          labelPadding: other.labelPadding ?? labelPadding,
          lens: lens == null && other.lens == null
              ? null
              : (lens ?? const PrismLensStyle()).merge(other.lens),
          refractContent: other.refractContent ?? refractContent,
          contentRefraction: other.contentRefraction ?? contentRefraction,
          contentDepth: other.contentDepth ?? contentDepth,
          rimRefraction: other.rimRefraction ?? rimRefraction,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTabBarStyle? lerp(
    PrismTabBarStyle? a,
    PrismTabBarStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTabBarStyle(
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      motion: PrismMotion.lerp(a?.motion, b?.motion, t),
      labelBehavior: t < 0.5 ? a?.labelBehavior : b?.labelBehavior,
      height: prismLerpDouble(a?.height, b?.height, t, min: 44),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      iconSize: prismLerpDouble(
        a?.iconSize,
        b?.iconSize,
        t,
        min: double.minPositive,
      ),
      badgeColor: prismLerpWhenSet(a?.badgeColor, b?.badgeColor, t, Color.lerp),
      badgeTextStyle: prismLerpWhenSet(
        a?.badgeTextStyle,
        b?.badgeTextStyle,
        t,
        TextStyle.lerp,
      ),
      labelStyle: prismLerpWhenSet(
        a?.labelStyle,
        b?.labelStyle,
        t,
        TextStyle.lerp,
      ),
      selectedColor: prismLerpWhenSet(
        a?.selectedColor,
        b?.selectedColor,
        t,
        Color.lerp,
      ),
      unselectedColor: prismLerpWhenSet(
        a?.unselectedColor,
        b?.unselectedColor,
        t,
        Color.lerp,
      ),
      selectionColor: prismLerpWhenSet(
        a?.selectionColor,
        b?.selectionColor,
        t,
        Color.lerp,
      ),
      selectionBlur: prismLerpDouble(
        a?.selectionBlur,
        b?.selectionBlur,
        t,
        min: 0,
        max: prismMaxBlur,
      ),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      selectionShape: PrismShape.lerp(a?.selectionShape, b?.selectionShape, t),
      haptics: t < 0.5 ? a?.haptics : b?.haptics,
      sizing: t < 0.5 ? a?.sizing : b?.sizing,
      minimumTabWidth: prismLerpDouble(
        a?.minimumTabWidth,
        b?.minimumTabWidth,
        t,
        min: double.minPositive,
      ),
      labelPadding: prismLerpDouble(
        a?.labelPadding,
        b?.labelPadding,
        t,
        min: 0,
      ),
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
      rimRefraction: prismLerpDouble(
        a?.rimRefraction,
        b?.rimRefraction,
        t,
        min: 0,
        max: 2,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismMotion>('motion', motion, defaultValue: null),
      )
      ..add(
        EnumProperty<PrismTabLabelBehavior>(
          'labelBehavior',
          labelBehavior,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('height', height, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('iconSize', iconSize, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'labelStyle',
          labelStyle,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('badgeColor', badgeColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextStyle>(
          'badgeTextStyle',
          badgeTextStyle,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('selectedColor', selectedColor, defaultValue: null))
      ..add(
        ColorProperty('unselectedColor', unselectedColor, defaultValue: null),
      )
      ..add(ColorProperty('selectionColor', selectionColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'selectionBlur',
          selectionBlur,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismShape>(
          'selectionShape',
          selectionShape,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<bool>('haptics', haptics, defaultValue: null))
      ..add(
        EnumProperty<PrismTabBarSizing>('sizing', sizing, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'minimumTabWidth',
          minimumTabWidth,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'labelPadding',
          labelPadding,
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
        DiagnosticsProperty<double>(
          'rimRefraction',
          rimRefraction,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTabBarStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.motion == motion &&
          other.labelBehavior == labelBehavior &&
          other.height == height &&
          other.padding == padding &&
          other.iconSize == iconSize &&
          other.badgeColor == badgeColor &&
          other.badgeTextStyle == badgeTextStyle &&
          other.labelStyle == labelStyle &&
          other.selectedColor == selectedColor &&
          other.unselectedColor == unselectedColor &&
          other.selectionColor == selectionColor &&
          other.selectionBlur == selectionBlur &&
          other.shape == shape &&
          other.selectionShape == selectionShape &&
          other.haptics == haptics &&
          other.sizing == sizing &&
          other.minimumTabWidth == minimumTabWidth &&
          other.labelPadding == labelPadding &&
          other.lens == lens &&
          other.refractContent == refractContent &&
          other.contentRefraction == contentRefraction &&
          other.contentDepth == contentDepth &&
          other.rimRefraction == rimRefraction;

  @override
  int get hashCode => Object.hashAll([
    glass,
    optics,
    blur,
    motion,
    labelBehavior,
    height,
    padding,
    iconSize,
    badgeColor,
    badgeTextStyle,
    labelStyle,
    selectedColor,
    unselectedColor,
    selectionColor,
    selectionBlur,
    shape,
    selectionShape,
    haptics,
    sizing,
    minimumTabWidth,
    labelPadding,
    lens,
    refractContent,
    contentRefraction,
    contentDepth,
    rimRefraction,
  ]);
}

@internal
extension PrismTabBarStyleColors on PrismTabBarStyle {
  PrismTabBarStyle resolve(PrismColorResolver colors) => copyWith(
    labelStyle: colors.text(labelStyle),
    badgeColor: colors.maybe(badgeColor),
    badgeTextStyle: colors.text(badgeTextStyle),
    selectedColor: colors.maybe(selectedColor),
    unselectedColor: colors.maybe(unselectedColor),
    selectionColor: colors.maybe(selectionColor),
  );
}
