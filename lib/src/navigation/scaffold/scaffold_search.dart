part of 'prism_scaffold.dart';

extension _ScaffoldSearch on _PrismScaffoldState {
  int _resolveSearchReturn(PrismTabBar bar, int search) {
    if (bar.selectedIndex != search) return bar.selectedIndex;
    if (_searchReturn case final kept?
        when kept != search && kept < bar.tabs.length) {
      return kept;
    }
    final ordinary = bar.tabs.indexWhere((tab) => tab.role == null);
    return ordinary >= 0 ? ordinary : (search == 0 ? 1 : 0);
  }

  void _syncBarState() {
    final system = _hasChromeScope
        ? _scopedChrome
        : PrismSystemChrome.listenable.value;
    final viewPadding = _clearOfRail
        ? _viewPadding.copyWith(left: 0, right: 0)
        : _viewPadding;
    final resolved =
        widget.placement ??
        (_clearOfRail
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
      null => _mediaSize.width >= 700,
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
    final searchRail = rail && explicitDock == null;
    final searchApplies =
        widget.tabBarSearch != null &&
        searchBar != null &&
        searchIndex >= 0 &&
        sidebarTabs == null &&
        !searchBar.tabs.any((tab) => tab.role == PrismTabRole.prominent) &&
        (verticalTabs ? searchRail : explicitDock != PrismTabBarPlacement.top);
    if (searchBar != null && searchIndex >= 0) {
      _searchReturn = _resolveSearchReturn(searchBar, searchIndex);
    }
    final searchActive =
        searchApplies && searchBar.selectedIndex == searchIndex;
    _syncSearch(searchActive, keyboard: _keyboard);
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
  }

  void _scheduleClearOfRail(bool clear) {
    _pendingClearOfRail = clear;
    if (_clearOfRailScheduled) return;
    _clearOfRailScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _clearOfRailScheduled = false;
      if (!mounted || _clearOfRail == _pendingClearOfRail) return;
      _clearOfRail = _pendingClearOfRail;
      _syncBarState();
    });
  }

  void _syncSearch(bool active, {required double keyboard}) {
    final reduced = _reducedMotion;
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
                  final gap = TabBarMetrics.searchFieldGap * shown;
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
                          child: PrismSearchField(
                            controller: search.controller,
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
                            style: (search.style ?? const PrismSearchStyle())
                                .merge(
                                  PrismSearchStyle(
                                    showCancelButton: false,
                                    showClearButton: shown < 1 ? false : null,
                                    height: height,
                                    textStyle: TextStyle(
                                      color: fade(
                                        appearance.textStyle?.color ??
                                            colors.label,
                                      ),
                                    ),
                                    placeholderStyle: TextStyle(
                                      color: fade(
                                        appearance.placeholderStyle?.color ??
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
}
