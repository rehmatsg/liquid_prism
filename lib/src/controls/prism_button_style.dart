import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Material treatment for `PrismButton`.
///
/// {@category Controls}
enum PrismButtonVariant {
  /// Standard glass treatment.
  regular,

  /// Prominent tinted glass treatment.
  prominent,

  /// Filled capsule without glass, like SwiftUI's `.bordered`.
  bordered,

  /// Tint-colored content without a background, like SwiftUI's `.borderless`.
  borderless,

  /// Label-colored content without a background, like SwiftUI's `.plain`.
  plain,
}

/// What an action does, which sets its default look and glyph.
///
/// {@category Controls}
enum PrismButtonRole {
  /// Dismisses without saving; keeps the regular look.
  cancel,

  /// Completes the task; takes the prominent look and its own capsule.
  confirm,

  /// Closes the view; shows the system close glyph when no icon is given.
  close,

  /// Deletes or discards; uses the system red.
  destructive,
}

/// Standard control size presets.
///
/// {@category Controls}
enum PrismControlSize {
  /// Smallest control preset.
  mini,

  /// Small control preset.
  small,

  /// Standard control preset.
  regular,

  /// Large control preset.
  large,

  /// Largest control preset.
  extraLarge,
}

/// Horizontal sizing behavior for `PrismButton`.
///
/// {@category Controls}
enum PrismButtonSizing {
  /// Sizes the button to its content.
  intrinsic,

  /// Fills the available width.
  fill,
}

/// Label placement relative to a button icon.
///
/// {@category Controls}
enum PrismLabelPlacement {
  /// Places the label before the icon.
  leading,

  /// Places the label after the icon.
  trailing,

  /// Places the label above the icon.
  above,

  /// Places the label below the icon.
  below,
}

