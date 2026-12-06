import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

/// Which brightness the app uses.
enum Appearance {
  /// Follows the device.
  system,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// How tab bar labels are shown.
enum TabLabels {
  /// The package default.
  automatic,

  /// Only under the selected tab.
  selected,

  /// Hidden; icons only.
  hidden,
}

/// Every app preference, each at its default unless given.
@immutable
class Preferences {
  /// Creates preferences.
  const new({
    this.appearance = Appearance.system,
    this.accent = 'blue',
    this.material = PrismGlassVariant.regular,
    this.glassTint,
    this.tabLabels = TabLabels.automatic,
    this.reduceMotion = false,
    this.reduceTransparency = false,
    this.increaseContrast = false,
    this.sidebar = false,
    this.verticalBars = true,
  });

  /// Light, dark, or following the device.
  final Appearance appearance;

  /// The accent's name in [PrismColors.accents].
  final String accent;

  /// The glass material used by controls and bars.
  final PrismGlassVariant material;

  /// A fixed glass tint amount from 0 to 1, or null to follow the device.
  final double? glassTint;

  /// How the tab bar shows its labels.
  final TabLabels tabLabels;

  /// Whether to preview the app with Reduce Motion on.
  final bool reduceMotion;

  /// Whether to preview the app with Reduce Transparency on.
  final bool reduceTransparency;

  /// Whether to preview the app with Increase Contrast on.
  final bool increaseContrast;

  /// Whether tabs move into a sidebar on wide windows.
  final bool sidebar;

  /// Whether bars may move into a vertical rail beside a sensor bar.
  final bool verticalBars;

  /// A copy with the given preferences changed.
  Preferences copyWith({
    Appearance? appearance,
    String? accent,
    PrismGlassVariant? material,
    ValueGetter<double?>? glassTint,
    TabLabels? tabLabels,
    bool? reduceMotion,
    bool? reduceTransparency,
    bool? increaseContrast,
    bool? sidebar,
    bool? verticalBars,
  }) => Preferences(
    appearance: appearance ?? this.appearance,
    accent: accent ?? this.accent,
    material: material ?? this.material,
    glassTint: glassTint == null ? this.glassTint : glassTint(),
    tabLabels: tabLabels ?? this.tabLabels,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    increaseContrast: increaseContrast ?? this.increaseContrast,
    sidebar: sidebar ?? this.sidebar,
    verticalBars: verticalBars ?? this.verticalBars,
  );

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.appearance == appearance &&
      other.accent == accent &&
      other.material == material &&
      other.glassTint == glassTint &&
      other.tabLabels == tabLabels &&
      other.reduceMotion == reduceMotion &&
      other.reduceTransparency == reduceTransparency &&
      other.increaseContrast == increaseContrast &&
      other.sidebar == sidebar &&
      other.verticalBars == verticalBars;

  @override
  int get hashCode => Object.hash(
    appearance,
    accent,
    material,
    glassTint,
    tabLabels,
    reduceMotion,
    reduceTransparency,
    increaseContrast,
    sidebar,
    verticalBars,
  );
}

/// App-wide preferences, applied as soon as they change.
class AppSettings extends ChangeNotifier {
  /// The accent names offered in Settings, in display order.
  static const accents = [
    'blue',
    'indigo',
    'purple',
    'pink',
    'orange',
    'green',
    'teal',
  ];

  Preferences _preferences = const Preferences();

  /// Every preference as it stands.
  Preferences get preferences => _preferences;

  /// Light, dark, or following the device.
  Appearance get appearance => _preferences.appearance;
  set appearance(Appearance value) =>
      _apply(_preferences.copyWith(appearance: value));

  /// The accent's name in [PrismColors.accents].
  String get accent => _preferences.accent;
  set accent(String value) => _apply(_preferences.copyWith(accent: value));

  /// The glass material used by controls and bars.
  PrismGlassVariant get material => _preferences.material;
  set material(PrismGlassVariant value) =>
      _apply(_preferences.copyWith(material: value));

  /// A fixed glass tint amount from 0 to 1, or null to follow the device.
  double? get glassTint => _preferences.glassTint;
  set glassTint(double? value) =>
      _apply(_preferences.copyWith(glassTint: () => value));

  /// How the tab bar shows its labels.
  TabLabels get tabLabels => _preferences.tabLabels;
  set tabLabels(TabLabels value) =>
      _apply(_preferences.copyWith(tabLabels: value));

  /// Whether to preview the app with Reduce Motion on.
  bool get reduceMotion => _preferences.reduceMotion;
  set reduceMotion(bool value) =>
      _apply(_preferences.copyWith(reduceMotion: value));

  /// Whether to preview the app with Reduce Transparency on.
  bool get reduceTransparency => _preferences.reduceTransparency;
  set reduceTransparency(bool value) =>
      _apply(_preferences.copyWith(reduceTransparency: value));

  /// Whether to preview the app with Increase Contrast on.
  bool get increaseContrast => _preferences.increaseContrast;
  set increaseContrast(bool value) =>
      _apply(_preferences.copyWith(increaseContrast: value));

  /// Whether tabs move into a sidebar on wide windows.
  bool get sidebar => _preferences.sidebar;
  set sidebar(bool value) => _apply(_preferences.copyWith(sidebar: value));

  /// Whether bars may move into a vertical rail beside a sensor bar.
  bool get verticalBars => _preferences.verticalBars;
  set verticalBars(bool value) =>
      _apply(_preferences.copyWith(verticalBars: value));

  /// The brightness to use when the device reports [platform].
  Brightness brightness(Brightness platform) => switch (appearance) {
    Appearance.system => platform,
    Appearance.light => Brightness.light,
    Appearance.dark => Brightness.dark,
  };

  /// The selected accent for [brightness].
  Color tint(Brightness brightness) => PrismColors(brightness).accents[accent]!;

  /// The glass the theme hands to every control.
  PrismGlass get glass => switch (material) {
    PrismGlassVariant.clear => PrismGlass.clear,
    PrismGlassVariant.identity => PrismGlass.identity,
    PrismGlassVariant.regular => PrismGlass.regular,
  };

  /// The tab label behavior for the theme, or null for the default.
  PrismTabLabelBehavior? get labelBehavior => switch (tabLabels) {
    TabLabels.automatic => null,
    TabLabels.selected => PrismTabLabelBehavior.selected,
    TabLabels.hidden => PrismTabLabelBehavior.never,
  };

  /// Restores every preference to its default.
  void reset() => _apply(const Preferences());

  void _apply(Preferences next) {
    final previous = _preferences;
    if (next == previous) return;
    _preferences = next;
    notifyListeners();
    if (next.verticalBars != previous.verticalBars) {
      unawaited(
        PrismSystemChrome.setVerticalBarBehavior(
          next.verticalBars
              ? PrismVerticalBarBehavior.automatic
              : PrismVerticalBarBehavior.disabled,
        ),
      );
    }
  }
}
