import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Visual overrides for text fields.
///
/// {@category Theming & Styles}
@immutable
class PrismTextFieldStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({
    this.plain,
    this.height,
    this.padding,
    this.textStyle,
    this.placeholderStyle,
    this.cursorColor,
    this.showClearButton,
    this.clearColor,
    this.shape,
    this.glass,
    this.optics,
    this.blur,
  }) : assert(height == null || height >= 34, 'Height must be at least 34.'),
       assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       );

  /// Whether to draw no surface; null follows an enclosing form section.
  final bool? plain;

  /// Single-line field height in logical pixels; native default 48.
  final double? height;

  /// Padding around the editor inside the surface.
  final EdgeInsetsGeometry? padding;

  /// Editor text style merged over the 17-point default.
  final TextStyle? textStyle;

  /// Placeholder style merged over the editor style.
  final TextStyle? placeholderStyle;

  /// Cursor color; null uses the theme tint.
  final Color? cursorColor;

  /// Whether a clear action appears while the field has text.
  final bool? showClearButton;

  /// Clear glyph color; null uses the secondary label.
  final Color? clearColor;

  /// Surface contour; null uses a capsule, or rounded corners when multiline.
  final PrismShape? shape;

  /// Glass material of the surface.
  final PrismGlass? glass;

  /// Optical overrides for the surface.
  final PrismOptics? optics;

  /// Backdrop blur sigma from 0 to 12.
  final double? blur;

  /// Returns a copy with the given fields replaced.
  PrismTextFieldStyle copyWith({
    bool? plain,
    double? height,
    EdgeInsetsGeometry? padding,
    TextStyle? textStyle,
    TextStyle? placeholderStyle,
    Color? cursorColor,
    bool? showClearButton,
    Color? clearColor,
    PrismShape? shape,
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
  }) => PrismTextFieldStyle(
    plain: plain ?? this.plain,
    height: height ?? this.height,
    padding: padding ?? this.padding,
    textStyle: textStyle ?? this.textStyle,
    placeholderStyle: placeholderStyle ?? this.placeholderStyle,
    cursorColor: cursorColor ?? this.cursorColor,
    showClearButton: showClearButton ?? this.showClearButton,
    clearColor: clearColor ?? this.clearColor,
    shape: shape ?? this.shape,
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismTextFieldStyle merge(PrismTextFieldStyle? other) => other == null
      ? this
      : PrismTextFieldStyle(
          plain: other.plain ?? plain,
          height: other.height ?? height,
          padding: other.padding ?? padding,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          placeholderStyle:
              placeholderStyle?.merge(other.placeholderStyle) ??
              other.placeholderStyle,
          cursorColor: other.cursorColor ?? cursorColor,
          showClearButton: other.showClearButton ?? showClearButton,
          clearColor: other.clearColor ?? clearColor,
          shape: other.shape ?? shape,
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTextFieldStyle? lerp(
    PrismTextFieldStyle? a,
    PrismTextFieldStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTextFieldStyle(
      plain: t < 0.5 ? a?.plain : b?.plain,
      height: prismLerpDouble(a?.height, b?.height, t, min: 34),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      textStyle: prismLerpWhenSet(
        a?.textStyle,
        b?.textStyle,
        t,
        TextStyle.lerp,
      ),
      placeholderStyle: prismLerpWhenSet(
        a?.placeholderStyle,
        b?.placeholderStyle,
        t,
        TextStyle.lerp,
      ),
      cursorColor: prismLerpWhenSet(
        a?.cursorColor,
        b?.cursorColor,
        t,
        Color.lerp,
      ),
      showClearButton: t < 0.5 ? a?.showClearButton : b?.showClearButton,
      clearColor: prismLerpWhenSet(a?.clearColor, b?.clearColor, t, Color.lerp),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<bool>('plain', plain, defaultValue: null))
      ..add(DiagnosticsProperty<double>('height', height, defaultValue: null))
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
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
        DiagnosticsProperty<TextStyle>(
          'placeholderStyle',
          placeholderStyle,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('cursorColor', cursorColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>(
          'showClearButton',
          showClearButton,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('clearColor', clearColor, defaultValue: null))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTextFieldStyle &&
          other.plain == plain &&
          other.height == height &&
          other.padding == padding &&
          other.textStyle == textStyle &&
          other.placeholderStyle == placeholderStyle &&
          other.cursorColor == cursorColor &&
          other.showClearButton == showClearButton &&
          other.clearColor == clearColor &&
          other.shape == shape &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur;

  @override
  int get hashCode => Object.hash(
    plain,
    height,
    padding,
    textStyle,
    placeholderStyle,
    cursorColor,
    showClearButton,
    clearColor,
    shape,
    glass,
    optics,
    blur,
  );
}

@internal
extension PrismTextFieldStyleColors on PrismTextFieldStyle {
  PrismTextFieldStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    placeholderStyle: colors.text(placeholderStyle),
    cursorColor: colors.maybe(cursorColor),
    clearColor: colors.maybe(clearColor),
  );
}
