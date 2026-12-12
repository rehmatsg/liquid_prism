import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Color, IconData, IconDataProperty;

/// An SF Symbol, encoded bitmap or Flutter icon used by a menu.
///
/// {@category Menus}
@immutable
sealed class PrismMenuIcon with Diagnosticable {
  /// Creates a PrismMenuIcon.
  const new();
}

/// An SF Symbol with optional configuration and palette colors.
///
/// {@category Menus}
@immutable
final class PrismMenuSfSymbol extends PrismMenuIcon {
  /// Creates a PrismMenuSfSymbol.
  const new(
    this.name, {
    this.weight,
    this.scale,
    this.renderingMode = .automatic,
    this.palette = const [],
    this.fallback,
  });

  /// The SF Symbol name.
  final String name;

  /// The optional SF Symbol weight.
  final PrismSymbolWeight? weight;

  /// The optional SF Symbol scale.
  final PrismSymbolScale? scale;

  /// The SF Symbol rendering mode.
  final PrismSymbolRenderingMode renderingMode;

  /// The SF Symbol palette colors in rendering order.
  final List<Color> palette;

  /// The icon the Flutter fallback menu draws; it draws none when null.
  final IconData? fallback;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('name', name))
      ..add(
        EnumProperty<PrismSymbolWeight>('weight', weight, defaultValue: null),
      )
      ..add(EnumProperty<PrismSymbolScale>('scale', scale, defaultValue: null))
      ..add(
        EnumProperty<PrismSymbolRenderingMode>('renderingMode', renderingMode),
      )
      ..add(IterableProperty<Color>('palette', palette))
      ..add(
        DiagnosticsProperty<IconData>('fallback', fallback, defaultValue: null),
      );
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuSfSymbol &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          weight == other.weight &&
          scale == other.scale &&
          renderingMode == other.renderingMode &&
          listEquals(palette, other.palette) &&
          fallback == other.fallback);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(
    runtimeType,
    name,
    weight,
    scale,
    renderingMode,
    Object.hashAll(palette),
    fallback,
  );
}

/// Encoded bitmap bytes with optional template tinting and pixel ratio.
///
/// {@category Menus}
@immutable
final class PrismMenuImage extends PrismMenuIcon {
  /// Creates a bitmap menu icon.
  const new(this.bytes, {this.templated = false, this.pixelRatio = 1.0})
    : assert(
        pixelRatio >= 1 && pixelRatio < double.infinity,
        'pixelRatio must be finite and at least 1',
      );

  /// The encoded image bytes.
  final Uint8List bytes;

  /// Whether the bitmap uses the menu tint.
  final bool templated;

  /// Bitmap pixels per logical point, finite and at least 1.
  ///
  /// A bitmap drawn for a 3x screen passes 3 so menus show it at its point
  /// size instead of three times larger.
  final double pixelRatio;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Uint8List>('bytes', bytes))
      ..add(FlagProperty('templated', value: templated, ifTrue: 'templated'))
      ..add(DoubleProperty('pixelRatio', pixelRatio, defaultValue: 1.0));
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuImage &&
          runtimeType == other.runtimeType &&
          listEquals(bytes, other.bytes) &&
          templated == other.templated &&
          pixelRatio == other.pixelRatio);

  /// The hash of this value and its fields.
  @override
  int get hashCode =>
      Object.hash(runtimeType, Object.hashAll(bytes), templated, pixelRatio);
}

/// A Flutter icon drawn by the fallback menu; native menus show no image.
///
/// To show an icon in both menus, use a [PrismMenuSfSymbol] with a
/// [PrismMenuSfSymbol.fallback].
///
/// {@category Menus}
@immutable
final class PrismMenuIconData extends PrismMenuIcon {
  /// Creates a menu icon from a Flutter icon glyph.
  const new(this.icon);

  /// The icon glyph.
  final IconData icon;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(IconDataProperty('icon', icon));
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuIconData &&
          runtimeType == other.runtimeType &&
          icon == other.icon);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, icon);
}

/// The native SF Symbol weight.
///
/// {@category Menus}
enum PrismSymbolWeight {
  /// Uses the ultralight weight.
  ultraLight,

  /// Uses the thin weight.
  thin,

  /// Uses the light weight.
  light,

  /// Uses the regular weight.
  regular,

  /// Uses the medium weight.
  medium,

  /// Uses the semibold weight.
  semibold,

  /// Uses the bold weight.
  bold,

  /// Uses the heavy weight.
  heavy,

  /// Uses the black weight.
  black,
}

/// The native SF Symbol scale.
///
/// {@category Menus}
enum PrismSymbolScale {
  /// The small setting.
  small,

  /// The medium setting.
  medium,

  /// The large setting.
  large,
}

/// The native SF Symbol rendering mode.
///
/// {@category Menus}
enum PrismSymbolRenderingMode {
  /// Uses the system rendering mode.
  automatic,

  /// Uses a single tint color.
  monochrome,

  /// Uses hierarchical tint levels.
  hierarchical,

  /// Uses the configured palette colors.
  palette,

  /// Uses the symbol’s built-in colors.
  multicolor,
}
