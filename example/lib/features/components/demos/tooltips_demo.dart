import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Tooltips: on hold or hover, rich content, placement and code control.
class TooltipsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TooltipsDemo> createState() => _TooltipsDemoState();
}

class _TooltipsDemoState extends State<TooltipsDemo> {
  final _manual = GlobalKey<PrismTooltipState>();
  bool _below = false;
  bool _arrow = true;

  static const List<(IconData, String, String)> _actions = [
    (CupertinoIcons.arrow_clockwise, 'Refresh', 'Check for anything new'),
    (CupertinoIcons.bookmark, 'Save', 'Keep this for later'),
    (CupertinoIcons.share, 'Share', 'Send it to someone'),
  ];

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'tooltips',
    wallpaper: 1,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Space.xxl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (index, (icon, label, message)) in _actions.indexed) ...[
              if (index > 0) const SizedBox(width: Space.l),
              PrismTooltip(
                key: ValueKey('tooltip-$label'),
                message: message,
                style: PrismTooltipStyle(
                  preferBelow: _below,
                  showsArrow: _arrow,
                ),
                child: PrismButton.icon(
                  label: label,
                  icon: Icon(icon),
                  onPressed: () {},
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: Space.l),
        const WallpaperCaption('Hold a button to see what it does.'),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        children: [
          const VariantBlock(
            label: 'Rich content',
            child: Center(
              child: PrismTooltip.rich(
                message: 'Tooltips can hold richer content',
                style: PrismTooltipStyle(preferBelow: true),
                richMessage: Text(
                  'Tooltips can sit below\nand hold richer content.',
                ),
                child: Text('Hold this sentence.'),
              ),
            ),
          ),
          VariantRow(
            label: 'From code',
            child: PrismTooltip(
              key: _manual,
              message: 'Shown by a GlobalKey',
              child: PrismButton(
                label: 'Show tooltip',
                onPressed: () => _manual.currentState?.show(),
              ),
            ),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Tooltips listen without joining the gesture arena, so the '
          'control underneath still gets its tap.',
        ),
        children: [
          SwitchRow(
            label: 'Prefer Below',
            value: _below,
            onChanged: (value) => setState(() => _below = value),
          ),
          SwitchRow(
            label: 'Arrow',
            value: _arrow,
            onChanged: (value) => setState(() => _arrow = value),
          ),
        ],
      ),
    ],
  );
}
