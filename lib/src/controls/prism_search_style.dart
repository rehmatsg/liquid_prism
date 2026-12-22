import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Visibility behavior for a search field's cancel button.
///
/// {@category Controls}
enum PrismSearchCancelVisibility {
  /// Shows the cancel button while the editor has focus.
  focused,

  /// Shows the cancel button regardless of focus.
  always,
}

/// Visual and layout overrides for `PrismSearchField`.
///
/// {@category Theming & Styles}
@immutable
class PrismSearchStyle with Diagnosticable {
  /// Creates a partial search field style override.
  const new({
    this.height,
    this.restingInset,
    this.showCancelButton,
    this.cancelVisibility,
    this.showClearButton,
    this.textStyle,
    this.placeholderStyle,
    this.iconColor,
    this.cursorColor,
    this.clearColor,
    this.iconSize,
    this.padding,
    this.prefixPadding,
    this.clearWidth,
    this.cancelWidth,
    this.cancelSpacing,
    this.shape,
    this.glass,
    this.optics,
    this.blur,
    this.restingColor,
    this.focusSpring,
    this.cancelSpring,
    this.scopeSpacing,
    this.scopeStyle,
    this.tokenColor,
    this.selectedTokenColor,
  }) : assert(height == null || height >= 44, 'Height must be at least 44.'),
       assert(
         restingInset == null || restingInset >= 0,
         'Resting inset must be non-negative.',
       ),
       assert(iconSize == null || iconSize > 0, 'Icon size must be positive.'),
       assert(
         clearWidth == null || clearWidth > 0,
         'Clear width must be positive.',
       ),
       assert(
         cancelWidth == null || cancelWidth >= 44,
         'Cancel width must be at least 44.',
       ),
       assert(
         cancelSpacing == null || cancelSpacing >= 0,
         'Cancel spacing must be non-negative.',
       ),
       assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       ),
       assert(
         scopeSpacing == null || scopeSpacing >= 0,
         'Scope spacing must be non-negative.',
       );

  /// Capsule height in logical pixels.
  final double? height;

  /// Horizontal inset applied while unfocused.
  final double? restingInset;

  /// Whether the cancel button can appear.
  final bool? showCancelButton;

  /// When the cancel button is displayed.
  final PrismSearchCancelVisibility? cancelVisibility;

  /// Whether the clear button is shown when text is non-empty.
  final bool? showClearButton;

  /// Input text style override.
  final TextStyle? textStyle;

  /// Placeholder text style override.
  final TextStyle? placeholderStyle;

  /// Leading search icon color.
  final Color? iconColor;

  /// Text insertion cursor color.
  final Color? cursorColor;

  /// Clear button icon color.
  final Color? clearColor;

  /// Leading search icon size.
  final double? iconSize;

  /// Editor padding between prefix and suffix.
  final EdgeInsetsGeometry? padding;

  /// Padding around the default search icon.
  final EdgeInsetsGeometry? prefixPadding;

  /// Clear button width.
  final double? clearWidth;

  /// Cancel button width.
  final double? cancelWidth;

  /// Gap between search capsule and cancel button.
  final double? cancelSpacing;

  /// Contour shape of the search capsule.
  final PrismShape? shape;

  /// Surface glass recipe.
  final PrismGlass? glass;

  /// Complete optical override replacing the calculated recipe.
  final PrismOptics? optics;

  /// Backdrop frost sigma override in logical pixels.
  final double? blur;

  /// Fill of a field at rest in a `PrismSearchBar`, before it turns to glass.
  final Color? restingColor;

  /// Spring driving field focus resize.
  final PrismSpring? focusSpring;

  /// Spring driving cancel button entrance.
  final PrismSpring? cancelSpring;

  /// Gap between the search capsule and its scope bar.
  final double? scopeSpacing;

  /// Scope bar overrides merged over the glass segmented default.
  final PrismSegmentedStyle? scopeStyle;

  /// Fill of an unselected token chip.
  final Color? tokenColor;

  /// Fill of the token chip selected for deletion.
  final Color? selectedTokenColor;

  /// Returns a copy with specified fields replaced.
  PrismSearchStyle copyWith({
    double? height,
    double? restingInset,
    bool? showCancelButton,
    PrismSearchCancelVisibility? cancelVisibility,
    bool? showClearButton,
    TextStyle? textStyle,
    TextStyle? placeholderStyle,
    Color? iconColor,
    Color? cursorColor,
    Color? clearColor,
    double? iconSize,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? prefixPadding,
    double? clearWidth,
    double? cancelWidth,
    double? cancelSpacing,
    PrismShape? shape,
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    Color? restingColor,
    PrismSpring? focusSpring,
    PrismSpring? cancelSpring,
    double? scopeSpacing,
    PrismSegmentedStyle? scopeStyle,
    Color? tokenColor,
    Color? selectedTokenColor,
  }) => PrismSearchStyle(
    height: height ?? this.height,
    restingInset: restingInset ?? this.restingInset,
    showCancelButton: showCancelButton ?? this.showCancelButton,
    cancelVisibility: cancelVisibility ?? this.cancelVisibility,
    showClearButton: showClearButton ?? this.showClearButton,
    textStyle: textStyle ?? this.textStyle,
    placeholderStyle: placeholderStyle ?? this.placeholderStyle,
    iconColor: iconColor ?? this.iconColor,
    cursorColor: cursorColor ?? this.cursorColor,
    clearColor: clearColor ?? this.clearColor,
    iconSize: iconSize ?? this.iconSize,
    padding: padding ?? this.padding,
    prefixPadding: prefixPadding ?? this.prefixPadding,
    clearWidth: clearWidth ?? this.clearWidth,
    cancelWidth: cancelWidth ?? this.cancelWidth,
    cancelSpacing: cancelSpacing ?? this.cancelSpacing,
    shape: shape ?? this.shape,
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    restingColor: restingColor ?? this.restingColor,
    focusSpring: focusSpring ?? this.focusSpring,
    cancelSpring: cancelSpring ?? this.cancelSpring,
    scopeSpacing: scopeSpacing ?? this.scopeSpacing,
    scopeStyle: scopeStyle ?? this.scopeStyle,
    tokenColor: tokenColor ?? this.tokenColor,
    selectedTokenColor: selectedTokenColor ?? this.selectedTokenColor,
  );

  /// Merges non-null fields from [other] over this style.
  PrismSearchStyle merge(PrismSearchStyle? other) => other == null
      ? this
      : PrismSearchStyle(
          height: other.height ?? height,
          restingInset: other.restingInset ?? restingInset,
          showCancelButton: other.showCancelButton ?? showCancelButton,
          cancelVisibility: other.cancelVisibility ?? cancelVisibility,
          showClearButton: other.showClearButton ?? showClearButton,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          placeholderStyle:
              placeholderStyle?.merge(other.placeholderStyle) ??
              other.placeholderStyle,
          iconColor: other.iconColor ?? iconColor,
          cursorColor: other.cursorColor ?? cursorColor,
          clearColor: other.clearColor ?? clearColor,
          iconSize: other.iconSize ?? iconSize,
          padding: other.padding ?? padding,
          prefixPadding: other.prefixPadding ?? prefixPadding,
          clearWidth: other.clearWidth ?? clearWidth,
          cancelWidth: other.cancelWidth ?? cancelWidth,
          cancelSpacing: other.cancelSpacing ?? cancelSpacing,
          shape: other.shape ?? shape,
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          restingColor: other.restingColor ?? restingColor,
          focusSpring: other.focusSpring ?? focusSpring,
          cancelSpring: other.cancelSpring ?? cancelSpring,
          scopeSpacing: other.scopeSpacing ?? scopeSpacing,
          scopeStyle: scopeStyle?.merge(other.scopeStyle) ?? other.scopeStyle,
          tokenColor: other.tokenColor ?? tokenColor,
          selectedTokenColor: other.selectedTokenColor ?? selectedTokenColor,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismSearchStyle? lerp(
    PrismSearchStyle? a,
    PrismSearchStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismSearchStyle(
      height: prismLerpDouble(a?.height, b?.height, t, min: 44),
      restingInset: prismLerpDouble(
        a?.restingInset,
        b?.restingInset,
        t,
        min: 0,
      ),
      showCancelButton: t < 0.5 ? a?.showCancelButton : b?.showCancelButton,
      cancelVisibility: t < 0.5 ? a?.cancelVisibility : b?.cancelVisibility,
      showClearButton: t < 0.5 ? a?.showClearButton : b?.showClearButton,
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
      iconColor: prismLerpWhenSet(a?.iconColor, b?.iconColor, t, Color.lerp),
      cursorColor: prismLerpWhenSet(
        a?.cursorColor,
        b?.cursorColor,
        t,
        Color.lerp,
      ),
      clearColor: prismLerpWhenSet(a?.clearColor, b?.clearColor, t, Color.lerp),
      iconSize: prismLerpDouble(
        a?.iconSize,
        b?.iconSize,
        t,
        min: double.minPositive,
      ),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      prefixPadding: prismLerpInsets(a?.prefixPadding, b?.prefixPadding, t),
      clearWidth: prismLerpDouble(
        a?.clearWidth,
        b?.clearWidth,
        t,
        min: double.minPositive,
      ),
      cancelWidth: prismLerpDouble(a?.cancelWidth, b?.cancelWidth, t, min: 44),
      cancelSpacing: prismLerpDouble(
        a?.cancelSpacing,
        b?.cancelSpacing,
        t,
        min: 0,
      ),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      restingColor: prismLerpWhenSet(
        a?.restingColor,
        b?.restingColor,
        t,
        Color.lerp,
      ),
      focusSpring: PrismSpring.lerp(a?.focusSpring, b?.focusSpring, t),
      cancelSpring: PrismSpring.lerp(a?.cancelSpring, b?.cancelSpring, t),
      scopeSpacing: prismLerpDouble(
        a?.scopeSpacing,
        b?.scopeSpacing,
        t,
        min: 0,
      ),
      scopeStyle: PrismSegmentedStyle.lerp(a?.scopeStyle, b?.scopeStyle, t),
      tokenColor: prismLerpWhenSet(a?.tokenColor, b?.tokenColor, t, Color.lerp),
      selectedTokenColor: prismLerpWhenSet(
        a?.selectedTokenColor,
        b?.selectedTokenColor,
        t,
        Color.lerp,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('height', height, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'restingInset',
          restingInset,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'showCancelButton',
          showCancelButton,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismSearchCancelVisibility>(
          'cancelVisibility',
          cancelVisibility,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'showClearButton',
          showClearButton,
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
      ..add(ColorProperty('iconColor', iconColor, defaultValue: null))
      ..add(ColorProperty('restingColor', restingColor, defaultValue: null))
      ..add(ColorProperty('cursorColor', cursorColor, defaultValue: null))
      ..add(ColorProperty('clearColor', clearColor, defaultValue: null))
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
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'prefixPadding',
          prefixPadding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'clearWidth',
          clearWidth,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'cancelWidth',
          cancelWidth,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'cancelSpacing',
          cancelSpacing,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'focusSpring',
          focusSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'cancelSpring',
          cancelSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'scopeSpacing',
          scopeSpacing,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSegmentedStyle>(
          'scopeStyle',
          scopeStyle,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('tokenColor', tokenColor, defaultValue: null))
      ..add(
        ColorProperty(
          'selectedTokenColor',
          selectedTokenColor,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchStyle &&
          other.height == height &&
          other.restingInset == restingInset &&
          other.showCancelButton == showCancelButton &&
          other.cancelVisibility == cancelVisibility &&
          other.showClearButton == showClearButton &&
          other.textStyle == textStyle &&
          other.placeholderStyle == placeholderStyle &&
          other.iconColor == iconColor &&
          other.cursorColor == cursorColor &&
          other.clearColor == clearColor &&
          other.iconSize == iconSize &&
          other.padding == padding &&
          other.prefixPadding == prefixPadding &&
          other.clearWidth == clearWidth &&
          other.cancelWidth == cancelWidth &&
          other.cancelSpacing == cancelSpacing &&
          other.shape == shape &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.restingColor == restingColor &&
          other.focusSpring == focusSpring &&
          other.cancelSpring == cancelSpring &&
          other.scopeSpacing == scopeSpacing &&
          other.scopeStyle == scopeStyle &&
          other.tokenColor == tokenColor &&
          other.selectedTokenColor == selectedTokenColor;

  @override
  int get hashCode => Object.hashAll([
    height,
    restingInset,
    showCancelButton,
    cancelVisibility,
    showClearButton,
    textStyle,
    placeholderStyle,
    iconColor,
    cursorColor,
    clearColor,
    iconSize,
    padding,
    prefixPadding,
    clearWidth,
    cancelWidth,
    cancelSpacing,
    shape,
    glass,
    optics,
    blur,
    restingColor,
    focusSpring,
    cancelSpring,
    scopeSpacing,
    scopeStyle,
    tokenColor,
    selectedTokenColor,
  ]);
}
