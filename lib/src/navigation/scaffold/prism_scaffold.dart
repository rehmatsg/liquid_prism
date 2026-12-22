import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_search_bar.dart';
import 'package:liquid_prism/src/controls/prism_search_field.dart';
import 'package:liquid_prism/src/controls/prism_search_state.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart'
    show editorFontSize, editorLinePadding;
import 'package:liquid_prism/src/controls/search_bar_scope.dart';
import 'package:liquid_prism/src/controls/search_metrics.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_row.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';
import 'package:liquid_prism/src/navigation/navigation_history.dart';
import 'package:liquid_prism/src/navigation/navigation_title_motion.dart';
import 'package:liquid_prism/src/navigation/physical_scroll_metrics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_refresh.dart';
import 'package:liquid_prism/src/navigation/prism_scaffold_style.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge_style.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';
import 'package:liquid_prism/src/navigation/prism_sliver_edge_to_edge.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_search.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_reselection.dart';
import 'package:liquid_prism/src/navigation/prism_title.dart';
import 'package:liquid_prism/src/navigation/prism_title_style.dart';
import 'package:liquid_prism/src/navigation/prism_toast.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/scaffold/scaffold_toolbars.dart';
import 'package:liquid_prism/src/navigation/scaffold/search_field_spans.dart';
import 'package:liquid_prism/src/navigation/scaffold/status_bar_tap.dart';
import 'package:liquid_prism/src/navigation/scaffold/tab_bar_accessory.dart';
import 'package:liquid_prism/src/navigation/scaffold/tab_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/tab_bar_metrics.dart';
import 'package:liquid_prism/src/navigation/toolbar_back_button.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/edge_fade.dart' show PrismEdge;
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

part 'chrome_layout_delegate.dart';
part 'prism_scroll_source.dart';
part 'scaffold_tabs.dart';
part 'sliver_page.dart';

/// Adaptive navigation chrome, scroll insets, and refresh for a page.
///
/// Paints an opaque [PrismColors.systemBackground] by default (pass a
/// transparent `backgroundColor` to show content behind the scaffold) and
/// adapts bars between iPhone, folded iPhone Duo rails, and wide sidebars.
///
/// ```dart
/// PrismScaffold(
///   title: const Text('Inbox'),
///   largeTitle: const Text('Inbox'),
///   slivers: [SliverList.builder(itemCount: 20, itemBuilder: buildRow)],
/// )
/// ```
///
/// {@category Navigation & Chrome}
class PrismScaffold extends StatefulWidget {
  /// Creates a page from a body, scaffold-owned slivers, or tab pages.
  const new({
    super.key,
    this.body,
    this.slivers,
    this.tabs,
    this.scrollController,
    this.onRefresh,
    this.refreshController,
    this.toastController,
    this.refreshingAnnouncement,
    this.bottomBar,
    this.scrollDepth = 0,
    this.title,
    this.historyTitle,
    this.titleMenu,
    this.onTitleMenuSelected,
    this.largeTitle,
    this.header,
    this.subtitle,
    this.sheet = false,
    this.navigationBarStyle,
    this.style,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.toolbar = const [],
    this.overflowLabel,
    this.overflowMenu = const [],
    this.trailing,
    this.accessory,
    this.tabBar,
    this.tabBarBuilder,
    this.placement,
    this.backgroundColor,
    this.tabBarPlacement = PrismTabBarPlacement.automatic,
    this.tabBarMinimizeBehavior = PrismTabBarMinimizeBehavior.never,
    this.tabBarSearch,
    this.tabBarAccessory,
    this.showSidebarLabel,
    this.hideSidebarLabel,
    this.resizeToAvoidBottomInset = true,
    this.scrollEdge = true,
    this.scrollEdgeStyle,
    this.hiddenScrollEdges = const {},
  }) : assert(
         (body == null ? 0 : 1) +
                 (slivers == null ? 0 : 1) +
                 (tabs == null ? 0 : 1) ==
             1,
         'Pass one of body, slivers or tabs.',
       ),
       assert(
         tabs == null || tabBar is PrismTabBar,
         'tabs follow the selection of a PrismTabBar passed as tabBar.',
       ),
       assert(
         header == null || slivers != null,
         'header needs slivers; it scrolls with them.',
       ),
       assert(
         header == null || largeTitle == null,
         'Use a header or a large title, not both.',
       ),
       assert(
         tabBarPlacement != PrismTabBarPlacement.sidebar ||
             tabBar == null ||
             tabBar is PrismTabBar,
         'The sidebar lists the tabs of a PrismTabBar passed as tabBar; wrap '
         'the bar with tabBarBuilder instead of passing a wrapper widget.',
       );

  /// Page body; supply either this or [slivers].
  final Widget? body;

  /// Page slivers; supply these, [body] or [tabs].
  final List<Widget>? slivers;

  /// The pages of the [tabBar]'s tabs, by index; supply these, [body] or
  /// [slivers].
  ///
  /// The scaffold shows the page at the tab bar's `selectedIndex`, so the
  /// app, or its router, keeps the selection. A page is built the first
  /// time its tab is selected and then kept alive: hidden pages stay
  /// mounted offstage, their tickers and focus off, and their scroll views
  /// never move the bar.
  ///
  /// A [PrismScaffold] at the root of a page declares that tab's bar: the
  /// host draws its title, subtitle, large title or header, title menu,
  /// toolbar and overflow menu, leading and trailing content, accessory,
  /// bottom bar, navigation bar style, background, scroll edges and pull to
  /// refresh, names the route with its [historyTitle], and follows its
  /// scroll controller and scroll depth, instead of the page drawing a
  /// second frame. The page's scaffold may sit below a [Navigator], as the
  /// first route of a router's branch. The host hosts each tab's first
  /// screen only: push pages opened from a tab on the root navigator, above
  /// the whole tab layout (with go_router, `parentNavigatorKey:
  /// rootNavigatorKey` on those routes). A debug build prints a warning when
  /// a page is pushed on a tab's own navigator. The same scaffold outside a
  /// host is an ordinary page. The host keeps the tab
  /// bar, [tabBarBuilder], [placement], [tabBarPlacement] and the sidebar,
  /// [tabBarSearch], [tabBarAccessory], [tabBarMinimizeBehavior], toasts,
  /// [style], [sheet], [resizeToAvoidBottomInset] and
  /// [automaticallyImplyLeading] for every tab. A page whose root is not a
  /// scaffold takes the host's own page fields, so all such pages share the
  /// host's [refreshController]. Only one scaffold at a page's root is
  /// hosted; scaffolds side by side there do not each add a bar.
  ///
  /// Tabs are identified by index: adding or removing a page anywhere but
  /// the end moves each later tab's kept state to the page now at its index.
  ///
  /// Switching tabs replaces the page's part of the bar (title, large title,
  /// leading and trailing content, toolbar items, accessory and bottom bar)
  /// on one frame without animating, as a native tab switch does; only the
  /// tab bar's selection moves. Pages whose root is not a scaffold share the
  /// host's bar, which stays mounted when switching between them. Each tab
  /// keeps its own scroll edge, title collapse, bar and tab bar minimization
  /// and refresh. A refresh stays with its tab: it keeps running while the
  /// tab is hidden, shows its spinner again on
  /// return, and plays its haptic only if the tab shows when it ends.
  /// Reselecting the selected tab notifies [PrismTabReselection] inside
  /// that tab only.
  ///
  /// ```dart
  /// PrismScaffold(
  ///   tabBar: PrismTabBar(
  ///     selectedIndex: selected,
  ///     onSelected: (index) => setState(() => selected = index),
  ///     tabs: const [
  ///       PrismTab(label: 'Inbox', icon: Icon(CupertinoIcons.tray)),
  ///       PrismTab(label: 'Settings', icon: Icon(CupertinoIcons.gear)),
  ///     ],
  ///   ),
  ///   tabs: const [InboxPage(), SettingsPage()],
  /// )
  /// ```
  ///
  /// Once a page has been built, selecting its tab shows the page and its
  /// bar on that frame. On a page's first selection the previous tab stays
  /// on screen for one more frame while the page builds, as a native tab
  /// switch does. A change to a showing page's bar reaches the host on the
  /// following frame.
  final List<Widget>? tabs;

  /// Borrowed controller for the scaffold-owned scroll view.
  final ScrollController? scrollController;

  /// Refresh callback; null disables pull to refresh.
  ///
  /// When the future completes with `false` or throws, the refresh ends as
  /// failed: the spinner returns without the success check or haptic. Any
  /// other result, including none from an empty `async` body, is a success.
  final Future<dynamic> Function()? onRefresh;

  /// Borrowed controller for programmatic refresh.
  final PrismRefreshController? refreshController;

  /// Optional controller for showing toasts from outside this page.
  final PrismToastController? toastController;

  /// Announced while refreshing; null uses [PrismLocalizations].
  final String? refreshingAnnouncement;

  /// Additional floating bottom chrome.
  final Widget? bottomBar;

  /// Scroll notification depth observed by this scaffold.
  ///
  /// Inside a [PrismScrollSource] the depth counts from the source instead
  /// of from the body.
  final int scrollDepth;

  /// Compact navigation title.
  final Widget? title;

  /// Names this page in the back button's history menu on pages above it.
  ///
  /// Null uses the route's title, such as `CupertinoPageRoute.title`.
  final String? historyTitle;

  /// Menu the inline title opens on tap, marked with the native chevron.
  ///
  /// Ignored when the title is a [PrismTitle], principal toolbar items or a
  /// [header]. The large title stays a plain heading.
  final PrismMenu? titleMenu;

  /// Called after the title menu closes with the selected value, or null.
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
  final ValueChanged<Object?>? onTitleMenuSelected;

  /// Expanded navigation title.
  final Widget? largeTitle;

  /// Header that scrolls with scaffold-owned slivers.
  final Widget? header;

  /// Secondary text below the navigation title.
  final Widget? subtitle;

  /// Whether to use navigation spacing for a presented route.
  final bool sheet;

  /// Navigation typography, layout, and minimization overrides.
  final PrismNavigationBarStyle? navigationBarStyle;

  /// Local appearance overrides merged over the component theme.
  final PrismScaffoldStyle? style;

  /// Whether body layout consumes the keyboard inset.
  ///
  /// When true, the keyboard height is folded into the body's bottom padding
  /// rather than shrinking the viewport. `PrismTextField`,
  /// `PrismTextFormField`, and `PrismSearchField` add [chromeInsetsOf]`.bottom`
  /// to their `scrollPadding` automatically; app-built `TextField` or
  /// `CupertinoTextField` widgets inside the scaffold should add
  /// `PrismScaffold.chromeInsetsOf(context).bottom` to their `scrollPadding`
  /// so the caret stays above the bottom bar and keyboard.
  final bool resizeToAvoidBottomInset;

  /// Leading navigation control or inline title content.
  final Widget? leading;

  /// Whether to infer a back button from the current route.
  final bool automaticallyImplyLeading;

  /// Toolbar content assigned to scaffold regions.
  final List<PrismToolbarContent> toolbar;

  /// Name of the trailing overflow menu; null uses [PrismLocalizations].
  final String? overflowLabel;

  /// Menu-only elements that end the trailing overflow menu.
  ///
  /// Any element keeps the overflow menu in the trailing toolbar.
  final List<PrismMenuElement> overflowMenu;

  /// Additional trailing navigation content.
  final Widget? trailing;

  List<PrismToolbarContent> get _trailingContent =>
      prismToolbarAt(toolbar, PrismToolbarPlacement.topTrailing);

  /// Fixed-height content beneath the navigation controls.
  final PreferredSizeWidget? accessory;

  /// Tab bar displayed by the scaffold or sidebar.
  ///
  /// Pass the [PrismTabBar] itself so the sidebar, search and accessory can
  /// read its tabs; wrap it with [tabBarBuilder].
  final Widget? tabBar;

  /// Wraps [tabBar] where the scaffold draws it as a bar or rail; the sidebar
  /// lists the tabs without it.
  final Widget Function(BuildContext context, Widget tabBar)? tabBarBuilder;

  /// Scaffold region that receives this content.
  final PrismChromePlacement? placement;

  /// Page fill and scroll-edge fade color; null uses the style, then the
  /// system background. Fully transparent paints nothing.
  final Color? backgroundColor;

  /// Preferred tab dock or sidebar placement.
  final PrismTabBarPlacement tabBarPlacement;

  /// When the bottom [PrismTabBar] collapses to its selected tab on scroll.
  final PrismTabBarMinimizeBehavior tabBarMinimizeBehavior;

  /// Field shown above the keyboard while the [PrismTabRole.search] tab is
  /// selected; needs a search tab and no prominent tab.
  final PrismTabBarSearch? tabBarSearch;

  /// Content in a glass capsule above the tab bar, or in its row while the
  /// bar is minimized; read [PrismTabBarAccessoryPlacement.of] to adapt.
  final Widget? tabBarAccessory;

  /// Name of the show-sidebar toggle; null uses [PrismLocalizations].
  final String? showSidebarLabel;

  /// Name of the hide-sidebar toggle; null uses [PrismLocalizations].
  final String? hideSidebarLabel;

