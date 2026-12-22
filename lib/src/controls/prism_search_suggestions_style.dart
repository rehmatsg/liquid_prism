import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Visual overrides for a search field's suggestions.
///
/// {@category Theming & Styles}
@immutable
class PrismSearchSuggestionsStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.backgroundColor,
    this.shape,
    this.gap,
    this.maxHeight,
    this.padding,
    this.rowMinHeight,
    this.rowPadding,
    this.leadingSize,
    this.spacing,
    this.titleStyle,
    this.subtitleStyle,
    this.iconColor,
    this.highlightColor,
    this.separatorColor,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       ),
       assert(gap == null || gap >= 0, 'Gap must be non-negative.'),
       assert(
         maxHeight == null || maxHeight > 0,
         'Max height must be positive.',
       ),
       assert(
         rowMinHeight == null || rowMinHeight >= 44,
         'Rows must be at least 44 high.',
       ),
       assert(
         leadingSize == null || leadingSize >= 0,
         'Leading size must be non-negative.',
       ),
       assert(spacing == null || spacing >= 0, 'Spacing must be non-negative.');

  /// Glass material of the panel; null is regular glass.
  final PrismGlass? glass;

  /// Optical overrides for the panel.
  final PrismOptics? optics;

  /// Backdrop blur sigma from 0 to 12, the default.
  final double? blur;

  /// Fill between the glass and the rows, which keeps them readable; the
  /// default is a mostly opaque white, or dark grey in dark mode.
  final Color? backgroundColor;

  /// Panel contour; null is a rectangle with the field's corner radius.
  final PrismShape? shape;

  /// Distance from the field; default 8.
  final double? gap;

  /// Tallest panel, before the space beside the field limits it.
  ///
  /// The default shows five and a half rows, so a cut row hints at more.
  final double? maxHeight;

  /// Padding around the rows; default 6 above and below.
  final EdgeInsetsGeometry? padding;

  /// Least height of a row; default 52.
  final double? rowMinHeight;

  /// Padding inside a row; default 8 above and below, with
  /// the leading slot under the field's magnifier.
  final EdgeInsetsGeometry? rowPadding;

  /// Width of the leading slot and size of an icon in it; default 24.
  final double? leadingSize;

  /// Distance between the leading widget and the text; the default starts
  /// the text under the field's.
  final double? spacing;

  /// Title style merged over 17-point primary text.
  final TextStyle? titleStyle;

  /// Subtitle style merged over 13-point secondary text.
  final TextStyle? subtitleStyle;

  /// Color of leading and trailing icons; default secondary label.
  final Color? iconColor;

  /// Fill of a pressed or keyboard-highlighted row.
  final Color? highlightColor;

  /// Hairline between rows; transparent hides it.
  final Color? separatorColor;

  /// Returns a copy with the given fields replaced.
  PrismSearchSuggestionsStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    Color? backgroundColor,
    PrismShape? shape,
    double? gap,
    double? maxHeight,
    EdgeInsetsGeometry? padding,
    double? rowMinHeight,
    EdgeInsetsGeometry? rowPadding,
    double? leadingSize,
    double? spacing,
    TextStyle? titleStyle,
    TextStyle? subtitleStyle,
    Color? iconColor,
    Color? highlightColor,
    Color? separatorColor,
  }) => PrismSearchSuggestionsStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    shape: shape ?? this.shape,
    gap: gap ?? this.gap,
    maxHeight: maxHeight ?? this.maxHeight,
    padding: padding ?? this.padding,
    rowMinHeight: rowMinHeight ?? this.rowMinHeight,
    rowPadding: rowPadding ?? this.rowPadding,
    leadingSize: leadingSize ?? this.leadingSize,
    spacing: spacing ?? this.spacing,
    titleStyle: titleStyle ?? this.titleStyle,
    subtitleStyle: subtitleStyle ?? this.subtitleStyle,
    iconColor: iconColor ?? this.iconColor,
    highlightColor: highlightColor ?? this.highlightColor,
    separatorColor: separatorColor ?? this.separatorColor,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismSearchSuggestionsStyle merge(PrismSearchSuggestionsStyle? other) =>
      other == null
      ? this
      : PrismSearchSuggestionsStyle(
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          backgroundColor: other.backgroundColor ?? backgroundColor,
          shape: other.shape ?? shape,
          gap: other.gap ?? gap,
          maxHeight: other.maxHeight ?? maxHeight,
          padding: other.padding ?? padding,
          rowMinHeight: other.rowMinHeight ?? rowMinHeight,
          rowPadding: other.rowPadding ?? rowPadding,
          leadingSize: other.leadingSize ?? leadingSize,
          spacing: other.spacing ?? spacing,
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          subtitleStyle:
              subtitleStyle?.merge(other.subtitleStyle) ?? other.subtitleStyle,
          iconColor: other.iconColor ?? iconColor,
          highlightColor: other.highlightColor ?? highlightColor,
          separatorColor: other.separatorColor ?? separatorColor,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismSearchSuggestionsStyle? lerp(
    PrismSearchSuggestionsStyle? a,
    PrismSearchSuggestionsStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismSearchSuggestionsStyle(
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      backgroundColor: prismLerpWhenSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      gap: prismLerpDouble(a?.gap, b?.gap, t, min: 0),
      maxHeight: prismLerpDouble(
        a?.maxHeight,
        b?.maxHeight,
        t,
        min: double.minPositive,
      ),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      rowMinHeight: prismLerpDouble(
        a?.rowMinHeight,
        b?.rowMinHeight,
        t,
        min: 44,
      ),
      rowPadding: prismLerpInsets(a?.rowPadding, b?.rowPadding, t),
      leadingSize: prismLerpDouble(a?.leadingSize, b?.leadingSize, t, min: 0),
      spacing: prismLerpDouble(a?.spacing, b?.spacing, t, min: 0),
      titleStyle: prismLerpWhenSet(
        a?.titleStyle,
        b?.titleStyle,
        t,
        TextStyle.lerp,
      ),
      subtitleStyle: prismLerpWhenSet(
        a?.subtitleStyle,
        b?.subtitleStyle,
        t,
        TextStyle.lerp,
      ),
      iconColor: prismLerpWhenSet(a?.iconColor, b?.iconColor, t, Color.lerp),
      highlightColor: prismLerpWhenSet(
        a?.highlightColor,
        b?.highlightColor,
        t,
        Color.lerp,
      ),
      separatorColor: prismLerpWhenSet(
        a?.separatorColor,
        b?.separatorColor,
        t,
        Color.lerp,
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
        DiagnosticsProperty<Color>(
          'backgroundColor',
          backgroundColor,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty<double>('gap', gap, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('maxHeight', maxHeight, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'rowMinHeight',
          rowMinHeight,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'rowPadding',
          rowPadding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'leadingSize',
          leadingSize,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('spacing', spacing, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextStyle>(
          'titleStyle',
          titleStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'subtitleStyle',
          subtitleStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Color>('iconColor', iconColor, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<Color>(
          'highlightColor',
          highlightColor,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Color>(
          'separatorColor',
          separatorColor,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestionsStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.backgroundColor == backgroundColor &&
          other.shape == shape &&
          other.gap == gap &&
          other.maxHeight == maxHeight &&
          other.padding == padding &&
          other.rowMinHeight == rowMinHeight &&
          other.rowPadding == rowPadding &&
          other.leadingSize == leadingSize &&
          other.spacing == spacing &&
          other.titleStyle == titleStyle &&
          other.subtitleStyle == subtitleStyle &&
          other.iconColor == iconColor &&
          other.highlightColor == highlightColor &&
          other.separatorColor == separatorColor;

  @override
  int get hashCode => Object.hash(
    glass,
    optics,
    blur,
    backgroundColor,
    shape,
    gap,
    maxHeight,
    padding,
    rowMinHeight,
    rowPadding,
    leadingSize,
    spacing,
    titleStyle,
    subtitleStyle,
    iconColor,
    highlightColor,
    separatorColor,
  );
}
