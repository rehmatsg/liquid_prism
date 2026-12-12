import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/hue_row.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

/// A demo of a navigation bar inside a custom scroll view.
class SliverBarPage extends StatefulWidget {
  /// Creates a [SliverBarPage].
  const new({super.key, this.scrollEdge = true});

  /// Whether the demo enables the scroll-edge effect.
  final bool scrollEdge;

  @override
  State<SliverBarPage> createState() => _SliverBarPageState();
}

class _SliverBarPageState extends State<SliverBarPage> {
  var _segment = 0;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return ColoredBox(
      color: colors.systemGroupedBackground,
      child: CustomScrollView(
        key: const ValueKey('sliver-bar-scroll'),
        slivers: [
          PrismSliverAppBar(
            title: const Text('Library'),
            largeTitle: const Text('Library'),
            backgroundColor: colors.systemGroupedBackground,
            scrollEdge: widget.scrollEdge,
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
            accessory: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Center(
                child: PrismSegmentedControl<int>(
                  selectedValue: _segment,
                  onValueChanged: (v) => setState(() => _segment = v),
                  children: const {0: Text('All'), 1: Text('Saved')},
                ),
              ),
            ),
          ),
          SliverPageColumn(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.builder(
                  itemCount: 40,
                  itemBuilder: (context, i) => HueRow(
                    index: i,
                    label: 'Row $i: fine detail to show the glass',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
