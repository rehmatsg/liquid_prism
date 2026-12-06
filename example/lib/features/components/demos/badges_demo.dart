import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/inbox_preview.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// Badges: counts, overflow, text and dots on tabs and toolbar items.
class BadgesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<BadgesDemo> createState() => _BadgesDemoState();
}

class _BadgesDemoState extends State<BadgesDemo> {
  double _count = 7;
  bool _overflow = false;
  int _tab = 0;

  PrismBadge? get _badge => _count == 0
      ? null
      : PrismBadge.count(_count.round(), overflow: _overflow ? 99 : null);

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'badges',
    wallpaper: 6,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismToolbar(
          content: [
            PrismToolbarGroup(
              items: [
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.bell),
                  label: 'Activity',
                  badge: const PrismBadge.dot(),
                  onPressed: () {},
                ),
              ],
            ),
            PrismToolbarGroup(
              items: [
                PrismToolbarItem(
                  key: const ValueKey('badges-inbox'),
                  icon: const Icon(CupertinoIcons.tray),
                  label: 'Inbox',
                  badge: _badge,
                  onPressed: () {},
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 28),
        PrismTabBar(
          selectedIndex: _tab,
          onSelected: (index) => setState(() => _tab = index),
          tabs: [
            PrismTab(
              label: 'Inbox',
              icon: const Icon(CupertinoIcons.tray),
              badge: _badge,
            ),
            const PrismTab(
              label: 'Updates',
              icon: Icon(CupertinoIcons.sparkles),
              badge: PrismBadge.text('New'),
            ),
            const PrismTab(
              label: 'Saved',
              icon: Icon(CupertinoIcons.bookmark),
              badge: PrismBadge.dot(),
            ),
          ],
        ),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Counts are never shortened unless you ask: 1000 draws 1,000. '
          'The full value is always announced.',
        ),
        children: [
          SliderRow(
            key: const ValueKey('badges-count'),
            label: 'Count',
            value: _count,
            max: 1200,
            divisions: 120,
            format: (value) => value.round().toString(),
            onChanged: (value) => setState(() => _count = value),
          ),
          SwitchRow(
            label: 'Overflow at 99',
            value: _overflow,
            onChanged: (value) => setState(() => _overflow = value),
          ),
        ],
      ),
      const PrismFormSection(
        header: Text('In a page'),
        footer: Text(
          'A whole scaffold: badges on bar actions and tabs, a large '
          'title, and a tab action on long press.',
        ),
        children: [SizedBox(height: 420, child: InboxPreview())],
      ),
    ],
  );
}
