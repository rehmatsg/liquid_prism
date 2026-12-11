import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Color wells: the native iOS color picker behind a swatch.
class ColorWellsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ColorWellsDemo> createState() => _ColorWellsDemoState();
}

class _ColorWellsDemoState extends State<ColorWellsDemo> {
  Color? _accent;
  Color _highlight = const Color(0x80FFCC00);
  bool _enabled = true;
  String _status = 'Tap the well to pick a color.';

  void _cycle() {
    final accents = PrismColors.of(context).accents.values.toList();
    final current = _accent ?? accents.first;
    setState(() {
      _accent = accents[(accents.indexOf(current) + 1) % accents.length];
      _status = 'No native picker here, so the fallback cycled the color.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent ?? PrismColors.of(context).blue;
    return DemoPage(
      id: 'color-wells',
      wallpaper: 2,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.paintbrush_fill, size: 52, color: accent),
          const SizedBox(height: Space.m),
          PrismColorWell(
            key: const ValueKey('color-wells-preview'),
            color: accent,
            title: 'Accent',
            supportsAlpha: false,
            onChanged: _enabled
                ? (color) => setState(() => _accent = color)
                : null,
            onChangeEnd: (color) {
              final value = PrismLocalizations.of(context)
                  .colorWellValue(color);
              setState(() => _status = 'Picked $value.');
            },
            onFallback: _cycle,
            style: const PrismColorWellStyle(size: 44),
          ),
          const SizedBox(height: Space.s),
          WallpaperCaption(_status),
        ],
      ),
      sections: [
        PrismFormSection(
          header: const Text('Wells'),
          footer: const Text(
            'On iOS the well opens UIColorPickerViewController and reports '
            'each change while you drag. Elsewhere it runs its fallback.',
          ),
          children: [
            VariantRow(
              label: 'Highlight with Opacity',
              child: PrismColorWell(
                color: _highlight,
                title: 'Highlight',
                onChanged: _enabled
                    ? (color) => setState(() => _highlight = color)
                    : null,
                onFallback: () => setState(
                  () => _highlight = _highlight.withValues(
                    alpha: _highlight.a > .5 ? .5 : 1,
                  ),
                ),
              ),
            ),
            SwitchRow(
              label: 'Enabled',
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
          ],
        ),
      ],
    );
  }
}
