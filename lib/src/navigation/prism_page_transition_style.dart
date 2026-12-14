import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Visual and gesture overrides for Liquid Prism page transitions.
///
/// Apply globally through `PrismThemeData.pageTransition`, or per builder,
/// route, or `PrismPageCornerClip`. Null fields inherit from the enclosing
/// theme or fall back to measured native defaults.
///
/// ```dart
/// PrismThemeData(
///   pageTransition: PrismPageTransitionStyle(
///     fallbackCornerRadius: BorderRadius.circular(36),
///   ),
/// )
/// ```
///
/// {@category Theming & Styles}
@immutable
class PrismPageTransitionStyle with Diagnosticable {
  /// Creates a partial page transition style override.
  const new({
    this.cornerRadius,
    this.fallbackCornerRadius,
    this.shadows,
    this.leadingCornersOnly,
    this.backGestureWidth,
  }) : assert(
         backGestureWidth == null || backGestureWidth >= 0,
         'backGestureWidth must be >= 0.',
       );

  /// Resolves the theme style merged with [override].
  @internal
  factory resolve(BuildContext context, PrismPageTransitionStyle? override) =>
      (PrismTheme.maybeOf(context)?.pageTransition ??
              const PrismPageTransitionStyle())
          .merge(override);

  /// Default soft elevation shadow painted behind a displaced page.
  static const List<BoxShadow> defaultShadows = <BoxShadow>[
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, 0.18),
      blurRadius: 30,
      spreadRadius: -4,
    ),
  ];

  /// Default minimum width of the interactive back-swipe edge strip.
  static const double defaultBackGestureWidth = 20;

  /// Explicit corner radius overriding the live physical display radius.
  final BorderRadius? cornerRadius;

  /// Corner radius used when the platform reports no live display radius.
  final BorderRadius? fallbackCornerRadius;

  /// Shadows painted behind a transitioning page; pass an empty list for none.
  final List<BoxShadow>? shadows;

  /// Whether horizontal slide transitions round only the leading corners.
  final bool? leadingCornersOnly;

  /// Minimum logical width of the interactive back-swipe edge area.
  final double? backGestureWidth;

  /// Returns a copy with specified fields replaced.
  PrismPageTransitionStyle copyWith({
    BorderRadius? cornerRadius,
    BorderRadius? fallbackCornerRadius,
    List<BoxShadow>? shadows,
    bool? leadingCornersOnly,
    double? backGestureWidth,
  }) => PrismPageTransitionStyle(
    cornerRadius: cornerRadius ?? this.cornerRadius,
    fallbackCornerRadius: fallbackCornerRadius ?? this.fallbackCornerRadius,
    shadows: shadows ?? this.shadows,
    leadingCornersOnly: leadingCornersOnly ?? this.leadingCornersOnly,
    backGestureWidth: backGestureWidth ?? this.backGestureWidth,
  );

  /// Merges non-null fields from [other] over this style.
  PrismPageTransitionStyle merge(PrismPageTransitionStyle? other) =>
      other == null
      ? this
      : PrismPageTransitionStyle(
          cornerRadius: other.cornerRadius ?? cornerRadius,
          fallbackCornerRadius:
              other.fallbackCornerRadius ?? fallbackCornerRadius,
          shadows: other.shadows ?? shadows,
          leadingCornersOnly: other.leadingCornersOnly ?? leadingCornersOnly,
          backGestureWidth: other.backGestureWidth ?? backGestureWidth,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismPageTransitionStyle? lerp(
    PrismPageTransitionStyle? a,
    PrismPageTransitionStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismPageTransitionStyle(
      cornerRadius: prismLerpWhenSet(
        a?.cornerRadius,
        b?.cornerRadius,
        t,
        _lerpBorderRadius,
      ),
      fallbackCornerRadius: prismLerpWhenSet(
        a?.fallbackCornerRadius,
        b?.fallbackCornerRadius,
        t,
        _lerpBorderRadius,
      ),
      shadows: prismLerpWhenSet(a?.shadows, b?.shadows, t, BoxShadow.lerpList),
      leadingCornersOnly: t < 0.5
          ? a?.leadingCornersOnly
          : b?.leadingCornersOnly,
      backGestureWidth: prismLerpDouble(
        a?.backGestureWidth,
        b?.backGestureWidth,
        t,
        min: 0,
      ),
    );
  }

  static BorderRadius? _lerpBorderRadius(
    BorderRadius a,
    BorderRadius b,
    double t,
  ) {
    final value = BorderRadius.lerp(a, b, t);
    if (value == null) return null;
    Radius clamp(Radius radius) => Radius.elliptical(
      radius.x < 0 ? 0 : radius.x,
      radius.y < 0 ? 0 : radius.y,
    );
    return BorderRadius.only(
      topLeft: clamp(value.topLeft),
      topRight: clamp(value.topRight),
      bottomLeft: clamp(value.bottomLeft),
      bottomRight: clamp(value.bottomRight),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'cornerRadius',
          cornerRadius,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'fallbackCornerRadius',
          fallbackCornerRadius,
          defaultValue: null,
        ),
      )
      ..add(IterableProperty<BoxShadow>('shadows', shadows, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>(
          'leadingCornersOnly',
          leadingCornersOnly,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'backGestureWidth',
          backGestureWidth,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismPageTransitionStyle &&
          other.cornerRadius == cornerRadius &&
          other.fallbackCornerRadius == fallbackCornerRadius &&
          listEquals(other.shadows, shadows) &&
          other.leadingCornersOnly == leadingCornersOnly &&
          other.backGestureWidth == backGestureWidth;

  @override
  int get hashCode => Object.hash(
    cornerRadius,
    fallbackCornerRadius,
    shadows == null ? null : Object.hashAll(shadows!),
    leadingCornersOnly,
    backGestureWidth,
  );
}
