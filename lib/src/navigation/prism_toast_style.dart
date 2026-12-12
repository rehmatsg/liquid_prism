import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Appearance, placement and motion of a glass toast.
@immutable
class PrismToastStyle with Diagnosticable {
  /// Creates partial overrides for the inherited toast style.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.shadow,
    this.shape,
    this.alignment,
    this.margin,
    this.padding,
    this.maxWidth,
    this.accentColor,
    this.titleStyle,
    this.textStyle,
    this.actionStyle,
    this.enterSpring,
    this.exitSpring,
  }) : assert(
         blur == null || (blur >= 0 && blur <= 12),
         'Blur must be between 0 and 12.',
       ),
       assert(maxWidth == null || maxWidth > 0, 'Max width must be positive.');

  /// Material for the toast surface.
  final PrismGlass? glass;

  /// Complete optical override for the glass.
  final PrismOptics? optics;

  /// Backdrop blur sigma in logical pixels from 0 to 12.
  final double? blur;

  /// Whether the surface casts a shadow.
  final bool? shadow;

  /// Surface contour, rounded at 22 points by default.
  final PrismShape? shape;

  /// Anchor within the unobstructed page, bottom center by default.
  final AlignmentGeometry? alignment;

  /// Space outside the toast, 16 horizontally and 12 vertically.
  final EdgeInsetsGeometry? margin;

  /// Insets inside the glass around the row.
  final EdgeInsetsGeometry? padding;

  /// Maximum width in logical pixels, 440 by default.
  final double? maxWidth;

  /// Tint for the leading icon or progress indicator.
  final Color? accentColor;

  /// Typography for the optional title.
  final TextStyle? titleStyle;

  /// Typography for the message.
  final TextStyle? textStyle;

  /// Appearance of the inline action button.
  final PrismButtonStyle? actionStyle;

  /// Spring for the slide in from the nearest vertical edge.
  final PrismSpring? enterSpring;

  /// Spring for the return to the edge on dismissal.
  final PrismSpring? exitSpring;

  /// Returns a copy with the given fields replaced.
  PrismToastStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    bool? shadow,
    PrismShape? shape,
    AlignmentGeometry? alignment,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    double? maxWidth,
    Color? accentColor,
    TextStyle? titleStyle,
    TextStyle? textStyle,
    PrismButtonStyle? actionStyle,
    PrismSpring? enterSpring,
    PrismSpring? exitSpring,
  }) => PrismToastStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    shadow: shadow ?? this.shadow,
    shape: shape ?? this.shape,
    alignment: alignment ?? this.alignment,
    margin: margin ?? this.margin,
    padding: padding ?? this.padding,
    maxWidth: maxWidth ?? this.maxWidth,
    accentColor: accentColor ?? this.accentColor,
    titleStyle: titleStyle ?? this.titleStyle,
    textStyle: textStyle ?? this.textStyle,
    actionStyle: actionStyle ?? this.actionStyle,
    enterSpring: enterSpring ?? this.enterSpring,
    exitSpring: exitSpring ?? this.exitSpring,
  );

  /// Merges non-null fields of [other] over this style.
  PrismToastStyle merge(PrismToastStyle? other) => other == null
      ? this
      : copyWith(
          glass: other.glass,
          optics: other.optics,
          blur: other.blur,
          shadow: other.shadow,
          shape: other.shape,
          alignment: other.alignment,
          margin: other.margin,
          padding: other.padding,
          maxWidth: other.maxWidth,
          accentColor: other.accentColor,
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          actionStyle:
              actionStyle?.merge(other.actionStyle) ?? other.actionStyle,
          enterSpring: other.enterSpring,
          exitSpring: other.exitSpring,
        );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('shadow', shadow, defaultValue: null))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'alignment',
          alignment,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'margin',
          margin,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('maxWidth', maxWidth, defaultValue: null),
      )
      ..add(ColorProperty('accentColor', accentColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextStyle>(
          'titleStyle',
          titleStyle,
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
        DiagnosticsProperty<PrismButtonStyle>(
          'actionStyle',
          actionStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'enterSpring',
          enterSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'exitSpring',
          exitSpring,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToastStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.shadow == shadow &&
          other.shape == shape &&
          other.alignment == alignment &&
          other.margin == margin &&
          other.padding == padding &&
          other.maxWidth == maxWidth &&
          other.accentColor == accentColor &&
          other.titleStyle == titleStyle &&
          other.textStyle == textStyle &&
          other.actionStyle == actionStyle &&
          other.enterSpring == enterSpring &&
          other.exitSpring == exitSpring;

  @override
  int get hashCode => Object.hash(
    glass,
    optics,
    blur,
    shadow,
    shape,
    alignment,
    margin,
    padding,
    maxWidth,
    accentColor,
    titleStyle,
    textStyle,
    actionStyle,
    enterSpring,
    exitSpring,
  );
}
