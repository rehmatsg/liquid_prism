import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Switches: states, scale and haptics.
class SwitchesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SwitchesDemo> createState() => _SwitchesDemoState();
}

class _SwitchesDemoState extends State<SwitchesDemo> {
  var _on = true;
  var _scale = 1.6;
  var _haptics = true;
  var _wifi = true;

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'switches',
    wallpaper: 4,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismSwitch(
          key: const ValueKey('switches-preview'),
          label: 'Glow',
          value: _on,
          style: PrismSwitchStyle(scale: _scale, haptics: _haptics),
          onChanged: (value) => setState(() => _on = value),
        ),
        const SizedBox(height: Space.l),
        Icon(
          _on ? CupertinoIcons.sun_max_fill : CupertinoIcons.moon_fill,
          size: 34,
          color: onWallpaper,
        ),
        const SizedBox(height: Space.s),
        WallpaperCaption(_on ? 'A brighter outlook.' : 'A moment of quiet.'),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('States'),
        children: [
          SwitchRow(
            label: 'Wi-Fi',
            value: _wifi,
            onChanged: (value) => setState(() => _wifi = value),
          ),
          const SwitchRow(label: 'Disabled on', value: true, onChanged: null),
          const SwitchRow(label: 'Disabled off', value: false, onChanged: null),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Hold the thumb and drag: it lifts into a lens, and a light tap '
          'marks each change. Quick taps keep a short lift.',
        ),
        children: [
          SliderRow(
            label: 'Scale',
            value: _scale,
            min: .8,
            max: 2.4,
            format: (value) => '${value.toStringAsFixed(1)}×',
            onChanged: (value) => setState(() => _scale = value),
          ),
          SwitchRow(
            label: 'Haptics',
            value: _haptics,
            onChanged: (value) => setState(() => _haptics = value),
          ),
        ],
      ),
    ],
  );
}
