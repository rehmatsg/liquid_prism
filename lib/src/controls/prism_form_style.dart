import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Visual overrides for grouped form sections.
///
/// {@category Theming & Styles}
@immutable
class PrismFormStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({
    this.backgroundColor,
    this.margin,
    this.cornerRadius,
    this.rowMinHeight,
    this.rowPadding,
    this.separatorColor,
    this.separatorInset,
    this.showSeparators,
    this.headerStyle,
    this.footerStyle,
    this.labelStyle,
    this.errorStyle,
    this.sectionSpacing,
  }) : assert(
         cornerRadius == null || cornerRadius >= 0,
         'Corner radius must be non-negative.',
       ),
       assert(
         rowMinHeight == null || rowMinHeight >= 0,
         'Row height must be non-negative.',
       ),
       assert(
         separatorInset == null || separatorInset >= 0,
         'Separator inset must be non-negative.',
       ),
       assert(
         sectionSpacing == null || sectionSpacing >= 0,
         'Section spacing must be non-negative.',
       );

  /// Section fill; null uses the grouped cell color.
  final Color? backgroundColor;

  /// Space around the section; native default 20 points on each side.
  final EdgeInsetsGeometry? margin;

  /// Section corner radius; native default 26.
  final double? cornerRadius;

  /// Minimum row height; native default 52.
  final double? rowMinHeight;

  /// Padding inside each row; native default 20 by 15.
  final EdgeInsetsGeometry? rowPadding;

  /// Hairline color between rows.
  final Color? separatorColor;

  /// Leading and trailing separator inset; native default 20.
  final double? separatorInset;

  /// Whether hairlines separate rows.
  final bool? showSeparators;

  /// Header style merged over 17-point semibold secondary text.
  final TextStyle? headerStyle;

  /// Footer style merged over 13-point secondary text.
  final TextStyle? footerStyle;

  /// Row label style merged over 17-point primary text.
  final TextStyle? labelStyle;

  /// Validation message style merged over 13-point red text.
  final TextStyle? errorStyle;

  /// Space above a section without a header; native default 35.
  final double? sectionSpacing;

  /// Returns a copy with the given fields replaced.
  PrismFormStyle copyWith({
    Color? backgroundColor,
    EdgeInsetsGeometry? margin,
    double? cornerRadius,
    double? rowMinHeight,
    EdgeInsetsGeometry? rowPadding,
    Color? separatorColor,
    double? separatorInset,
    bool? showSeparators,
    TextStyle? headerStyle,
    TextStyle? footerStyle,
    TextStyle? labelStyle,
    TextStyle? errorStyle,
    double? sectionSpacing,
  }) => PrismFormStyle(
    backgroundColor: backgroundColor ?? this.backgroundColor,
    margin: margin ?? this.margin,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    rowMinHeight: rowMinHeight ?? this.rowMinHeight,
    rowPadding: rowPadding ?? this.rowPadding,
    separatorColor: separatorColor ?? this.separatorColor,
    separatorInset: separatorInset ?? this.separatorInset,
    showSeparators: showSeparators ?? this.showSeparators,
    headerStyle: headerStyle ?? this.headerStyle,
    footerStyle: footerStyle ?? this.footerStyle,
    labelStyle: labelStyle ?? this.labelStyle,
    errorStyle: errorStyle ?? this.errorStyle,
    sectionSpacing: sectionSpacing ?? this.sectionSpacing,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismFormStyle merge(PrismFormStyle? other) => other == null
      ? this
      : PrismFormStyle(
          backgroundColor: other.backgroundColor ?? backgroundColor,
          margin: other.margin ?? margin,
          cornerRadius: other.cornerRadius ?? cornerRadius,
          rowMinHeight: other.rowMinHeight ?? rowMinHeight,
          rowPadding: other.rowPadding ?? rowPadding,
          separatorColor: other.separatorColor ?? separatorColor,
          separatorInset: other.separatorInset ?? separatorInset,
          showSeparators: other.showSeparators ?? showSeparators,
          headerStyle:
              headerStyle?.merge(other.headerStyle) ?? other.headerStyle,
          footerStyle:
              footerStyle?.merge(other.footerStyle) ?? other.footerStyle,
          labelStyle: labelStyle?.merge(other.labelStyle) ?? other.labelStyle,
          errorStyle: errorStyle?.merge(other.errorStyle) ?? other.errorStyle,
          sectionSpacing: other.sectionSpacing ?? sectionSpacing,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismFormStyle? lerp(PrismFormStyle? a, PrismFormStyle? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismFormStyle(
      backgroundColor: prismLerpWhenSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      margin: prismLerpInsets(a?.margin, b?.margin, t),
      cornerRadius: prismLerpDouble(
        a?.cornerRadius,
        b?.cornerRadius,
        t,
        min: 0,
      ),
      rowMinHeight: prismLerpDouble(
        a?.rowMinHeight,
        b?.rowMinHeight,
        t,
        min: 0,
      ),
      rowPadding: prismLerpInsets(a?.rowPadding, b?.rowPadding, t),
      separatorColor: prismLerpWhenSet(
        a?.separatorColor,
        b?.separatorColor,
        t,
        Color.lerp,
      ),
      separatorInset: prismLerpDouble(
        a?.separatorInset,
        b?.separatorInset,
        t,
        min: 0,
      ),
      showSeparators: t < 0.5 ? a?.showSeparators : b?.showSeparators,
      headerStyle: prismLerpWhenSet(
        a?.headerStyle,
        b?.headerStyle,
        t,
        TextStyle.lerp,
      ),
      footerStyle: prismLerpWhenSet(
        a?.footerStyle,
        b?.footerStyle,
        t,
        TextStyle.lerp,
      ),
      labelStyle: prismLerpWhenSet(
        a?.labelStyle,
        b?.labelStyle,
        t,
        TextStyle.lerp,
      ),
      errorStyle: prismLerpWhenSet(
        a?.errorStyle,
        b?.errorStyle,
        t,
        TextStyle.lerp,
      ),
      sectionSpacing: prismLerpDouble(
        a?.sectionSpacing,
        b?.sectionSpacing,
        t,
        min: 0,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        ColorProperty('backgroundColor', backgroundColor, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'margin',
          margin,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'cornerRadius',
          cornerRadius,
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
      ..add(ColorProperty('separatorColor', separatorColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'separatorInset',
          separatorInset,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'showSeparators',
          showSeparators,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'headerStyle',
          headerStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'footerStyle',
          footerStyle,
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
      ..add(
        DiagnosticsProperty<TextStyle>(
          'errorStyle',
          errorStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'sectionSpacing',
          sectionSpacing,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismFormStyle &&
          other.backgroundColor == backgroundColor &&
          other.margin == margin &&
          other.cornerRadius == cornerRadius &&
          other.rowMinHeight == rowMinHeight &&
          other.rowPadding == rowPadding &&
          other.separatorColor == separatorColor &&
          other.separatorInset == separatorInset &&
          other.showSeparators == showSeparators &&
          other.headerStyle == headerStyle &&
          other.footerStyle == footerStyle &&
          other.labelStyle == labelStyle &&
          other.errorStyle == errorStyle &&
          other.sectionSpacing == sectionSpacing;

  @override
  int get hashCode => Object.hash(
    backgroundColor,
    margin,
    cornerRadius,
    rowMinHeight,
    rowPadding,
    separatorColor,
    separatorInset,
    showSeparators,
    headerStyle,
    footerStyle,
    labelStyle,
    errorStyle,
    sectionSpacing,
  );
}

@internal
extension PrismFormStyleColors on PrismFormStyle {
  PrismFormStyle resolve(PrismColorResolver colors) => copyWith(
    backgroundColor: colors.maybe(backgroundColor),
    separatorColor: colors.maybe(separatorColor),
    headerStyle: colors.text(headerStyle),
    footerStyle: colors.text(footerStyle),
    labelStyle: colors.text(labelStyle),
    errorStyle: colors.text(errorStyle),
  );
}
