import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// An embedded demo of navigation, badges, and tab actions.
class InboxPreview extends StatefulWidget {
  /// Creates a [InboxPreview].
  const new({super.key});
  @override
  State<InboxPreview> createState() => _InboxPreviewState();
}

class _InboxPreviewState extends State<InboxPreview> {
  int tab = 0;
  int segment = 0;
  String? held;
  static const _window = Size(390, 420);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.page),
    child: SizedBox(
      height: _window.height,
      child: PreviewWindow(
        size: _window,
        child: PrismScaffold(
          placement: PreviewWindow.placement,
          automaticallyImplyLeading: false,
          title: const Text('Inbox'),
          largeTitle: const Text('Inbox'),
          backgroundColor: PrismColors.of(context).systemGroupedBackground,
          toolbar: [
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
                  icon: const Icon(CupertinoIcons.square_arrow_up),
                  label: 'Share',
                  onPressed: () {},
                ),
                PrismToolbarItem(
                  icon: const Icon(CupertinoIcons.ellipsis),
                  label: 'More',
                  onPressed: () {},
                ),
              ],
            ),
          ],
          tabBar: PrismTabBar(
            selectedIndex: tab,
            onSelected: (value) => setState(() => tab = value),
            onLongPressed: (value) =>
                setState(() => held = ['Inbox', 'Saved'][value]),
            tabs: const [
              PrismTab(
                label: 'Inbox',
                icon: Icon(CupertinoIcons.tray),
                badge: PrismBadge.count(125),
              ),
              PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
            ],
          ),
          body: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(Space.page),
                child: Text(
                  held == null
                      ? 'Scroll to collapse the title. Hold a tab for its '
                            'action.'
                      : 'Held $held; selection remains '
                            '${['Inbox', 'Saved'][tab]}.',
                ),
              ),
              Center(
                child: PrismSegmentedControl<int>(
                  selectedValue: segment,
                  onValueChanged: (value) => setState(() => segment = value),
                  style: const PrismSegmentedStyle(
                    sizing: PrismSegmentedSizing.fitLabels,
                  ),
                  children: const {0: Text('All'), 1: Text('Unread messages')},
                ),
              ),
              for (var i = 0; i < 16; i++)
                Padding(
                  padding: const EdgeInsets.all(Space.page),
                  child: Text('Message ${i + 1}'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
