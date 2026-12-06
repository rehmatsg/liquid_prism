import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Haptics: a theme hook that receives every control's feedback.
class HapticsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<HapticsDemo> createState() => _HapticsDemoState();
}

class _HapticsDemoState extends State<HapticsDemo> {
  final _events = <PrismHapticEvent>[];
  var _on = false;
  var _level = .5;
  var _silent = false;

  late final _hook = PrismHaptics((context, event) {
    if (!mounted) return;
    setState(() {
      _events.insert(0, event);
      if (_events.length > 6) _events.removeLast();
    });
  });

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return PrismTheme(
      data: PrismThemeData(haptics: _hook),
      child: DemoPage(
        id: 'haptics',
        wallpaper: 4,
        preview: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismSwitch(
              key: const ValueKey('haptics-switch'),
              label: 'Toggle me',
              value: _on,
              style: PrismSwitchStyle(haptics: !_silent),
              onChanged: (value) => setState(() => _on = value),
            ),
            const SizedBox(height: Space.l),
            PrismSlider(
              label: 'Slide to an end',
              value: _level,
              style: PrismSliderStyle(haptics: !_silent),
              onChanged: (value) => setState(() => _level = value),
            ),
            const SizedBox(height: Space.s),
            const WallpaperCaption('Toggle, or slide to either end.'),
          ],
        ),
        sections: [
          PrismFormSection(
            header: const Text('Events'),
            footer: const Text(
              'With a hook in the theme, the app decides how each moment '
              'feels, or whether it is felt at all.',
            ),
            children: [
              if (_events.isEmpty)
                const PrismFormRow(child: Text('Nothing yet')),
              for (final (index, event) in _events.indexed)
                PrismFormRow(
                  key: ValueKey('haptic-${_events.length - index}'),
                  label: Text(event.kind.name),
                  child: Text(event.component.name),
                ),
            ],
          ),
          PrismFormSection(
            header: const Text('Options'),
            children: [
              SwitchRow(
                label: 'Silence These Controls',
                value: _silent,
                onChanged: (value) => setState(() => _silent = value),
              ),
              PrismFormRow(
                label: Text(
                  'Clear Events',
                  style: TextStyle(color: PrismTheme.tintOf(context)),
                ),
                onTap: () => setState(_events.clear),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page * 2),
            child: Text(
              'On a device without a hook, these play the system’s own '
              'selection and impact feedback.',
              style: AppText.footnote.copyWith(color: colors.secondaryLabel),
            ),
          ),
        ],
      ),
    );
  }
}
