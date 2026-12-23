import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/hue_row.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A page demonstrating a custom header and tabs under the bar.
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
      accessory: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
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
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                sliver: SliverList.builder(
                  itemCount: 30,
                  itemBuilder: (context, i) =>
                      HueRow(index: i, label: 'Detail $i'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
