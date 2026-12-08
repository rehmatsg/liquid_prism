import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Tab bars: horizontal and rail, labels, sizing, badges, a prominent tab, a
/// search tab, the minimized bar and long press.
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
  var _prominent = true;
  var _search = false;
  var _minimized = false;
  String? _held;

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
    if (_search)
      const PrismTab(
        label: 'Search',
        icon: Icon(CupertinoIcons.search),
        role: PrismTabRole.search,
      ),
    if (_prominent)
      const PrismTab(
        label: 'New',
        icon: Icon(CupertinoIcons.add),
        role: PrismTabRole.prominent,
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
          _minimized
              ? 'Tap the collapsed tab to restore the bar.'
              : _held == null
              ? 'Tap, drag or flick the pill.'
              : 'Held $_held; ${_tabs[_tab].label} stays selected.',
        ),
        const SizedBox(height: Space.l),
        PrismTabBar(
          key: const ValueKey('tab-bar-preview'),
          selectedIndex: _tab,
          onSelected: (index) => setState(() => _tab = index),
          onLongPressed: (index) => setState(() => _held = _tabs[index].label),
          minimized: _minimized,
          onExpand: () => setState(() => _minimized = false),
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
          'icon-only rail; labels stay as accessible names. A prominent tab '
          'sits in its own circle after the bar. Minimized, the bar shows the '
          'selected tab and the trailing circle; a search tab takes that '
          'circle when there is no prominent tab. In a scaffold with '
          'tabBarSearch the search tab is the circle at rest and opens a '
          'field above the keyboard; try Search activation in the Scaffold '
          'Lab.',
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
          SwitchRow(
            label: 'Prominent Tab',
            value: _prominent,
            onChanged: (value) => setState(() {
              _prominent = value;
              if (_tab >= 3) _tab = 0;
            }),
          ),
          SwitchRow(
            label: 'Search Tab',
            value: _search,
            onChanged: (value) => setState(() {
              _search = value;
              if (_tab >= 3) _tab = 0;
            }),
          ),
          SwitchRow(
            label: 'Minimized',
            value: _minimized,
            onChanged: (value) => setState(() => _minimized = value),
          ),
        ],
      ),
    ],
  );
}
