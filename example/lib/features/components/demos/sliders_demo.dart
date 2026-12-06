import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Sliders: continuous, stepped and disabled, with geometry options.
class SlidersDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SlidersDemo> createState() => _SlidersDemoState();
}

class _SlidersDemoState extends State<SlidersDemo> {
  var _level = .62;
  var _stepped = 40.0;
  var _ticked = 3.0;
  var _track = 6.0;
  var _held = 1.55;

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'sliders',
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WallpaperCaption('${(_level * 100).round()}%'),
        const SizedBox(height: Space.m),
        Row(
          children: [
            const Icon(CupertinoIcons.sun_min, size: 20, color: onWallpaper),
            const SizedBox(width: Space.s),
            Expanded(
              child: PrismSlider(
                key: const ValueKey('sliders-preview'),
                label: 'Brightness',
                value: _level,
                semanticFormatterCallback: (value) =>
                    '${(value * 100).round()} percent',
                style: PrismSliderStyle(trackHeight: _track, heldScale: _held),
                onChanged: (value) => setState(() => _level = value),
              ),
            ),
            const SizedBox(width: Space.s),
            const Icon(CupertinoIcons.sun_max, size: 24, color: onWallpaper),
          ],
        ),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        children: [
          SliderRow(
            label: 'Stepped',
            value: _stepped,
            max: 100,
            divisions: 10,
            format: (value) => value.round().toString(),
            onChanged: (value) => setState(() => _stepped = value),
          ),
          SliderRow(
            label: 'Stepped with Ticks',
            value: _ticked,
            max: 5,
            divisions: 5,
            format: (value) => value.round().toString(),
            style: const PrismSliderStyle(showTicks: true),
            onChanged: (value) => setState(() => _ticked = value),
          ),
          const SliderRow(label: 'Disabled', value: .35, onChanged: null),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'The knob follows your finger and lifts while held; the track '
          'seen through it keeps its thickness. Reaching either end plays '
          'a light tap.',
        ),
        children: [
          SliderRow(
            label: 'Track Height',
            value: _track,
            min: 2,
            max: 14,
            format: (value) => '${value.round()} pt',
            onChanged: (value) => setState(() => _track = value),
          ),
          SliderRow(
            label: 'Held Scale',
            value: _held,
            min: 1,
            max: 2.2,
            format: (value) => '${value.toStringAsFixed(2)}×',
            onChanged: (value) => setState(() => _held = value),
          ),
        ],
      ),
    ],
  );
}
