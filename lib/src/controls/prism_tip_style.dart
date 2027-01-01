import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Visual and motion overrides for tips.
///
/// {@category Theming & Styles}
@immutable
class PrismTipStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.cardColor,
    this.cornerRadius,
    this.arrowSize,
    this.gap,
    this.margin,
    this.maxWidth,
    this.padding,
    this.imageSize,
    this.spacing,
    this.imageColor,
    this.titleStyle,
    this.messageStyle,
    this.actionStyle,
    this.openSpring,
    this.closeSpring,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       ),
       assert(
         cornerRadius == null || cornerRadius >= 0,
         'Corner radius must be non-negative.',
       ),
       assert(gap == null || gap >= 0, 'Gap must be non-negative.'),
       assert(margin == null || margin >= 0, 'Margin must be non-negative.'),
       assert(maxWidth == null || maxWidth > 0, 'Max width must be positive.'),
       assert(
         imageSize == null || imageSize >= 0,
         'Image size must be non-negative.',
       ),
       assert(spacing == null || spacing >= 0, 'Spacing must be non-negative.');

  /// Glass of a tip beside a control.
  final PrismGlass? glass;

  /// Optical overrides for the glass.
  final PrismOptics? optics;

  /// Backdrop blur sigma from 0 to 12.
  final double? blur;

  /// Fill of a tip in the page; default is a grouped background.
  final Color? cardColor;

  /// Corner radius; default 34, less beside an arrow near the corner.
  final double? cornerRadius;

  /// Base and height of the arrow; default 26 by 13, and [Size.zero] hides it.
  final Size? arrowSize;

  /// Distance between the target and the arrow; default 0.
  final double? gap;

  /// Least distance from the edges of the screen; default 10.
  final double? margin;

  /// Widest tip; default 382.
  final double? maxWidth;

  /// Padding around the content; default 22 at the sides, 18 above and below.
  final EdgeInsetsGeometry? padding;

  /// Width of the image and size of an icon in it; default 38.
  final double? imageSize;

  /// Distance between the image and the text; default 12.
  final double? spacing;

  /// Color of an icon; default is the tint.
  final Color? imageColor;

  /// Title style merged over 17-point semibold primary text.
  final TextStyle? titleStyle;

  /// Message style merged over 15-point secondary text.
  final TextStyle? messageStyle;

  /// Overrides for the buttons.
  final PrismButtonStyle? actionStyle;

  /// Spring the tip opens on.
  final PrismSpring? openSpring;

  /// Spring the tip closes on.
  final PrismSpring? closeSpring;

  /// Returns a copy with the given fields replaced.
  PrismTipStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    Color? cardColor,
    double? cornerRadius,
    Size? arrowSize,
    double? gap,
    double? margin,
    double? maxWidth,
    EdgeInsetsGeometry? padding,
    double? imageSize,
    double? spacing,
    Color? imageColor,
    TextStyle? titleStyle,
    TextStyle? messageStyle,
    PrismButtonStyle? actionStyle,
    PrismSpring? openSpring,
    PrismSpring? closeSpring,
  }) => PrismTipStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    cardColor: cardColor ?? this.cardColor,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    arrowSize: arrowSize ?? this.arrowSize,
    gap: gap ?? this.gap,
    margin: margin ?? this.margin,
    maxWidth: maxWidth ?? this.maxWidth,
    padding: padding ?? this.padding,
    imageSize: imageSize ?? this.imageSize,
    spacing: spacing ?? this.spacing,
    imageColor: imageColor ?? this.imageColor,
    titleStyle: titleStyle ?? this.titleStyle,
    messageStyle: messageStyle ?? this.messageStyle,
    actionStyle: actionStyle ?? this.actionStyle,
    openSpring: openSpring ?? this.openSpring,
    closeSpring: closeSpring ?? this.closeSpring,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismTipStyle merge(PrismTipStyle? other) => other == null
      ? this
      : PrismTipStyle(
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          cardColor: other.cardColor ?? cardColor,
          cornerRadius: other.cornerRadius ?? cornerRadius,
          arrowSize: other.arrowSize ?? arrowSize,
          gap: other.gap ?? gap,
          margin: other.margin ?? margin,
          maxWidth: other.maxWidth ?? maxWidth,
          padding: other.padding ?? padding,
          imageSize: other.imageSize ?? imageSize,
          spacing: other.spacing ?? spacing,
          imageColor: other.imageColor ?? imageColor,
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          messageStyle:
              messageStyle?.merge(other.messageStyle) ?? other.messageStyle,
          actionStyle:
              actionStyle?.merge(other.actionStyle) ?? other.actionStyle,
          openSpring: other.openSpring ?? openSpring,
          closeSpring: other.closeSpring ?? closeSpring,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTipStyle? lerp(PrismTipStyle? a, PrismTipStyle? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTipStyle(
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      cardColor: prismLerpWhenSet(a?.cardColor, b?.cardColor, t, Color.lerp),
      cornerRadius: prismLerpDouble(
        a?.cornerRadius,
        b?.cornerRadius,
        t,
        min: 0,
      ),
      arrowSize: prismLerpWhenSet(a?.arrowSize, b?.arrowSize, t, Size.lerp),
      gap: prismLerpDouble(a?.gap, b?.gap, t, min: 0),
      margin: prismLerpDouble(a?.margin, b?.margin, t, min: 0),
      maxWidth: prismLerpDouble(
        a?.maxWidth,
        b?.maxWidth,
        t,
        min: double.minPositive,
      ),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      imageSize: prismLerpDouble(a?.imageSize, b?.imageSize, t, min: 0),
      spacing: prismLerpDouble(a?.spacing, b?.spacing, t, min: 0),
      imageColor: prismLerpWhenSet(a?.imageColor, b?.imageColor, t, Color.lerp),
      titleStyle: prismLerpWhenSet(
        a?.titleStyle,
        b?.titleStyle,
        t,
        TextStyle.lerp,
      ),
      messageStyle: prismLerpWhenSet(
        a?.messageStyle,
        b?.messageStyle,
        t,
        TextStyle.lerp,
      ),
      actionStyle: PrismButtonStyle.lerp(a?.actionStyle, b?.actionStyle, t),
      openSpring: PrismSpring.lerp(a?.openSpring, b?.openSpring, t),
      closeSpring: PrismSpring.lerp(a?.closeSpring, b?.closeSpring, t),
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
        DiagnosticsProperty<Color>('cardColor', cardColor, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'cornerRadius',
          cornerRadius,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Size>('arrowSize', arrowSize, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('gap', gap, defaultValue: null))
      ..add(DiagnosticsProperty<double>('margin', margin, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('maxWidth', maxWidth, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('imageSize', imageSize, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('spacing', spacing, defaultValue: null))
      ..add(
        DiagnosticsProperty<Color>(
          'imageColor',
          imageColor,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'titleStyle',
          titleStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'messageStyle',
          messageStyle,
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
          'openSpring',
          openSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'closeSpring',
          closeSpring,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTipStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.cardColor == cardColor &&
          other.cornerRadius == cornerRadius &&
          other.arrowSize == arrowSize &&
          other.gap == gap &&
          other.margin == margin &&
          other.maxWidth == maxWidth &&
          other.padding == padding &&
          other.imageSize == imageSize &&
          other.spacing == spacing &&
          other.imageColor == imageColor &&
          other.titleStyle == titleStyle &&
          other.messageStyle == messageStyle &&
          other.actionStyle == actionStyle &&
          other.openSpring == openSpring &&
          other.closeSpring == closeSpring;

  @override
  int get hashCode => Object.hash(
    glass,
    optics,
    blur,
    cardColor,
    cornerRadius,
    arrowSize,
    gap,
    margin,
    maxWidth,
    padding,
    imageSize,
    spacing,
    imageColor,
    titleStyle,
    messageStyle,
    actionStyle,
    openSpring,
    closeSpring,
  );
}
