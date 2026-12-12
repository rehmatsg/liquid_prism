import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_spring.dart';
import 'package:liquid_prism/src/navigation/prism_title_style.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Placement and typography mode for a navigation bar title.
///
/// {@category Navigation & Chrome}
enum PrismTitleDisplayMode {
  /// Chooses the title display mode from context.
  automatic,

  /// Displays the title in the control row.
  inline,

  /// Displays a large title in the control row.
  inlineLarge,

  /// Displays an expanded large title.
  large,
}

/// Horizontal alignment for a navigation bar title.
///
/// {@category Navigation & Chrome}
enum PrismTitleAlignment {
  /// Chooses the title alignment from context.
  automatic,

  /// Aligns the title to the leading edge.
  leading,

  /// Centers the title horizontally.
  center,

  /// Aligns the title to the trailing edge.
  trailing,
}

/// Scroll-driven minimization behavior for a navigation bar.
///
/// {@category Navigation & Chrome}
enum PrismMinimizationBehavior {
  /// Chooses minimization behavior from context.
  automatic,

  /// Keeps the navigation bar expanded.
  never,

  /// Minimizes while scrolling down.
  onScrollDown,

  /// Minimizes while scrolling up.
  onScrollUp,
}

/// Restoration policy for a minimized navigation bar.
///
/// {@category Navigation & Chrome}
enum PrismMinimizationRestoration {
  /// Uses automatic bar restoration.
  automatic,

  /// Restores the bar at the scroll edge.
  atScrollEdge,
}

/// Safe-area inset behavior while a navigation bar minimizes.
///
/// {@category Navigation & Chrome}
enum PrismMinimizationSafeArea {
  /// Chooses safe-area adjustment from context.
  automatic,

  /// Adjusts safe-area clearance during minimization.
  enabled,

  /// Preserves safe-area clearance during minimization.
  disabled,
}

/// Typography, layout, and minimization overrides for navigation bars.
///
/// {@category Theming & Styles}
@immutable
class PrismNavigationBarStyle with Diagnosticable {
  /// Creates a partial navigation bar style override.
  const new({
    this.titleStyle,
    this.titleDisplayMode,
    this.titleAlignment,
    this.largeTitleAlignment,
    this.minimizationBehavior,
    this.minimizationThreshold,
    this.minimizationRestoration,
    this.minimizationSafeArea,
    this.controlRowHeight,
    this.contentPadding,
    this.largeTitleExtent,
    this.largeTitleStyle,
    this.subtitleStyle,
    this.largeSubtitleStyle,
    this.gutter,
    this.controlGap,
    this.contentSpacing,
    this.revealExtent,
    this.revealSpring,
    this.hideSpring,
    this.inlineTitleDelay,
    this.largeTitleFadeDuration,
    this.largeTitleFadeCurve,
    this.titleCapsule,
  }) : assert(gutter == null || gutter >= 0, 'gutter must be >= 0.'),
       assert(
         controlGap == null || controlGap >= 0,
         'controlGap must be >= 0.',
       ),
       assert(
         contentSpacing == null || contentSpacing >= 0,
         'contentSpacing must be >= 0.',
       ),
       assert(
         revealExtent == null || revealExtent >= 0,
         'revealExtent must be >= 0.',
       ),
       assert(
         controlRowHeight == null || controlRowHeight >= 44,
         'controlRowHeight must be >= 44.',
       ),
       assert(
         largeTitleExtent == null || largeTitleExtent >= 0,
         'largeTitleExtent must be >= 0.',
       ),
       assert(
         minimizationThreshold == null || minimizationThreshold >= 0,
         'minimizationThreshold must be >= 0.',
       );

  /// Inline title text style override.
  final TextStyle? titleStyle;

  /// Expanded large title text style override.
  final TextStyle? largeTitleStyle;

  /// Title display mode override.
  final PrismTitleDisplayMode? titleDisplayMode;

  /// Inline subtitle text style override.
  final TextStyle? subtitleStyle;

  /// Expanded large subtitle text style override.
  final TextStyle? largeSubtitleStyle;

  /// Inset of the titles from the bar's edges; defaults to the layout margin.
  final double? gutter;

  /// Spacing between leading/trailing controls and the title.
  final double? controlGap;

  /// Clearance below navigation chrome before body content.
  final double? contentSpacing;

  /// Inline title alignment override.
  final PrismTitleAlignment? titleAlignment;

  /// Expanded large title alignment override.
  final PrismTitleAlignment? largeTitleAlignment;

  /// Scroll-driven minimization behavior.
  final PrismMinimizationBehavior? minimizationBehavior;

  /// Scroll threshold before minimization begins.
  final double? minimizationThreshold;

