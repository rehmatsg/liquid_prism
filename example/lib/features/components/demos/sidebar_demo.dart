import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// The sidebar: a scaffold's tabs listed in a glass panel on wide windows.
class SidebarDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SidebarDemo> createState() => _SidebarDemoState();
}

class _SidebarDemoState extends State<SidebarDemo> {
  var _tab = 0;
  var _sidebar = true;

  static const _window = Size(900, 560);

  static const _tabs = [
    PrismTab(label: 'Library', icon: Icon(CupertinoIcons.photo_on_rectangle)),
    PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
    PrismTab(label: 'Albums', icon: Icon(CupertinoIcons.rectangle_stack)),
    PrismTab(label: 'Artists', icon: Icon(CupertinoIcons.mic)),
    PrismTab(label: 'Favourites', icon: Icon(CupertinoIcons.heart)),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.of(context).settings;
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'sidebar',
      wallpaper: 6,
      previewHeight: 280,
      preview: PreviewWindow(
        size: _window,
        child: PrismScaffold(
          key: const ValueKey('sidebar-preview'),
          automaticallyImplyLeading: false,
          backgroundColor: colors.systemGroupedBackground,
          title: Text(_tabs[_tab].label),
          largeTitle: Text(_tabs[_tab].label),
          tabBarPlacement: _sidebar
              ? PrismTabBarPlacement.sidebar
              : PrismTabBarPlacement.bottom,
          tabBar: PrismTabBar(
            selectedIndex: _tab,
            onSelected: (index) => setState(() => _tab = index),
            tabs: _tabs,
            sections: const [
              PrismTabSection(title: 'Collections', start: 2, count: 3),
            ],
          ),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(Space.page),
              sliver: SliverGrid.count(
                crossAxisCount: 4,
                mainAxisSpacing: Space.s,
                crossAxisSpacing: Space.s,
                children: [
                  for (var i = 0; i < 16; i++)
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: HSLColor.fromAHSL(
                          1,
                          (i * 37 + _tab * 90) % 360,
                          .55,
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
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('Options'),
          footer: const Text(
            'The preview is a 900-point window. Wider than 700 points, or '
            'regular width on iOS, the tabs move into a frosted sidebar '
            'with its own toggle. The sidebar groups the last three tabs '
            'under a Collections header; tap it to collapse them.',
          ),
          children: [
            SwitchRow(
              label: 'Sidebar in Preview',
              value: _sidebar,
              onChanged: (value) => setState(() => _sidebar = value),
            ),
            SwitchRow(
              label: 'Sidebar in This App',
              value: settings.sidebar,
              onChanged: (value) => settings.sidebar = value,
            ),
          ],
        ),
      ],
    );
  }
}
