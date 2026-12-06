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

  Appearance _appearance = Appearance.system;
  String _accent = 'blue';
  PrismGlassVariant _material = PrismGlassVariant.regular;
  double? _glassTint;
  TabLabels _tabLabels = TabLabels.automatic;
  bool _reduceMotion = false;
  bool _reduceTransparency = false;
  bool _increaseContrast = false;
  bool _sidebar = false;
  bool _verticalBars = true;

  /// Light, dark, or following the device.
  Appearance get appearance => _appearance;
  set appearance(Appearance value) => _update(() => _appearance = value);

  /// The accent's name in [PrismColors.accents].
  String get accent => _accent;
  set accent(String value) => _update(() => _accent = value);

  /// The glass material used by controls and bars.
  PrismGlassVariant get material => _material;
  set material(PrismGlassVariant value) => _update(() => _material = value);

  /// A fixed glass tint amount from 0 to 1, or null to follow the device.
  double? get glassTint => _glassTint;
  set glassTint(double? value) => _update(() => _glassTint = value);

  /// How the tab bar shows its labels.
  TabLabels get tabLabels => _tabLabels;
  set tabLabels(TabLabels value) => _update(() => _tabLabels = value);

  /// Whether to preview the app with Reduce Motion on.
  bool get reduceMotion => _reduceMotion;
  set reduceMotion(bool value) => _update(() => _reduceMotion = value);

  /// Whether to preview the app with Reduce Transparency on.
  bool get reduceTransparency => _reduceTransparency;
  set reduceTransparency(bool value) =>
      _update(() => _reduceTransparency = value);

  /// Whether to preview the app with Increase Contrast on.
  bool get increaseContrast => _increaseContrast;
  set increaseContrast(bool value) => _update(() => _increaseContrast = value);

  /// Whether tabs move into a sidebar on wide windows.
  bool get sidebar => _sidebar;
  set sidebar(bool value) => _update(() => _sidebar = value);

  /// Whether bars may move into a vertical rail beside a sensor bar.
  bool get verticalBars => _verticalBars;
  set verticalBars(bool value) {
    _update(() => _verticalBars = value);
    unawaited(
      PrismSystemChrome.setVerticalBarBehavior(
        value
            ? PrismVerticalBarBehavior.automatic
            : PrismVerticalBarBehavior.disabled,
      ),
    );
  }

  /// The brightness to use when the device reports [platform].
  Brightness brightness(Brightness platform) => switch (_appearance) {
    Appearance.system => platform,
    Appearance.light => Brightness.light,
    Appearance.dark => Brightness.dark,
  };

  /// The selected accent for [brightness].
  Color tint(Brightness brightness) =>
      PrismColors(brightness).accents[_accent]!;

  /// The glass the theme hands to every control.
  PrismGlass get glass => switch (_material) {
    PrismGlassVariant.clear => PrismGlass.clear,
    PrismGlassVariant.identity => PrismGlass.identity,
    PrismGlassVariant.regular => PrismGlass.regular,
  };

  /// The tab label behavior for the theme, or null for the default.
  PrismTabLabelBehavior? get labelBehavior => switch (_tabLabels) {
    TabLabels.automatic => null,
    TabLabels.selected => PrismTabLabelBehavior.selected,
    TabLabels.hidden => PrismTabLabelBehavior.never,
  };

  /// Restores every preference to its default.
  void reset() => _update(() {
    _appearance = Appearance.system;
    _accent = 'blue';
    _material = PrismGlassVariant.regular;
    _glassTint = null;
    _tabLabels = TabLabels.automatic;
    _reduceMotion = false;
    _reduceTransparency = false;
    _increaseContrast = false;
    _sidebar = false;
  });

  void _update(VoidCallback change) {
    change();
    notifyListeners();
  }
}
