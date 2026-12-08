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
  settings('Settings', CupertinoIcons.gear_alt, CupertinoIcons.gear_alt_fill);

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

  /// The tab bar index of the prominent Compose tab, after every [AppTab].
  static final int composeIndex = AppTab.values.length;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppTab _tab = AppTab.chats;
  final Map<AppTab, ScrollController> _scroll = {
    for (final tab in AppTab.values) tab: ScrollController(),
  };

  @override
  void dispose() {
    for (final controller in _scroll.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _select(int index) {
    if (index == Shell.composeIndex) {
      openConversation(context, AppScope.of(context).chats.newAssistantChat());
      return;
    }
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

  TabPage _page(BuildContext context) {
    final controller = _scroll[_tab]!;
    return switch (_tab) {
      AppTab.chats => chatsTab(context, controller),
      AppTab.components => catalogueTab(context, controller),
      AppTab.studio => studioTab(context),
      AppTab.settings => settingsTab(context, controller),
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
        final page = _page(context);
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
                ),
              const PrismTab(
                label: 'Compose',
                icon: Icon(CupertinoIcons.square_pencil),
                role: PrismTabRole.prominent,
              ),
            ],
          ),
          body: KeyedSubtree(key: ValueKey(_tab), child: page.body),
        );
      },
    );
  }
}
