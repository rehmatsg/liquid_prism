import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Lenses: the lifted handle shared by switches, sliders, segments and tabs.
class LensesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<LensesDemo> createState() => _LensesDemoState();
}

class _LensesDemoState extends State<LensesDemo> {
  var _dispersion = 1.0;
  var _shadow = true;
  var _minify = true;
  var _rim = 1.0;
  var _level = .5;
  var _on = true;
  var _segment = 1;

  @override
  Widget build(BuildContext context) {
    final lens = PrismLensStyle(
      dispersion: _dispersion,
      shadow: _shadow,
      minifyUnderlay: _minify,
    );
    return PrismTheme(
      data: PrismThemeData(lens: lens),
      child: DemoPage(
        id: 'lenses',
        wallpaper: 7,
        preview: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismSlider(
              key: const ValueKey('lenses-slider'),
              label: 'Level',
              value: _level,
              onChanged: (value) => setState(() => _level = value),
            ),
            const SizedBox(height: Space.l),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Space.l,
              runSpacing: Space.l,
              children: [
                PrismSwitch(
                  label: 'Lens switch',
                  value: _on,
                  onChanged: (value) => setState(() => _on = value),
                ),
                PrismSegmentedControl<int>(
                  label: 'Lens segments',
                  selectedValue: _segment,
                  onValueChanged: (value) => setState(() => _segment = value),
                  style: PrismSegmentedStyle(
                    variant: PrismSegmentedVariant.glass,
                    sizing: PrismSegmentedSizing.fitLabels,
                    lens: PrismLensStyle(rimRefraction: _rim * 7),
                  ),
                  children: const {0: Text('One'), 1: Text('Two')},
                ),
              ],
            ),
            const SizedBox(height: Space.l),
            const WallpaperCaption('Hold any control to lift its lens.'),
          ],
        ),
        sections: [
          PrismFormSection(
            header: const Text('Shared lens'),
            footer: const Text(
              'A PrismLensStyle in the theme reaches every lifted lens. '
              'Component styles and local styles merge over it field by '
              'field. Open the Studio tab to shape a lens by hand.',
            ),
            children: [
              SliderRow(
                key: const ValueKey('lenses-dispersion'),
                label: 'Dispersion',
                value: _dispersion,
                max: 3,
                format: (value) => value.toStringAsFixed(2),
                onChanged: (value) => setState(() => _dispersion = value),
              ),
              SwitchRow(
                label: 'Lens Shadow',
                value: _shadow,
                onChanged: (value) => setState(() => _shadow = value),
              ),
              SwitchRow(
                label: 'Minify Underlay',
                value: _minify,
                onChanged: (value) => setState(() => _minify = value),
              ),
              SliderRow(
                label: 'Segment Rim Refraction',
                value: _rim,
                max: 2,
                format: (value) => '${value.toStringAsFixed(2)}×',
                onChanged: (value) => setState(() => _rim = value),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