/// Reusable visual and layout overrides for `PrismButton`.
///
/// Null fields inherit from `PrismThemeData.button` and then native iOS
/// defaults (`variant: PrismButtonVariant.regular`,
/// `size: PrismControlSize.large`, `sizing: PrismButtonSizing.intrinsic`).
///
/// {@category Theming & Styles}
@immutable
class PrismButtonStyle with Diagnosticable {
  /// Creates a partial button style override.
  const new({
    this.variant,
    this.size,
    this.sizing,
    this.labelPlacement,
    this.spacing,
    this.alignment,
    this.glass,
    this.optics,
    this.blur,
    this.motion,
    this.shape,
    this.padding,
    this.minimumSize,
    this.maximumSize,
    this.textStyle,
    this.iconSize,
    this.foregroundColor,
    this.tintColor,
    this.loadingIndicator,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       ),
       assert(iconSize == null || iconSize > 0, 'Icon size must be positive.'),
       assert(spacing == null || spacing >= 0, 'Spacing must be non-negative.');

  /// Material treatment override.
  final PrismButtonVariant? variant;

  /// Control size preset override.
  final PrismControlSize? size;

  /// Horizontal sizing mode.
  final PrismButtonSizing? sizing;

  /// Label position relative to the icon.
  final PrismLabelPlacement? labelPlacement;

  /// Gap between icon and label.
  final double? spacing;

  /// Content alignment within the button.
  final AlignmentGeometry? alignment;

  /// Surface glass recipe.
  final PrismGlass? glass;

  /// Complete optical override replacing the calculated recipe.
  final PrismOptics? optics;

  /// Backdrop frost sigma override in logical pixels.
  final double? blur;

  /// Press and release spring motion.
  final PrismMotion? motion;

  /// Contour shape of the button.
  final PrismShape? shape;

  /// Internal content padding.
  final EdgeInsetsGeometry? padding;

  /// Minimum button extent.
  final Size? minimumSize;

  /// Maximum button extent.
  final Size? maximumSize;

  /// Label text style override.
  final TextStyle? textStyle;

  /// Icon size override.
  final double? iconSize;

  /// Foreground color override for text and icons.
  final Color? foregroundColor;

  /// Glass tint, or the content and fill tint of bordered and borderless.
  final Color? tintColor;

  /// Custom widget shown while loading.
  final Widget? loadingIndicator;

  /// Returns a copy with specified fields replaced.
  PrismButtonStyle copyWith({
    PrismButtonVariant? variant,
    PrismControlSize? size,
    PrismButtonSizing? sizing,
    PrismLabelPlacement? labelPlacement,
    double? spacing,
    AlignmentGeometry? alignment,
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    PrismMotion? motion,
    PrismShape? shape,
    EdgeInsetsGeometry? padding,
    Size? minimumSize,
    Size? maximumSize,
    TextStyle? textStyle,
    double? iconSize,
    Color? foregroundColor,
    Color? tintColor,
    Widget? loadingIndicator,
  }) => PrismButtonStyle(
    variant: variant ?? this.variant,
    size: size ?? this.size,
    sizing: sizing ?? this.sizing,
    labelPlacement: labelPlacement ?? this.labelPlacement,
    spacing: spacing ?? this.spacing,
    alignment: alignment ?? this.alignment,
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    motion: motion ?? this.motion,
    shape: shape ?? this.shape,
    padding: padding ?? this.padding,
    minimumSize: minimumSize ?? this.minimumSize,
    maximumSize: maximumSize ?? this.maximumSize,
    textStyle: textStyle ?? this.textStyle,
    iconSize: iconSize ?? this.iconSize,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    tintColor: tintColor ?? this.tintColor,
    loadingIndicator: loadingIndicator ?? this.loadingIndicator,
  );

  /// Merges non-null fields from [other] over this style.
  PrismButtonStyle merge(PrismButtonStyle? other) => other == null
      ? this
      : PrismButtonStyle(
          variant: other.variant ?? variant,
          size: other.size ?? size,
          sizing: other.sizing ?? sizing,
          labelPlacement: other.labelPlacement ?? labelPlacement,
          spacing: other.spacing ?? spacing,
          alignment: other.alignment ?? alignment,
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          motion: motion == null && other.motion == null
              ? null
              : (motion ?? const PrismMotion()).merge(other.motion),
          shape: other.shape ?? shape,
          padding: other.padding ?? padding,
          minimumSize: other.minimumSize ?? minimumSize,
          maximumSize: other.maximumSize ?? maximumSize,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          iconSize: other.iconSize ?? iconSize,
          foregroundColor: other.foregroundColor ?? foregroundColor,
          tintColor: other.tintColor ?? tintColor,
          loadingIndicator: other.loadingIndicator ?? loadingIndicator,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismButtonStyle? lerp(
    PrismButtonStyle? a,
    PrismButtonStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismButtonStyle(
      variant: t < 0.5 ? a?.variant : b?.variant,
      size: t < 0.5 ? a?.size : b?.size,
      sizing: t < 0.5 ? a?.sizing : b?.sizing,
      labelPlacement: t < 0.5 ? a?.labelPlacement : b?.labelPlacement,
      spacing: prismLerpDouble(a?.spacing, b?.spacing, t, min: 0),
      alignment: prismLerpWhenSet(
        a?.alignment,
        b?.alignment,
        t,
        AlignmentGeometry.lerp,
      ),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      motion: PrismMotion.lerp(a?.motion, b?.motion, t),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      minimumSize: prismLerpSize(a?.minimumSize, b?.minimumSize, t),
      maximumSize: prismLerpSize(a?.maximumSize, b?.maximumSize, t),
      textStyle: prismLerpWhenSet(
        a?.textStyle,
        b?.textStyle,
        t,
        TextStyle.lerp,
      ),
      iconSize: prismLerpDouble(
        a?.iconSize,
        b?.iconSize,
        t,
        min: double.minPositive,
      ),
      foregroundColor: prismLerpWhenSet(
        a?.foregroundColor,
        b?.foregroundColor,
        t,
        Color.lerp,
      ),
      tintColor: prismLerpWhenSet(a?.tintColor, b?.tintColor, t, Color.lerp),
      loadingIndicator: t < 0.5 ? a?.loadingIndicator : b?.loadingIndicator,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<PrismButtonVariant>(
          'variant',
          variant,
          defaultValue: null,
        ),
      )
      ..add(EnumProperty<PrismControlSize>('size', size, defaultValue: null))
      ..add(
        EnumProperty<PrismButtonSizing>('sizing', sizing, defaultValue: null),
      )
      ..add(
        EnumProperty<PrismLabelPlacement>(
          'labelPlacement',
          labelPlacement,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('spacing', spacing, defaultValue: null))
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismMotion>('motion', motion, defaultValue: null),
      )
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>(
          'minimumSize',
          minimumSize,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>(
          'maximumSize',
          maximumSize,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'textStyle',
          textStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('iconSize', iconSize, defaultValue: null),
      )
      ..add(
        ColorProperty('foregroundColor', foregroundColor, defaultValue: null),
      )
      ..add(ColorProperty('tintColor', tintColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<Widget>(
          'loadingIndicator',
          loadingIndicator,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismButtonStyle &&
          other.variant == variant &&
          other.size == size &&
          other.sizing == sizing &&
          other.labelPlacement == labelPlacement &&
          other.spacing == spacing &&
          other.alignment == alignment &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.motion == motion &&
          other.shape == shape &&
          other.padding == padding &&
          other.minimumSize == minimumSize &&
          other.maximumSize == maximumSize &&
          other.textStyle == textStyle &&
          other.iconSize == iconSize &&
          other.foregroundColor == foregroundColor &&
          other.tintColor == tintColor &&
          other.loadingIndicator == loadingIndicator;

  @override
  int get hashCode => Object.hashAll([
    variant,
    size,
    sizing,
    labelPlacement,
    spacing,
    alignment,
    glass,
    optics,
    blur,
    motion,
    shape,
    padding,
    minimumSize,
    maximumSize,
    textStyle,
    iconSize,
    foregroundColor,
    tintColor,
    loadingIndicator,
  ]);
}

@internal
extension PrismButtonStyleColors on PrismButtonStyle {
  PrismButtonStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    foregroundColor: colors.maybe(foregroundColor),
    tintColor: colors.maybe(tintColor),
  );
}
