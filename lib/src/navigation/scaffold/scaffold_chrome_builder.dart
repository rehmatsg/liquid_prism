part of 'prism_scaffold.dart';

final class _ScaffoldPlacement {
  const new({
    required this.size,
    required this.viewPadding,
    required this.resolved,
    required this.rail,
    required this.explicitDock,
    required this.verticalTabs,
    required this.scaffoldStyle,
    required this.keyboard,
    required this.regular,
    required this.tabBar,
    required this.sidebarTabs,
    required this.overlaySidebar,
    required this.sidebarHidden,
    required this.sidebar,
    required this.sidebarToggle,
    required this.sidebarLeft,
    required this.padding,
    required this.actionsTop,
    required this.railBottom,
    required this.corner,
    required this.searchBar,
    required this.searchIndex,
    required this.searchApplies,
    required this.searchActive,
    required this.searchShown,
    required this.showTabBar,
    required this.minimizesTabBar,
    required this.searchIconSize,
    required this.searchIconColor,
    required this.tabBarSearch,
    required this.accessoryKind,
    required this.accessoryShown,
    required this.accessoryBar,
    required this.tabBarRow,
  });

  final Size size;
  final EdgeInsets viewPadding;
  final PrismChromePlacement resolved;
  final bool rail;
  final PrismTabBarPlacement? explicitDock;
  final bool verticalTabs;
  final PrismScaffoldStyle scaffoldStyle;
  final double keyboard;
  final bool regular;
  final Widget? tabBar;
  final PrismTabBar? sidebarTabs;
  final bool overlaySidebar;
  final bool sidebarHidden;
  final bool sidebar;
  final bool sidebarToggle;
  final bool sidebarLeft;
  final EdgeInsets padding;
  final double actionsTop;
  final double railBottom;
  final Rect? corner;
  final PrismTabBar? searchBar;
  final int searchIndex;
  final bool searchApplies;
  final bool searchActive;
  final bool searchShown;
  final bool showTabBar;
  final bool minimizesTabBar;
  final double searchIconSize;
  final Color searchIconColor;
  final TabBarSearchChrome? tabBarSearch;
  final TabBarAccessoryKind? accessoryKind;
  final bool accessoryShown;
  final PrismTabBar? accessoryBar;
  final double? tabBarRow;
}

final class _ScaffoldToolbars {
  const new({
    required this.barLeading,
    required this.trailing,
    required this.barActions,
    required this.principal,
    required this.leading,
    required this.suppliedTitle,
    required this.railBottomContent,
    required this.bottomBar,
    required this.content,
    required this.isolated,
    required this.outermost,
    required this.animateRail,
    required this.routeBottom,
    required this.routeLeading,
    required this.topControlSize,
    required this.routeActions,
  });

  final List<PrismToolbarContent> barLeading;
  final List<PrismToolbarContent> trailing;
  final List<PrismToolbarContent> barActions;
  final List<PrismToolbarContent> principal;
  final Widget? leading;
  final Widget? suppliedTitle;
  final List<PrismToolbarContent> railBottomContent;
  final Widget? bottomBar;
  final List<PrismToolbarContent> content;
  final bool isolated;
  final bool outermost;
  final bool animateRail;
  final Widget? routeBottom;
  final Widget? routeLeading;
  final PrismToolbarSize topControlSize;
  final Widget? routeActions;
}

extension _ScaffoldChromeBuilder on _PrismScaffoldState {
  Widget _build(
    BuildContext context,
    PrismSystemChromeData? system, {
    required bool addFeatures,
    bool clearOfRail = false,
  }) {
    final placement = _resolvePlacement(
      context,
      system,
      clearOfRail: clearOfRail,
    );
    final toolbars = _resolveToolbars(context, placement);
    final metrics = _resolveChromeMetrics(
      context,
      system,
      placement,
      toolbars,
      addFeatures: addFeatures,
      clearOfRail: clearOfRail,
    );
    final layout = _buildChromeLayout(
      context,
      system,
      placement,
      toolbars,
      metrics,
    );
    return _wrapScaffoldHost(context, placement, toolbars, metrics, layout);
  }

