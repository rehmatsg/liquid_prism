import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTheme;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/material_theme.dart';

/// Semantic source colors resolved for light or dark appearance.
///
/// {@category Theming & Styles}
@immutable
final class PrismColors with Diagnosticable {
  /// Creates a palette for [brightness], with Increase Contrast variants.
  const new(this.brightness, {this.highContrast = false});

  /// Light appearance palette.
  static const PrismColors light = PrismColors(Brightness.light);

  /// Dark appearance palette.
  static const PrismColors dark = PrismColors(Brightness.dark);

  /// Resolves the active palette from [context].
  static PrismColors of(BuildContext context) => _resolveColors(context);

  /// Appearance brightness for this palette.
  final Brightness brightness;

  /// Whether this palette uses the Increase Contrast variants.
  final bool highContrast;

  bool get _dark => brightness == Brightness.dark;

  /// Semantic blue accent.
  Color get blue => switch ((_dark, highContrast)) {
    (false, false) => const Color(0xFF0088FF),
    (false, true) => const Color(0xFF1E6EF4),
    (true, false) => const Color(0xFF0091FF),
    (true, true) => const Color(0xFF5CB8FF),
  };

  /// Semantic brown accent.
  Color get brown => _dark ? const Color(0xFFB78A66) : const Color(0xFFAC7F5E);

  /// Semantic cyan accent.
  Color get cyan => _dark ? const Color(0xFF3CD3FE) : const Color(0xFF00C0E8);

  /// Semantic green accent.
  Color get green => switch ((_dark, highContrast)) {
    (false, false) => const Color(0xFF34C759),
    (false, true) => const Color(0xFF008932),
    (true, false) => const Color(0xFF30D158),
    (true, true) => const Color(0xFF4AD968),
  };

  /// Semantic indigo accent.
  Color get indigo => _dark ? const Color(0xFF6D7CFF) : const Color(0xFF6155F5);

  /// Semantic mint accent.
  Color get mint => _dark ? const Color(0xFF00DAC3) : const Color(0xFF00C8B3);

  /// Semantic orange accent.
  Color get orange => _dark ? const Color(0xFFFF9230) : const Color(0xFFFF8D28);

  /// Semantic pink accent.
  Color get pink => _dark ? const Color(0xFFFF375F) : const Color(0xFFFF2D55);

  /// Semantic purple accent.
  Color get purple => _dark ? const Color(0xFFDB34F2) : const Color(0xFFCB30E0);

  /// Semantic red accent.
  Color get red => _dark ? const Color(0xFFFF4245) : const Color(0xFFFF383C);

  /// Semantic teal accent.
  Color get teal => _dark ? const Color(0xFF00D2E0) : const Color(0xFF00C3D0);

  /// Semantic yellow accent.
  Color get yellow => _dark ? const Color(0xFFFFD600) : const Color(0xFFFFCC00);

  /// Background of a plain page: white in light, black in dark.
  Color get systemBackground =>
      _dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  /// Background behind grouped sections.
  Color get systemGroupedBackground =>
      _dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

  /// Primary label color.
  Color get label => _dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

  /// Resting fill color for small control thumbs.
  Color get controlThumb => const Color(0xFFFFFFFF);

  /// Label color above a resting segmented selection.
  Color get controlThumbLabel => label;

  /// Default inactive slider track color.
  Color get sliderTrack => _dark
      ? const Color.from(alpha: .1, red: 1, green: 1, blue: 1)
      : const Color.from(alpha: .1, red: 0, green: 0, blue: 0);

  /// Opaque separator color, also used for slider tick marks.
  Color get opaqueSeparator =>
      _dark ? const Color(0xFF38383A) : const Color(0xFFC6C6C8);

  /// Secondary label color.
  Color get secondaryLabel => _dark
      ? const Color.from(
          alpha: 0.6,
          red: 235 / 255,
          green: 235 / 255,
          blue: 245 / 255,
        )
      : const Color.from(
          alpha: 0.6,
          red: 60 / 255,
          green: 60 / 255,
          blue: 67 / 255,
        );

  /// Tertiary label color.
  Color get tertiaryLabel => _dark
      ? Color.from(
          alpha: highContrast ? .549 : 0.2980392156862745,
          red: 235 / 255,
          green: 235 / 255,
          blue: 245 / 255,
        )
      : Color.from(
          alpha: highContrast ? .698 : 0.2980392156862745,
          red: 60 / 255,
          green: 60 / 255,
          blue: 67 / 255,
        );

