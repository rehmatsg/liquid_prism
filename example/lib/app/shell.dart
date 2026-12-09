import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/features/settings/settings_tab.dart';
import 'package:liquid_prism_example/features/studio/studio_tab.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/search.dart';

/// The app's top-level destinations.
enum AppTab {
  /// Conversations.
  chats(
    'Chats',
    CupertinoIcons.chat_bubble_2,
    CupertinoIcons.chat_bubble_2_fill,
  ),

  /// The component catalogue.
  components(
    'Components',
    CupertinoIcons.square_grid_2x2,
    CupertinoIcons.square_grid_2x2_fill,
  ),

  /// The lens playground.
  studio('Studio', CupertinoIcons.drop, CupertinoIcons.drop_fill),

  /// Preferences.
  settings('Settings', CupertinoIcons.gear_alt, CupertinoIcons.gear_alt_fill),

  /// Search across conversations, opened from the tab bar.
  search('Search', CupertinoIcons.search, CupertinoIcons.search);

  new(this.label, this.icon, this.selectedIcon);

  /// The tab's name.
  final String label;

  /// The resting icon.
  final IconData icon;

  /// The icon while selected.
  final IconData selectedIcon;
}

/// The tab bar and the page behind it.
///
/// One scaffold hosts every tab, so the tab bar keeps its state and motion
/// while the bar's title, actions and body follow the selected tab.
class Shell extends StatefulWidget {
  /// Creates the shell.
  const new({super.key});

  /// The key of the tab bar, for tests and drivers.
  static const ValueKey<String> tabBarKey = ValueKey('app-tabs');

  /// The sidebar section that groups the playgrounds.
  static const PrismTabSection playgrounds = PrismTabSection(
    id: 'playgrounds',
    title: 'Playgrounds',
    start: 1,
    count: 2,
  );

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppTab _tab = AppTab.chats;
  final Map<AppTab, ScrollController> _scroll = {
    for (final tab in AppTab.values) tab: ScrollController(),
  };
  final _query = TextEditingController();
  final _customization = PrismTabCustomizationController();

  @override
  void dispose() {
    _customization.dispose();
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    _query.dispose();
    super.dispose();
  }

  void _select(int index) {
    final tab = AppTab.values[index];
    FocusManager.instance.primaryFocus?.unfocus();
    final controller = _scroll[tab]!;
    if (tab == _tab && controller.hasClients) {
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpTo(0);
      } else {
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
      return;
    }
    setState(() => _tab = tab);
  }

  TabPage _page(BuildContext context, {required bool barSearch}) {
    final controller = _scroll[_tab]!;
    return switch (_tab) {
      AppTab.chats => chatsTab(context, controller),
      AppTab.components => catalogueTab(context, controller),
      AppTab.studio => studioTab(context),
      AppTab.settings => settingsTab(context, controller),
      AppTab.search => searchTab(controller, _query, showsField: !barSearch),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final colors = PrismColors.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        scope.settings,
        scope.chats.unread,
        scope.chats.filter,
        scope.studio.choices,
      ]),
      builder: (context, _) {
        final barSearch = !scope.settings.sidebar;
        final page = _page(context, barSearch: barSearch);
        final studio = _tab == AppTab.studio;
        final layout = PageLayout.of(context, MediaQuery.sizeOf(context));
        return PrismScaffold(
          backgroundColor: _tab == AppTab.chats
              ? colors.systemBackground
              : colors.systemGroupedBackground,
          title: page.title,
          historyTitle: _tab.label,
          largeTitle: page.largeTitle ? page.title : null,
          navigationBarStyle: studio
              ? PrismNavigationBarStyle(
                  titleDisplayMode: PrismTitleDisplayMode.inline,
                  titleAlignment: PrismTitleAlignment.center,
                  minimizationBehavior: PrismMinimizationBehavior.never,
                  contentPadding: layout.verticalHinge == null
                      ? null
                      : EdgeInsets.only(
                          left: layout.pane.left - layout.bounds.left,
                          right: layout.bounds.right - layout.pane.right,
                        ),
                )
              : const PrismNavigationBarStyle(
                  titleAlignment: PrismTitleAlignment.leading,
                  largeTitleAlignment: PrismTitleAlignment.leading,
                  gutter: Space.page,
                ),
          toolbar: page.toolbar,
          onRefresh: page.onRefresh,
          scrollEdge: page.scrollEdge,
          scrollController: studio ? null : _scroll[_tab],
          tabBarPlacement: scope.settings.sidebar
              ? PrismTabBarPlacement.sidebar
              : PrismTabBarPlacement.automatic,
          tabBarMinimizeBehavior: studio
              ? PrismTabBarMinimizeBehavior.never
              : PrismTabBarMinimizeBehavior.onScrollDown,
          tabBarSearch: barSearch
              ? PrismTabBarSearch(
                  controller: _query,
                  placeholder: 'Names and messages',
                  style: showcaseSearchStyle,
                )
              : null,
          tabBar: PrismTabBar(
            key: Shell.tabBarKey,
            selectedIndex: _tab.index,
            onSelected: _select,
            sections: const [Shell.playgrounds],
            customization: _customization,
            tabs: [
              for (final tab in AppTab.values)
                PrismTab(
                  id: tab.name,
                  label: tab.label,
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  badge: tab == AppTab.chats && scope.chats.unread.value > 0
                      ? PrismBadge.count(scope.chats.unread.value)
                      : null,
                  role: tab == AppTab.search ? PrismTabRole.search : null,
                ),
            ],
          ),
          body: KeyedSubtree(key: ValueKey(_tab), child: page.body),
        );
      },
    );
  }
}
