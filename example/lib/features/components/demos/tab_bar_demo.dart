import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Tab bars: horizontal and rail, labels, sizing, badges and long press.
class TabBarDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<TabBarDemo> createState() => _TabBarDemoState();
}

class _TabBarDemoState extends State<TabBarDemo> {
  var _tab = 0;
  PrismTabLabelBehavior _labels = PrismTabLabelBehavior.always;
  var _fill = false;
  var _badge = true;
  String? _held;

  static const _names = ['Discover', 'Saved', 'Home'];

  List<PrismTab> get _tabs => [
    const PrismTab(
      label: 'Discover',
      icon: Icon(CupertinoIcons.compass),
      selectedIcon: Icon(CupertinoIcons.compass_fill),
    ),
    PrismTab(
      label: 'Saved',
      icon: const Icon(CupertinoIcons.bookmark),
      selectedIcon: const Icon(CupertinoIcons.bookmark_fill),
      badge: _badge ? const PrismBadge.count(3) : null,
    ),
    const PrismTab(
      label: 'Home',
      icon: Icon(CupertinoIcons.house),
      selectedIcon: Icon(CupertinoIcons.house_fill),
    ),
  ];

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'tab-bar',
    wallpaper: 1,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WallpaperCaption(
          _held == null
              ? 'Tap, drag or flick the pill.'
              : 'Held $_held; ${_names[_tab]} stays selected.',
        ),
        const SizedBox(height: Space.l),
        PrismTabBar(
          key: const ValueKey('tab-bar-preview'),
          selectedIndex: _tab,
          onSelected: (index) => setState(() => _tab = index),
          onLongPressed: (index) => setState(() => _held = _names[index]),
          style: PrismTabBarStyle(
            labelBehavior: _labels,
            sizing: _fill ? PrismTabBarSizing.fill : PrismTabBarSizing.compact,
          ),
          tabs: _tabs,
        ),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        footer: const Text(
          'Beside the iPhone Duo sensor bar the same tabs stack into an '
          'icon-only rail; labels stay as accessible names.',
        ),
        children: [
          VariantRow(
            label: 'Rail',
            child: PrismTabBar(
              axis: Axis.vertical,
              selectedIndex: _tab,
              onSelected: (index) => setState(() => _tab = index),
              tabs: _tabs,
            ),
          ),
          VariantBlock(
            label: 'Disabled',
            child: Center(
              child: PrismTabBar(
                selectedIndex: 2,
                onSelected: null,
                tabs: _tabs,
              ),
            ),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        children: [
          ChoiceRow<PrismTabLabelBehavior>(
            label: 'Labels',
            value: _labels,
            options: const {
              PrismTabLabelBehavior.always: 'Always',
              PrismTabLabelBehavior.selected: 'Selected',
              PrismTabLabelBehavior.never: 'Never',
            },
            onChanged: (value) => setState(() => _labels = value),
          ),
          SwitchRow(
            label: 'Fill Width',
            value: _fill,
            onChanged: (value) => setState(() => _fill = value),
          ),
          SwitchRow(
            label: 'Badge',
            value: _badge,
            onChanged: (value) => setState(() => _badge = value),
          ),
        ],
      ),
    ],
  );
}
