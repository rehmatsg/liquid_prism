import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A page demonstrating custom headers and sticky tabs.
class HeaderPage extends StatefulWidget {
  /// Creates a [HeaderPage].
  const new({super.key});

  @override
  State<HeaderPage> createState() => _HeaderPageState();
}

class _HeaderPageState extends State<HeaderPage> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: const Text('Glass Surfaces'),
      subtitle: const Text('Component'),
      toolbar: [
        PrismToolbarGroup(
          items: [
            PrismToolbarItem(
              icon: const Icon(CupertinoIcons.bookmark),
              label: 'Save',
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
      trailing: Container(
        key: const ValueKey('header-trailing'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.blue.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          '12 left',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.blue,
          ),
        ),
      ),
      onRefresh: () => Future<void>.delayed(const Duration(seconds: 1)),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.page,
          Space.s,
          Space.page,
          Space.page,
        ),
        child: Row(
          children: [
            SymbolTile(CupertinoIcons.layers, color: colors.cyan, size: 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Glass Surfaces',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'A window into what’s underneath.',
                    style: TextStyle(
                      fontSize: 15,
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomBar: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.page,
          vertical: Space.s,
        ),
        child: PrismButton(
          label: 'Use this surface',
          onPressed: () {},
          child: const Text('Use This Surface'),
        ),
      ),
      slivers: [
        PrismSliverEdgeToEdge(
          sliver: SliverPageColumn(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _StickyTabs(
                  background: colors.systemGroupedBackground,
                  child: PrismSegmentedControl<int>(
                    key: const ValueKey('header-tabs'),
                    selectedValue: _tab,
                    style: const PrismSegmentedStyle(
                      sizing: PrismSegmentedSizing.fitLabels,
                    ),
                    onValueChanged: (v) => setState(() => _tab = v),
                    children: const {
                      0: Text('Overview'),
                      1: Text('Activity'),
                      2: Text('Notes'),
                    },
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.builder(
                  itemCount: 30,
                  itemBuilder: (context, i) => Container(
                    height: 64,
                    margin: const EdgeInsets.only(bottom: Space.s),
                    padding: const EdgeInsets.symmetric(horizontal: Space.l),
                    alignment: AlignmentDirectional.centerStart,
                    decoration: BoxDecoration(
                      color: HSLColor.fromAHSL(
                        1,
                        (i * 23) % 360,
                        .7,
                        .6,
                      ).toColor(),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Detail $i',
                      style: const TextStyle(
                        fontSize: 17,
                        color: Color(0xFF111111),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StickyTabs extends SliverPersistentHeaderDelegate {
  new({required this.background, required this.child});
  final Color background;
  final Widget child;

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 56;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      ColoredBox(
        color: background,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.xs,
            Space.page,
            Space.m,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: child,
          ),
        ),
      );

  @override
  bool shouldRebuild(_StickyTabs old) =>
      old.background != background || old.child != child;
}