  _ScaffoldPlacement _resolvePlacement(
    BuildContext context,
    PrismSystemChromeData? system, {
    required bool clearOfRail,
  }) {
    final size = MediaQuery.sizeOf(context);
    final inherited = PrismChrome.viewPaddingOf(context);
    final viewPadding = clearOfRail
        ? inherited.copyWith(left: 0, right: 0)
        : inherited;
    final (
      :resolved,
      :rail,
      :explicitDock,
      :verticalTabs,
      :regular,
      :sidebarTabs,
      :searchBar,
      :searchIndex,
      :searchApplies,
      :searchActive,
      :minimizesTabBar,
    ) = _resolveTabBarPlan(
      widget,
      system,
      viewPadding: viewPadding,
      width: size.width,
      clearOfRail: clearOfRail,
    );
    final scaffoldStyle =
        (PrismTheme.of(context).scaffold ?? const PrismScaffoldStyle()).merge(
          widget.style,
        );
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final tabBar = widget.tabBar;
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
    );
    final railBottom = _ChromeLayout.railBottomOf(
      size,
      padding,
      resolved,
      occlusions,
    );
    final corner = rail || widget.sheet
        ? null
        : prismTopChromeCorner(size, occlusions);
    assert(
      widget.tabBarSearch == null || searchIndex >= 0,
      'tabBarSearch needs a PrismTabBar with a PrismTabRole.search tab.',
    );
    final searchReturn = searchBar != null && searchIndex >= 0
        ? _resolveSearchReturn(searchBar, searchIndex)
        : null;
    final searchShown =
        searchApplies && (searchActive || _searchProgress.value > 0);
    final showTabBar =
        tabBar != null &&
        sidebarTabs == null &&
        (verticalTabs ||
            explicitDock == PrismTabBarPlacement.top ||
            keyboard == 0 ||
            searchShown);
    final searchStyle = searchApplies
        ? (PrismTheme.of(context).tabBar ?? const PrismTabBarStyle())
              .merge(searchBar!.style)
              .resolve(PrismColorResolver.of(context))
        : null;
    final searchIconSize = searchStyle == null
        ? 0.0
        : TabBarMetrics.of(
            context,
            searchStyle,
            searchBar!.tabs,
            vertical: verticalTabs,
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
                    2 * _ChromeLayout._tabBarMargin),
          );

    return _ScaffoldPlacement(
      size: size,
      viewPadding: viewPadding,
      resolved: resolved,
      rail: rail,
      explicitDock: explicitDock,
      verticalTabs: verticalTabs,
      scaffoldStyle: scaffoldStyle,
      keyboard: keyboard,
      regular: regular,
      tabBar: tabBar,
      sidebarTabs: sidebarTabs,
      overlaySidebar: overlaySidebar,
      sidebarHidden: sidebarHidden,
      sidebar: sidebar,
      sidebarToggle: sidebarToggle,
      sidebarLeft: sidebarLeft,
      padding: padding,
      actionsTop: actionsTop,
      railBottom: railBottom,
      corner: corner,
      searchBar: searchBar,
      searchIndex: searchIndex,
      searchApplies: searchApplies,
      searchActive: searchActive,
      searchShown: searchShown,
      showTabBar: showTabBar,
      minimizesTabBar: minimizesTabBar,
      searchIconSize: searchIconSize,
      searchIconColor: searchIconColor,
      tabBarSearch: tabBarSearch,
      accessoryKind: accessoryKind,
      accessoryShown: accessoryShown,
      accessoryBar: accessoryBar,
      tabBarRow: tabBarRow,
    );
  }

  _ScaffoldToolbars _resolveToolbars(
    BuildContext context,
    _ScaffoldPlacement p,
  ) {
    final rail = p.rail;
    final leadingSplit = ScaffoldToolbars.byAxis(
      prismToolbarAt(widget.toolbar, PrismToolbarPlacement.topLeading),
      rail: rail,
    );
    final leadingContent = leadingSplit.vertical;
    final barLeading = leadingSplit.horizontal;
    List<PrismToolbarContent> trailingFolding(Set<PrismToolbarItem> fold) =>
        prismToolbarOverflow(
          widget._trailingContent,
          label:
              widget.overflowLabel ??
              PrismLocalizations.of(context).moreButtonLabel,
          icon: PrismTheme.of(context).toolbar?.overflowIcon,
          fold: fold,
          menu: widget.overflowMenu,
        );
    final trailing = trailingFolding(const {});
    final trailingSplit = ScaffoldToolbars.byAxis(trailing, rail: rail);
    final barActions = trailingSplit.horizontal;
    final principal = prismToolbarAt(
      widget.toolbar,
      PrismToolbarPlacement.principal,
    );
    final leadingWidget =
        widget.leading ??
        (widget.automaticallyImplyLeading ? _impliedLeading(context) : null);
    final leading = leadingContent.isEmpty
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
                style: prismToolbarStyleFor(context, PrismToolbarSize.bottom),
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
    final suppliedTitle = principal.isEmpty
        ? widget.title
        : PrismToolbar(
            content: principal,
            style: prismToolbarStyleFor(context, PrismToolbarSize.navigation),
          );

    final railBottomContent = rail
        ? ScaffoldToolbars.byAxis([
            for (final placement in const [
              PrismToolbarPlacement.bottomLeading,
              PrismToolbarPlacement.bottom,
              PrismToolbarPlacement.bottomTrailing,
            ])
              ...prismToolbarAt(widget.toolbar, placement),
          ], rail: true).vertical
        : const <PrismToolbarContent>[];
    List<PrismToolbarContent> bottomAt(PrismToolbarPlacement placement) => [
      for (final entry in prismToolbarAt(widget.toolbar, placement))
        if (!railBottomContent.contains(entry)) entry,
    ];
    final bottomLeading = bottomAt(PrismToolbarPlacement.bottomLeading);
    final bottomCenter = bottomAt(PrismToolbarPlacement.bottom);
    final bottomTrailing = bottomAt(PrismToolbarPlacement.bottomTrailing);
    final bottomBar =
        bottomLeading.isEmpty && bottomCenter.isEmpty && bottomTrailing.isEmpty
        ? widget.bottomBar
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BottomToolbar(
                leading: bottomLeading,
                center: bottomCenter,
                trailing: bottomTrailing,
              ),
              if (widget.bottomBar != null) ...[
                const SizedBox(height: 8),
                widget.bottomBar!,
              ],
            ],
          );
    final railLeading = rail && leading != null
        ? _ChromeLayout._railWidth + _ChromeLayout._railGap
        : 0;
    final railBottomLength = railBottomContent.isEmpty
        ? 0.0
        : ScaffoldToolbars.railLength(this.context, railBottomContent) +
              _ChromeLayout._railGap;
    final content = rail
        ? ScaffoldToolbars.foldRail(
            this.context,
            p.railBottom - p.actionsTop - railLeading - railBottomLength,
            trailingFolding,
            tabs: p.showTabBar && p.explicitDock == null ? p.tabBar : null,
            railGap: _ChromeLayout._railGap,
            searchCircle: p.searchApplies,
          )
        : trailingSplit.vertical;
    final route = ModalRoute.of(context);
    final isolated = isSystemChromeIsolated(context);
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
    final animateActions =
        routeToolbarMotion && ScaffoldToolbars.canFlyToolbar(content);
    final animateRail =
        rail &&
        animateActions &&
        widget.leading == null &&
        ScaffoldToolbars.canFlyToolbar(leadingContent);
    final bottomFlies =
        routeToolbarMotion &&
        ScaffoldToolbars.canFlyToolbar([
          ...bottomLeading,
          ...bottomCenter,
          ...bottomTrailing,
        ]) &&
        ScaffoldToolbars.canFlyBottomBar(widget.bottomBar);
    final routeBottom = bottomFlies
        ? prismToolbarRouteFlight(
            slot: PrismToolbarFlightSlot.bottom,
            spacing: prismToolbarMergeSpacing,
            child: bottomBar ?? const SizedBox.shrink(),
          )
        : bottomBar;
    final routeLeading =
        routeToolbarMotion &&
            !rail &&
            ScaffoldToolbars.canFlyLeading(leadingWidget) &&
            ScaffoldToolbars.canFlyToolbar(leadingContent)
        ? prismToolbarRouteFlight(
            slot: PrismToolbarFlightSlot.leading,
            spacing: prismToolbarMergeSpacing,
            child: leading ?? const SizedBox.shrink(),
          )
        : leading;
    final topControlSize = rail || p.corner != null
        ? PrismToolbarSize.bottom
        : PrismToolbarSize.navigation;
    final actions = PrismToolbar(
      key: const ValueKey('top-actions'),
      content: content,
      style: prismToolbarStyleFor(context, topControlSize),
      axis: rail ? Axis.vertical : Axis.horizontal,
    );
    final routeActions = switch ((rail, animateRail, animateActions)) {
      (true, true, _) => prismToolbarRouteFlight(
        slot: PrismToolbarFlightSlot.rail,
        spacing: prismToolbarMergeSpacing,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null)
              ConstrainedBox(
                key: _railLeadingKey,
                constraints: const BoxConstraints(
                  maxWidth: _ChromeLayout._railWidth,
                ),
                child: leading,
              ),
            if (leading != null) const SizedBox(height: _ChromeLayout._railGap),
            Flexible(
              child: PrismToolbarAnchor(
                control: _railLeadingKey,
                child: actions,
              ),
            ),
          ],
        ),
      ),
      (false, _, true) => prismToolbarRouteFlight(
        slot: PrismToolbarFlightSlot.trailing,
        spacing: prismToolbarMergeSpacing,
        child: PrismToolbarAnchor(trailing: true, child: actions),
      ),
      _ => content.isEmpty ? null : actions,
    };

    return _ScaffoldToolbars(
      barLeading: barLeading,
      trailing: trailing,
      barActions: barActions,
      principal: principal,
      leading: leading,
      suppliedTitle: suppliedTitle,
      railBottomContent: railBottomContent,
      bottomBar: bottomBar,
      content: content,
      isolated: isolated,
      outermost: outermost,
      animateRail: animateRail,
      routeBottom: routeBottom,
      routeLeading: routeLeading,
      topControlSize: topControlSize,
      routeActions: routeActions,
    );
  }
}

