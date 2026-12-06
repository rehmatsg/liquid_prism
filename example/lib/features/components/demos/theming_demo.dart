import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// Theming: a nested theme that changes tint, frost, bend, typography and
/// the rendering mode for one subtree.
class ThemingDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ThemingDemo> createState() => _ThemingDemoState();
}

class _ThemingDemoState extends State<ThemingDemo> {
  String _accent = 'purple';
  bool _optics = false;
  double _blur = 4;
  double _refraction = 30;
  bool _rounded = false;
  bool _frosted = false;
  bool _on = true;
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final theme = PrismThemeData(
      tint: colors.accents[_accent],
      blur: _optics ? _blur : null,
      refraction: _optics ? _refraction : null,
      textStyle: _rounded
          ? const TextStyle(fontFamily: '.SF Pro Rounded')
          : null,
      renderMode: _frosted ? PrismRenderMode.frosted : null,
    );
    return DemoPage(
      id: 'theming',
      wallpaper: 3,
      preview: PrismTheme(
        data: theme,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.m,
              runSpacing: Space.m,
              children: [
                PrismButton(
                  key: const ValueKey('theming-preview'),
                  label: 'Prominent',
                  variant: PrismButtonVariant.prominent,
                  onPressed: () {},
                ),
                PrismButton(label: 'Glass', onPressed: () {}),
                PrismSwitch(
                  label: 'Themed switch',
                  value: _on,
                  onChanged: (value) => setState(() => _on = value),
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            PrismSegmentedControl<int>(
              label: 'Themed segments',
              selectedValue: _segment,
              onValueChanged: (value) => setState(() => _segment = value),
              style: const PrismSegmentedStyle(
                variant: PrismSegmentedVariant.glass,
              ),
              children: const {
                0: Text('Shared'),
                1: Text('Local'),
                2: Text('Native'),
              },
            ),
          ],
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('Nested theme'),
          footer: const Text(
            'A PrismTheme merges over the app’s theme for its subtree. A '
            'local style beats the theme, and the theme beats the native '
            'defaults.',
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.m,
                Space.page,
                Space.m,
              ),
              child: Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final name in const [
                    'blue',
                    'purple',
                    'orange',
                    'green',
                  ])
                    PrismButton(
                      label: '${name[0].toUpperCase()}${name.substring(1)}',
                      size: PrismControlSize.small,
                      selected: _accent == name,
                      onPressed: () => setState(() => _accent = name),
                    ),
                ],
              ),
            ),
            SwitchRow(
              label: 'Rounded Type',
              value: _rounded,
              onChanged: (value) => setState(() => _rounded = value),
            ),
            SwitchRow(
              label: 'Custom Frost and Bend',
              value: _optics,
              onChanged: (value) => setState(() => _optics = value),
            ),
            if (_optics) ...[
              SliderRow(
                label: 'Frost',
                value: _blur,
                max: 12,
                format: (value) => value.toStringAsFixed(1),
                onChanged: (value) => setState(() => _blur = value),
              ),
              SliderRow(
                label: 'Bend',
                value: _refraction,
                max: 64,
                format: (value) => '${value.round()} pt',
                onChanged: (value) => setState(() => _refraction = value),
              ),
            ],
          ],
        ),
        PrismFormSection(
          header: const Text('Rendering'),
          footer: const Text(
            'Frosted glass skips the optical shader: a tinted blur with no '
            'refraction or rim light, for devices where that pass is too '
            'costly. Reduce Transparency removes the blur as well.',
          ),
          children: [
            SwitchRow(
              label: 'Frosted Glass',
              value: _frosted,
              onChanged: (value) => setState(() => _frosted = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Palette'),
          footer: const Text('PrismColors adapts to light and dark.'),
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final entry in colors.accents.entries)
                    Semantics(
                      label: entry.key,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: entry.value,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
