import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Transitions: materialize, matched geometry, identity and driven presence.
class TransitionsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TransitionsDemo> createState() => _TransitionsDemoState();
}

class _TransitionsDemoState extends State<TransitionsDemo> {
  var _editing = false;
  PrismTransition _transition = PrismTransition.matchedGeometry;
  var _presence = 1.0;
  var _shown = true;

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'transitions',
    wallpaper: 1,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismGroup(
          spacing: 20,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismButton.icon(
                key: const ValueKey('transitions-toggle'),
                label: _editing ? 'Stop drawing' : 'Draw',
                selected: _editing,
                icon: const Icon(CupertinoIcons.pencil),
                onPressed: () => setState(() => _editing = !_editing),
              ),
              const SizedBox(width: Space.m),
              PrismVisibility(
                visible: _editing,
                transition: _transition,
                child: PrismButton.icon(
                  label: 'Erase',
                  icon: const Icon(CupertinoIcons.bandage),
                  onPressed: () {},
                ),
              ),
              const SizedBox(width: Space.m),
              PrismVisibility(
                visible: _editing,
                transition: _transition,
                child: PrismButton.icon(
                  label: 'Colour',
                  icon: const Icon(CupertinoIcons.paintbrush),
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        const WallpaperCaption('Tap the pencil.'),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Transition'),
        footer: const Text(
          'Matched geometry grows new glass out of its nearest neighbour in '
          'the group. Materialize fades it in where it sits. Identity '
          'switches at once, as Reduce Motion does.',
        ),
        children: [
          ChoiceRow<PrismTransition>(
            label: 'Style',
            value: _transition,
            options: const {
              PrismTransition.matchedGeometry: 'Matched',
              PrismTransition.materialize: 'Materialize',
              PrismTransition.identity: 'Identity',
            },
            onChanged: (value) => setState(() => _transition = value),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Driven presence'),
        footer: const Text(
          'Drive presence from a scroll or a drag. The lens, frost and '
          'shadow grow with it; the glass never fades through an Opacity.',
        ),
        children: [
          VariantBlock(
            label: 'Presence',
            child: Center(
              child: PrismVisibility.driven(
                progress: AlwaysStoppedAnimation(_presence),
                child: PrismButton(
                  label: 'Halfway there',
                  icon: const Icon(CupertinoIcons.circle_lefthalf_fill),
                  onPressed: () {},
                ),
              ),
            ),
          ),
          SliderRow(
            label: 'Progress',
            value: _presence,
            format: (value) => '${(value * 100).round()}%',
            onChanged: (value) => setState(() => _presence = value),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Materialize'),
        children: [
          VariantRow(
            label: 'Show',
            child: PrismSwitch(
              label: 'Show',
              value: _shown,
              onChanged: (value) => setState(() => _shown = value),
            ),
          ),
          VariantBlock(
            label: 'Result',
            child: SizedBox(
              height: 48,
              child: Center(
                child: PrismVisibility(
                  visible: _shown,
                  child: PrismButton(
                    label: 'Done',
                    variant: PrismButtonVariant.prominent,
                    onPressed: () {},
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
