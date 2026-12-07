import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/features/settings/accent_picker.dart';
import 'package:liquid_prism_example/features/settings/credits_page.dart';
import 'package:liquid_prism_example/features/settings/liquid_glass_page.dart';
import 'package:liquid_prism_example/shared/confirm_dialog.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// The Settings tab.
TabPage settingsTab(BuildContext context, ScrollController controller) =>
    TabPage(
      title: const Text('Settings'),
      body: SettingsPage(controller: controller),
    );

/// App-wide preferences, built from the package's form components. Every
/// change applies at once.
class SettingsPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key, this.controller});

  /// The tab's scroll controller.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final colors = PrismColors.of(context);
    final rail = PrismSystemChrome.of(context)?.verticalBarEdge != null;
    return PageScrollView(
      controller: controller,
      slivers: [
        SliverList.list(
          children: [
            PrismFormSection(
              header: const Text('Appearance'),
              children: [
                ChoiceRow<Appearance>(
                  label: 'Theme',
                  value: settings.appearance,
                  options: const {
                    Appearance.system: 'System',
                    Appearance.light: 'Light',
                    Appearance.dark: 'Dark',
                  },
                  onChanged: (value) => settings.appearance = value,
                ),
                AccentPicker(
                  selected: settings.accent,
                  onSelected: (accent) => settings.accent = accent,
                ),
              ],
            ),
            PrismFormSection(
              header: const Text('Glass'),
              footer: const Text(
                'Glass follows the device’s Liquid Glass setting unless you '
                'choose an amount here. Lower amounts show more of what is '
                'behind; higher amounts frost and whiten it.',
              ),
              children: [
                ChoiceRow<PrismGlassVariant>(
                  label: 'Material',
                  value: settings.material,
                  options: const {
                    PrismGlassVariant.regular: 'Regular',
                    PrismGlassVariant.clear: 'Clear',
                  },
                  onChanged: (value) => settings.material = value,
                ),
                SwitchRow(
                  label: 'Match Device',
                  value: settings.glassTint == null,
                  onChanged: (value) => settings.glassTint = value ? null : .5,
                ),
                if (settings.glassTint case final tint?)
                  SliderRow(
                    label: 'Tint Amount',
                    value: tint,
                    format: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => settings.glassTint = value,
                  ),
                const _DeviceGlassRow(),
                LinkRow(
                  label: 'Liquid Glass',
                  subtitle: 'The iOS setting, from clear to tinted',
                  onTap: () => Navigator.of(context).push<void>(
                    CupertinoPageRoute(builder: (_) => const LiquidGlassPage()),
                  ),
                ),
              ],
            ),
            PrismFormSection(
              header: const Text('Navigation'),
              children: [
                ChoiceRow<TabLabels>(
                  label: 'Tab Labels',
                  value: settings.tabLabels,
                  options: const {
                    TabLabels.automatic: 'Always',
                    TabLabels.selected: 'Selected',
                    TabLabels.hidden: 'Hidden',
                  },
                  onChanged: (value) => settings.tabLabels = value,
                ),
                SwitchRow(
                  leading: SymbolTile(
                    CupertinoIcons.sidebar_left,
                    color: colors.purple,
                  ),
                  label: 'Sidebar on Wide Windows',
                  value: settings.sidebar,
                  onChanged: (value) => settings.sidebar = value,
                ),
                if (rail)
                  SwitchRow(
                    leading: SymbolTile(
                      CupertinoIcons.sidebar_right,
                      color: colors.green,
                    ),
                    label: 'Bars Beside the Sensor',
                    value: settings.verticalBars,
                    onChanged: (value) => settings.verticalBars = value,
                  ),
              ],
            ),
            PrismFormSection(
              header: const Text('Motion'),
              footer: const Text(
                'Previews the app with Reduce Motion: springs settle '
                'without travel or bounce, and glass fades instead of '
                'materializing.',
              ),
              children: [
                SwitchRow(
                  leading: SymbolTile(CupertinoIcons.wind, color: colors.teal),
                  label: 'Reduce Motion',
                  value: settings.reduceMotion,
                  onChanged: (value) => settings.reduceMotion = value,
                ),
              ],
            ),
            PrismFormSection(
              header: const Text('Display'),
              footer: const Text(
                'Previews the app with Reduce Transparency, where glass turns '
                'into opaque fills and bars get an opaque background, and '
                'with Increase Contrast, where glass is more opaque and blue '
                'and green darken in light appearance and lighten in dark.',
              ),
              children: [
                SwitchRow(
                  leading: SymbolTile(
                    CupertinoIcons.square_fill_on_square_fill,
                    color: colors.indigo,
                  ),
                  label: 'Reduce Transparency',
                  value: settings.reduceTransparency,
                  onChanged: (value) => settings.reduceTransparency = value,
                ),
                SwitchRow(
                  leading: SymbolTile(
                    CupertinoIcons.circle_lefthalf_fill,
                    color: colors.cyan,
                  ),
                  label: 'Increase Contrast',
                  value: settings.increaseContrast,
                  onChanged: (value) => settings.increaseContrast = value,
                ),
              ],
            ),
            PrismFormSection(
              header: const Text('About'),
              children: [
                LinkRow(
                  leading: SymbolTile(
                    CupertinoIcons.photo_on_rectangle,
                    color: colors.orange,
                  ),
                  label: 'Image Credits',
                  onTap: () => Navigator.of(context).push<void>(
                    CupertinoPageRoute(builder: (_) => const CreditsPage()),
                  ),
                ),
                PrismFormRow(
                  key: const ValueKey('settings-reset'),
                  label: Text(
                    'Reset All Settings',
                    style: TextStyle(color: colors.red),
                  ),
                  onTap: () async {
                    final reset = await showConfirmDialog(
                      context,
                      title: 'Reset All Settings?',
                      message:
                          'Appearance, accent, glass and motion return to '
                          'their defaults.',
                      confirmLabel: 'Reset',
                      destructive: true,
                    );
                    if (reset) settings.reset();
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _DeviceGlassRow extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      PrismSystemChrome.deviceGlassTintAmount,
      PrismSystemChrome.reduceTransparency,
    ]),
    builder: (context, _) {
      final tint = PrismSystemChrome.deviceGlassTintAmount.value;
      final reduced = PrismSystemChrome.reduceTransparency.value;
      return PrismFormRow(
        key: const ValueKey('settings-device-glass'),
        label: const Text('Device Setting'),
        child: Text(
          reduced
              ? 'Reduce Transparency'
              : tint == null
              ? 'Not reported'
              : '${(tint * 100).round()}%',
        ),
      );
    },
  );
}