  /// Whether navigation scroll-edge effects are enabled.
  final bool scrollEdge;

  /// Default scroll-edge disappearance duration.
  static const scrollEdgeFadeDuration = Duration(milliseconds: 900);

  /// Appearance and timing overrides for scroll edges.
  final PrismScrollEdgeStyle? scrollEdgeStyle;

  /// Edges whose navigation effects are suppressed.
  final Set<PrismEdge> hiddenScrollEdges;

  /// Returns the enclosing scaffold's resolved chrome placement.
  static PrismChromePlacement? placementOf(BuildContext context) =>
      PrismChrome.maybeOf(context)?.placement;

  /// Returns the physical safe-area clearance and minimum side-rail width.
  ///
  /// Excludes top and bottom bars and the keyboard; use this for overlays
  /// outside the body (such as a sheet's drag handle) or to detect bars
  /// against `MediaQuery.viewPadding`. Inside `slivers` or nested scroll
  /// views, use [chromeInsetsOf] to read the insets the scaffold applies.
  static EdgeInsets contentInsetsOf(
    BuildContext context, {
    PrismChromePlacement? placement,
  }) {
    final padding = PrismChrome.viewPaddingOf(context);
    return _ChromeLayout.withRail(
      padding,
      placement ??
          placementOf(context) ??
          prismSystemChromePlacement(padding, PrismSystemChrome.of(context)),
    );
  }

  /// Returns the insets the enclosing scaffold applies around its content.
  ///
  /// Includes top and bottom bars, a side rail or docked sidebar, safe-area
  /// insets, and a consumed keyboard, and registers a dependency so slivers
  /// and descendants rebuild when any of them change. Use this inside
  /// `slivers` or nested scroll views where `MediaQuery.padding` has been
  /// removed; use [contentInsetsOf] for physical safe insets without bars or
  /// the keyboard. Returns [EdgeInsets.zero] outside a [PrismScaffold].
  static EdgeInsets chromeInsetsOf(BuildContext context) =>
      PrismChromeInsetsScope.of(context);

  /// Scrolls the nearest [Scrollable] so [context]'s widget is visible
  /// between the chrome that covers the scroll view.
  ///
  /// Works like [Scrollable.ensureVisible], but measures [alignment] within
  /// the part of the viewport left clear by the scrollable's top and bottom
  /// `MediaQuery.padding`. In a scaffold `body` or `slivers` that padding
  /// holds the bars, the accessory, the bottom bar or tab bar and a consumed
  /// keyboard, so an [alignment] of 0 puts the widget's top edge just below
  /// the top bars, 1 puts its bottom edge just above the bottom bar or
  /// keyboard, and 0.5 centres it between them. The top edge follows the bars
  /// as they are shown: below a collapsed large title or minimized bars the
  /// widget lands below the compact bar, not where the expanded bars would
  /// end. Where the scrollable has no padding, the result matches
  /// [Scrollable.ensureVisible].
  ///
  /// The padding is read at the scrollable rather than at [context], because a
  /// scroll view that applies the padding itself removes it from its children.
  /// Positions are measured in the viewport, so a pinned sliver that already
  /// keeps content below the bars, as `slivers` pages have, is not counted
  /// twice.
  ///
  /// Only the nearest scrollable moves; unlike [Scrollable.ensureVisible],
  /// enclosing scroll views are left where they are. A scroll view whose axis
  /// does not run downward reveals exactly as [Scrollable.ensureVisible] does,
  /// including scrolling its ancestors.
  ///
  /// Animates over [duration] with [curve], or jumps when [duration] is zero.
  /// The returned future completes when the scroll ends, or at once when
  /// [context] has no scrollable or the widget is already in place.
  static Future<void> ensureVisible(
    BuildContext context, {
    double alignment = 0,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
  }) async {
    final scrollable = Scrollable.maybeOf(context);
    final target = context.findRenderObject();
    if (scrollable == null || target == null || !target.attached) return;
    final position = scrollable.position;
    if (position.axisDirection != AxisDirection.down) {
      await Scrollable.ensureVisible(
        context,
        alignment: alignment,
        duration: duration,
        curve: curve,
      );
      return;
    }
    final viewport = RenderAbstractViewport.maybeOf(target);
    if (viewport == null) return;
    final padding =
        scrollable.context
            .getInheritedWidgetOfExactType<MediaQuery>()
            ?.data
            .padding ??
        EdgeInsets.zero;
    final top = math.min(
      padding.top,
      _ShownTopScope.of(scrollable.context) ?? padding.top,
    );
    final revealed = viewport.getOffsetToReveal(target, 0);
    final travel =
        position.viewportDimension -
        revealed.rect.height -
        top -
        padding.bottom;
    final landing = top + travel * alignment;
    final offset = (revealed.offset + revealed.rect.top - landing).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((offset - position.pixels).abs() < precisionErrorTolerance) return;
    if (duration == Duration.zero) {
      position.jumpTo(offset);
      return;
    }
    await position.animateTo(offset, duration: duration, curve: curve);
  }

  /// Default navigation control row height.
  static const double topBarHeight = 44;

  /// Default clearance beneath the top navigation row.
  static const double topBarClearance = 12;