typedef _TabBarPlan = ({
  PrismChromePlacement resolved,
  bool rail,
  PrismTabBarPlacement? explicitDock,
  bool verticalTabs,
  bool regular,
  PrismTabBar? sidebarTabs,
  PrismTabBar? searchBar,
  int searchIndex,
  bool searchApplies,
  bool searchActive,
  bool minimizesTabBar,
});

_TabBarPlan _resolveTabBarPlan(
  PrismScaffold widget,
  PrismSystemChromeData? system, {
  required EdgeInsets viewPadding,
  required double width,
  required bool clearOfRail,
}) {
  final resolved =
      widget.placement ??
      (clearOfRail
          ? PrismChromePlacement.bottom
          : prismSystemChromePlacement(viewPadding, system));
  final rail = resolved.isRail;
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
  final regular = switch (system?.horizontalSizeClass) {
    PrismSizeClass.regular => true,
    PrismSizeClass.compact => false,
    null => width >= 700,
  };
  final tabBar = widget.tabBar;
  final sidebarTabs =
      widget.tabBarPlacement == PrismTabBarPlacement.sidebar &&
          regular &&
          tabBar is PrismTabBar
      ? tabBar
      : null;
  final searchBar = tabBar is PrismTabBar ? tabBar : null;
  final searchIndex =
      searchBar?.tabs.indexWhere((tab) => tab.role == PrismTabRole.search) ??
      -1;
  final searchApplies =
      widget.tabBarSearch != null &&
      searchBar != null &&
      searchIndex >= 0 &&
      sidebarTabs == null &&
      !searchBar.tabs.any((tab) => tab.role == PrismTabRole.prominent) &&
      (verticalTabs
          ? rail && explicitDock == null
          : explicitDock != PrismTabBarPlacement.top);
  return (
    resolved: resolved,
    rail: rail,
    explicitDock: explicitDock,
    verticalTabs: verticalTabs,
    regular: regular,
    sidebarTabs: sidebarTabs,
    searchBar: searchBar,
    searchIndex: searchIndex,
    searchApplies: searchApplies,
    searchActive: searchApplies && searchBar.selectedIndex == searchIndex,
    minimizesTabBar:
        tabBar != null &&
        sidebarTabs == null &&
        !verticalTabs &&
        explicitDock != PrismTabBarPlacement.top,
  );
}
