import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_search_field.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/search_metrics.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/core/prism_spring.dart';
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
import 'package:liquid_prism/src/navigation/prism_tab.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_search.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_reselection.dart';
import 'package:liquid_prism/src/navigation/prism_title.dart';
import 'package:liquid_prism/src/navigation/prism_title_style.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/scaffold/scaffold_toolbars.dart';
import 'package:liquid_prism/src/navigation/scaffold/status_bar_tap.dart';
import 'package:liquid_prism/src/navigation/scaffold/tab_bar_accessory.dart';
import 'package:liquid_prism/src/navigation/scaffold/tab_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/system_chrome_data.dart';
import 'package:liquid_prism/src/navigation/tab_bar_metrics.dart';
import 'package:liquid_prism/src/navigation/toolbar_back_button.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/edge_fade.dart' show PrismEdge;
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/presence_geometry.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/prism_transition_style.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

part 'chrome_layout_delegate.dart';
part 'scaffold_chrome_builder.dart';
part 'scaffold_chrome_metrics.dart';
part 'scaffold_chrome_slots.dart';
part 'scaffold_scroll.dart';
part 'scaffold_search.dart';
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
  /// Creates a page from either a body or scaffold-owned slivers.
  const new({
    super.key,
    this.body,
    this.slivers,
    this.scrollController,
    this.onRefresh,
    this.refreshController,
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
         (body == null) != (slivers == null),
         'Pass either body or slivers.',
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

  /// Page slivers; supply either these or [body].
  final List<Widget>? slivers;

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

  /// Announced while refreshing; null uses [PrismLocalizations].
  final String? refreshingAnnouncement;

  /// Additional floating bottom chrome.
  final Widget? bottomBar;

  /// Scroll notification depth observed by this scaffold.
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

  /// Returns the safe-area clearance for the resolved chrome placement.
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

  final _reselection = PrismTabReselection();
  late final _minimization = NavigationBarMinimization(vsync: this);
  final _tabBarMinimization = TabBarMinimization();
  late final _accessory = TabBarAccessoryMotion(vsync: this);
  final _ownedSearchFocus = FocusNode(debugLabel: 'Prism tab bar search');
  late final _searchCurve = AnimationController.unbounded(vsync: this);
  late final _searchProgress = TabBarSearchProgress(_searchCurve);
  bool _searchOpen = false;
  int? _searchReturn;

  FocusNode get _searchFocus =>
      widget.tabBarSearch?.focusNode ?? _ownedSearchFocus;

  bool _hasChromeScope = false;
  PrismSystemChromeData? _scopedChrome;
  Size _mediaSize = Size.zero;
  EdgeInsets _viewPadding = EdgeInsets.zero;
  double _keyboard = 0;
  bool _reducedMotion = false;
  bool _clearOfRail = false;
  bool _pendingClearOfRail = false;
  bool _clearOfRailScheduled = false;

  void _rebuild([VoidCallback? fn]) => setState(fn ?? () {});

  late final _statusBarTap = ScaffoldStatusBarTap(
    () => widget.scrollController ?? PrimaryScrollController.maybeOf(context),
    () => View.of(context).viewId,
    onScrollToTop: _tabBarMinimization.expand,
  );
  final _refreshKey = GlobalKey<PrismRefreshLayerState>();
  final GlobalKey _railLeadingKey = GlobalKey();
  final _refreshBoundary = ValueNotifier<Rect>(Rect.zero);
  final _refreshDisplacement = ValueNotifier<double>(0);

  late final _edgePresence =
      AnimationController(
        vsync: this,
        duration: PrismScaffold.scrollEdgeFadeDuration,
        value: widget.scrollEdge ? 1 : 0,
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
    PrismSystemChrome.listenable.addListener(_systemChromeChanged);
  }

  void _systemChromeChanged() {
    if (mounted && !_hasChromeScope) _syncBarState();
  }

  void _islandChanged() {
    if (mounted) _rebuild();
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    final bar = widget.tabBar;
    final back = _searchReturn;
    if (bar is PrismTabBar && back != null && back < bar.tabs.length) {
      bar.onSelected?.call(back);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = systemChromeScopeOf(context);
    _hasChromeScope = scope != null;
    _scopedChrome = scope?.chrome;
    _mediaSize = MediaQuery.sizeOf(context);
    _viewPadding = PrismChrome.viewPaddingOf(context);
    _keyboard = MediaQuery.viewInsetsOf(context).bottom;
    _reducedMotion = prismReducedMotionOf(context);
    _syncBarState();
  }

  @override
  void didUpdateWidget(PrismScaffold old) {
    super.didUpdateWidget(old);
    if (!widget.sheet || widget.placement != null) _clearOfRail = false;
    _syncBarState();
    if (old.scrollEdge == widget.scrollEdge) return;
    if (_reducedMotion) {
      _edgePresence.value = widget.scrollEdge ? 1 : 0;
    } else if (widget.scrollEdge) {
      _edgePresence.forward();
    } else {
      _edgePresence.reverse();
    }
  }

  final _scrollOffset = ValueNotifier<double>(0);

  final _overscroll = ValueNotifier<double>(0);

  final _scrollRemaining = ValueNotifier<double>(0);

  final _bottomBarExtent = ValueNotifier<double>(0);

  final _layoutOffset = ValueNotifier<double>(0);
  double _layoutCap = double.infinity;

  final GlobalKey<State<StatefulWidget>> _sharedTitleKey = GlobalKey();
  late final _titleMotion = Listenable.merge([_largeFade, _inlineFade]);
  late final _largeFade = RetargetablePrismSpring(vsync: this);
  late final _inlineFade = RetargetablePrismSpring(vsync: this);
  bool _collapsed = false;
  double _collapseAt = double.infinity;
  bool _dragged = false;

  late final _reveal = RetargetablePrismSpring(vsync: this)
    ..value = 1
    ..addStatusListener((status) {
      if (status.isCompleted || status.isDismissed) setState(() {});
    });

  @override
  void dispose() {
    PrismToolbarFlightOwner.release(_flightRoute, this);
    SystemChromeListener.instance.island.removeListener(_islandChanged);
    PrismSystemChrome.listenable.removeListener(_systemChromeChanged);
    _refreshDisplacement.dispose();
    _refreshBoundary.dispose();
    _titleHeight.dispose();
    _edgeStrength.dispose();
    _edgePresence.dispose();
    _reveal.dispose();
    _largeFade.dispose();
    _inlineFade.dispose();
    _scrollOffset.dispose();
    _overscroll.dispose();
    _layoutOffset.dispose();
    _minimization.dispose();
    _tabBarMinimization.dispose();
    _accessory.dispose();
    _searchProgress.dispose();
    _searchCurve.dispose();
    _ownedSearchFocus.dispose();
    _scrollRemaining.dispose();
    _bottomBarExtent.dispose();
    WidgetsBinding.instance.removeObserver(_statusBarTap);
    _reselection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    PrismNavigationHistory.declare(context, widget.historyTitle);
    if (systemChromeScopeOf(context) case final scope?) {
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
        if (clear != _clearOfRail) _scheduleClearOfRail(clear);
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

  Widget? _impliedLeading(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route == null || !route.canPop) return null;
    return PrismBackButton(close: route is PageRoute && route.fullscreenDialog);
  }

  Widget _content() {
    final body = widget.body;
    if (body != null) return body;
    return _SliverPage(
      slivers: widget.slivers!,
      header: widget.header,
      controller: widget.scrollController,
      onHeaderExtent: (extent) {
        if (extent == _headerExtent || !mounted) return;
        setState(() => _headerExtent = extent);
        _syncTitle();
      },
    );
  }

  ModalRoute<Object?>? _flightRoute;
}

const _elevatedDarkSystemBackground = Color(0xFF1C1C1E);

SystemUiOverlayStyle _statusBarStyle(Brightness page) => SystemUiOverlayStyle(
  statusBarColor: const Color(0x00000000),
  statusBarBrightness: page,
  statusBarIconBrightness: page == Brightness.dark
      ? Brightness.light
      : Brightness.dark,
);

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
          : PrismScrollEdgeDefaults.extension);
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