  @override
  State<PrismScaffold> createState() => _PrismScaffoldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<ScrollController>(
          'scrollController',
          scrollController,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<Future<dynamic> Function()>.has(
          'onRefresh',
          onRefresh,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismRefreshController>(
          'refreshController',
          refreshController,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToastController>(
          'toastController',
          toastController,
          defaultValue: null,
        ),
      )
      ..add(
        StringProperty(
          'refreshingAnnouncement',
          refreshingAnnouncement,
          defaultValue: null,
        ),
      )
      ..add(IntProperty('scrollDepth', scrollDepth, defaultValue: 0))
      ..add(StringProperty('historyTitle', historyTitle, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismMenu>(
          'titleMenu',
          titleMenu,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<Object?>>.has(
          'onTitleMenuSelected',
          onTitleMenuSelected,
        ),
      )
      ..add(FlagProperty('sheet', value: sheet, ifTrue: 'sheet'))
      ..add(
        DiagnosticsProperty<PrismNavigationBarStyle>(
          'navigationBarStyle',
          navigationBarStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismScaffoldStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'resizeToAvoidBottomInset',
          resizeToAvoidBottomInset,
          defaultValue: true,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'automaticallyImplyLeading',
          automaticallyImplyLeading,
          defaultValue: true,
        ),
      )
      ..add(IterableProperty<PrismToolbarContent>('toolbar', toolbar))
      ..add(StringProperty('overflowLabel', overflowLabel, defaultValue: null))
      ..add(IterableProperty<PrismMenuElement>('overflowMenu', overflowMenu))
      ..add(
        EnumProperty<PrismChromePlacement>(
          'placement',
          placement,
          defaultValue: null,
        ),
      )
      ..add(
        ColorProperty('backgroundColor', backgroundColor, defaultValue: null),
      )
      ..add(
        EnumProperty<PrismTabBarPlacement>(
          'tabBarPlacement',
          tabBarPlacement,
          defaultValue: PrismTabBarPlacement.automatic,
        ),
      )
      ..add(
        EnumProperty<PrismTabBarMinimizeBehavior>(
          'tabBarMinimizeBehavior',
          tabBarMinimizeBehavior,
          defaultValue: PrismTabBarMinimizeBehavior.never,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTabBarSearch>(
          'tabBarSearch',
          tabBarSearch,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<Widget Function(BuildContext, Widget)>.has(
          'tabBarBuilder',
          tabBarBuilder,
        ),
      )
      ..add(
        DiagnosticsProperty<Widget>(
          'tabBarAccessory',
          tabBarAccessory,
          defaultValue: null,
        ),
      )
      ..add(
        StringProperty(
          'showSidebarLabel',
          showSidebarLabel,
          defaultValue: null,
        ),
      )
      ..add(
        StringProperty(
          'hideSidebarLabel',
          hideSidebarLabel,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>('scrollEdge', scrollEdge, defaultValue: true),
      )
      ..add(
        DiagnosticsProperty<PrismScrollEdgeStyle>(
          'scrollEdgeStyle',
          scrollEdgeStyle,
          defaultValue: null,
        ),
      )
      ..add(
        IterableProperty<PrismEdge>('hiddenScrollEdges', hiddenScrollEdges),
      );
  }
}

class _PrismScaffoldState extends State<PrismScaffold>
    with TickerProviderStateMixin {
  bool? _sidebarHidden;
  late final _titleHeight = TitleRowHeight(
    vsync: this,
    onChanged: () {
      if (mounted) setState(() {});
    },
  );

  double _headerExtent = 0;

  final _tabs = <int, _HostedTab>{};
  int? _shownTab;
  PrismScaffold? _tabPage;
  PrismScaffold? _lastTabPage;
  int? _barTab;
  bool _hostBar = false;
  bool _barSwitched = false;
  ({ScrollMetrics? metrics, double hidden, bool revealed})? _barRestore;
  bool _tabRebuildScheduled = false;
  bool _framed = false;

  PrismScaffold get _page => _tabPage ?? widget;

  static const _blankPage = PrismScaffold(body: SizedBox.shrink());

  static const Set<_Slot> _barSlots = {
    _Slot.leading,
    _Slot.actions,
    _Slot.railBottom,
    _Slot.bottomBar,
    _Slot.bottomFlight,
  };

  late final _toasts = PrismToastController();
  final _reselection = PrismTabReselection();
  late final _minimization = NavigationBarMinimization(vsync: this);
  final _tabBarMinimization = TabBarMinimization();
  late final _accessory = TabBarAccessoryMotion(vsync: this);
  final _ownedSearchFocus = FocusNode(debugLabel: 'Prism tab bar search');
  late final _searchCurve = AnimationController.unbounded(vsync: this);
  late final _searchProgress = TabBarSearchProgress(_searchCurve);
  final _ownedSearchText = TextEditingController();
  final _searchKeys = SearchSuggestionsKeys();
  final _suggestionsPlace = SearchSuggestionsPlace();
  late final _searchLift = SearchLift(vsync: this);

  /// Whether the bar's row scrolls off with the page, over a search bar.
  bool _rowLeaves = false;
  late Animation<double> _barAway = _searchLift.fade;
  late Animation<double> _textAway = ReverseAnimation(_barAway);

  /// Scroll over which a leaving row fades, before it is over the clock.
  static const double _leavingFade = 36;

  void _setRowLeaves(bool leaves) {
    if (leaves == _rowLeaves) return;
    _rowLeaves = leaves;
    _barAway = leaves
        ? AnimationMax(
            _searchLift.fade,
            Animation.fromValueListenable(
              _layoutOffset,
              transformer: (offset) => (offset / _leavingFade).clamp(0, 1),
            ),
          )
        : _searchLift.fade;
    _textAway = ReverseAnimation(_barAway);
  }

  Object? _searcher;
  final _searchFieldRect = ValueNotifier<Rect?>(null);
  Rect? _searchFieldLaidOut;
  bool _searchOpen = false;
  int? _searchReturn;

  FocusNode get _searchFocus =>
      widget.tabBarSearch?.focusNode ?? _ownedSearchFocus;

  TextEditingController get _searchText =>
      widget.tabBarSearch?.controller ?? _ownedSearchText;

  SearchSuggestionsHost _searchHost({required bool open}) =>
      SearchSuggestionsHost(
        controller: _searchText,
        focusNode: _searchFocus,
        keys: _searchKeys,
        place: _suggestionsPlace,
        open: open,
        onChanged: (text) => widget.tabBarSearch?.onChanged?.call(text),
        onSubmitted: (text) => widget.tabBarSearch?.onSubmitted?.call(text),
      );

  void _onSearching(Object bar, {required bool searching}) {
    if (!mounted || (!searching && _searcher != bar)) return;
    _searcher = searching && _page.accessory is PrismSearchBar ? bar : null;
    springPrism(
      _searchLift,
      _searcher == null ? 0 : 1,
      SearchLift.spring,
      immediate: MediaQuery.maybeDisableAnimationsOf(context) ?? false,
    );
  }

  /// A page's search does not outlive a switch to another tab.
  void _dropSearch() {
    _searcher = null;
    _searchLift
      ..stop()
      ..value = 0;
  }

  void _reportSearchField(Rect? rect) {
    if (rect == _searchFieldLaidOut) return;
    _searchFieldLaidOut = rect;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFieldRect.value = _searchFieldLaidOut;
    });
  }

  /// Tells the subtree what search is doing; without a search of its own the
  /// scaffold passes on an enclosing one's.
  Widget _searchScope({required bool applies, required Widget child}) =>
      ListenableBuilder(
        listenable: Listenable.merge([_searchText, _searchFocus]),
        child: child,
        builder: (context, child) => PrismSearchScope(
          state: applies
              ? PrismSearchState(
                  isOpen: _searchOpen,
                  isFocused: _searchOpen && _searchFocus.hasFocus,
                  query: _searchText.text,
                  fieldRect: _searchFieldRect,
                  onClose: _closeSearch,
                  onFill: (text, {required submit}) =>
                      _searchHost(open: _searchOpen).fill(text, submit: submit),
                )
              : PrismSearchState.maybeOf(context),
          child: child!,
        ),
      );

  int _trackSearchReturn(PrismTabBar bar, int search) {
    if (bar.selectedIndex != search) return _searchReturn = bar.selectedIndex;
    if (_searchReturn case final kept?
        when kept != search && kept < bar.tabs.length) {
      return kept;
    }
    final ordinary = bar.tabs.indexWhere((tab) => tab.role == null);
    return _searchReturn = ordinary >= 0 ? ordinary : (search == 0 ? 1 : 0);
  }

  void _syncSearch(bool active, {required double keyboard}) {
    final reduced = prismReducedMotionOf(context);
    final progress = _searchProgress..keyboard = keyboard;
    if (active == _searchOpen) return;
    _searchOpen = active;
    final from = progress.value;
    progress.start(opening: active, keyboard: keyboard);
    _searchCurve.value = from;
    springPrism(
      _searchCurve,
      active ? 1 : 0,
      NativeMotion.keyboard,
      immediate: reduced,
    );
    final node = _searchFocus;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _searchOpen != active) return;
      if (active) {
        node.requestFocus();
      } else if (node.hasFocus) {
        node.unfocus();
      }
    });
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    final bar = widget.tabBar;
    final back = _searchReturn;
    if (bar is PrismTabBar && back != null && back < bar.tabs.length) {
      bar.onSelected?.call(back);
    }
  }

  Widget _tabBarSearchField(
    PrismTabBarSearch search, {
    required bool active,
    required PrismTab tab,
    required double tabIconSize,
    required Color tabIconColor,
    required bool closeLeading,
  }) {
    final colors = PrismTheme.colorsOf(context);
    final appearance =
        (PrismTheme.of(context).search ?? const PrismSearchStyle()).merge(
          search.style,
        );
    final fieldIconSize = appearance.iconSize ?? SearchMetrics.iconSize;
    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: ExcludeFocus(
          excluding: !active,
          child: ValueListenableBuilder<double>(
            valueListenable: _searchProgress,
            builder: (context, progress, _) {
              if (!active && progress <= 0) return const SizedBox.shrink();
              final shown = TabBarSearchProgress.contentOf(progress);
              return LayoutBuilder(
                builder: (context, box) {
                  final height = box.maxHeight;
                  final close = height * shown;
                  final gap = (box as SearchFieldConstraints).gap * shown;
                  final field = math.max<double>(0, box.maxWidth - close - gap);
                  final fieldLeft = closeLeading ? close + gap : 0.0;
                  Color fade(Color color) =>
                      color.withValues(alpha: color.a * shown);
                  final glyphX = lerpDouble(
                    box.maxWidth / 2,
                    fieldLeft + SearchMetrics.iconStart + fieldIconSize / 2,
                    progress,
                  )!;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: fieldLeft,
                        top: 0,
                        width: field,
                        height: height,
                        child: KeyedSubtree(
                          key: const ValueKey('tab-search-field'),
                          // Unfocuses when a pointer lifts, not lands, outside
                          // the field, so a tap on page content that is shown
                          // only while typing reaches it before it goes away.
                          child: TextFieldTapRegion(
                            onTapUpOutside: (_) => _searchFocus.unfocus(),
                            child: MediaQuery.withClampedTextScaling(
                              maxScaleFactor: math.max(
                                1,
                                (height - editorLinePadding) / editorFontSize,
                              ),
                              child: PrismSearchField(
                                controller: _searchText,
                                focusNode: _searchFocus,
                                placeholder: search.placeholder,
                                onChanged: search.onChanged,
                                onSubmitted: search.onSubmitted,
                                prefix: SizedBox(
                                  width:
                                      SearchMetrics.iconStart +
                                      fieldIconSize +
                                      SearchMetrics.iconEnd,
                                ),
                                style:
                                    (search.style ?? const PrismSearchStyle())
                                        .merge(
                                          PrismSearchStyle(
                                            showCancelButton: false,
                                            showClearButton: shown < 1
                                                ? false
                                                : null,
                                            height: height,
                                            textStyle: TextStyle(
                                              color: fade(
                                                appearance.textStyle?.color ??
                                                    colors.label,
                                              ),
                                            ),
                                            placeholderStyle: TextStyle(
                                              color: fade(
                                                appearance
                                                        .placeholderStyle
                                                        ?.color ??
                                                    colors.secondaryLabel,
                                              ),
                                            ),
                                            cursorColor: fade(
                                              appearance.cursorColor ??
                                                  PrismTheme.tintOf(context),
                                            ),
                                          ),
                                        ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (close > 0)
                        Positioned(
                          key: const ValueKey('tab-search-close'),
                          left: closeLeading
                              ? close / 2 - height / 2
                              : box.maxWidth - close / 2 - height / 2,
                          top: 0,
                          width: height,
                          height: height,
                          child: PrismPresence(
                            progress: AlwaysStoppedAnimation(shown),
                            contentBlur: 0,
                            materialize: false,
                            child: PrismPresenceGeometryScope(
                              geometry: _ScaledGeometry(shown),
                              child: PrismToolbar.group(
                                style: PrismToolbarStyle(
                                  glass: appearance.glass,
                                  optics: appearance.optics,
                                  blur: appearance.blur,
                                  height: height,
                                  inset: math.max(
                                    0,
                                    (height - SearchMetrics.actionWidth) / 2,
                                  ),
                                ),
                                items: [
                                  PrismToolbarItem(
                                    label: PrismLocalizations.of(context)
                                        .cancelSearchButtonLabel,
                                    icon: const Icon(
                                      CupertinoIcons.xmark,
                                      size: 17,
                                    ),
                                    onPressed: _closeSearch,
                                    extent: SearchMetrics.actionWidth,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        key: const ValueKey('tab-search-glyph'),
                        left: glyphX - 30,
                        top: 0,
                        width: 60,
                        height: height,
                        child: IgnorePointer(
                          child: Center(
                            child: IconTheme.merge(
                              data: IconThemeData(
                                size: lerpDouble(
                                  tabIconSize,
                                  fieldIconSize,
                                  progress,
                                ),
                                color: Color.lerp(
                                  tabIconColor,
                                  appearance.iconColor ?? colors.label,
                                  progress,
                                ),
                              ),
                              child: tab.icon,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  late final _statusBarTap = ScaffoldStatusBarTap(
    () =>
        _page.scrollController ??
        _tabs[_shownTab]?.statusBarTarget ??
        PrimaryScrollController.maybeOf(context),
    () => View.of(context).viewId,
    onScrollToTop: _tabBarMinimization.expand,
  );
  final _refreshKey = GlobalKey<PrismRefreshLayerState>();
  final GlobalKey _railLeadingKey = GlobalKey();
  final _refreshBoundary = ValueNotifier<Rect>(Rect.zero);
  final _shownTop = _ShownTop();
  final _refreshDisplacement = ValueNotifier<double>(0);

  bool? _edgeOn;
  ScrollController? _shownController;

  late final _edgePresence =
      AnimationController(
        vsync: this,
        duration: PrismScaffold.scrollEdgeFadeDuration,
        value: _page.scrollEdge ? 1 : 0,
      )..addStatusListener((status) {
        if (status.isDismissed && mounted) setState(() {});
      });
  late final _edgeStrength = CurvedAnimation(
    parent: _edgePresence,
    curve: Curves.easeInOutCubic,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_statusBarTap);
    SystemChromeListener.instance.island.addListener(_islandChanged);
    _reselection.addListener(_reselectTab);
  }

  void _reselectTab() => _tabs[_shownTab]?.reselection.reselect();

  void _islandChanged() {
    if (mounted) setState(() {});
  }

  ({double target, double height, PrismScrollEdgeStyle style}) _compactEdge(
    BuildContext context,
    EdgeInsets viewPadding, {
    required bool statusBarAboveContent,
  }) {
    final island = PrismSystemChrome.isolatedOf(context)
        ? null
        : SystemChromeListener.instance.island.value;
    final target = !statusBarAboveContent
        ? 0.0
        : island != null
        ? island.bottom + math.max(0.0, island.top)
        : viewPadding.top;
    final extension = math.min(
      PrismScrollEdgeStyle.resolve(context, _page.scrollEdgeStyle).extension ??
          PrismScrollEdgeStyle.defaultExtension,
      target,
    );
    return (
      target: target,
      height: target - extension,
      style: (_page.scrollEdgeStyle ?? const PrismScrollEdgeStyle()).copyWith(
        variant: PrismScrollEdgeVariant.soft,
        extension: extension,
      ),
    );
  }

  void _trackPage({required bool switched}) {
    if (!_barReady) return;
    final page = _page;
    final controller = page.scrollController;
    final edge = page.scrollEdge;
    final wasEdge = _edgeOn;
    final changedController = controller != _shownController;
    _shownController = controller;
    _edgeOn = edge;
    if (wasEdge == null) return;
    if (changedController && !switched) _scheduleResync();
    if (wasEdge == edge) return;
    if (switched || prismReducedMotionOf(context)) {
      _edgePresence.value = edge ? 1 : 0;
    } else if (edge) {
      _edgePresence.forward();
    } else {
      _edgePresence.reverse();
    }
  }

  bool _prepareTabs() {
    final pages = widget.tabs;
    for (final index in [
      ..._tabs.keys.where((i) => pages == null || i >= pages.length),
    ]) {
      final removed = _tabs.remove(index)!;
      SchedulerBinding.instance.addPostFrameCallback((_) => removed.dispose());
    }
    if (pages == null) {
      if (_barTab != null) _barSwitched = true;
      _tabPage = null;
      _lastTabPage = null;
      _barTab = null;
      _hostBar = false;
      _barRestore = null;
      _shownTab = null;
      _barReady = true;
      return false;
    }
    final selected = (widget.tabBar! as PrismTabBar).selectedIndex;
    assert(selected < pages.length, 'The selected tab needs a page in tabs.');
    final tab = _tabs.putIfAbsent(selected, () => _openTab(selected));
    final declared = _declaredPage(selected);
    final ready = declared != null || tab.settled;
    if (_shownTab != null && _shownTab != selected && !ready) {
      if (_hostBar) _tabPage = widget;
      return false;
    }
    final switched = _shownTab != null && _shownTab != selected;
    if (_shownTab != selected) {
      if (_tabs[_shownTab] case final previous?) {
        previous
          ..headerExtent = _headerExtent
          ..barHidden = _minimization.hiddenFraction
          ..barRevealed = _minimization.isRevealed
          ..tabBarMinimized = _tabBarMinimization.isMinimized;
      }
      _shownTab = selected;
      final metrics = tab.source.currentState?._drivingMetrics;
      _headerExtent = tab.headerExtent;
      _barRestore = (
        metrics: metrics,
        hidden: tab.barHidden,
        revealed: tab.barRevealed,
      );
      _tabBarMinimization.restore(tab.tabBarMinimized);
      _applyScroll(metrics);
      _barSwitched = true;
    }
    var barSwitched = false;
    if (ready) {
      _hostBar = declared == null;
      if (_barTab != selected) {
        _barTab = selected;
        _barSwitched = barSwitched = true;
      }
    }
    final page = declared ?? (tab.settled || _hostBar ? widget : _lastTabPage);
    _barReady = page != null;
    _tabPage = page ?? _blankPage;
    if (page != null) _lastTabPage = page;
    return switched || barSwitched;
  }

  bool _barReady = true;

  int? get _selectedTab => widget.tabs == null
      ? null
      : (widget.tabBar! as PrismTabBar).selectedIndex;

  PrismScaffold? _declaredPage(int index) => switch (widget.tabs?[index]) {
    final PrismScaffold page when page.tabs == null && page.tabBar == null =>
      page,
    _ => _tabs[index]?.page,
  };

  _HostedTab _openTab(int index) {
    final tab = _HostedTab();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      tab.settled = true;
      if (mounted && tab.page == null && index == _selectedTab) setState(() {});
    });
    return tab;
  }

  void _scheduleTabRebuild() {
    if (_tabRebuildScheduled || !mounted) return;
    _tabRebuildScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _tabRebuildScheduled = false;
        if (mounted) setState(() {});
      })
      ..ensureVisualUpdate();
  }

  void _report(int index, PrismScaffold? page) {
    final tab = _tabs[index];
    if (tab == null || identical(tab.page, page)) return;
    tab.page = page;
    if ((index == _shownTab && !identical(page, _tabPage)) ||
        (index == _selectedTab && index != _shownTab)) {
      _scheduleTabRebuild();
    }
  }

  void _unreport(int index, PrismScaffold page) {
    if (_tabs[index] case final tab? when identical(tab.page, page)) {
      tab.pagePrimary = null;
      _report(index, null);
    }
  }

  void _tabHeaderExtent(int index, double extent) {
    final tab = _tabs[index];
    if (tab == null || !mounted) return;
    tab.headerExtent = extent;
    if (index != _shownTab || extent == _headerExtent) return;
    setState(() => _headerExtent = extent);
    _syncTitle();
  }

  ({_PrismScaffoldState host, int index, PrismScaffold page})? _hosting;

  _TabSlot? _hostingSlot(BuildContext context) {
    final slot = context.dependOnInheritedWidgetOfExactType<_TabSlot>();
    if (slot == null ||
        widget.tabs != null ||
        widget.tabBar != null ||
        context.findAncestorStateOfType<_PrismScaffoldState>() != slot.host) {
      return null;
    }
    final route = ModalRoute.of(context);
    return route == null || route == slot.route || route.isFirst ? slot : null;
  }

  Widget _hostedBuild(_TabSlot slot) {
    if (kDebugMode) {
      final route = ModalRoute.of(context);
      if (route != null && route != slot.route && !route.isCurrent) {
        slot.host._debugWarnCoveredTab();
      }
    }
    final previous = _hosting;
    if (previous != null &&
        (previous.host != slot.host || previous.index != slot.index)) {
      _leaveHost();
    }
    _hosting = (host: slot.host, index: slot.index, page: widget);
    slot.host._tabs[slot.index]?.pagePrimary = PrimaryScrollController.maybeOf(
      context,
    );
    slot.host._report(slot.index, widget);
    return _content();
  }

  bool _debugWarnedCoveredTab = false;

  void _debugWarnCoveredTab() {
    if (_debugWarnedCoveredTab) return;
    _debugWarnedCoveredTab = true;
    debugPrint(
      'PrismScaffold: a page was pushed on the navigator inside a tab of a '
      "PrismScaffold with tabs. The host draws the bar of each tab's first "
      'screen only, so that bar stays over the pushed page. Push pages opened '
      'from a tab on the root navigator, above the whole tab layout; with '
      'go_router, give those routes parentNavigatorKey: rootNavigatorKey.',
    );
  }

  void _leaveHost() {
    if (_hosting case (:final host, :final index, :final page)) {
      host._unreport(index, page);
    }
    _hosting = null;
  }

  final _sources = <_PrismScrollSourceState>{};
  final _sourceClaims = Expando<bool>('PrismScrollSource');
  bool _resyncScheduled = false;

  bool _drives(Notification notification, int depth) =>
      _sourceClaims[notification] ?? depth == _page.scrollDepth;

  void _sourceActivated(_PrismScrollSourceState source) {
    if (_tabs.values.any((tab) => tab.source.currentState == source)) return;
    _scheduleResync();
  }

  void _scheduleResync() {
    if (_resyncScheduled) return;
    _resyncScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _resyncScheduled = false;
        if (mounted) _resyncScroll();
      })
      ..ensureVisualUpdate();
  }

  ScrollMetrics? _drivingMetrics() {
    for (final source in _sources) {
      if (source._active) return source._drivingMetrics;
    }
    final position = switch (_page.scrollController?.positions) {
      final positions? when positions.length == 1 => positions.single,
      _ => null,
    };
    return position != null &&
            position.axis == Axis.vertical &&
            position.hasContentDimensions &&
            position.hasPixels &&
            position.hasViewportDimension
        ? position
        : null;
  }

  void _resyncScroll() {
    final metrics = _drivingMetrics();
    _minimization.reset(metrics);
    if (metrics != null) _tabBarMinimization.restoreAtEdge(metrics);
    _applyScroll(metrics);
    _syncTitle();
  }

  void _applyScroll(ScrollMetrics? metrics) {
    final beyondTop = metrics?.beyondTop ?? 0;
    _scrollOffset.value = math.max<double>(0, beyondTop);
    _overscroll.value = math.max<double>(0, -beyondTop);
    _layoutOffset.value = math.min(_scrollOffset.value, _layoutCap);
    _scrollRemaining.value = math.max<double>(0, metrics?.beyondBottom ?? 0);
  }

  final _scrollOffset = ValueNotifier<double>(0);

  final _overscroll = ValueNotifier<double>(0);

  final _scrollRemaining = ValueNotifier<double>(0);

  final _bottomBarExtent = ValueNotifier<double>(0);

  final _layoutOffset = ValueNotifier<double>(0);
  double _layoutCap = double.infinity;

  bool _onScroll(ScrollMetrics metrics, {bool dimensionsChanged = false}) {
    if (metrics.axis == Axis.vertical &&
        SchedulerBinding.instance.schedulerPhase !=
            SchedulerPhase.persistentCallbacks) {
      _minimization.update(metrics, dimensionsChanged: dimensionsChanged);
      _scrollOffset.value = math.max<double>(0, metrics.beyondTop);
      _overscroll.value = math.max<double>(0, -metrics.beyondTop);
      _layoutOffset.value = math.min(_scrollOffset.value, _layoutCap);
      _scrollRemaining.value = math.max<double>(0, metrics.beyondBottom);
      _syncTitle();
    }
    return false;
  }

  GlobalKey<State<StatefulWidget>> _sharedTitleKey = GlobalKey();
  int? _sharedTitleOwner;
  late final _titleMotion = Listenable.merge([_largeFade, _inlineFade]);
  late final _largeFade = RetargetablePrismSpring(vsync: this);
  late final _inlineFade = RetargetablePrismSpring(vsync: this);
  late final _titlePresence = RetargetablePrismSpring(vsync: this)
    ..addStatusListener((status) {
      if (status.isAnimating || !mounted || _titleShown != false) return;
      if (_lastTitle != null) setState(() => _lastTitle = null);
    });
  bool? _titleShown;
  ({Widget title, Widget? subtitle})? _lastTitle;
  bool _collapsed = false;
  double _collapseAt = double.infinity;
  bool _dragged = false;

  void _snapLargeTitle(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return;
    switch (notification) {
      case ScrollStartNotification(dragDetails: _?):
        _dragged = true;
      case ScrollEndNotification(:final context?) when _dragged:
        _dragged = false;
        SchedulerBinding.instance
          ..addPostFrameCallback((_) {
            if (!context.mounted) return;
            final position = context
                .findAncestorStateOfType<ScrollableState>()
                ?.position;
            if (position != null) _settleLargeTitle(position);
          })
          ..scheduleFrame();
      default:
    }
  }

  void _settleLargeTitle(ScrollPosition position) {
    if (!mounted ||
        _page.header != null ||
        !_collapseAt.isFinite ||
        position.isScrollingNotifier.value ||
        prismReducedMotionOf(context)) {
      return;
    }
    if (largeTitleSnapTarget(position, _collapseAt) case final target?) {
      position.animateTo(
        target,
        duration: largeTitleSnapDuration,
        curve: largeTitleSnapCurve,
      );
    }
  }

  void _syncTitle() {
    final collapsed =
        _scrollOffset.value > 0 && _scrollOffset.value >= _collapseAt;
    if (collapsed == _collapsed) return;
    _collapsed = collapsed;
    final navigation =
        (PrismTheme.of(context).navigationBar ??
                const PrismNavigationBarStyle())
            .merge(_page.navigationBarStyle);
    animateNavigationTitle(
      large: _largeFade,
      inline: _inlineFade,
      style: navigation,
      collapsed: collapsed,
      immediate: prismReducedMotionOf(context),
      isMounted: () => mounted,
    );
  }

  late final _reveal = RetargetablePrismSpring(vsync: this)
    ..value = 1
    ..addStatusListener((status) {
      if (status.isCompleted || status.isDismissed) setState(() {});
    });

  void _setSidebarHidden(bool hidden) {
    if (_sidebarHidden == null && !hidden) _reveal.value = 0;
    setState(() => _sidebarHidden = hidden);
    springPrism(
      _reveal,
      hidden ? 0 : 1,
      NativeSidebar.spring,
      immediate: prismReducedMotionOf(context),
    );
  }

  @override
  void dispose() {
    _leaveHost();
    PrismToolbarFlightOwner.release(_flightRoute, this);
    SystemChromeListener.instance.island.removeListener(_islandChanged);
    _refreshDisplacement.dispose();
    _refreshBoundary.dispose();
    if (_framed) {
      _titleHeight.dispose();
      _edgeStrength.dispose();
      _edgePresence.dispose();
      _reveal.dispose();
      _largeFade.dispose();
      _titlePresence.dispose();
      _inlineFade.dispose();
      _minimization.dispose();
      _accessory.dispose();
      _searchProgress.dispose();
      _searchCurve.dispose();
      _searchLift.dispose();
    }
    _scrollOffset.dispose();
    _overscroll.dispose();
    _layoutOffset.dispose();
    _tabBarMinimization.dispose();
    _ownedSearchFocus.dispose();
    _ownedSearchText.dispose();
    _searchFieldRect.dispose();
    _scrollRemaining.dispose();
    _bottomBarExtent.dispose();
    WidgetsBinding.instance.removeObserver(_statusBarTap);
    _reselection.dispose();
    for (final tab in _tabs.values) {
      tab.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hostingSlot(context) case final slot?) return _hostedBuild(slot);
    _leaveHost();
    final switched = _prepareTabs();
    _framed = true;
    _trackPage(switched: switched);
    PrismNavigationHistory.declare(context, _page.historyTitle);
    if (PrismSystemChrome.scopeOf(context) case final scope?) {
      return _fitted(context, scope.chrome, addFeatures: false);
    }
    return ValueListenableBuilder<PrismSystemChromeData?>(
      valueListenable: PrismSystemChrome.listenable,
      builder: (context, system, _) =>
          _fitted(context, system, addFeatures: true),
    );
  }

  Widget _fitted(
    BuildContext context,
    PrismSystemChromeData? system, {
    required bool addFeatures,
  }) {
    if (!widget.sheet || widget.placement != null) {
      return _build(context, system, addFeatures: addFeatures);
    }
    final viewPadding = PrismChrome.viewPaddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final clear =
            prismSystemChromePlacement(viewPadding, system).isRail &&
            prismSheetClearsRail(
              sheetWidth: constraints.maxWidth,
              windowWidth: MediaQuery.widthOf(context),
              viewPadding: viewPadding,
            );
        return MediaQuery.removeViewPadding(
          context: context,
          removeLeft: clear,
          removeRight: clear,
          child: Builder(
            builder: (context) => _build(
              context,
              system,
              addFeatures: addFeatures,
              clearOfRail: clear,
            ),
          ),
        );
      },
    );
  }

  Widget _build(
    BuildContext context,
    PrismSystemChromeData? system, {
    required bool addFeatures,
    bool clearOfRail = false,
  }) {
    final size = MediaQuery.sizeOf(context);
    final inherited = PrismChrome.viewPaddingOf(context);
    final viewPadding = clearOfRail
        ? inherited.copyWith(left: 0, right: 0)
        : inherited;
    final resolved =
        widget.placement ??
        (clearOfRail
            ? PrismChromePlacement.bottom
            : prismSystemChromePlacement(viewPadding, system));
    final rail = resolved.isRail;
    final compactHeight = prismCompactHeight(size, system);
    final compactRail = rail && compactHeight;
    final explicitDock = switch (widget.tabBarPlacement) {
      PrismTabBarPlacement.bottom ||
      PrismTabBarPlacement.top ||
      PrismTabBarPlacement.leading ||
      PrismTabBarPlacement.trailing => widget.tabBarPlacement,
      _ => null,
    };
    final verticalTabs = explicitDock == null
        ? rail
        : explicitDock == PrismTabBarPlacement.leading ||
              explicitDock == PrismTabBarPlacement.trailing;
    final compactTabBar =
        compactHeight &&
        (explicitDock == null ||
            explicitDock == PrismTabBarPlacement.bottom && !rail);
    final scaffoldStyle =
        (PrismTheme.of(context).scaffold ?? const PrismScaffoldStyle()).merge(
          widget.style,
        );
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    final regular = switch (system?.horizontalSizeClass) {
      PrismSizeClass.regular => true,
      PrismSizeClass.compact => false,
      null => size.width >= 700,
    };
    final tabBar = widget.tabBar;
    final sidebarTabs =
        widget.tabBarPlacement == PrismTabBarPlacement.sidebar &&
            regular &&
            tabBar is PrismTabBar
        ? tabBar
        : null;
    final overlaySidebar = !rail && size.width < size.height;
    final sidebarHidden = _sidebarHidden ?? overlaySidebar;
    final sidebar =
        sidebarTabs != null &&
        (!sidebarHidden || (_sidebarHidden != null && _reveal.value > 0));
    final sidebarToggle = sidebarTabs != null && sidebarHidden;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sidebarLeft = !(resolved == PrismChromePlacement.leftRail) && !rtl;

    final occlusions = [
      for (final region in system?.occlusions ?? const <PrismReservedRegion>[])
        if (region.active) region.frame,
    ];
    final padding = _ChromeLayout.withRail(viewPadding, resolved);
    final actionsTop = _ChromeLayout.railActionsTop(
      size,
      padding,
      resolved,
      occlusions,
      reported: system != null,
      compactHeight: compactHeight,
    );
    final railBottom = _ChromeLayout.railBottomOf(
      size,
      padding,
      resolved,
      occlusions,
      compactHeight: compactHeight,
    );
    final corner = rail || widget.sheet
        ? null
        : prismTopChromeCorner(size, occlusions);
    final searchBar = tabBar is PrismTabBar ? tabBar : null;
    final searchIndex =
        searchBar?.tabs.indexWhere((tab) => tab.role == PrismTabRole.search) ??
        -1;
    assert(
      widget.tabBarSearch == null || searchIndex >= 0,
      'tabBarSearch needs a PrismTabBar with a PrismTabRole.search tab.',
    );
    final searchRail = rail && explicitDock == null;
    final searchApplies =
        widget.tabBarSearch != null &&
        searchBar != null &&
        searchIndex >= 0 &&
        sidebarTabs == null &&
        !searchBar.tabs.any((tab) => tab.role == PrismTabRole.prominent) &&
        (verticalTabs ? searchRail : explicitDock != PrismTabBarPlacement.top);
    final searchReturn = searchBar != null && searchIndex >= 0
        ? _trackSearchReturn(searchBar, searchIndex)
        : null;
    final searchActive =
        searchApplies && searchBar.selectedIndex == searchIndex;
    _syncSearch(searchActive, keyboard: keyboard);
    final searchShown =
        searchApplies && (searchActive || _searchProgress.value > 0);
    final showTabBar =
        tabBar != null &&
        sidebarTabs == null &&
        (verticalTabs ||
            explicitDock == PrismTabBarPlacement.top ||
            keyboard == 0 ||
            searchShown);
    final minimizesTabBar =
        tabBar != null &&
        sidebarTabs == null &&
        !verticalTabs &&
        explicitDock != PrismTabBarPlacement.top;
    _tabBarMinimization.configure(
      minimizesTabBar && !searchActive
          ? widget.tabBarMinimizeBehavior
          : PrismTabBarMinimizeBehavior.never,
    );
    final searchStyle = searchApplies
        ? (PrismTheme.of(context).tabBar ?? const PrismTabBarStyle())
              .merge(searchBar.style)
              .resolve(PrismColorResolver.of(context))
        : null;
    final searchIconSize = searchStyle == null
        ? 0.0
        : TabBarMetrics.of(
            context,
            searchStyle,
            searchBar!.tabs,
            vertical: verticalTabs,
            compactHeight: compactTabBar,
          ).iconSize;
    final searchIconColor =
        searchStyle?.unselectedColor ?? PrismTheme.colorsOf(context).label;
    final tabBarSearch = searchApplies
        ? TabBarSearchChrome(
            search: searchIndex,
            active: searchActive,
            previous: searchReturn!,
            onClose: _closeSearch,
            progress: _searchProgress,
          )
        : null;
    final accessoryKind = widget.tabBarAccessory == null
        ? null
        : tabBar == null ||
              sidebarTabs != null ||
              (explicitDock != null &&
                  explicitDock != PrismTabBarPlacement.bottom)
        ? TabBarAccessoryKind.detached
        : verticalTabs
        ? TabBarAccessoryKind.rail
        : TabBarAccessoryKind.bar;
    final accessoryShown = switch (accessoryKind) {
      null => false,
      TabBarAccessoryKind.bar || TabBarAccessoryKind.rail => showTabBar,
      TabBarAccessoryKind.detached => keyboard == 0,
    };
    final accessoryBar = tabBar is PrismTabBar ? tabBar : null;
    final tabBarSides = _ChromeLayout.tabBarSides(
      padding,
      compactHeight: compactTabBar,
    );
    final tabBarRow = verticalTabs || explicitDock == PrismTabBarPlacement.top
        ? null
        : math.max<double>(
            0,
            size.width -
                padding.left -
                padding.right -
                (scaffoldStyle.tabBarMargin
                        ?.resolve(Directionality.of(context))
                        .horizontal ??
                    tabBarSides.left + tabBarSides.right),
          );

    final railToolbar = prismToolbarStyleFor(
      context,
      PrismToolbarSize.bottom,
      compactRail: compactRail,
    );
    final leadingSplit = ScaffoldToolbars.byAxis(
      prismToolbarAt(_page.toolbar, PrismToolbarPlacement.topLeading),
      rail: rail,
    );
    final leadingContent = leadingSplit.vertical;
    final barLeading = leadingSplit.horizontal;
    final overflowLabel =
        _page.overflowLabel ?? PrismLocalizations.of(context).moreButtonLabel;
    final overflowIcon = PrismTheme.of(context).toolbar?.overflowIcon;
    List<PrismToolbarContent> trailingFolding(
      Set<PrismToolbarItem> fold, [
      List<PrismToolbarItem> elsewhere = const [],
    ]) => prismToolbarOverflow(
      _page._trailingContent,
      label: overflowLabel,
      icon: overflowIcon,
      fold: fold,
      elsewhere: elsewhere,
      menu: _page.overflowMenu,
      joins: true,
    );
    final trailing = trailingFolding(const {});
    final trailingSplit = ScaffoldToolbars.byAxis(trailing, rail: rail);
    final barActions = trailingSplit.horizontal;
    final principal = prismToolbarAt(
      _page.toolbar,
      PrismToolbarPlacement.principal,
    );
    final leadingWidget =
        _page.leading ??
        (widget.automaticallyImplyLeading ? _impliedLeading(context) : null);
    final barOwner = _hostBar ? null : _barTab;
    if (barOwner != _sharedTitleOwner) {
      _sharedTitleOwner = barOwner;
      _sharedTitleKey = GlobalKey();
    }
    Widget ownBar(Widget child) =>
        KeyedSubtree(key: ValueKey<int?>(barOwner), child: child);
    final pageLeading = leadingContent.isEmpty
        ? leadingWidget
        : rail
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingWidget != null) ...[
                leadingWidget,
                const SizedBox(height: _ChromeLayout._railGap),
              ],
              PrismToolbar(
                content: leadingContent,
                style: railToolbar,
                axis: Axis.vertical,
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingWidget != null) ...[
                leadingWidget,
                const SizedBox(width: 8),
              ],
              Flexible(
                child: PrismToolbar(
                  content: leadingContent,
                  style: prismToolbarStyleFor(
                    context,
                    PrismToolbarSize.navigation,
                  ),
                ),
              ),
            ],
          );
    final leading = pageLeading == null
        ? null
        : ownBar(
            compactRail
                ? PrismTheme(
                    data: PrismTheme.of(context).copyWith(
                      toolbar: prismCompactRailToolbar.merge(
                        PrismTheme.of(context).toolbar,
                      ),
                    ),
                    child: pageLeading,
                  )
                : pageLeading,
          );
    final suppliedTitle = principal.isEmpty
        ? _page.title
        : PrismToolbar(
            content: principal,
            style: prismToolbarStyleFor(context, PrismToolbarSize.navigation),
          );
    final fadesTitle = _page.largeTitle == null && _page.header == null;
    final controlsHoldRow =
        (!rail && leading != null) ||
        _page.trailing != null ||
        sidebarTabs != null ||
        (!rail && prismToolbarHasContent(trailingSplit.vertical)) ||
        prismToolbarHasContent(barLeading) ||
        prismToolbarHasContent(barActions);
    final titleShown = suppliedTitle != null;
    final titleChanged = _titleShown != titleShown;
    final titleSnaps =
        _titleShown == null ||
        !controlsHoldRow ||
        !fadesTitle ||
        _barSwitched ||
        prismReducedMotionOf(context);
    if (titleShown) {
      _lastTitle = (title: suppliedTitle, subtitle: _page.subtitle);
    } else if (!fadesTitle ||
        !controlsHoldRow ||
        ((titleChanged || _barSwitched) && titleSnaps)) {
      _lastTitle = null;
    }
    final leavingTitle = titleShown ? null : _lastTitle;
    final rowGone = !titleShown && !controlsHoldRow && fadesTitle;
    final shownTitle = suppliedTitle ?? leavingTitle?.title;
    final subtitle = titleShown ? _page.subtitle : leavingTitle?.subtitle;
    if ((titleChanged || _barSwitched) && _barReady) {
      _titleShown = titleShown;
      final style =
          (PrismTheme.of(context).navigationBar ??
                  const PrismNavigationBarStyle())
              .merge(_page.navigationBarStyle);
      springPrism(
        _titlePresence,
        titleShown ? 1 : 0,
        (titleShown
                ? style.revealSpring ?? PrismNavigationBarStyle.titleSpring
                : style.hideSpring ?? PrismNavigationBarStyle.titleHideSpring)
            .description,
        immediate: titleSnaps,
        precision: .005,
      );
    }

    final railBottomItems = rail
        ? ScaffoldToolbars.byAxis([
            for (final placement in const [
              PrismToolbarPlacement.bottomLeading,
              PrismToolbarPlacement.bottom,
              PrismToolbarPlacement.bottomTrailing,
            ])
              ...prismToolbarAt(_page.toolbar, placement),
          ], rail: true).vertical
        : const <PrismToolbarContent>[];
    List<PrismToolbarContent> bottomAt(PrismToolbarPlacement placement) => [
      for (final entry in prismToolbarAt(_page.toolbar, placement))
        if (!railBottomItems.contains(entry)) entry,
    ];
    final bottomLeading = bottomAt(PrismToolbarPlacement.bottomLeading);
    final bottomCenter = bottomAt(PrismToolbarPlacement.bottom);
    final bottomTrailing = bottomAt(PrismToolbarPlacement.bottomTrailing);
    final bottomBar =
        bottomLeading.isEmpty && bottomCenter.isEmpty && bottomTrailing.isEmpty
        ? _page.bottomBar
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BottomToolbar(
                leading: bottomLeading,
                center: bottomCenter,
                trailing: bottomTrailing,
              ),
              if (_page.bottomBar != null) ...[
                const SizedBox(height: 8),
                _page.bottomBar!,
              ],
            ],
          );
    final railLeading = rail && leading != null
        ? (compactRail
                  ? _ChromeLayout._compactRailWidth
                  : _ChromeLayout._railWidth) +
              _ChromeLayout._railGap
        : 0;
    final (top: content, bottom: railBottomContent) = rail
        ? ScaffoldToolbars.foldRail(
            this.context,
            railBottom - actionsTop - railLeading,
            top: trailingFolding,
            bottom: railBottomItems,
            bottomAlone: (fold) => prismToolbarOverflow(
              railBottomItems,
              label: overflowLabel,
              icon: overflowIcon,
              fold: fold,
            ),
            tabs: showTabBar && explicitDock == null ? tabBar : null,
            railGap: _ChromeLayout._railGap,
            searchCircle: searchApplies,
            compactHeight: compactHeight,
          )
        : (top: trailingSplit.vertical, bottom: const <PrismToolbarContent>[]);
    final route = ModalRoute.of(context);
    final isolated = PrismSystemChrome.isolatedOf(context);
    final outermost =
        !isolated &&
        this.context.findAncestorStateOfType<_PrismScaffoldState>() == null;
    final fliesToolbar =
        route is PageRoute &&
        route.maintainState &&
        route.opaque &&
        !route.fullscreenDialog &&
        !widget.sheet &&
        outermost;
    if (!fliesToolbar || !identical(route, _flightRoute)) {
      PrismToolbarFlightOwner.release(_flightRoute, this);
      _flightRoute = null;
    }
    final routeToolbarMotion =
        fliesToolbar && PrismToolbarFlightOwner.claim(route, this);
    if (routeToolbarMotion) _flightRoute = route;
    Widget routeFlight(
      PrismToolbarFlightSlot slot, {
      required bool flies,
      required Widget child,
    }) => fliesToolbar
        ? prismToolbarRouteFlight(
            slot: slot,
            spacing: prismToolbarMergeSpacing,
            flies: routeToolbarMotion && flies,
            child: child,
          )
        : child;
    final leadingFlies =
        ScaffoldToolbars.canFlyLeading(leadingWidget) &&
        ScaffoldToolbars.canFlyToolbar(leadingContent);
    final actionsFly = ScaffoldToolbars.canFlyToolbar(content);
    final railBottomToolbar = railBottomContent.isEmpty
        ? null
        : PrismToolbar(
            content: railBottomContent,
            style: railToolbar,
            axis: Axis.vertical,
          );
    final routeRailBottom = rail && (fliesToolbar || railBottomToolbar != null)
        ? routeFlight(
            PrismToolbarFlightSlot.railBottom,
            flies: ScaffoldToolbars.canFlyToolbar(railBottomContent),
            child: railBottomToolbar == null
                ? const SizedBox.shrink()
                : ownBar(railBottomToolbar),
          )
        : null;
    final routeBottom = routeFlight(
      PrismToolbarFlightSlot.bottom,
      flies:
          ScaffoldToolbars.canFlyToolbar([
            ...bottomLeading,
            ...bottomCenter,
            ...bottomTrailing,
          ]) &&
          ScaffoldToolbars.canFlyBottomBar(_page.bottomBar),
      child: bottomBar == null ? const SizedBox.shrink() : ownBar(bottomBar),
    );
    final railHead = rail && leadingFlies ? leading : null;
    final routeLeading = rail
        ? (leadingFlies ? null : leading)
        : fliesToolbar || leading != null
        ? routeFlight(
            PrismToolbarFlightSlot.leading,
            flies: leadingFlies,
            child: leading ?? const SizedBox.shrink(),
          )
        : null;
    final topControlSize = rail || corner != null
        ? PrismToolbarSize.bottom
        : PrismToolbarSize.navigation;
    final actions = ownBar(
      rail
          ? PrismToolbar(
              key: const ValueKey('top-actions'),
              content: content,
              style: railToolbar,
              axis: Axis.vertical,
            )
          : ScaffoldActions(
              toolbarKey: const ValueKey('top-actions'),
              style:
                  prismToolbarStyleFor(
                    context,
                    topControlSize,
                    duoRow: corner != null,
                  ).copyWith(
                    itemTransition: rowGone ? PrismTransition.identity : null,
                  ),
              folding: trailingFolding,
            ),
    );
    final routeActions = rail
        ? routeFlight(
            PrismToolbarFlightSlot.rail,
            flies: actionsFly,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (railHead != null) ...[
                  ConstrainedBox(
                    key: _railLeadingKey,
                    constraints: const BoxConstraints(
                      maxWidth: _ChromeLayout._railWidth,
                    ),
                    child: railHead,
                  ),
                  const SizedBox(height: _ChromeLayout._railGap),
                ],
                Flexible(
                  child: PrismToolbarAnchor(
                    control: railHead == null ? null : _railLeadingKey,
                    child: actions,
                  ),
                ),
              ],
            ),
          )
        : routeFlight(
            PrismToolbarFlightSlot.trailing,
            flies: actionsFly,
            child: PrismToolbarAnchor(trailing: true, child: actions),
          );
    final features = addFeatures
        ? system?.displayFeatures ?? const []
        : const <DisplayFeature>[];
    final declared =
        (PrismTheme.of(context).navigationBar ??
                const PrismNavigationBarStyle())
            .merge(_page.navigationBarStyle)
            .resolve(PrismColorResolver.of(context));
    final pageSearch = _page.accessory is PrismSearchBar;
    final rowLeaves =
        pageSearch &&
        (rail || leading == null) &&
        sidebarTabs == null &&
        _page.header == null &&
        _page.largeTitle != null &&
        (declared.titleDisplayMode ?? PrismTitleDisplayMode.automatic) ==
            PrismTitleDisplayMode.automatic;
    if (_barSwitched && _searcher != null) _dropSearch();
    _setRowLeaves(rowLeaves);
    final merged = rowLeaves
        ? declared.copyWith(
            titleDisplayMode: PrismTitleDisplayMode.inlineLarge,
            minimizationBehavior: PrismMinimizationBehavior.never,
          )
        : declared;
    final horizontalDuo =
        !rail &&
        (clearOfRail ||
            corner != null ||
            prismSystemChromePlacement(viewPadding, system).isRail);
    final titles = PrismNavigationTitles(
      title: shownTitle,
      largeTitle: rail && principal.isNotEmpty ? null : _page.largeTitle,
      style: merged,
      rail: rail,
      horizontalDuo: horizontalDuo,
      sheet: widget.sheet,
      compactHeight: compactHeight,
      menu: _page.titleMenu,
      customTitle:
          shownTitle is PrismTitle ||
          principal.isNotEmpty ||
          _page.header != null,
    );
    final inlineTitle = titles.inRow;
    final expandedTitle = titles.expanded;
    final largeInRow = titles.largeInRow != null;
    final navigation = resolveNavigationMinimization(
      merged,
      rail: rail,
      hasTitle:
          _page.header == null &&
          (inlineTitle != null || expandedTitle != null),
    );
    final contentPadding = (navigation.contentPadding ?? EdgeInsets.zero)
        .resolve(Directionality.of(context));
    final top = NavigationBarRow.topOf(
      sheet: widget.sheet,
      corner: corner,
      viewPadding: padding,
      contentPadding: contentPadding,
      compactRail: compactRail,
    );
    final colors = PrismColors.of(context);
    final resolver = PrismColorResolver.of(context);
    final background = resolver(
      _page.backgroundColor ??
          scaffoldStyle.backgroundColor ??
          (resolver.dark && resolver.elevated
              ? _elevatedDarkSystemBackground
              : colors.systemBackground),
    );
    final fill = background.a == 0 ? null : background;
    final hasSubtitle = subtitle != null;
    final titleStyle = prismNavigationTitleTypography(
      context,
      large: false,
      rail: rail,
      hasSubtitle: hasSubtitle && inlineTitle is! PrismTitle,
      color: colors.label,
      override: titles.compactStyle,
    );
    final largeTitleStyle = prismNavigationTitleTypography(
      context,
      large: true,
      rail: rail && largeInRow,
      hasSubtitle: hasSubtitle,
      color: colors.label,
      override: titles.largeStyle,
    );
    final subtitleStyle = prismNavigationSubtitleTypography(
      context,
      large: false,
      color: colors.secondaryLabel,
      override: navigation.subtitleStyle,
    );
    final largeSubtitleStyle = prismNavigationSubtitleTypography(
      context,
      large: true,
      color: colors.secondaryLabel,
      override: navigation.largeSubtitleStyle,
    );
    final rowTitleStyle = largeInRow ? largeTitleStyle : titleStyle;
    final rowSubtitleStyle = largeInRow ? largeSubtitleStyle : subtitleStyle;
    final nativeDuoRow =
        (rail || horizontalDuo) &&
        inlineTitle != null &&
        inlineTitle is! PrismTitle;
    final scaler = MediaQuery.textScalerOf(context);
    final titleLine =
        scaler.scale(rowTitleStyle.fontSize!) * (rowTitleStyle.height ?? 1.2);
    final barHeight =
        navigation.controlRowHeight ??
        ((rail && !compactHeight) || horizontalDuo
            ? 48.0
            : PrismScaffold.topBarHeight);
    final subtitleLine = hasSubtitle
        ? scaler.scale(rowSubtitleStyle.fontSize!) *
              (rowSubtitleStyle.height ?? 1.2)
        : 0.0;
    final controlRowHeight = inlineTitle == null
        ? barHeight
        : math.max(
            barHeight,
            titleLine +
                (rowLeaves ? 0 : 8) +
                (nativeDuoRow ? subtitleLine - barFrameClearance : 0),
          );
    final titleControlHeight =
        prismToolbarStyleFor(context, topControlSize).height ??
        (topControlSize == PrismToolbarSize.bottom
            ? prismBottomToolbarHeight
            : prismNavigationToolbarHeight);
    final targetTitleRowHeight = switch (inlineTitle) {
      final PrismTitle title => math.max(
        controlRowHeight,
        PrismTitle.extentOf(
          title,
          (navigation.titleCapsule ?? const PrismTitleStyle()).merge(
            title.style,
          ),
          titleLine,
          controlHeight: titleControlHeight,
          subtitleHeight: hasSubtitle
              ? PrismTitleLayout.subtitleExtent(rowSubtitleStyle, scaler)
              : 0,
        ),
      ),
      _ => controlRowHeight,
    };
    final titleRowHeight = math.max(
      controlRowHeight,
      _titleHeight.follow(
        targetTitleRowHeight,
        immediate:
            _barSwitched ||
            prismReducedMotionOf(context) ||
            inlineTitle is! PrismTitle,
      ),
    );
    final expandedHeight = expandedTitle == null
        ? 0.0
        : navigation.largeTitleExtent ??
              scaler.scale(
                        largeTitleStyle.fontSize ??
                            NavigationBarRow.largeTitleFontSize,
                      ) *
                      (largeTitleStyle.height ?? 1.2) +
                  NavigationBarRow.largeTitleRowPadding +
                  (subtitle == null
                      ? 0
                      : scaler.scale(largeSubtitleStyle.fontSize ?? 11) * 1.2 +
                            NavigationBarRow.largeSubtitleRowPadding);
    final extent = navigation.revealExtent ?? expandedHeight;
    _layoutCap =
        math.max(
          math.max(extent, expandedHeight),
          rowLeaves ? titleRowHeight + contentPadding.bottom : 0,
        ) +
        barFrameClearance +
        1;
    _layoutOffset.value = math.min(_scrollOffset.value, _layoutCap);
    final edgeStyle = PrismScrollEdgeStyle.resolve(
      context,
      _page.scrollEdgeStyle,
    );
    final revealExtent =
        edgeStyle.revealExtent ?? PrismScrollEdgeStyle.defaultRevealExtent;
    final swaps = expandedTitle != null || _page.header != null;
    final hidesOnScrollDown =
        navigation.minimizationBehavior ==
        PrismMinimizationBehavior.onScrollDown;
    final scrollsAway =
        hidesOnScrollDown &&
        navigation.minimizationRestoration ==
            PrismMinimizationRestoration.atScrollEdge;
    final minimizes = switch (navigation.minimizationBehavior) {
      PrismMinimizationBehavior.onScrollDown ||
      PrismMinimizationBehavior.onScrollUp => true,
      _ => false,
    };
    final edges = _page.scrollEdge || !_edgePresence.isDismissed;

    final fullEdge =
        _page.accessory != null || inlineTitle != null || expandedTitle != null;
    final compactEdge = _compactEdge(
      context,
      viewPadding,
      statusBarAboveContent:
          !widget.sheet &&
          corner == null &&
          !(system?.hasVerticalBar ?? (rail && viewPadding.top == 0)),
    );

    final compactWhenHidden =
        hidesOnScrollDown && _page.accessory == null && compactEdge.target > 0;
    double edgePresence() =>
        _page.accessory == null && fullEdge && !compactWhenHidden
        ? 1 - _minimization.progress.value
        : 1;
    double edgeScrollOffset(bool revealed) {
      if (hidesOnScrollDown &&
          _page.accessory == null &&
          fullEdge &&
          !compactWhenHidden &&
          !revealed) {
        return _scrollOffset.value - _minimization.distance;
      }
      return _scrollOffset.value;
    }

    final collapseAt = _page.header != null
        ? (_headerExtent > 0 ? _headerExtent : double.infinity)
        : expandedTitle == null
        ? double.infinity
        : extent;
    if (_collapseAt != collapseAt || _barSwitched) {
      _barSwitched = false;
      _collapseAt = collapseAt;
      _collapsed =
          _scrollOffset.value > 0 && _scrollOffset.value >= _collapseAt;
      _largeFade.value = _inlineFade.value = _collapsed ? 1 : 0;
    }
    final sharedTitle =
        expandedTitle != null && identical(expandedTitle, inlineTitle);
    Widget titleSlot(Widget child, {required bool large}) => sharedTitle
        ? prismNavigationTitleSlot(
            motion: _titleMotion,
            visible: () => large != _collapsed,
            child: child,
          )
        : child;
    Widget titleContent(Widget child) =>
        sharedTitle ? KeyedSubtree(key: _sharedTitleKey, child: child) : child;
    final titleBlur = PrismTheme.of(context).transition?.contentBlur ?? 4;
    Widget header(Widget child, TextStyle style, {required bool large}) {
      final text = prismNavigationHeading(
        child,
        style,
        menu: large ? null : titles.menu,
        onMenuSelected: _page.onTitleMenuSelected,
      );
      if (!swaps && !minimizes && !fadesTitle) return text;
      return AnimatedBuilder(
        animation: Listenable.merge([
          _largeFade,
          _inlineFade,
          _titlePresence,
          _minimization.progress,
          _minimization.revealed,
        ]),
        builder: (context, child) {
          final eligible =
              large ||
              !swaps ||
              !hidesOnScrollDown ||
              _minimization.revealed.value;
          final visible =
              (titleShown || !fadesTitle) &&
              eligible &&
              (!swaps || (large ? !_collapsed : _collapsed));
          final presence = fadesTitle
              ? _titlePresence.value.clamp(0.0, 1.0)
              : 1.0;
          final rise = large
              ? 0.0
              : swaps
              ? 1 - _inlineFade.value
              : 1 - presence;

          final opacity =
              (swaps
                  ? (large ? 1 - _largeFade.value : _inlineFade.value)
                  : 1.0) *
              presence *
              (hidesOnScrollDown ? 1.0 : 1 - _minimization.progress.value) *
              (eligible ? 1 : 0);
          final moved = large || (!swaps && !fadesTitle)
              ? child!
              : Transform.translate(offset: Offset(0, 15 * rise), child: child);
          final presentation = !large && inlineTitle is PrismTitle
              ? PrismPresence(
                  progress: AlwaysStoppedAnimation(opacity),
                  contentBlur: titleBlur,
                  materialize: !prismReducedMotionOf(context),
                  child: moved,
                )
              : PrismContentPresence(
                  presence: opacity,
                  blur: large ? 0 : titleBlur,
                  child: moved,
                );
          return ExcludeSemantics(
            excluding: !visible,
            child: ExcludeFocus(
              excluding: !visible,
              child: IgnorePointer(ignoring: !visible, child: presentation),
            ),
          );
        },
        child: text,
      );
    }

    final topBar =
        inlineTitle != null || expandedTitle != null || controlsHoldRow;

    final hasChrome =
        inlineTitle != null ||
        expandedTitle != null ||
        leading != null ||
        _page.trailing != null ||
        _page.accessory != null ||
        prismToolbarHasContent(content) ||
        prismToolbarHasContent(barLeading) ||
        prismToolbarHasContent(barActions);
    _minimization.configure(
      navigation,
      collapseExtent: expandedTitle == null ? 0 : extent + barFrameClearance,
    );
    if (_barRestore case (:final metrics, :final hidden, :final revealed)) {
      _barRestore = null;
      _minimization.restore(metrics, hidden: hidden, revealed: revealed);
    }

    final titleAlignment = prismDefaultTitleAlignment(
      requested: largeInRow && _page.largeTitle != null
          ? navigation.largeTitleAlignment ?? navigation.titleAlignment
          : navigation.titleAlignment,
      glassTitle: inlineTitle is PrismTitle,
      actions:
          prismToolbarItemCount(trailing) + (_page.trailing != null ? 1 : 0),
      rail: rail,
      sheet: widget.sheet,
    );
    final toasts = widget.toastController ?? _toasts;
    if (!searchShown) _reportSearchField(null);
    final suggestions = searchShown ? widget.tabBarSearch?.suggestions : null;
    final suggestionsGap =
        suggestions?.style?.gap ??
        PrismTheme.of(context).searchSuggestions?.gap ??
        SearchSuggestionsPanel.defaultGap;
    final layout = CustomMultiChildLayout(
      delegate: _ChromeLayout(
        refreshBoundary: _refreshBoundary,
        shownTop: _shownTop,
        bottomBarExtent: _bottomBarExtent,
        placement: resolved,
        minimization: _minimization.progress,
        onMinimizationExtent: _minimization.setExtent,
        adjustsMinimizationInsets:
            navigation.minimizationSafeArea ==
            PrismMinimizationSafeArea.enabled,
        slidesOff: hidesOnScrollDown,
        tabDock: explicitDock,
        style: scaffoldStyle,
        viewPadding: padding,
        keyboard: widget.resizeToAvoidBottomInset ? keyboard : 0,
        searchKeyboard: keyboard,
        searchProgress: _searchProgress,
        accessory: _accessory,
        accessoryKind: accessoryShown ? accessoryKind : null,
        accessoryTrailing:
            accessoryBar != null &&
            prismMinimizedTrailing(
              accessoryBar.tabs,
              accessoryBar.selectedIndex,
            ),
        textDirection: Directionality.of(context),
        iOS: PrismPlatform.isIOS,
        topBar: topBar,
        accessoryHeight: _page.accessory?.preferredSize.height ?? 0,
        titleRowHeight: titleRowHeight,
        controlRowHeight: controlRowHeight,
        contentSpacing:
            navigation.contentSpacing ??
            (nativeDuoRow && _page.accessory == null
                ? barFrameClearance
                : rail || sidebarTabs != null || corner != null
                ? 16
                : PrismScaffold.topBarClearance),
        titleAlignment: titleAlignment,
        contentPadding: contentPadding,
        expandedHeight: expandedHeight,
        largeTitleTop: subtitle == null
            ? NavigationBarRow.largeTitleTop
            : NavigationBarRow.largeTitleTopWithSubtitle,
        collapseExtent: extent,
        scrollOffset: _layoutOffset,
        searchGap: pageSearch ? barFrameClearance : 0,
        rowLeaves: rowLeaves,
        searchLift: _searchLift,
        overscroll: _overscroll,
        titleGutter: NavigationBarRow.gutterOf(
          navigation,
          system,
          sheet: widget.sheet,
        ),
        titleGap: navigation.controlGap ?? NavigationBarRow.controlGap,
        actionsTop: actionsTop,
        actionsReserve:
            (leadingWidget == null
                ? 0
                : controlRowHeight + NavigationBarRow.groupGap) +
            (leadingContent.isEmpty
                ? 0
                : ScaffoldToolbars.rowLength(this.context, leadingContent) +
                      NavigationBarRow.groupGap) +
            (inlineTitle == null
                ? 0
                : NavigationBarRow.minimumTitle +
                      (navigation.controlGap ?? NavigationBarRow.controlGap)),
        railBottom: railBottom,
        sheet: widget.sheet,
        fullEdge: fullEdge,
        compactEdgeHeight: compactEdge.height,
        compactWhenHidden: compactWhenHidden,
        revealed: _minimization.revealed,
        edgeFrame:
            _page.accessory == null &&
                edgeStyle.variant == PrismScrollEdgeVariant.hard
            ? barFrameClearance
            : 0,
        edgeInset: topEdgeInset(
          inlineTitle,
          bareRows: _page.accessory != null || expandedTitle != null,
          style: edgeStyle,
        ),
        corner: corner,
        occlusions: occlusions,
        fold: prismUprightFold(size, system?.divisions ?? const []),
        compactHeight: compactHeight,
        compactTabBar: compactTabBar,
        levelFold: prismLevelFold(system?.divisions ?? const []),
        suggestionsGap: suggestionsGap,
        suggestionsPlace: _suggestionsPlace,
        onSearchField: _reportSearchField,
        sidebar: sidebar
            ? (sidebarLeft ? AxisDirection.left : AxisDirection.right)
            : null,
        overlaySidebar: overlaySidebar,
        reveal: _reveal,
      ),
      children:
          [
            LayoutId(
              id: _Slot.body,
              child: PrismChrome(
                placement: resolved,
                viewPadding: viewPadding,
                child: _InsetBody(
                  consumeKeyboard: widget.resizeToAvoidBottomInset,
                  ownsScrollView: _page.slivers != null,
                  shownTop: _shownTop,
                  features: features,
                  child: NotificationListener<ScrollMetricsNotification>(
                    onNotification: (n) {
                      if (!_drives(n, n.depth)) return false;
                      _tabBarMinimization.restoreAtEdge(n.metrics);
                      return _onScroll(n.metrics, dimensionsChanged: true);
                    },
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (_searchOpen &&
                            n is ScrollStartNotification &&
                            n.dragDetails != null) {
                          _searchFocus.unfocus();
                        }
                        if (!_drives(n, n.depth)) return false;
                        _tabBarMinimization.handle(n);
                        (_tabs[_shownTab]?.refresh ?? _refreshKey).currentState
                            ?.handleScroll(n);
                        _snapLargeTitle(n);
                        return _onScroll(n.metrics);
                      },
                      child: _ScrollSourceHost(
                        scaffold: this,
                        depth: _page.scrollDepth,
                        child: _content(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (edges &&
                !_page.hiddenScrollEdges.contains(PrismEdge.top) &&
                (fullEdge || (compactEdge.target > 0 && hasChrome)))
              LayoutId(
                id: _Slot.scrollEdge,
                child: PrismGroupMembers(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _minimization.revealed,
                    builder: (context, revealed, _) =>
                        ScrollEdgeProgressBuilder(
                          listenable: Listenable.merge([
                            _scrollOffset,
                            _edgeStrength,
                            _minimization.progress,
                          ]),
                          progress: () =>
                              edgePresence() *
                              _edgeStrength.value *
                              PrismScrollEdge.progressFor(
                                edgeScrollOffset(revealed),
                                revealExtent: revealExtent,
                              ),
                          builder: (context, progress) => PrismScrollEdge(
                            progress: progress,
                            color: fill,
                            style: !fullEdge || (compactWhenHidden && !revealed)
                                ? compactEdge.style
                                : navigationScrollEdgeStyle(
                                    edgeStyle,
                                    edgePresence(),
                                  ),
                          ),
                        ),
                  ),
                ),
              ),
            if (edges &&
                bottomBar != null &&
                !_page.hiddenScrollEdges.contains(PrismEdge.bottom))
              LayoutId(
                id: _Slot.bottomScrollEdge,
                child: PrismGroupMembers(
                  child: IgnorePointer(
                    child: ScrollEdgeProgressBuilder(
                      listenable: Listenable.merge([
                        _scrollRemaining,
                        _edgeStrength,
                        _bottomBarExtent,
                      ]),
                      progress: () =>
                          _edgeStrength.value *
                          (_bottomBarExtent.value / revealExtent).clamp(
                            0.0,
                            1.0,
                          ) *
                          PrismScrollEdge.progressFor(
                            _scrollRemaining.value,
                            revealExtent: revealExtent,
                          ),
                      builder: (context, progress) => PrismScrollEdge(
                        edge: PrismEdge.bottom,
                        progress: progress,
                        color: fill,
                        style:
                            (_page.scrollEdgeStyle ??
                                    const PrismScrollEdgeStyle())
                                .copyWith(variant: PrismScrollEdgeVariant.soft),
                      ),
                    ),
                  ),
                ),
              ),
            if (bottomBar != null)
              LayoutId(
                id: _Slot.bottomBar,
                child: PrismGroupMembers(child: routeBottom),
              )
            else if (fliesToolbar)
              LayoutId(id: _Slot.bottomFlight, child: routeBottom),
            if (inlineTitle case final title? when !(scrollsAway && swaps))
              LayoutId(
                id: _Slot.title,
                child: ownBar(
                  largeInRow && !minimizes && !rowLeaves
                      ? ValueListenableBuilder<double>(
                          valueListenable: _scrollOffset,
                          builder: (context, offset, _) =>
                              prismNavigationPinnedTitle(
                                title: title,
                                compact: titles.compact ?? title,
                                subtitle: subtitle,
                                largeStyle: largeTitleStyle,
                                compactStyle: titleStyle,
                                largeSubtitleStyle: largeSubtitleStyle,
                                compactSubtitleStyle: subtitleStyle,
                                alignment: titleAlignment,
                                collapsed:
                                    offset >=
                                        (navigation.revealExtent ??
                                            NavigationBarRow
                                                .pinnedTitleRevealExtent) &&
                                    offset > 0,
                                controlHeight: titleControlHeight,
                                decorate: (child, style) =>
                                    header(child, style, large: false),
                                menu: titles.menu != null,
                              ),
                        )
                      : titleSlot(
                          header(
                            prismTitled(
                              prismNavigationMenuTitle(
                                titleContent(title),
                                menu: titles.menu != null,
                              ),
                              subtitle,
                              rowSubtitleStyle,
                              large: false,
                              controlHeight: titleControlHeight,
                              alignment: prismTitleTextAlignment(
                                titleAlignment,
                              ),
                            ),
                            rowTitleStyle,
                            large: false,
                          ),
                          large: false,
                        ),
                ),
              ),
            if (expandedTitle case final title?)
              LayoutId(
                id: _Slot.largeTitle,
                child: ownBar(
                  titleSlot(
                    ValueListenableBuilder<double>(
                      valueListenable: _overscroll,
                      builder: (context, overscroll, child) =>
                          Transform.translate(
                            offset: Offset(0, overscroll),
                            child: child,
                          ),
                      child: Align(
                        alignment: prismTitleBoxAlignment(
                          navigation.largeTitleAlignment ??
                              PrismTitleAlignment.leading,
                        ),
                        child: header(
                          prismTitled(
                            titleContent(title),
                            subtitle,
                            largeSubtitleStyle,
                            large: true,
                            alignment:
                                navigation.largeTitleAlignment ??
                                PrismTitleAlignment.leading,
                            subtitleOffset:
                                scaler.scale(
                                  largeTitleStyle.fontSize ??
                                      NavigationBarRow.largeTitleFontSize,
                                ) *
                                NavigationBarRow.largeTitleLineHeight /
                                NavigationBarRow.largeTitleFontSize,
                          ),
                          largeTitleStyle,
                          large: true,
                        ),
                      ),
                    ),
                    large: true,
                  ),
                ),
              ),
            if (_page.accessory case final accessory?)
              LayoutId(
                id: _Slot.accessory,
                child: PrismGroupMembers(child: ownBar(accessory)),
              ),
            if (sidebarTabs != null)
              LayoutId(
                id: _Slot.sidebarToggle,
                child: PrismVisibility(
                  visible: sidebarToggle || overlaySidebar,
                  transition: sidebarToggle
                      ? PrismTransition.materialize
                      : PrismTransition.identity,
                  style: PrismTransitionStyle(
                    enterSpring: PrismSpring.physical(NativeSidebar.spring),
                    materializeScale: NativeSidebar.toggleEntryScale,
                  ),
                  child: ExcludeSemantics(
                    excluding: !sidebarToggle,
                    child: ExcludeFocus(
                      excluding: !sidebarToggle,
                      child: SidebarToggle(
                        label:
                            widget.showSidebarLabel ??
                            PrismLocalizations.of(context)
                                .showSidebarButtonLabel,
                        onPressed: () => _setSidebarHidden(false),
                      ),
                    ),
                  ),
                ),
              ),
            if (routeLeading != null)
              LayoutId(
                id: _Slot.leading,
                child: PrismGroupMembers(child: routeLeading),
              ),
            LayoutId(
              id: _Slot.actions,
              child: PrismGroupMembers(child: routeActions),
            ),
            if (prismToolbarHasContent(barLeading))
              LayoutId(
                id: _Slot.barLeading,
                child: PrismGroupMembers(
                  child: ownBar(
                    PrismToolbar(
                      content: barLeading,
                      style: prismToolbarStyleFor(
                        context,
                        PrismToolbarSize.navigation,
                      ),
                      axis: Axis.horizontal,
                    ),
                  ),
                ),
              ),
            if (prismToolbarHasContent(barActions))
              LayoutId(
                id: _Slot.barActions,
                child: PrismGroupMembers(
                  child: ownBar(
                    PrismToolbar(
                      content: barActions,
                      style: prismToolbarStyleFor(
                        context,
                        PrismToolbarSize.navigation,
                      ),
                      axis: Axis.horizontal,
                    ),
                  ),
                ),
              ),
            if (routeRailBottom != null)
              LayoutId(
                id: _Slot.railBottom,
                child: PrismGroupMembers(child: routeRailBottom),
              ),
            if (_page.trailing case final trailing?)
              LayoutId(
                id: _Slot.trailing,
                child: PrismGroupMembers(child: ownBar(trailing)),
              ),
            if (widget.tabBarAccessory case final accessory?
                when accessoryShown)
              LayoutId(
                id: _Slot.tabBarAccessory,
                child: PrismGroupMembers(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _tabBarMinimization.minimized,
                    builder: (context, minimized, child) {
                      final state =
                          accessoryKind == TabBarAccessoryKind.detached ||
                              accessoryBar == null
                          ? TabBarAccessoryState.expanded
                          : searchActive
                          ? TabBarAccessoryState.search
                          : accessoryKind == TabBarAccessoryKind.bar &&
                                (accessoryBar.minimized ||
                                    (minimizesTabBar && minimized))
                          ? TabBarAccessoryState.inline
                          : TabBarAccessoryState.expanded;
                      _accessory.move(
                        state,
                        immediate: prismReducedMotionOf(context),
                      );
                      return TabBarAccessory(
                        placement: state == TabBarAccessoryState.inline
                            ? PrismTabBarAccessoryPlacement.inline
                            : PrismTabBarAccessoryPlacement.expanded,
                        style:
                            (PrismTheme.of(context).tabBar ??
                                    const PrismTabBarStyle())
                                .merge(accessoryBar?.style)
                                .resolve(PrismColorResolver.of(context)),
                        child: child!,
                      );
                    },
                    child: accessory,
                  ),
                ),
              ),
            if (showTabBar)
              LayoutId(
                id: _Slot.tabBar,
                child: PrismGroupMembers(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _tabBarMinimization.minimized,
                    builder: (context, minimized, child) => PrismChrome(
                      placement: resolved,
                      viewPadding: viewPadding,
                      axis: verticalTabs ? Axis.vertical : Axis.horizontal,
                      systemTabRail: rail && explicitDock == null,
                      tabBarMinimized: minimizesTabBar && minimized,
                      onTabBarExpand: _tabBarMinimization.expand,
                      tabBarSearch: tabBarSearch,
                      tabBarRow: tabBarRow,
                      compactHeight: compactTabBar,
                      child: child!,
                    ),
                    child: switch (widget.tabBarBuilder) {
                      final builder? => Builder(
                        builder: (context) => builder(context, tabBar),
                      ),
                      null => tabBar,
                    },
                  ),
                ),
              ),
            if (widget.tabBarSearch case final search? when searchShown)
              LayoutId(
                id: _Slot.tabBarSearch,
                child: PrismGroupMembers(
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    includeSemantics: false,
                    onKeyEvent: _searchKeys.handle,
                    child: _tabBarSearchField(
                      search,
                      active: searchActive,
                      tab: searchBar.tabs[searchIndex],
                      tabIconSize: searchIconSize,
                      tabIconColor: searchIconColor,
                      closeLeading: rtl,
                    ),
                  ),
                ),
              ),
            if (suggestions != null)
              LayoutId(
                id: _Slot.searchSuggestions,
                child: suggestions.panel(_searchHost(open: searchActive)),
              ),
            LayoutId(id: _Slot.toasts, child: ToastLayer(toasts)),
            if (overlaySidebar && sidebar)
              LayoutId(
                id: _Slot.sidebarScrim,
                child: IgnorePointer(
                  ignoring: sidebarHidden,
                  child: AnimatedBuilder(
                    animation: _reveal,
                    builder: (context, _) => ModalBarrier(
                      color: Color.from(
                        alpha: .25 * _reveal.value.clamp(0.0, 1.0),
                        red: 0,
                        green: 0,
                        blue: 0,
                      ),
                      onDismiss: () => _setSidebarHidden(true),
                      barrierSemanticsDismissible: false,
                    ),
                  ),
                ),
              ),
            if (sidebar)
              LayoutId(
                id: _Slot.sidebar,
                child: IgnorePointer(
                  ignoring: sidebarHidden,
                  child: ExcludeFocus(
                    excluding: sidebarHidden,
                    child: ExcludeSemantics(
                      excluding: sidebarHidden,
                      child: PrismSidebar(
                        tabBar: sidebarTabs,
                        top: top,
                        hideLabel: widget.hideSidebarLabel,
                        onHide: () => _setSidebarHidden(true),
                        onSelect: overlaySidebar
                            ? () => _setSidebarHidden(true)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
          ].where((child) => _barReady || !_barSlots.contains(child.id)).map((
            child,
          ) {
            final moves = switch (child.id) {
              _Slot.title ||
              _Slot.largeTitle ||
              _Slot.sidebarToggle ||
              _Slot.barLeading ||
              _Slot.barActions ||
              _Slot.trailing => true,
              _Slot.leading || _Slot.actions => !rail,
              _Slot.tabBar => explicitDock == PrismTabBarPlacement.top,
              _ => false,
            };
            final protectsOverlay =
                child.id != _Slot.sidebar && child.id != _Slot.sidebarScrim;
            final obscured =
                protectsOverlay && overlaySidebar && sidebar && !sidebarHidden;
            if (!moves && !protectsOverlay) return child;
            var content = child.child;
            if (moves) {
              content = NavigationBarPresence(
                progress: _minimization.progress,
                fades: !hidesOnScrollDown,
                child: NavigationBarPresence(
                  progress: child.id == _Slot.tabBar
                      ? kAlwaysDismissedAnimation
                      : _barAway,
                  materialize: true,
                  child: switch (child.id) {
                    _Slot.title || _Slot.largeTitle => FadeTransition(
                      opacity:
                          child.id == _Slot.title &&
                              (inlineTitle is PrismTitle ||
                                  principal.isNotEmpty)
                          ? kAlwaysCompleteAnimation
                          : _textAway,
                      child: content,
                    ),
                    _ => content,
                  },
                ),
              );
            }
            if (protectsOverlay) {
              content = ExcludeFocus(
                excluding: obscured,
                child: ExcludeSemantics(excluding: obscured, child: content),
              );
            }
            return LayoutId(id: child.id, child: content);
          }).toList(),
    );
    Widget hosted = Listener(
      onPointerDown: (event) => _statusBarTap.startAppPointer(event.pointer),
      onPointerUp: (event) => _statusBarTap.endAppPointer(event.pointer),
      onPointerCancel: (event) => _statusBarTap.endAppPointer(event.pointer),
      child: PrismGroupHost(
        spacing: prismToolbarMergeSpacing,
        mergeRoles: const {PrismRole.toolbar},
        child: Stack(
          children: [
            Positioned.fill(
              child: SearchBarPin(
                offset: _layoutOffset,
                sticksAt: rowLeaves
                    ? titleRowHeight + contentPadding.bottom + barFrameClearance
                    : expandedTitle == null
                    ? 0
                    : expandedHeight,
                onSearching: _onSearching,
                gutter: NavigationBarRow.gutterOf(
                  navigation,
                  system,
                  sheet: widget.sheet,
                ),
                child: _searchScope(applies: searchApplies, child: layout),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: math.max<double>(1, viewPadding.top),
              child: MetaData(
                key: _statusBarTap.key,
                behavior: HitTestBehavior.translucent,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ),
    );

    Widget refreshLayer(
      GlobalKey<PrismRefreshLayerState> key,
      PrismScaffold source,
      ValueNotifier<double> displacement, {
      required bool showing,
    }) => PrismRefreshLayer(
      key: key,
      onRefresh: source.onRefresh,
      controller: source.refreshController,
      announcement: source.refreshingAnnouncement,
      showing: showing,
      belowHeader: !swaps && (inlineTitle != null || _page.accessory != null),
      headerBoundary: _refreshBoundary,
      contentDisplacement: displacement,
      sideInsets: EdgeInsets.only(left: padding.left, right: padding.right),
      barCenter: rail || corner != null ? null : top + controlRowHeight / 2,
      sensorHousing: !widget.sheet && !isolated,
    );

    hosted = Stack(
      children: [
        Positioned.fill(child: hosted),
        if (widget.tabs == null)
          Positioned.fill(
            child: refreshLayer(
              _refreshKey,
              widget,
              _refreshDisplacement,
              showing: true,
            ),
          )
        else
          for (final MapEntry(key: index, value: tab) in _tabs.entries)
            Positioned.fill(
              child: _hiddenUnlessShown(
                shown: index == _shownTab,
                child: refreshLayer(
                  tab.refresh,
                  _declaredPage(index) ?? widget,
                  tab.displacement,
                  showing: index == _shownTab,
                ),
              ),
            ),
      ],
    );
    final page = CustomPaint(
      painter: fill == null ? null : _Background(fill),
      child: PrismTabReselection.scope(
        reselection: widget.tabBar == null
            ? PrismTabReselection.maybeOf(context) ?? _reselection
            : _reselection,
        child: ToastScope(controller: toasts, child: hosted),
      ),
    );
    if (!outermost || scaffoldStyle.setsSystemOverlayStyle == false) {
      return page;
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          scaffoldStyle.systemOverlayStyle ??
          _statusBarStyle(PrismTheme.brightnessOf(context)),
      child: page,
    );
  }

  static const _elevatedDarkSystemBackground = Color(0xFF1C1C1E);

  static SystemUiOverlayStyle _statusBarStyle(Brightness page) =>
      SystemUiOverlayStyle(
        statusBarColor: const Color(0x00000000),
        statusBarBrightness: page,
        statusBarIconBrightness: page == Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      );

  Widget? _impliedLeading(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route == null || !route.canPop) return null;
    return PrismBackButton(close: route is PageRoute && route.fullscreenDialog);
  }

  Widget _content() {
    if (widget.tabs case final pages?) return _tabStack(pages);
    final content =
        widget.body ??
        _SliverPage(
          slivers: widget.slivers!,
          header: widget.header,
          controller: widget.scrollController,
          onHeaderExtent: (extent) {
            if (!mounted) return;
            if (_hosting case (:final host, :final index, page: _)) {
              host._tabHeaderExtent(index, extent);
            } else if (extent != _headerExtent) {
              setState(() => _headerExtent = extent);
              _syncTitle();
            }
          },
        );
    return _hosting == null
        ? _displaced(_refreshDisplacement, content)
        : content;
  }

  static Widget _displaced(ValueNotifier<double> displacement, Widget child) =>
      ValueListenableBuilder<double>(
        valueListenable: displacement,
        builder: (context, offset, child) =>
            Transform.translate(offset: Offset(0, offset), child: child),
        child: child,
      );

  Widget _tabStack(List<Widget> pages) {
    final route = ModalRoute.of(context);
    final built = _tabs.keys.toList()..sort();
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final index in built)
          if (_tabs[index] case final tab?)
            KeyedSubtree(
              key: ValueKey(index),
              child: _hiddenUnlessShown(
                shown: index == _shownTab,
                child: _ScrollSourceHost(
                  scaffold: this,
                  depth: (_declaredPage(index) ?? widget).scrollDepth,
                  child: PrismScrollSource(
                    key: tab.source,
                    active: index == _shownTab,
                    child: _TabSlot(
                      host: this,
                      index: index,
                      route: route,
                      child: PrismTabReselection.scope(
                        reselection: tab.reselection,
                        child: PrimaryScrollController(
                          controller: tab.primary,
                          child: _displaced(tab.displacement, pages[index]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  static Widget _hiddenUnlessShown({
    required bool shown,
    required Widget child,
  }) => Offstage(
    offstage: !shown,
    child: TickerMode(
      enabled: shown,
      child: ExcludeFocus(excluding: !shown, child: child),
    ),
  );

  ModalRoute<Object?>? _flightRoute;
}

class _Background extends CustomPainter {
  new(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = color);

  @override
  bool shouldRepaint(_Background old) => color != old.color;
}

enum _Slot {
  body,
  bottomScrollEdge,
  bottomBar,
  bottomFlight,
  title,
  largeTitle,
  scrollEdge,
  accessory,
  sidebar,
  sidebarScrim,
  sidebarToggle,
  leading,
  actions,
  barLeading,
  barActions,
  railBottom,
  trailing,
  tabBarAccessory,
  tabBar,
  tabBarSearch,
  searchSuggestions,
  toasts,
}

/// Native navigation bar frame's extent below its control row.
const double barFrameClearance = 10;

/// Resolves the top scroll edge inset for glass title chrome.
double topEdgeInset(
  Widget? inlineTitle, {
  required bool bareRows,
  required PrismScrollEdgeStyle style,
}) {
  final glass =
      inlineTitle is PrismTitle ||
      (inlineTitle is PrismToolbar && inlineTitle.items == null);
  if (!glass || bareRows) return 0;
  return style.extension ??
      (style.variant == PrismScrollEdgeVariant.hard
          ? 0
          : PrismScrollEdgeStyle.defaultExtension);
}

final class _ScaledGeometry implements PrismPresenceGeometry {
  const new(this.scale);

  final double scale;

  @override
  PrismStretchTransform stretchFor(RenderBox surface) =>
      PrismStretchTransform(scaleX: scale, scaleY: scale);

  @override
  double get contentScale => 1;

  @override
  bool get materializes => false;
}
