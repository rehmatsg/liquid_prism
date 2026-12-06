import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/header_page.dart';
import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_page.dart';
import 'package:liquid_prism_example/features/components/pages/search_page.dart';
import 'package:liquid_prism_example/features/components/pages/sliver_bar_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/showcase_route.dart';

/// Page layouts: what one scaffold builds, and full pages to explore.
class PagesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<PagesDemo> createState() => _PagesDemoState();
}

class _PagesDemoState extends State<PagesDemo> {
  bool _largeTitle = true;
  bool _bottomBar = true;

  static const _window = Size(360, 460);

  void _open(Widget page) =>
      Navigator.of(context)
          .push<void>(showcaseRoute(context, builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'pages',
      wallpaper: 4,
      previewHeight: 340,
      preview: SizedBox(
        height: 300,
        child: AspectRatio(
          aspectRatio: _window.aspectRatio,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: _window,
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(32),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: _window,
                    padding: const EdgeInsets.only(top: Space.l),
                    viewPadding: const EdgeInsets.only(top: Space.l),
                    viewInsets: EdgeInsets.zero,
                  ),
                  child: PrismScaffold(
                    key: const ValueKey('pages-preview'),
                    automaticallyImplyLeading: false,
                    backgroundColor: colors.groupedBackground,
                    title: const Text('Library'),
                    largeTitle: _largeTitle ? const Text('Library') : null,
                    toolbar: [
                      PrismToolbarItem(
                        icon: const Icon(CupertinoIcons.square_arrow_up),
                        label: 'Share',
                        onPressed: () {},
                      ),
                    ],
                    bottomBar: _bottomBar
                        ? PrismButton(
                            label: 'Continue',
                            variant: PrismButtonVariant.prominent,
                            onPressed: () {},
                          )
                        : null,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.l,
                        ),
                        sliver: SliverList.builder(
                          itemCount: 16,
                          itemBuilder: (context, index) => Container(
                            height: 56,
                            margin: const EdgeInsets.only(bottom: Space.s),
                            decoration: ShapeDecoration(
                              color: HSLColor.fromAHSL(
                                1,
                                (index * 29) % 360,
                                .6,
                                .62,
                              ).toColor(),
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('Options'),
          footer: const Text(
            'Hand the scaffold slivers and it builds the scroll view, pads '
            'it clear of the bars, follows it for the title and the edge '
            'effects, and groups its glass. Scroll the preview.',
          ),
          children: [
            SwitchRow(
              label: 'Large Title',
              value: _largeTitle,
              onChanged: (value) => setState(() => _largeTitle = value),
            ),
            SwitchRow(
              label: 'Bottom Bar',
              value: _bottomBar,
              onChanged: (value) => setState(() => _bottomBar = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Full pages'),
          children: [
            LinkRow(
              key: const ValueKey('open-scaffold-lab'),
              label: 'Scaffold Lab',
              subtitle: 'Switch every page option live',
              onTap: () => _open(const ScaffoldLabPage()),
            ),
            LinkRow(
              key: const ValueKey('open-header-page'),
              label: 'Header Page',
              subtitle: 'A header that scrolls away, sticky tabs, a bottom bar',
              onTap: () => _open(const HeaderPage()),
            ),
            LinkRow(
              key: const ValueKey('open-sliver-bar'),
              label: 'Sliver App Bar',
              subtitle: 'The bar inside your own CustomScrollView',
              onTap: () => _open(const SliverBarPage()),
            ),
            LinkRow(
              label: 'Search Page',
              subtitle: 'A pinned search accessory',
              onTap: () => _open(const SearchPage()),
            ),
          ],
        ),
      ],
    );
  }
}
