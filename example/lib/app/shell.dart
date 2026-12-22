import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';
import 'package:liquid_prism_example/features/chats/search_suggestions.dart';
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
/// One scaffold hosts every tab through `tabs`, so the tab bar keeps its
/// state and motion while the bar follows the selected tab. Each tab is a
/// `PrismScaffold` that declares its own title, actions, refresh and scroll
/// view; a tab is built the first time it is selected and then kept alive,
/// with its scroll position, title, hidden bar and any running refresh
/// waiting for it when it shows again.
class Shell extends StatefulWidget {
  /// Creates the shell.
  const new({super.key});

  /// The key of the tab bar, for tests and drivers.
  static const ValueKey<String> tabBarKey = ValueKey('app-tabs');

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppTab _tab = AppTab.chats;
  final Map<AppTab, ScrollController> _scroll = {
    for (final tab in AppTab.values) tab: ScrollController(),
  };
  final _query = TextEditingController();
  final _chatQuery = TextEditingController();
  final _componentQuery = TextEditingController();
  final _recents = RecentSearches();

  @override
  void dispose() {
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    _query.dispose();
    _chatQuery.dispose();
    _componentQuery.dispose();
    _recents.dispose();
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

  PrismScaffold _page(
    BuildContext context,
    AppTab tab, {
    required bool barSearch,
  }) {
    final controller = _scroll[tab]!;
    final page = switch (tab) {
      AppTab.chats => chatsTab(context, controller, _chatQuery),
      AppTab.components => catalogueTab(context, controller, _componentQuery),
      AppTab.studio => studioTab(context),
      AppTab.settings => settingsTab(context, controller),
      AppTab.search => searchTab(controller, _query, showsField: !barSearch),
    };
    final colors = PrismColors.of(context);
    final studio = tab == AppTab.studio;
    final layout = PageLayout.of(context, MediaQuery.sizeOf(context));
    return PrismScaffold(
      backgroundColor: tab == AppTab.chats
          ? colors.systemBackground
          : colors.systemGroupedBackground,
      title: page.search != null && page.toolbar.isEmpty ? null : page.title,
      accessory: page.search,
      historyTitle: tab.label,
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
      scrollController: studio ? null : controller,
      body: page.body,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        scope.settings,
        scope.chats.unread,
        scope.chats.filter,
        scope.studio.choices,
      ]),
      builder: (context, _) {
        final barSearch = !scope.settings.sidebar;
        final studio = _tab == AppTab.studio;
        return PrismScaffold(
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
                  onSubmitted: _recents.add,
                  suggestions: chatSuggestions(scope.chats, _recents),
                  style: showcaseSearchStyle,
                )
              : null,
          tabBar: PrismTabBar(
            key: Shell.tabBarKey,
            selectedIndex: _tab.index,
            onSelected: _select,
            tabs: [
              for (final tab in AppTab.values)
                PrismTab(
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
          tabs: [
            for (final tab in AppTab.values)
              _page(context, tab, barSearch: barSearch),
          ],
        );
      },
    );
  }
}
