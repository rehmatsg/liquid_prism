import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';

/// Geometry and glass overrides for `PrismTitle`.
///
/// {@category Theming & Styles}
@immutable
final class PrismTitleStyle with Diagnosticable {
  /// Creates a partial title capsule style override.
  const new({
    this.avatarSize,
    this.avatarOverlap,
    this.leadingSize,
    this.leadingCornerRadius,
    this.leadingPadding,
    this.padding,
    this.minHeight,
    this.glass,
  }) : assert(
         avatarSize == null || avatarSize >= 0,
         'avatarSize must be >= 0.',
       ),
       assert(
         avatarOverlap == null || avatarOverlap >= 0,
         'avatarOverlap must be >= 0.',
       ),
       assert(
         leadingSize == null || leadingSize >= 0,
         'leadingSize must be >= 0.',
       ),
       assert(
         leadingCornerRadius == null || leadingCornerRadius >= 0,
         'leadingCornerRadius must be >= 0.',
       ),
       assert(minHeight == null || minHeight >= 0, 'minHeight must be >= 0.');

  /// Side length of the square avatar slot.
  final double? avatarSize;

  /// Vertical overlap between the avatar and capsule top.
  final double? avatarOverlap;

  /// Side length of the square inline leading slot, and the docked size of an
  /// avatar moved into `leading`.
  ///
  /// Setting this in `PrismNavigationBarStyle.titleCapsule` affects both inline
  /// logos and docked avatars; override it on individual `PrismTitle`s when
  /// they should use different sizes.
  final double? leadingSize;

  /// Corner radius of the inline leading shape.
  final double? leadingCornerRadius;

  /// Padding surrounding the inline leading slot.
  final EdgeInsetsDirectional? leadingPadding;

  /// Padding surrounding the title text inside the capsule.
  final EdgeInsetsGeometry? padding;

  /// Minimum capsule height in logical pixels.
  final double? minHeight;

  /// Surface glass recipe for the capsule.
  final PrismGlass? glass;

  static const double _avatarSize = 64;
  static const double _avatarOverlap = 6;
  static const double _leadingSize = 22;
  static const double _minHeight = 38;
  static const EdgeInsetsDirectional _leadingPadding =
      EdgeInsetsDirectional.fromSTEB(11, 11, 10, 11);
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 9,
  );

  /// Effective avatar slot size.
  @internal
  double get resolvedAvatarSize => avatarSize ?? _avatarSize;

  /// Effective avatar overlap distance.
  @internal
  double get resolvedAvatarOverlap => avatarOverlap ?? _avatarOverlap;

  /// Effective inline leading slot size.
  @internal
  double get resolvedLeadingSize => leadingSize ?? _leadingSize;

  /// Effective corner radius, capped to half [resolvedLeadingSize].
  @internal
  double get resolvedLeadingCornerRadius {
    final half = resolvedLeadingSize / 2;
    return math.min(leadingCornerRadius ?? half, half);
  }

  /// Effective padding around the inline leading slot.
  @internal
  EdgeInsetsDirectional get resolvedLeadingPadding =>
      leadingPadding ?? _leadingPadding;

  /// Effective padding around the title text.
  @internal
  EdgeInsetsGeometry get resolvedPadding => padding ?? _padding;

  /// Effective minimum capsule height.
  @internal
  double get resolvedMinHeight => minHeight ?? _minHeight;

  /// Returns a copy with specified fields replaced.
  PrismTitleStyle copyWith({
    double? avatarSize,
    double? avatarOverlap,
    double? leadingSize,
    double? leadingCornerRadius,
    EdgeInsetsDirectional? leadingPadding,
    EdgeInsetsGeometry? padding,
    double? minHeight,
    PrismGlass? glass,
  }) => PrismTitleStyle(
    avatarSize: avatarSize ?? this.avatarSize,
    avatarOverlap: avatarOverlap ?? this.avatarOverlap,
    leadingSize: leadingSize ?? this.leadingSize,
    leadingCornerRadius: leadingCornerRadius ?? this.leadingCornerRadius,
    leadingPadding: leadingPadding ?? this.leadingPadding,
    padding: padding ?? this.padding,
    minHeight: minHeight ?? this.minHeight,
    glass: glass ?? this.glass,
  );

  /// Merges non-null fields from [other] over this style.
  PrismTitleStyle merge(PrismTitleStyle? other) => other == null
      ? this
      : PrismTitleStyle(
          avatarSize: other.avatarSize ?? avatarSize,
          avatarOverlap: other.avatarOverlap ?? avatarOverlap,
          leadingSize: other.leadingSize ?? leadingSize,
          leadingCornerRadius: other.leadingCornerRadius ?? leadingCornerRadius,
          leadingPadding: other.leadingPadding ?? leadingPadding,
          padding: other.padding ?? padding,
          minHeight: other.minHeight ?? minHeight,
          glass: other.glass ?? glass,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTitleStyle? lerp(
    PrismTitleStyle? a,
    PrismTitleStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTitleStyle(
      avatarSize: prismLerpDouble(a?.avatarSize, b?.avatarSize, t, min: 0),
      avatarOverlap: prismLerpDouble(
        a?.avatarOverlap,
        b?.avatarOverlap,
        t,
        min: 0,
      ),
      leadingSize: prismLerpDouble(a?.leadingSize, b?.leadingSize, t, min: 0),
      leadingCornerRadius: prismLerpDouble(
        a?.leadingCornerRadius,
        b?.leadingCornerRadius,
        t,
        min: 0,
      ),
      leadingPadding: prismLerpInsets(a?.leadingPadding, b?.leadingPadding, t),
      padding: prismLerpInsets(a?.padding, b?.padding, t),
      minHeight: prismLerpDouble(a?.minHeight, b?.minHeight, t, min: 0),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<double>(
          'avatarSize',
          avatarSize,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'avatarOverlap',
          avatarOverlap,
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
      ..add(
        DiagnosticsProperty<double>(
          'leadingCornerRadius',
          leadingCornerRadius,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsDirectional>(
          'leadingPadding',
          leadingPadding,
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
        DiagnosticsProperty<double>('minHeight', minHeight, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTitleStyle &&
          other.avatarSize == avatarSize &&
          other.avatarOverlap == avatarOverlap &&
          other.leadingSize == leadingSize &&
          other.leadingCornerRadius == leadingCornerRadius &&
          other.leadingPadding == leadingPadding &&
          other.padding == padding &&
          other.minHeight == minHeight &&
          other.glass == glass;

  @override
  int get hashCode => Object.hash(
    avatarSize,
    avatarOverlap,
    leadingSize,
    leadingCornerRadius,
    leadingPadding,
    padding,
    minHeight,
    glass,
  );
}
