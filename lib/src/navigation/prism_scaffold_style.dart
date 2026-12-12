import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';

/// Page background, status bar, and chrome dock overrides for `PrismScaffold`.
///
/// {@category Theming & Styles}
@immutable
class PrismScaffoldStyle with Diagnosticable {
  /// Creates a partial scaffold style override.
  const new({
    this.tabBarAlignment,
    this.tabBarMargin,
    this.tabBarMaxWidth,
    this.bottomBarAlignment,
    this.bottomBarMargin,
    this.bottomBarMaxWidth,
    this.backgroundColor,
    this.systemOverlayStyle,
    this.setsSystemOverlayStyle,
  }) : assert(
         tabBarMaxWidth == null || tabBarMaxWidth > 0,
         'tabBarMaxWidth must be > 0.',
       ),
       assert(
         bottomBarMaxWidth == null || bottomBarMaxWidth > 0,
         'bottomBarMaxWidth must be > 0.',
       );

  /// Cross-axis alignment within the tab bar dock.
  final AlignmentGeometry? tabBarAlignment;

  /// Margin surrounding the tab bar dock.
  final EdgeInsetsGeometry? tabBarMargin;

  /// Maximum width of the tab bar dock.
  final double? tabBarMaxWidth;

  /// Cross-axis alignment within the bottom bar dock.
  final AlignmentGeometry? bottomBarAlignment;

  /// Margin surrounding the bottom bar.
  final EdgeInsetsGeometry? bottomBarMargin;

  /// Maximum width of the bottom bar.
  final double? bottomBarMaxWidth;

  /// Page fill and scroll-edge fade color; fully transparent paints nothing.
  final Color? backgroundColor;

  /// Status bar style; null follows the theme brightness.
  final SystemUiOverlayStyle? systemOverlayStyle;

  /// Whether to set the status bar style; false leaves it to the app.
  final bool? setsSystemOverlayStyle;

  /// Returns a copy with specified fields replaced.
  PrismScaffoldStyle copyWith({
    AlignmentGeometry? tabBarAlignment,
    EdgeInsetsGeometry? tabBarMargin,
    double? tabBarMaxWidth,
    AlignmentGeometry? bottomBarAlignment,
    EdgeInsetsGeometry? bottomBarMargin,
    double? bottomBarMaxWidth,
    Color? backgroundColor,
    SystemUiOverlayStyle? systemOverlayStyle,
    bool? setsSystemOverlayStyle,
  }) => PrismScaffoldStyle(
    tabBarAlignment: tabBarAlignment ?? this.tabBarAlignment,
    tabBarMargin: tabBarMargin ?? this.tabBarMargin,
    tabBarMaxWidth: tabBarMaxWidth ?? this.tabBarMaxWidth,
    bottomBarAlignment: bottomBarAlignment ?? this.bottomBarAlignment,
    bottomBarMargin: bottomBarMargin ?? this.bottomBarMargin,
    bottomBarMaxWidth: bottomBarMaxWidth ?? this.bottomBarMaxWidth,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    systemOverlayStyle: systemOverlayStyle ?? this.systemOverlayStyle,
    setsSystemOverlayStyle:
        setsSystemOverlayStyle ?? this.setsSystemOverlayStyle,
  );

  /// Merges non-null fields from [other] over this style.
  PrismScaffoldStyle merge(PrismScaffoldStyle? other) => other == null
      ? this
      : PrismScaffoldStyle(
          tabBarAlignment: other.tabBarAlignment ?? tabBarAlignment,
          tabBarMargin: other.tabBarMargin ?? tabBarMargin,
          tabBarMaxWidth: other.tabBarMaxWidth ?? tabBarMaxWidth,
          bottomBarAlignment: other.bottomBarAlignment ?? bottomBarAlignment,
          bottomBarMargin: other.bottomBarMargin ?? bottomBarMargin,
          bottomBarMaxWidth: other.bottomBarMaxWidth ?? bottomBarMaxWidth,
          backgroundColor: other.backgroundColor ?? backgroundColor,
          systemOverlayStyle: other.systemOverlayStyle ?? systemOverlayStyle,
          setsSystemOverlayStyle:
              other.setsSystemOverlayStyle ?? setsSystemOverlayStyle,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismScaffoldStyle? lerp(
    PrismScaffoldStyle? a,
    PrismScaffoldStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismScaffoldStyle(
      tabBarAlignment: prismLerpWhenSet(
        a?.tabBarAlignment,
        b?.tabBarAlignment,
        t,
        AlignmentGeometry.lerp,
      ),
      tabBarMargin: prismLerpInsets(a?.tabBarMargin, b?.tabBarMargin, t),
      tabBarMaxWidth: prismLerpDouble(
        a?.tabBarMaxWidth,
        b?.tabBarMaxWidth,
        t,
        min: double.minPositive,
      ),
      bottomBarAlignment: prismLerpWhenSet(
        a?.bottomBarAlignment,
        b?.bottomBarAlignment,
        t,
        AlignmentGeometry.lerp,
      ),
      bottomBarMargin: prismLerpInsets(
        a?.bottomBarMargin,
        b?.bottomBarMargin,
        t,
      ),
      bottomBarMaxWidth: prismLerpDouble(
        a?.bottomBarMaxWidth,
        b?.bottomBarMaxWidth,
        t,
        min: double.minPositive,
      ),
      backgroundColor: prismLerpWhenSet(
        a?.backgroundColor,
        b?.backgroundColor,
        t,
        Color.lerp,
      ),
      systemOverlayStyle: t < 0.5
          ? a?.systemOverlayStyle
          : b?.systemOverlayStyle,
      setsSystemOverlayStyle: t < 0.5
          ? a?.setsSystemOverlayStyle
          : b?.setsSystemOverlayStyle,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'tabBarAlignment',
          tabBarAlignment,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'tabBarMargin',
          tabBarMargin,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'tabBarMaxWidth',
          tabBarMaxWidth,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<AlignmentGeometry>(
          'bottomBarAlignment',
          bottomBarAlignment,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'bottomBarMargin',
          bottomBarMargin,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'bottomBarMaxWidth',
          bottomBarMaxWidth,
          defaultValue: null,
        ),
      )
      ..add(
        ColorProperty('backgroundColor', backgroundColor, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<SystemUiOverlayStyle>(
          'systemOverlayStyle',
          systemOverlayStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'setsSystemOverlayStyle',
          setsSystemOverlayStyle,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismScaffoldStyle &&
          other.tabBarAlignment == tabBarAlignment &&
          other.tabBarMargin == tabBarMargin &&
          other.tabBarMaxWidth == tabBarMaxWidth &&
          other.bottomBarAlignment == bottomBarAlignment &&
          other.bottomBarMargin == bottomBarMargin &&
          other.bottomBarMaxWidth == bottomBarMaxWidth &&
          other.backgroundColor == backgroundColor &&
          other.systemOverlayStyle == systemOverlayStyle &&
          other.setsSystemOverlayStyle == setsSystemOverlayStyle;

  @override
  int get hashCode => Object.hash(
    tabBarAlignment,
    tabBarMargin,
    tabBarMaxWidth,
    bottomBarAlignment,
    bottomBarMargin,
    bottomBarMaxWidth,
    backgroundColor,
    systemOverlayStyle,
    setsSystemOverlayStyle,
  );
}