  /// Policy for restoring a minimized bar.
  final PrismMinimizationRestoration? minimizationRestoration;

  /// Policy for adjusting pinned safe-area clearance during minimization.
  final PrismMinimizationSafeArea? minimizationSafeArea;

  /// Minimum height of the control row before text scaling.
  final double? controlRowHeight;

  /// Additional padding inside the safe area.
  final EdgeInsetsGeometry? contentPadding;

  /// Explicit expanded large-title row height.
  final double? largeTitleExtent;

  /// Scroll distance at which the large title transitions to inline.
  final double? revealExtent;

  /// Spring animating inline title reveal.
  final PrismSpring? revealSpring;

  /// Spring animating inline title hide.
  final PrismSpring? hideSpring;

  /// Delay before the inline title starts revealing from rest.
  final Duration? inlineTitleDelay;

  /// Duration of the large title fade transition.
  final Duration? largeTitleFadeDuration;

  /// Curve of the large title fade transition.
  final Curve? largeTitleFadeCurve;

  /// Geometry and glass overrides for `PrismTitle` capsules in this bar.
  final PrismTitleStyle? titleCapsule;

  /// Returns a copy with specified fields replaced.
  PrismNavigationBarStyle copyWith({
    TextStyle? titleStyle,
    PrismTitleDisplayMode? titleDisplayMode,
    PrismTitleAlignment? titleAlignment,
    PrismTitleAlignment? largeTitleAlignment,
    PrismMinimizationBehavior? minimizationBehavior,
    double? minimizationThreshold,
    PrismMinimizationRestoration? minimizationRestoration,
    PrismMinimizationSafeArea? minimizationSafeArea,
    double? controlRowHeight,
    EdgeInsetsGeometry? contentPadding,
    double? largeTitleExtent,
    TextStyle? largeTitleStyle,
    TextStyle? subtitleStyle,
    TextStyle? largeSubtitleStyle,
    double? gutter,
    double? controlGap,
    double? contentSpacing,
    double? revealExtent,
    PrismSpring? revealSpring,
    PrismSpring? hideSpring,
    Duration? inlineTitleDelay,
    Duration? largeTitleFadeDuration,
    Curve? largeTitleFadeCurve,
    PrismTitleStyle? titleCapsule,
  }) => PrismNavigationBarStyle(
    titleStyle: titleStyle ?? this.titleStyle,
    titleDisplayMode: titleDisplayMode ?? this.titleDisplayMode,
    titleAlignment: titleAlignment ?? this.titleAlignment,
    largeTitleAlignment: largeTitleAlignment ?? this.largeTitleAlignment,
    minimizationBehavior: minimizationBehavior ?? this.minimizationBehavior,
    minimizationThreshold: minimizationThreshold ?? this.minimizationThreshold,
    minimizationRestoration:
        minimizationRestoration ?? this.minimizationRestoration,
    minimizationSafeArea: minimizationSafeArea ?? this.minimizationSafeArea,
    controlRowHeight: controlRowHeight ?? this.controlRowHeight,
    contentPadding: contentPadding ?? this.contentPadding,
    largeTitleExtent: largeTitleExtent ?? this.largeTitleExtent,
    largeTitleStyle: largeTitleStyle ?? this.largeTitleStyle,
    subtitleStyle: subtitleStyle ?? this.subtitleStyle,
    largeSubtitleStyle: largeSubtitleStyle ?? this.largeSubtitleStyle,
    gutter: gutter ?? this.gutter,
    controlGap: controlGap ?? this.controlGap,
    contentSpacing: contentSpacing ?? this.contentSpacing,
    revealExtent: revealExtent ?? this.revealExtent,
    revealSpring: revealSpring ?? this.revealSpring,
    hideSpring: hideSpring ?? this.hideSpring,
    inlineTitleDelay: inlineTitleDelay ?? this.inlineTitleDelay,
    largeTitleFadeDuration:
        largeTitleFadeDuration ?? this.largeTitleFadeDuration,
    largeTitleFadeCurve: largeTitleFadeCurve ?? this.largeTitleFadeCurve,
    titleCapsule: titleCapsule ?? this.titleCapsule,
  );

