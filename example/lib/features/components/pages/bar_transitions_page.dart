import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// Two pages whose bar items change across a push and a pop.
///
/// The first page has a leading Close item and Star and Heart in one trailing
/// capsule. The next page has the Back button and Star and Bell, so the
/// leading capsule swaps its glyph and the trailing capsule keeps Star.
class BarTransitionsPage extends StatelessWidget {
  /// Creates the first page, or a later one when [depth] is above zero.
  const new({super.key, this.depth = 0});

  /// How many pages were pushed above the first one.
  final int depth;

  @override
  Widget build(BuildContext context) {
    final first = depth == 0;
    final colors = PrismColors.of(context);
    void noop() {}
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: Text(first ? 'Bar Transitions' : 'Page ${depth + 1}'),
      automaticallyImplyLeading: !first,
      toolbar: [
        if (first)
          PrismToolbarItem(
            key: const ValueKey('bar-transitions-close'),
            icon: const Icon(CupertinoIcons.xmark),
            label: 'Close',
            placement: PrismToolbarPlacement.topLeading,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        PrismToolbarGroup(
          items: [
            PrismToolbarItem(
              icon: const Icon(CupertinoIcons.star),
              label: 'Star',
              onPressed: noop,
            ),
            if (first)
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.heart),
                label: 'Heart',
                onPressed: noop,
              )
            else
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.bell),
                label: 'Bell',
                onPressed: noop,
              ),
          ],
        ),
      ],
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(Space.page),
          sliver: SliverList.list(
            children: [
              PrismButton(
                key: const ValueKey('bar-transitions-push'),
                label: 'Push',
                variant: PrismButtonVariant.prominent,
                onPressed: () => Navigator.of(context).push<void>(
                  CupertinoPageRoute(
                    builder: (_) => BarTransitionsPage(depth: depth + 1),
                  ),
                ),
              ),
              for (var index = 0; index < 12; index++)
                Container(
                  height: 56,
                  margin: const EdgeInsets.only(top: Space.s),
                  decoration: ShapeDecoration(
                    color: HSLColor.fromAHSL(
                      1,
                      (index * 29 + depth * 90) % 360,
                      .6,
                      .62,
                    ).toColor(),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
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
