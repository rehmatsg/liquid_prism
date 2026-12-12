import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// How a host presents consecutive toasts.
enum PrismToastLayout {
  /// Show individual messages, newest nearest the edge.
  list,

  /// Show the newest toast with up to two tapered edges. Tap to expand.
  stack,

  /// Present one message at a time, oldest first.
  queue,
}

/// Appearance, placement and motion of a glass toast.
@immutable
class PrismToastStyle with Diagnosticable {
  /// Creates partial overrides for the inherited toast style.
  const new({
    this.layout,
    this.maxVisible,
    this.spacing,
    this.minHeight,
    this.iconSize,
    this.maxLines,
    this.backgroundColor,
    this.haptic,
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
    this.updateDuration,
  }) : assert(
         maxVisible == null || maxVisible > 0,
         'Max visible must be positive.',
       ),
       assert(maxLines == null || maxLines > 0, 'Max lines must be positive.'),
       assert(spacing == null || spacing >= 0, 'Spacing must be non-negative.'),
       assert(
         minHeight == null || minHeight >= 0,
         'Minimum height must be non-negative.',
       ),
       assert(
         iconSize == null || iconSize >= 0,
         'Icon size must be non-negative.',
       ),
       assert(
         blur == null || (blur >= 0 && blur <= 12),
         'Blur must be between 0 and 12.',
       ),
       assert(maxWidth == null || maxWidth > 0, 'Max width must be positive.');

  /// Presentation for the entire host, set on the theme. Defaults to a list.
  final PrismToastLayout? layout;

  /// Visible messages per edge on the host, five by default.
  final int? maxVisible;

  /// Vertical list gap or exposed stack depth, eight by default.
  final double? spacing;

  /// Minimum capsule height, 48 by default.
  final double? minHeight;

  /// Default leading icon extent, 24 by default.
  final double? iconSize;

  /// Maximum message lines before truncation, one at standard text sizes.
  final int? maxLines;

  /// Solid surface color in place of glass.
  final Color? backgroundColor;

  /// Optional feedback when first shown and when the status changes.
  final VoidCallback? haptic;

  /// Material for the toast surface.
  final PrismGlass? glass;

  /// Complete optical override for the glass.
  final PrismOptics? optics;

  /// Backdrop blur sigma in logical pixels from 0 to 12.
  final double? blur;

  /// Whether the surface casts a shadow.
  final bool? shadow;

  /// Surface contour, a capsule by default.
  final PrismShape? shape;

  /// Anchor within the unobstructed page, bottom center by default.
  final AlignmentGeometry? alignment;

  /// Space outside the toast, 16 points on each side.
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

  /// Duration for content changes and resizing, zero to replace instantly.
  final Duration? updateDuration;

  /// Returns a copy with the given fields replaced.
  PrismToastStyle copyWith({
    PrismToastLayout? layout,
    int? maxVisible,
    double? spacing,
    double? minHeight,
    double? iconSize,
    int? maxLines,
    Color? backgroundColor,
    VoidCallback? haptic,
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
    Duration? updateDuration,
  }) => PrismToastStyle(
    layout: layout ?? this.layout,
    maxVisible: maxVisible ?? this.maxVisible,
    spacing: spacing ?? this.spacing,
    minHeight: minHeight ?? this.minHeight,
    iconSize: iconSize ?? this.iconSize,
    maxLines: maxLines ?? this.maxLines,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    haptic: haptic ?? this.haptic,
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
    updateDuration: updateDuration ?? this.updateDuration,
  );

  /// Merges non-null fields of [other] over this style.
  PrismToastStyle merge(PrismToastStyle? other) => other == null
      ? this
      : copyWith(
          layout: other.layout,
          maxVisible: other.maxVisible,
          spacing: other.spacing,
          minHeight: other.minHeight,
          iconSize: other.iconSize,
          maxLines: other.maxLines,
          backgroundColor: other.backgroundColor,
          haptic: other.haptic,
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
          updateDuration: other.updateDuration,
        );

  /// Interpolates the appearance of two toasts.
  static PrismToastStyle? lerp(
    PrismToastStyle? a,
    PrismToastStyle? b,
    double t,
  ) {
    if (a == b || t == 0) return a;
    if (t == 1) return b;
    final discrete = t < .5 ? a : b;
    return PrismToastStyle(
      layout: discrete?.layout,
      maxVisible: discrete?.maxVisible,
      maxLines: discrete?.maxLines,
      haptic: discrete?.haptic,
      spacing: prismLerpDouble(a?.spacing, b?.spacing, t, min: 0),
      minHeight: prismLerpDouble(a?.minHeight, b?.minHeight, t, min: 0),
      iconSize: prismLerpDouble(a?.iconSize, b?.iconSize, t, min: 0),
      backgroundColor: prismLerpWhenSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      shadow: discrete?.shadow,
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      alignment: prismLerpWhenSet(
        a?.alignment,
        b?.alignment,
        t,
        AlignmentGeometry.lerp,
      ),
      margin: prismLerpInsets(a?.margin, b?.margin, t),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      maxWidth: prismLerpDouble(
        a?.maxWidth,
        b?.maxWidth,
        t,
        min: double.minPositive,
      ),
      accentColor: prismLerpWhenSet(
        a?.accentColor,
        b?.accentColor,
        t,
        Color.lerp,
      ),
      titleStyle: prismLerpWhenSet(
        a?.titleStyle,
        b?.titleStyle,
        t,
        TextStyle.lerp,
      ),
      textStyle: prismLerpWhenSet(
        a?.textStyle,
        b?.textStyle,
        t,
        TextStyle.lerp,
      ),
      actionStyle: PrismButtonStyle.lerp(a?.actionStyle, b?.actionStyle, t),
      enterSpring: PrismSpring.lerp(a?.enterSpring, b?.enterSpring, t),
      exitSpring: PrismSpring.lerp(a?.exitSpring, b?.exitSpring, t),
      updateDuration: prismLerpDuration(
        a?.updateDuration,
        b?.updateDuration,
        t,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismToastLayout>(
          'layout',
          layout,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<int>('maxVisible', maxVisible, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('spacing', spacing, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('minHeight', minHeight, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>('iconSize', iconSize, defaultValue: null),
      )
      ..add(DiagnosticsProperty<int>('maxLines', maxLines, defaultValue: null))
      ..add(
        DiagnosticsProperty<Color>(
          'backgroundColor',
          backgroundColor,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<VoidCallback>('haptic', haptic, defaultValue: null),
      )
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
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'updateDuration',
          updateDuration,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToastStyle &&
          other.layout == layout &&
          other.maxVisible == maxVisible &&
          other.spacing == spacing &&
          other.minHeight == minHeight &&
          other.iconSize == iconSize &&
          other.maxLines == maxLines &&
          other.backgroundColor == backgroundColor &&
          other.haptic == haptic &&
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
          other.exitSpring == exitSpring &&
          other.updateDuration == updateDuration;

  @override
  int get hashCode => Object.hashAll([
    layout,
    maxVisible,
    spacing,
    minHeight,
    iconSize,
    maxLines,
    backgroundColor,
    haptic,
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
    updateDuration,
  ]);
}
