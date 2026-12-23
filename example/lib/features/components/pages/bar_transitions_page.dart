import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// Pages whose bar items change across a push and a pop.
///
/// The first page has a leading Close item, Star and Heart in one trailing
/// capsule, and Folder and Compose in the bottom bar. The next page has the
/// Back button, Star and Bell, and Trash and Compose, so the leading capsule
/// swaps its glyph, the trailing capsule keeps Star, and the bottom bar keeps
/// its capsules while Compose cross-fades and Folder becomes Trash.
///
/// Later pages go round four trailing bars: a prominent Done, More, Add beside
/// Done, and Add. Done turns into a regular item, splits from one, merges into
/// one and grows out of one.
class BarTransitionsPage extends StatelessWidget {
  /// Creates the first page, or a later one when [depth] is above zero.
  const new({super.key, this.depth = 0});

  /// How many pages were pushed above the first one.
  final int depth;

  static void _noop() {}

  List<PrismToolbarContent> _trailing() {
    const star = PrismToolbarItem(
      icon: Icon(CupertinoIcons.star),
      label: 'Star',
      onPressed: _noop,
    );
    const heart = PrismToolbarItem(
      icon: Icon(CupertinoIcons.heart),
      label: 'Heart',
      onPressed: _noop,
    );
    const bell = PrismToolbarItem(
      icon: Icon(CupertinoIcons.bell),
      label: 'Bell',
      onPressed: _noop,
    );
    const done = PrismToolbarItem(
      icon: Icon(CupertinoIcons.checkmark),
      label: 'Done',
      prominent: true,
      onPressed: _noop,
    );
    const more = PrismToolbarItem(
      icon: Icon(CupertinoIcons.ellipsis),
      label: 'More',
      onPressed: _noop,
    );
    const add = PrismToolbarItem(
      icon: Icon(CupertinoIcons.plus),
      label: 'Add',
      onPressed: _noop,
    );
    if (depth < 2) {
      return [
        PrismToolbarGroup(items: [star, if (depth == 0) heart else bell]),
      ];
    }
    return switch ((depth - 2) % 4) {
      0 => const [done],
      1 => const [more],
      2 => const [add, done],
      _ => const [add],
    };
  }

  @override
  Widget build(BuildContext context) {
    final first = depth == 0;
    final colors = PrismColors.of(context);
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
        ..._trailing(),
        PrismToolbarItem(
          icon: Icon(first ? CupertinoIcons.folder : CupertinoIcons.trash),
          label: first ? 'Folder' : 'Trash',
          placement: PrismToolbarPlacement.bottomLeading,
          onPressed: _noop,
        ),
        const PrismToolbarItem(
          icon: Icon(CupertinoIcons.square_pencil),
          label: 'Compose',
          placement: PrismToolbarPlacement.bottomTrailing,
          onPressed: _noop,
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
                  PrismPageRoute(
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