  /// Merges non-null fields from [other] over this style.
  PrismNavigationBarStyle merge(PrismNavigationBarStyle? other) => other == null
      ? this
      : PrismNavigationBarStyle(
          titleStyle: titleStyle?.merge(other.titleStyle) ?? other.titleStyle,
          titleDisplayMode: other.titleDisplayMode ?? titleDisplayMode,
          titleAlignment: other.titleAlignment ?? titleAlignment,
          largeTitleAlignment: other.largeTitleAlignment ?? largeTitleAlignment,
          minimizationBehavior:
              other.minimizationBehavior ?? minimizationBehavior,
          minimizationThreshold:
              other.minimizationThreshold ?? minimizationThreshold,
          minimizationRestoration:
              other.minimizationRestoration ?? minimizationRestoration,
          minimizationSafeArea:
              other.minimizationSafeArea ?? minimizationSafeArea,
          controlRowHeight: other.controlRowHeight ?? controlRowHeight,
          contentPadding: other.contentPadding ?? contentPadding,
          largeTitleExtent: other.largeTitleExtent ?? largeTitleExtent,
          largeTitleStyle:
              largeTitleStyle?.merge(other.largeTitleStyle) ??
              other.largeTitleStyle,
          subtitleStyle:
              subtitleStyle?.merge(other.subtitleStyle) ?? other.subtitleStyle,
          largeSubtitleStyle:
              largeSubtitleStyle?.merge(other.largeSubtitleStyle) ??
              other.largeSubtitleStyle,
          gutter: other.gutter ?? gutter,
          controlGap: other.controlGap ?? controlGap,
          contentSpacing: other.contentSpacing ?? contentSpacing,
          revealExtent: other.revealExtent ?? revealExtent,
          revealSpring: other.revealSpring ?? revealSpring,
          hideSpring: other.hideSpring ?? hideSpring,
          inlineTitleDelay: other.inlineTitleDelay ?? inlineTitleDelay,
          largeTitleFadeDuration:
              other.largeTitleFadeDuration ?? largeTitleFadeDuration,
          largeTitleFadeCurve: other.largeTitleFadeCurve ?? largeTitleFadeCurve,
          titleCapsule:
              titleCapsule?.merge(other.titleCapsule) ?? other.titleCapsule,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismNavigationBarStyle? lerp(
    PrismNavigationBarStyle? a,
    PrismNavigationBarStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismNavigationBarStyle(
      titleStyle: prismLerpWhenSet(
        a?.titleStyle,
        b?.titleStyle,
        t,
        TextStyle.lerp,
      ),
      titleDisplayMode: t < 0.5 ? a?.titleDisplayMode : b?.titleDisplayMode,
      titleAlignment: t < 0.5 ? a?.titleAlignment : b?.titleAlignment,
      largeTitleAlignment: t < 0.5
          ? a?.largeTitleAlignment
          : b?.largeTitleAlignment,
      minimizationBehavior: t < 0.5
          ? a?.minimizationBehavior
          : b?.minimizationBehavior,
      minimizationThreshold: prismLerpDouble(
        a?.minimizationThreshold,
        b?.minimizationThreshold,
        t,
        min: 0,
      ),
      minimizationRestoration: t < 0.5
          ? a?.minimizationRestoration
          : b?.minimizationRestoration,
      minimizationSafeArea: t < 0.5
          ? a?.minimizationSafeArea
          : b?.minimizationSafeArea,
      controlRowHeight: prismLerpDouble(
        a?.controlRowHeight,
        b?.controlRowHeight,
        t,
        min: 44,
      ),
      contentPadding: prismLerpInsets(a?.contentPadding, b?.contentPadding, t),
      largeTitleExtent: prismLerpDouble(
        a?.largeTitleExtent,
        b?.largeTitleExtent,
        t,
        min: 0,
      ),
      largeTitleStyle: prismLerpWhenSet(
        a?.largeTitleStyle,
        b?.largeTitleStyle,
        t,
        TextStyle.lerp,
      ),
      subtitleStyle: prismLerpWhenSet(
        a?.subtitleStyle,
        b?.subtitleStyle,
        t,
        TextStyle.lerp,
      ),
      largeSubtitleStyle: prismLerpWhenSet(
        a?.largeSubtitleStyle,
        b?.largeSubtitleStyle,
        t,
        TextStyle.lerp,
      ),
      gutter: prismLerpDouble(a?.gutter, b?.gutter, t, min: 0),
      controlGap: prismLerpDouble(a?.controlGap, b?.controlGap, t, min: 0),
      contentSpacing: prismLerpDouble(
        a?.contentSpacing,
        b?.contentSpacing,
        t,
        min: 0,
      ),
      revealExtent: prismLerpDouble(
        a?.revealExtent,
        b?.revealExtent,
        t,
        min: 0,
      ),
      revealSpring: PrismSpring.lerp(a?.revealSpring, b?.revealSpring, t),
      hideSpring: PrismSpring.lerp(a?.hideSpring, b?.hideSpring, t),
      inlineTitleDelay: prismLerpDuration(
        a?.inlineTitleDelay,
        b?.inlineTitleDelay,
        t,
      ),
      largeTitleFadeDuration: prismLerpDuration(
        a?.largeTitleFadeDuration,
        b?.largeTitleFadeDuration,
        t,
      ),
      largeTitleFadeCurve: t < 0.5
          ? a?.largeTitleFadeCurve
          : b?.largeTitleFadeCurve,
      titleCapsule: PrismTitleStyle.lerp(a?.titleCapsule, b?.titleCapsule, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<TextStyle>(
          'titleStyle',
          titleStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'largeTitleStyle',
          largeTitleStyle,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismTitleDisplayMode>(
          'titleDisplayMode',
          titleDisplayMode,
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
        DiagnosticsProperty<TextStyle>(
          'largeSubtitleStyle',
          largeSubtitleStyle,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('gutter', gutter, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'controlGap',
          controlGap,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'contentSpacing',
          contentSpacing,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismTitleAlignment>(
          'titleAlignment',
          titleAlignment,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismTitleAlignment>(
          'largeTitleAlignment',
          largeTitleAlignment,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismMinimizationBehavior>(
          'minimizationBehavior',
          minimizationBehavior,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'minimizationThreshold',
          minimizationThreshold,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismMinimizationRestoration>(
          'minimizationRestoration',
          minimizationRestoration,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismMinimizationSafeArea>(
          'minimizationSafeArea',
          minimizationSafeArea,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'controlRowHeight',
          controlRowHeight,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'contentPadding',
          contentPadding,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'largeTitleExtent',
          largeTitleExtent,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'revealExtent',
          revealExtent,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'revealSpring',
          revealSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'hideSpring',
          hideSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'inlineTitleDelay',
          inlineTitleDelay,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'largeTitleFadeDuration',
          largeTitleFadeDuration,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Curve>(
          'largeTitleFadeCurve',
          largeTitleFadeCurve,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTitleStyle>(
          'titleCapsule',
          titleCapsule,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismNavigationBarStyle &&
          other.titleStyle == titleStyle &&
          other.titleDisplayMode == titleDisplayMode &&
          other.titleAlignment == titleAlignment &&
          other.largeTitleAlignment == largeTitleAlignment &&
          other.minimizationBehavior == minimizationBehavior &&
          other.minimizationThreshold == minimizationThreshold &&
          other.minimizationRestoration == minimizationRestoration &&
          other.minimizationSafeArea == minimizationSafeArea &&
          other.controlRowHeight == controlRowHeight &&
          other.contentPadding == contentPadding &&
          other.largeTitleExtent == largeTitleExtent &&
          other.largeTitleStyle == largeTitleStyle &&
          other.subtitleStyle == subtitleStyle &&
          other.largeSubtitleStyle == largeSubtitleStyle &&
          other.gutter == gutter &&
          other.controlGap == controlGap &&
          other.contentSpacing == contentSpacing &&
          other.revealExtent == revealExtent &&
          other.revealSpring == revealSpring &&
          other.hideSpring == hideSpring &&
          other.inlineTitleDelay == inlineTitleDelay &&
          other.largeTitleFadeDuration == largeTitleFadeDuration &&
          other.largeTitleFadeCurve == largeTitleFadeCurve &&
          other.titleCapsule == titleCapsule;

  @override
  int get hashCode => Object.hashAll([
    titleStyle,
    titleDisplayMode,
    titleAlignment,
    largeTitleAlignment,
    minimizationBehavior,
    minimizationThreshold,
    minimizationRestoration,
    minimizationSafeArea,
    controlRowHeight,
    contentPadding,
    largeTitleExtent,
    largeTitleStyle,
    subtitleStyle,
    largeSubtitleStyle,
    gutter,
    controlGap,
    contentSpacing,
    revealExtent,
    revealSpring,
    hideSpring,
    inlineTitleDelay,
    largeTitleFadeDuration,
    largeTitleFadeCurve,
    titleCapsule,
  ]);
}

@internal
extension PrismNavigationBarStyleColors on PrismNavigationBarStyle {
  PrismNavigationBarStyle resolve(PrismColorResolver colors) => copyWith(
    titleStyle: colors.text(titleStyle),
    largeTitleStyle: colors.text(largeTitleStyle),
    subtitleStyle: colors.text(subtitleStyle),
    largeSubtitleStyle: colors.text(largeSubtitleStyle),
  );
}

/// Internal navigation bar title spring defaults.
@internal
abstract final class PrismNavigationBarDefaults {
  static const PrismSpring titleSpring = PrismSpring.physical(
    SpringDescription(mass: 1, stiffness: 225, damping: 28.3),
  );

  static const PrismSpring titleHideSpring = PrismSpring.physical(
    SpringDescription(mass: 1, stiffness: 93.3, damping: 18.22),
  );
}
