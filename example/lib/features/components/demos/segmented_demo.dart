import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Segmented controls: plain and glass, sizing, refraction and disabled.
class SegmentedDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SegmentedDemo> createState() => _SegmentedDemoState();
}

class _SegmentedDemoState extends State<SegmentedDemo> {
  var _time = 0;
  var _glass = true;
  var _refract = true;
  var _plain = 'week';
  var _fit = 0;

  static const List<IconData> _icons = [
    CupertinoIcons.sun_max,
    CupertinoIcons.sunset,
    CupertinoIcons.moon_stars,
  ];

  static const _captions = [
    'Start with a little light.',
    'Take the scenic route.',
    'Find your quiet moment.',
  ];

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'segmented',
    wallpaper: 6,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismSegmentedControl<int>(
          key: const ValueKey('segmented-preview'),
          label: 'Time of day',
          selectedValue: _time,
          onValueChanged: (value) => setState(() => _time = value),
          style: PrismSegmentedStyle(
            variant: _glass
                ? PrismSegmentedVariant.glass
                : PrismSegmentedVariant.plain,
            refractContent: _refract,
          ),
          children: const {0: Text('Day'), 1: Text('Dusk'), 2: Text('Night')},
        ),
        const SizedBox(height: Space.xl),
        Icon(_icons[_time], size: 40, color: onWallpaper),
        const SizedBox(height: Space.s),
        WallpaperCaption(_captions[_time]),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        children: [
          VariantBlock(
            label: 'Plain',
            child: PrismSegmentedControl<String>(
              label: 'Range',
              selectedValue: _plain,
              onValueChanged: (value) => setState(() => _plain = value),
              children: const {
                'day': Text('Day'),
                'week': Text('Week'),
                'month': Text('Month'),
              },
            ),
          ),
          VariantBlock(
            label: 'Fitted to labels',
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: PrismSegmentedControl<int>(
                label: 'Messages',
                selectedValue: _fit,
                onValueChanged: (value) => setState(() => _fit = value),
                style: const PrismSegmentedStyle(
                  sizing: PrismSegmentedSizing.fitLabels,
                ),
                children: const {0: Text('All'), 1: Text('Unread messages')},
              ),
            ),
          ),
          const VariantBlock(
            label: 'Disabled',
            child: PrismSegmentedControl<int>(
              label: 'Unavailable',
              selectedValue: 1,
              onValueChanged: null,
              children: {0: Text('List'), 1: Text('Grid'), 2: Text('Map')},
            ),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Hold the selection and slide: it lifts into the same lens as '
          'the tab bar, and labels under its rim bend.',
        ),
        children: [
          SwitchRow(
            label: 'Glass Track',
            value: _glass,
            onChanged: (value) => setState(() => _glass = value),
          ),
          SwitchRow(
            label: 'Bend Labels',
            value: _refract,
            onChanged: (value) => setState(() => _refract = value),
          ),
        ],
      ),
    ],
  );
}
