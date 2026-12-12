part of 'prism_scaffold.dart';

extension _ScaffoldChromeSlots on _PrismScaffoldState {
  Widget _buildChromeLayout(
    BuildContext context,
    PrismSystemChromeData? system,
    _ScaffoldPlacement p,
    _ScaffoldToolbars t,
    _ScaffoldChromeMetrics m,
  ) {
    final children = <LayoutId>[
      _buildBodySlot(p, m),
      ..._buildScrollEdgeSlots(t, m),
      if (t.bottomBar != null)
        LayoutId(
          id: _Slot.bottomBar,
          child: PrismGroupMembers(child: t.routeBottom!),
        )
      else if (t.routeBottom != null)
        LayoutId(id: _Slot.bottomFlight, child: t.routeBottom!),
      ..._buildTitleSlots(m),
      if (widget.accessory case final accessory?)
        LayoutId(
          id: _Slot.accessory,
          child: PrismGroupMembers(child: accessory),
        ),
      ..._buildToolbarSlots(context, p, t),
      ..._buildTabAndSidebarSlots(context, p, m),
    ];

    return CustomMultiChildLayout(
      delegate: _ChromeLayout(
        refreshBoundary: _refreshBoundary,
        bottomBarExtent: _bottomBarExtent,
        placement: p.resolved,
        minimization: _minimization.progress,
        onMinimizationExtent: _minimization.setExtent,
        adjustsMinimizationInsets:
            m.navigation.minimizationSafeArea ==
            PrismMinimizationSafeArea.enabled,
        slidesOff: m.hidesOnScrollDown,
        tabDock: p.explicitDock,
        style: p.scaffoldStyle,
        viewPadding: p.padding,
        keyboard: widget.resizeToAvoidBottomInset ? p.keyboard : 0,
        searchKeyboard: p.keyboard,
        searchProgress: _searchProgress,
        accessory: _accessory,
        accessoryKind: p.accessoryShown ? p.accessoryKind : null,
        accessoryTrailing:
            p.accessoryBar != null &&
            prismMinimizedTrailing(
              p.accessoryBar!.tabs,
              p.accessoryBar!.selectedIndex,
            ),
        textDirection: Directionality.of(context),
        iOS: PrismPlatform.isIOS,
        topBar: m.topBar,
        accessoryHeight: widget.accessory?.preferredSize.height ?? 0,
        titleRowHeight: m.titleRowHeight,
        controlRowHeight: m.controlRowHeight,
        contentSpacing:
            m.navigation.contentSpacing ??
            (m.nativeDuoRow && widget.accessory == null
                ? barFrameClearance
                : p.rail || p.sidebarTabs != null || p.corner != null
                ? 16
                : PrismScaffold.topBarClearance),
        titleAlignment: m.titleAlignment,
        contentPadding: m.contentPadding,
        expandedHeight: m.expandedHeight,
        largeTitleTop: widget.subtitle == null
            ? NavigationBarRow.largeTitleTop
            : NavigationBarRow.largeTitleTopWithSubtitle,
        collapseExtent: m.extent,
        scrollOffset: _layoutOffset,
        overscroll: _overscroll,
        titleGutter: NavigationBarRow.gutterOf(
          m.navigation,
          system,
          sheet: widget.sheet,
        ),
        titleGap: m.navigation.controlGap ?? NavigationBarRow.controlGap,
        actionsTop: p.actionsTop,
        railBottom: p.railBottom,
        sheet: widget.sheet,
        fullEdge: m.fullEdge,
        compactEdgeHeight: m.compactEdge.height,
        compactWhenHidden: m.compactWhenHidden,
        revealed: _minimization.revealed,
        edgeFrame:
            widget.accessory == null &&
                m.edgeStyle.variant == PrismScrollEdgeVariant.hard
            ? barFrameClearance
            : 0,
        edgeInset: topEdgeInset(
          m.inlineTitle,
          bareRows: widget.accessory != null || m.expandedTitle != null,
          style: m.edgeStyle,
        ),
        corner: p.corner,
        sidebar: p.sidebar
            ? (p.sidebarLeft ? AxisDirection.left : AxisDirection.right)
            : null,
        overlaySidebar: p.overlaySidebar,
        reveal: _reveal,
      ),
      children: [for (final child in children) _wrapChromeSlot(child, p, m)],
    );
  }

