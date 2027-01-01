import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Visual and timing overrides for tooltips.
///
/// {@category Theming & Styles}
@immutable
class PrismTooltipStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.shape,
    this.padding,
    this.margin,
    this.maxWidth,
    this.offset,
    this.preferBelow,
    this.showsArrow,
    this.textStyle,
    this.waitDuration,
    this.showDuration,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'Blur must be between 0 and $prismMaxBlur.',
       ),
       assert(margin == null || margin >= 0, 'Margin must be non-negative.'),
       assert(maxWidth == null || maxWidth > 0, 'Max width must be positive.');

  /// Glass material of the bubble.
  final PrismGlass? glass;

  /// Optical overrides for the bubble.
  final PrismOptics? optics;

  /// Backdrop blur sigma from 0 to 12.
  final double? blur;

  /// Bubble contour; null uses a 14-point rounded rectangle.
  final PrismShape? shape;

  /// Padding around the message; default 12 by 8.
  final EdgeInsetsGeometry? padding;

  /// Minimum distance from the screen edges; default 12.
  final double? margin;

  /// Widest bubble in logical pixels; default 280.
  final double? maxWidth;

  /// Gap between the target and the bubble; default 8.
  final double? offset;

  /// Whether the bubble prefers the space below its target.
  final bool? preferBelow;

  /// Whether the bubble points at its target with an arrow; default false.
  ///
  /// [shape] does not apply to a bubble with an arrow, and [offset] is then
  /// the distance from the arrow's point, 2 by default.
  final bool? showsArrow;

  /// Message style merged over 15-point primary text.
  final TextStyle? textStyle;

  /// Hold or hover time before the bubble appears; default 500 ms.
  final Duration? waitDuration;

  /// Time the bubble stays after a touch ends; default 1500 ms.
  final Duration? showDuration;

  /// Returns a copy with the given fields replaced.
  PrismTooltipStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    PrismShape? shape,
    EdgeInsetsGeometry? padding,
    double? margin,
    double? maxWidth,
    double? offset,
    bool? preferBelow,
    bool? showsArrow,
    TextStyle? textStyle,
    Duration? waitDuration,
    Duration? showDuration,
  }) => PrismTooltipStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    shape: shape ?? this.shape,
    padding: padding ?? this.padding,
    margin: margin ?? this.margin,
    maxWidth: maxWidth ?? this.maxWidth,
    offset: offset ?? this.offset,
    preferBelow: preferBelow ?? this.preferBelow,
    showsArrow: showsArrow ?? this.showsArrow,
    textStyle: textStyle ?? this.textStyle,
    waitDuration: waitDuration ?? this.waitDuration,
    showDuration: showDuration ?? this.showDuration,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismTooltipStyle merge(PrismTooltipStyle? other) => other == null
      ? this
      : PrismTooltipStyle(
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          shape: other.shape ?? shape,
          padding: other.padding ?? padding,
          margin: other.margin ?? margin,
          maxWidth: other.maxWidth ?? maxWidth,
          offset: other.offset ?? offset,
          preferBelow: other.preferBelow ?? preferBelow,
          showsArrow: other.showsArrow ?? showsArrow,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          waitDuration: other.waitDuration ?? waitDuration,
          showDuration: other.showDuration ?? showDuration,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTooltipStyle? lerp(
    PrismTooltipStyle? a,
    PrismTooltipStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTooltipStyle(
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      margin: prismLerpDouble(a?.margin, b?.margin, t, min: 0),
      maxWidth: prismLerpDouble(
        a?.maxWidth,
        b?.maxWidth,
        t,
        min: double.minPositive,
      ),
      offset: prismLerpDouble(a?.offset, b?.offset, t),
      preferBelow: t < 0.5 ? a?.preferBelow : b?.preferBelow,
      showsArrow: t < 0.5 ? a?.showsArrow : b?.showsArrow,
      textStyle: prismLerpWhenSet(
        a?.textStyle,
        b?.textStyle,
        t,
        TextStyle.lerp,
      ),
      waitDuration: prismLerpDuration(a?.waitDuration, b?.waitDuration, t),
      showDuration: prismLerpDuration(a?.showDuration, b?.showDuration, t),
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
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('margin', margin, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('maxWidth', maxWidth, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('offset', offset, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>(
          'preferBelow',
          preferBelow,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>('showsArrow', showsArrow, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'textStyle',
          textStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'waitDuration',
          waitDuration,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'showDuration',
          showDuration,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTooltipStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.shape == shape &&
          other.padding == padding &&
          other.margin == margin &&
          other.maxWidth == maxWidth &&
          other.offset == offset &&
          other.preferBelow == preferBelow &&
          other.showsArrow == showsArrow &&
          other.textStyle == textStyle &&
          other.waitDuration == waitDuration &&
          other.showDuration == showDuration;

  @override
  int get hashCode => Object.hash(
    glass,
    optics,
    blur,
    shape,
    padding,
    margin,
    maxWidth,
    offset,
    preferBelow,
    showsArrow,
    textStyle,
    waitDuration,
    showDuration,
  );
}