  /// Quaternary label color.
  Color get quaternaryLabel => _dark
      ? const Color.from(
          alpha: 0.1568627450980392,
          red: 235 / 255,
          green: 235 / 255,
          blue: 245 / 255,
        )
      : const Color.from(
          alpha: 0.17647058823529413,
          red: 60 / 255,
          green: 60 / 255,
          blue: 67 / 255,
        );

  /// Primary system fill color.
  Color get systemFill => _dark
      ? const Color.from(
          alpha: 0.36,
          red: 120 / 255,
          green: 120 / 255,
          blue: 128 / 255,
        )
      : const Color.from(
          alpha: 0.2,
          red: 120 / 255,
          green: 120 / 255,
          blue: 128 / 255,
        );

  /// Secondary system fill color.
  Color get secondarySystemFill => _dark
      ? const Color.from(
          alpha: 0.32,
          red: 120 / 255,
          green: 120 / 255,
          blue: 128 / 255,
        )
      : const Color.from(
          alpha: 0.16,
          red: 120 / 255,
          green: 120 / 255,
          blue: 128 / 255,
        );

  /// Tertiary system fill color.
  Color get tertiarySystemFill => _dark
      ? const Color.from(
          alpha: 0.24,
          red: 118 / 255,
          green: 118 / 255,
          blue: 128 / 255,
        )
      : const Color.from(
          alpha: 0.12,
          red: 118 / 255,
          green: 118 / 255,
          blue: 128 / 255,
        );

  /// Quaternary system fill color.
  Color get quaternarySystemFill => _dark
      ? const Color.from(
          alpha: 0.18,
          red: 118 / 255,
          green: 118 / 255,
          blue: 128 / 255,
        )
      : const Color.from(
          alpha: 0.08,
          red: 116 / 255,
          green: 116 / 255,
          blue: 128 / 255,
        );

  /// Label color for disabled controls.
  Color get disabledLabel => tertiaryLabel;

  /// Named accent colors for pickers and demos.
  Map<String, Color> get accents => Map<String, Color>.unmodifiable({
    'blue': blue,
    'brown': brown,
    'cyan': cyan,
    'green': green,
    'indigo': indigo,
    'mint': mint,
    'orange': orange,
    'pink': pink,
    'purple': purple,
    'red': red,
    'teal': teal,
    'yellow': yellow,
  });

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Brightness>('brightness', brightness))
      ..add(
        FlagProperty(
          'highContrast',
          value: highContrast,
          ifTrue: 'highContrast',
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismColors &&
          other.brightness == brightness &&
          other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(brightness, highContrast);
}

/// Appearance a Material theme extension gives Prism beneath its scopes.
@internal
abstract interface class PrismAppearanceSource {
  /// Brightness for Prism surfaces, or null to defer.
  Brightness? get brightness;

  /// Whether glass draws without transparency, or null to defer.
  bool? get reduceTransparency;
}

@internal
class PrismAppearanceScope extends InheritedTheme {
  const new({
    super.key,
    required this.brightness,
    required this.reduceTransparency,
    required super.child,
  });

  final Brightness? brightness;
  final bool? reduceTransparency;

  static PrismAppearanceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismAppearanceScope>();

  static Brightness brightnessOf(BuildContext context) =>
      maybeOf(context)?.brightness ??
      _sourceOf(context)?.brightness ??
      CupertinoTheme.brightnessOf(context);

  static bool? reduceTransparencyOf(BuildContext context) =>
      maybeOf(context)?.reduceTransparency ??
      _sourceOf(context)?.reduceTransparency;

  static PrismAppearanceSource? _sourceOf(BuildContext context) =>
      prismMaterialThemeOf(context)?.extensions.values
          .whereType<PrismAppearanceSource>()
          .firstOrNull;

  @override
  Widget wrap(BuildContext context, Widget child) => PrismAppearanceScope(
    brightness: brightness,
    reduceTransparency: reduceTransparency,
    child: child,
  );

  @override
  bool updateShouldNotify(PrismAppearanceScope oldWidget) =>
      brightness != oldWidget.brightness ||
      reduceTransparency != oldWidget.reduceTransparency;
}

PrismColors _resolveColors(BuildContext context) => PrismColors(
  PrismAppearanceScope.brightnessOf(context),
  highContrast: MediaQuery.highContrastOf(context),
);
