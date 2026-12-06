import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Sliders: continuous, stepped, ranged and disabled, with geometry options.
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
  var _balance = 0.0;
  var _limited = 60.0;
  var _speed = 1.0;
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
        PrismSlider(
          key: const ValueKey('sliders-preview'),
          label: 'Brightness',
          value: _level,
          minimumValueLabel: const Icon(
            CupertinoIcons.sun_min,
            size: 20,
            color: onWallpaper,
          ),
          maximumValueLabel: const Icon(
            CupertinoIcons.sun_max,
            size: 24,
            color: onWallpaper,
          ),
          semanticFormatterCallback: (value) =>
              '${(value * 100).round()} percent',
          style: PrismSliderStyle(trackHeight: _track, heldScale: _held),
          onChanged: (value) => setState(() => _level = value),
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
        header: const Text('Track Configuration'),
        footer: const Text(
          'Balance fills from its centre. Limited only reaches 20 to 80; the '
          'dimmed ends stay visible. Speed snaps to its ticks.',
        ),
        children: [
          SliderRow(
            label: 'Balance',
            value: _balance,
            min: -1,
            max: 1,
            neutralValue: 0,
            ticks: const [PrismSliderTick(0)],
            minimumValueLabel: const Text('L'),
            maximumValueLabel: const Text('R'),
            format: (value) => switch ((value * 100).round()) {
              0 => 'Centre',
              final percent when percent < 0 => 'L ${-percent}',
              final percent => 'R $percent',
            },
            onChanged: (value) => setState(() => _balance = value),
          ),
          SliderRow(
            label: 'Limited',
            value: _limited,
            max: 100,
            enabledMin: 20,
            enabledMax: 80,
            format: (value) => value.round().toString(),
            onChanged: (value) => setState(() => _limited = value),
          ),
          SliderRow(
            label: 'Speed',
            value: _speed,
            min: .5,
            max: 2,
            ticks: const [
              PrismSliderTick(.5),
              PrismSliderTick(1),
              PrismSliderTick(1.25),
              PrismSliderTick(1.5),
              PrismSliderTick(2),
            ],
            snapsToTicks: true,
            format: (value) => '$value×',
            onChanged: (value) => setState(() => _speed = value),
          ),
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