  LayoutId _buildBodySlot(_ScaffoldPlacement p, _ScaffoldChromeMetrics m) =>
      LayoutId(
        id: _Slot.body,
        child: PrismChrome(
          placement: p.resolved,
          viewPadding: p.viewPadding,
          child: _InsetBody(
            consumeKeyboard: widget.resizeToAvoidBottomInset,
            ownsScrollView: widget.slivers != null,
            features: m.features,
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (n) {
                if (n.depth != widget.scrollDepth) return false;
                _tabBarMinimization.restoreAtEdge(n.metrics);
                return _onScroll(n.metrics, dimensionsChanged: true);
              },
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.depth != widget.scrollDepth) return false;
                  _tabBarMinimization.handle(n);
                  _refreshKey.currentState?.handleScroll(n);
                  _snapLargeTitle(n);
                  return _onScroll(n.metrics);
                },
                child: ValueListenableBuilder<double>(
                  valueListenable: _refreshDisplacement,
                  builder: (context, displacement, child) =>
                      Transform.translate(
                        offset: Offset(0, displacement),
                        child: child,
                      ),
                  child: _content(),
                ),
              ),
            ),
          ),
        ),
      );

  List<LayoutId> _buildScrollEdgeSlots(
    _ScaffoldToolbars t,
    _ScaffoldChromeMetrics m,
  ) {
    double edgePresence() =>
        widget.accessory == null && m.fullEdge && !m.compactWhenHidden
        ? 1 - _minimization.progress.value
        : 1;
    double edgeScrollOffset(bool revealed) {
      if (m.hidesOnScrollDown &&
          widget.accessory == null &&
          m.fullEdge &&
          !m.compactWhenHidden &&
          !revealed) {
        return _scrollOffset.value - _minimization.distance;
      }
      return _scrollOffset.value;
    }

    return [
      if (m.edges &&
          !widget.hiddenScrollEdges.contains(PrismEdge.top) &&
          (m.fullEdge || (m.compactEdge.target > 0 && m.hasChrome)))
        LayoutId(
          id: _Slot.scrollEdge,
          child: PrismGroupMembers(
            child: ValueListenableBuilder<bool>(
              valueListenable: _minimization.revealed,
              builder: (context, revealed, _) => ScrollEdgeProgressBuilder(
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
                      revealExtent: m.revealExtent,
                    ),
                builder: (context, progress) => PrismScrollEdge(
                  progress: progress,
                  color: m.fill,
                  style: !m.fullEdge || (m.compactWhenHidden && !revealed)
                      ? m.compactEdge.style
                      : navigationScrollEdgeStyle(m.edgeStyle, edgePresence()),
                ),
              ),
            ),
          ),
        ),
      if (m.edges &&
          t.bottomBar != null &&
          !widget.hiddenScrollEdges.contains(PrismEdge.bottom))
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
                    (_bottomBarExtent.value / m.revealExtent).clamp(0.0, 1.0) *
                    PrismScrollEdge.progressFor(
                      _scrollRemaining.value,
                      revealExtent: m.revealExtent,
                    ),
                builder: (context, progress) => PrismScrollEdge(
                  edge: PrismEdge.bottom,
                  progress: progress,
                  color: m.fill,
                  style:
                      (widget.scrollEdgeStyle ?? const PrismScrollEdgeStyle())
                          .copyWith(variant: PrismScrollEdgeVariant.soft),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _buildHeader(
    _ScaffoldChromeMetrics m,
    Widget child,
    TextStyle style, {
    required bool large,
  }) {
    final text = prismNavigationHeading(
      child,
      style,
      menu: large ? null : m.titles.menu,
      onMenuSelected: widget.onTitleMenuSelected,
    );
    if (!m.swaps && !m.minimizes) return text;
    return AnimatedBuilder(
      animation: Listenable.merge([
        _largeFade,
        _inlineFade,
        _minimization.progress,
        _minimization.revealed,
      ]),
      builder: (context, child) {
        final eligible =
            large ||
            !m.swaps ||
            !m.hidesOnScrollDown ||
            _minimization.revealed.value;
        final visible =
            eligible && (!m.swaps || (large ? !_collapsed : _collapsed));
        final inline = _inlineFade.value;
        final opacity =
            (m.swaps ? (large ? 1 - _largeFade.value : inline) : 1.0) *
            (m.hidesOnScrollDown ? 1.0 : 1 - _minimization.progress.value) *
            (eligible ? 1 : 0);
        final moved = large || !m.swaps
            ? child!
            : Transform.translate(
                offset: Offset(0, 15 * (1 - inline)),
                child: child,
              );
        final presentation = !large && m.inlineTitle is PrismTitle
            ? PrismPresence(
                progress: AlwaysStoppedAnimation(opacity),
                contentBlur: m.titleBlur,
                materialize: !prismReducedMotionOf(context),
                child: moved,
              )
            : PrismContentPresence(
                presence: opacity,
                blur: large ? 0 : m.titleBlur,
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

  List<LayoutId> _buildTitleSlots(_ScaffoldChromeMetrics m) {
    Widget titleSlot(Widget child, {required bool large}) => m.sharedTitle
        ? prismNavigationTitleSlot(
            motion: _titleMotion,
            visible: () => large != _collapsed,
            child: child,
          )
        : child;
    Widget titleContent(Widget child) => m.sharedTitle
        ? KeyedSubtree(key: _sharedTitleKey, child: child)
        : child;

    return [
      if (m.inlineTitle case final title? when !(m.scrollsAway && m.swaps))
        LayoutId(
          id: _Slot.title,
          child: m.largeInRow && !m.minimizes
              ? ValueListenableBuilder<double>(
                  valueListenable: _scrollOffset,
                  builder: (context, offset, _) => prismNavigationPinnedTitle(
                    title: title,
                    compact: m.titles.compact ?? title,
                    subtitle: widget.subtitle,
                    largeStyle: m.largeTitleStyle,
                    compactStyle: m.titleStyle,
                    largeSubtitleStyle: m.largeSubtitleStyle,
                    compactSubtitleStyle: m.subtitleStyle,
                    alignment: m.titleAlignment,
                    collapsed:
                        offset >=
                            (m.navigation.revealExtent ??
                                NavigationBarRow.pinnedTitleRevealExtent) &&
                        offset > 0,
                    controlHeight: m.titleControlHeight,
                    decorate: (child, style) =>
                        _buildHeader(m, child, style, large: false),
                    menu: m.titles.menu != null,
                  ),
                )
              : titleSlot(
                  _buildHeader(
                    m,
                    prismTitled(
                      prismNavigationMenuTitle(
                        titleContent(title),
                        menu: m.titles.menu != null,
                      ),
                      widget.subtitle,
                      m.rowSubtitleStyle,
                      large: false,
                      controlHeight: m.titleControlHeight,
                      alignment: prismTitleTextAlignment(m.titleAlignment),
                    ),
                    m.rowTitleStyle,
                    large: false,
                  ),
                  large: false,
                ),
        ),
      if (m.expandedTitle case final title?)
        LayoutId(
          id: _Slot.largeTitle,
          child: titleSlot(
            ValueListenableBuilder<double>(
              valueListenable: _overscroll,
              builder: (context, overscroll, child) => Transform.translate(
                offset: Offset(0, overscroll),
                child: child,
              ),
              child: Align(
                alignment: prismTitleBoxAlignment(
                  m.navigation.largeTitleAlignment ??
                      PrismTitleAlignment.leading,
                ),
                child: _buildHeader(
                  m,
                  prismTitled(
                    titleContent(title),
                    widget.subtitle,
                    m.largeSubtitleStyle,
                    large: true,
                    alignment:
                        m.navigation.largeTitleAlignment ??
                        PrismTitleAlignment.leading,
                    subtitleOffset:
                        m.scaler.scale(
                          m.largeTitleStyle.fontSize ??
                              NavigationBarRow.largeTitleFontSize,
                        ) *
                        NavigationBarRow.largeTitleLineHeight /
                        NavigationBarRow.largeTitleFontSize,
                  ),
                  m.largeTitleStyle,
                  large: true,
                ),
              ),
            ),
            large: true,
          ),
        ),
    ];
  }

  List<LayoutId> _buildToolbarSlots(
    BuildContext context,
    _ScaffoldPlacement p,
    _ScaffoldToolbars t,
  ) => [
    if (p.sidebarTabs != null)
      LayoutId(
        id: _Slot.sidebarToggle,
        child: PrismVisibility(
          visible: p.sidebarToggle || p.overlaySidebar,
          transition: p.sidebarToggle
              ? PrismTransition.materialize
              : PrismTransition.identity,
          style: PrismTransitionStyle(
            enterSpring: PrismSpring.physical(NativeSidebar.spring),
            materializeScale: NativeSidebar.toggleEntryScale,
          ),
          child: ExcludeSemantics(
            excluding: !p.sidebarToggle,
            child: ExcludeFocus(
              excluding: !p.sidebarToggle,
              child: SidebarToggle(
                label:
                    widget.showSidebarLabel ??
                    PrismLocalizations.of(context).showSidebarButtonLabel,
                onPressed: () => _setSidebarHidden(false),
              ),
            ),
          ),
        ),
      ),
    if (!t.animateRail && t.routeLeading != null)
      LayoutId(
        id: _Slot.leading,
        child: PrismGroupMembers(child: t.routeLeading!),
      ),
    if (t.routeActions != null)
      LayoutId(
        id: _Slot.actions,
        child: PrismGroupMembers(child: t.routeActions!),
      ),
    if (prismToolbarHasContent(t.barLeading))
      LayoutId(
        id: _Slot.barLeading,
        child: PrismGroupMembers(
          child: PrismToolbar(
            content: t.barLeading,
            style: prismToolbarStyleFor(context, PrismToolbarSize.navigation),
            axis: Axis.horizontal,
          ),
        ),
      ),
    if (prismToolbarHasContent(t.barActions))
      LayoutId(
        id: _Slot.barActions,
        child: PrismGroupMembers(
          child: PrismToolbar(
            content: t.barActions,
            style: prismToolbarStyleFor(context, PrismToolbarSize.navigation),
            axis: Axis.horizontal,
          ),
        ),
      ),
    if (t.railBottomContent.isNotEmpty)
      LayoutId(
        id: _Slot.railBottom,
        child: PrismGroupMembers(
          child: PrismToolbar(
            content: t.railBottomContent,
            style: prismToolbarStyleFor(context, PrismToolbarSize.bottom),
            axis: Axis.vertical,
          ),
        ),
      ),
    if (widget.trailing case final trailing?)
      LayoutId(
        id: _Slot.trailing,
        child: PrismGroupMembers(child: trailing),
      ),
  ];

  List<LayoutId> _buildTabAndSidebarSlots(
    BuildContext context,
    _ScaffoldPlacement p,
    _ScaffoldChromeMetrics m,
  ) => [
    if (widget.tabBarAccessory case final accessory? when p.accessoryShown)
      LayoutId(
        id: _Slot.tabBarAccessory,
        child: PrismGroupMembers(
          child: ValueListenableBuilder<bool>(
            valueListenable: _tabBarMinimization.minimized,
            builder: (context, minimized, child) {
              final state =
                  p.accessoryKind == TabBarAccessoryKind.detached ||
                      p.accessoryBar == null
                  ? TabBarAccessoryState.expanded
                  : p.searchActive
                  ? TabBarAccessoryState.search
                  : p.accessoryKind == TabBarAccessoryKind.bar &&
                        (p.accessoryBar!.minimized ||
                            (p.minimizesTabBar && minimized))
                  ? TabBarAccessoryState.inline
                  : TabBarAccessoryState.expanded;
              _accessory.move(state, immediate: prismReducedMotionOf(context));
              return TabBarAccessory(
                placement: state == TabBarAccessoryState.inline
                    ? PrismTabBarAccessoryPlacement.inline
                    : PrismTabBarAccessoryPlacement.expanded,
                style:
                    (PrismTheme.of(context).tabBar ?? const PrismTabBarStyle())
                        .merge(p.accessoryBar?.style)
                        .resolve(PrismColorResolver.of(context)),
                child: child!,
              );
            },
            child: accessory,
          ),
        ),
      ),
    if (p.showTabBar)
      LayoutId(
        id: _Slot.tabBar,
        child: PrismGroupMembers(
          child: ValueListenableBuilder<bool>(
            valueListenable: _tabBarMinimization.minimized,
            builder: (context, minimized, child) => PrismChrome(
              placement: p.resolved,
              viewPadding: p.viewPadding,
              axis: p.verticalTabs ? Axis.vertical : Axis.horizontal,
              systemTabRail: p.rail && p.explicitDock == null,
              tabBarMinimized: p.minimizesTabBar && minimized,
              onTabBarExpand: _tabBarMinimization.expand,
              tabBarSearch: p.tabBarSearch,
              tabBarRow: p.tabBarRow,
              child: child!,
            ),
            child: switch (widget.tabBarBuilder) {
              final builder? => Builder(
                builder: (context) => builder(context, p.tabBar!),
              ),
              null => p.tabBar!,
            },
          ),
        ),
      ),
    if (widget.tabBarSearch case final search? when p.searchShown)
      LayoutId(
        id: _Slot.tabBarSearch,
        child: PrismGroupMembers(
          child: _tabBarSearchField(
            search,
            active: p.searchActive,
            tab: p.searchBar!.tabs[p.searchIndex],
            tabIconSize: p.searchIconSize,
            tabIconColor: p.searchIconColor,
            closeLeading: p.verticalTabs
                ? p.resolved == PrismChromePlacement.leftRail
                : Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    if (p.overlaySidebar && p.sidebar)
      LayoutId(
        id: _Slot.sidebarScrim,
        child: IgnorePointer(
          ignoring: p.sidebarHidden,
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
    if (p.sidebar)
      LayoutId(
        id: _Slot.sidebar,
        child: IgnorePointer(
          ignoring: p.sidebarHidden,
          child: ExcludeFocus(
            excluding: p.sidebarHidden,
            child: ExcludeSemantics(
              excluding: p.sidebarHidden,
              child: PrismSidebar(
                tabBar: p.sidebarTabs!,
                top: m.top,
                hideLabel: widget.hideSidebarLabel,
                onHide: () => _setSidebarHidden(true),
                onSelect: p.overlaySidebar
                    ? () => _setSidebarHidden(true)
                    : null,
              ),
            ),
          ),
        ),
      ),
  ];

  LayoutId _wrapChromeSlot(
    LayoutId child,
    _ScaffoldPlacement p,
    _ScaffoldChromeMetrics m,
  ) {
    final moves = switch (child.id) {
      _Slot.title ||
      _Slot.largeTitle ||
      _Slot.sidebarToggle ||
      _Slot.barLeading ||
      _Slot.barActions ||
      _Slot.trailing => true,
      _Slot.leading || _Slot.actions => !p.rail,
      _Slot.tabBar => p.explicitDock == PrismTabBarPlacement.top,
      _ => false,
    };
    final protectsOverlay =
        child.id != _Slot.sidebar && child.id != _Slot.sidebarScrim;
    final obscured =
        protectsOverlay && p.overlaySidebar && p.sidebar && !p.sidebarHidden;
    if (!moves && !protectsOverlay) return child;
    var content = child.child;
    if (moves) {
      content = NavigationBarPresence(
        progress: _minimization.progress,
        fades: !m.hidesOnScrollDown,
        child: content,
      );
    }
    if (protectsOverlay) {
      content = ExcludeFocus(
        excluding: obscured,
        child: ExcludeSemantics(excluding: obscured, child: content),
      );
    }
    return LayoutId(id: child.id, child: content);
  }
}
