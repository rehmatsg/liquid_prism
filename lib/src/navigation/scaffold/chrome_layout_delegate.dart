part of 'prism_scaffold.dart';

class _BottomToolbar extends StatelessWidget {
  const new({
    required this.leading,
    required this.center,
    required this.trailing,
  });

  final List<PrismToolbarContent> leading;
  final List<PrismToolbarContent> center;
  final List<PrismToolbarContent> trailing;

  static const double sideMargin = 28;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _bar(
      ScaffoldToolbars.foldBottom(
        context,
        constraints.maxWidth - 2 * sideMargin,
        (leading: leading, center: center, trailing: trailing),
        label: PrismLocalizations.of(context).moreButtonLabel,
        icon: PrismTheme.of(context).toolbar?.overflowIcon,
      ),
    ),
  );

  Widget _bar(BottomToolbarContent content) {
    final (:leading, :center, :trailing) = content;
    Widget edge(List<PrismToolbarContent> content, AlignmentDirectional at) =>
        Align(
          alignment: at,
          heightFactor: 1,
          child: PrismToolbar(content: content),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: sideMargin),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (center.isNotEmpty) PrismToolbar(content: center),
          if (leading.isNotEmpty)
            edge(leading, AlignmentDirectional.centerStart),
          if (trailing.isNotEmpty)
            edge(trailing, AlignmentDirectional.centerEnd),
        ],
      ),
    );
  }
}

class _ChromeLayout extends MultiChildLayoutDelegate {
  new({
    required this.placement,
    required this.minimization,
    required this.onMinimizationExtent,
    required this.refreshBoundary,
    required this.shownTop,
    required this.bottomBarExtent,
    required this.adjustsMinimizationInsets,
    required this.slidesOff,
    required this.tabDock,
    required this.style,
    required this.viewPadding,
    required this.keyboard,
    required this.searchKeyboard,
    required this.searchProgress,
    required this.accessory,
    required this.accessoryKind,
    required this.accessoryTrailing,
    required this.textDirection,
    required this.iOS,
    required this.topBar,
    required this.accessoryHeight,
    required this.titleRowHeight,
    required this.controlRowHeight,
    required this.contentSpacing,
    required this.titleAlignment,
    required this.contentPadding,
    required this.expandedHeight,
    required this.largeTitleTop,
    required this.collapseExtent,
    required this.scrollOffset,
    required this.searchGap,
    required this.rowLeaves,
    required this.searchLift,
    required this.overscroll,
    required this.titleGutter,
    required this.titleGap,
    required this.actionsTop,
    required this.actionsReserve,
    required this.railBottom,
    required this.sheet,
    required this.fullEdge,
    required this.compactEdgeHeight,
    required this.compactWhenHidden,
    required this.revealed,
    required this.edgeFrame,
    required this.edgeInset,
    required this.corner,
    required this.occlusions,
    required this.fold,
    required this.compactHeight,
    required this.compactTabBar,
    required this.levelFold,
    required this.suggestionsGap,
    required this.suggestionsPlace,
    required this.onSearchField,
    required this.sidebar,
    required this.overlaySidebar,
    required this.reveal,
  }) : super(
         relayout: Listenable.merge([
           reveal,
           scrollOffset,
           overscroll,
           minimization,
           revealed,
           searchProgress,
           searchLift,
           accessory,
         ]),
       );

  final PrismChromePlacement placement;
  final EdgeInsets viewPadding;
  final PrismTabBarPlacement? tabDock;
  final Animation<double> minimization;
  final ValueChanged<double> onMinimizationExtent;
  final ValueNotifier<Rect> refreshBoundary;
  final _ShownTop shownTop;

  final ValueNotifier<double> bottomBarExtent;
  final bool adjustsMinimizationInsets;

  final bool slidesOff;
  final PrismScaffoldStyle style;
  final double keyboard;
  final double searchKeyboard;
  final ValueListenable<double> searchProgress;
  final TabBarAccessoryMotion accessory;
  final TabBarAccessoryKind? accessoryKind;
  final bool accessoryTrailing;
  final double actionsTop;

  /// Room the leading controls and the title keep beside the actions.
  final double actionsReserve;
  final double railBottom;
  final bool sheet;

  final double edgeFrame;

  final double edgeInset;

  final bool fullEdge;

  final double compactEdgeHeight;

  final bool compactWhenHidden;

  final ValueListenable<bool> revealed;

  final double accessoryHeight;

  final double contentSpacing;
  final PrismTitleAlignment titleAlignment;
  final EdgeInsets contentPadding;
  final double titleRowHeight;
  final double controlRowHeight;
  final double expandedHeight;
  final double collapseExtent;
  final double titleGutter;
  final double largeTitleTop;
  final double titleGap;
  final ValueListenable<double> scrollOffset;

  /// Space over a page's search bar that stays when it sticks.
  final double searchGap;

  /// Whether the bar's row scrolls off with the page.
  final bool rowLeaves;

  /// How far a page's search has taken the place of its bar.
  final SearchLift searchLift;
  final ValueListenable<double> overscroll;

  final Rect? corner;
  final List<Rect> occlusions;
  final ({Rect frame, bool active})? fold;
  final bool compactHeight;
  final bool compactTabBar;

  /// The active fold that crosses the window from side to side.
  final Rect? levelFold;
  final double suggestionsGap;
  final SearchSuggestionsPlace suggestionsPlace;
  final ValueChanged<Rect?> onSearchField;
  final TextDirection textDirection;
  final bool iOS;
  final bool topBar;

  final AxisDirection? sidebar;
  final bool overlaySidebar;

  final Animation<double> reveal;

  static EdgeInsets withRail(
    EdgeInsets viewPadding,
    PrismChromePlacement placement,
  ) => switch (placement) {
    PrismChromePlacement.leftRail => viewPadding.copyWith(
      left: math.max(viewPadding.left, _railStrip),
    ),
    PrismChromePlacement.rightRail => viewPadding.copyWith(
      right: math.max(viewPadding.right, _railStrip),
    ),
    PrismChromePlacement.bottom => viewPadding,
  };

  static double railBottomOf(
    Size size,
    EdgeInsets viewPadding,
    PrismChromePlacement placement,
    List<Rect> occlusions, {
    bool compactHeight = false,
  }) {
    final column = _railColumn(size, viewPadding, placement);
    final below = [
      for (final region in occlusions)
        if (region.overlaps(column) && region.center.dy >= size.height / 2)
          region.top,
    ];
    return below.isEmpty
        ? size.height - _railEnd(compactHeight)
        : below.reduce(math.min);
  }

  static Rect _railColumn(
    Size size,
    EdgeInsets viewPadding,
    PrismChromePlacement placement,
  ) => placement == PrismChromePlacement.rightRail
      ? Rect.fromLTRB(
          size.width - viewPadding.right,
          0,
          size.width,
          size.height,
        )
      : Rect.fromLTRB(0, 0, viewPadding.left, size.height);

  static double railActionsTop(
    Size size,
    EdgeInsets viewPadding,
    PrismChromePlacement placement,
    List<Rect> occlusions, {
    bool reported = false,
    bool compactHeight = false,
  }) {
    final column = _railColumn(size, viewPadding, placement);
    final inRail = [
      for (final region in occlusions)
        if (region.overlaps(column) && region.center.dy < size.height / 2)
          region.bottom,
    ];
    if (inRail.isNotEmpty) return inRail.reduce(math.max);
    if (reported || viewPadding.top > 0) {
      return math.max(
        viewPadding.top,
        math.max(NavigationBarRow.minimumTop, _railEnd(compactHeight)),
      );
    }
    return size.width > size.height
        ? _railActionsTopLandscape
        : _railActionsTopPortrait;
  }

  static const _tabBarMargin = 21.0;
  static const _compactSideMargin = 38.0;
  static const _compactBottomMargin = 20.0;
  static const double _compactRowInset =
      _compactSideMargin - NavigationBarRow.edge;
  static const _tabBarMaxWidth = 400.0;
  static const _compactAccessoryMaxWidth = 640.0;
  static const _tabBarContentGap = 3.0;
  static const _bottomBarGap = 28.0;
  static const _compactBottomBarGap = 22.0;
  static const _duoBottomBarGap = 24.0;
  static const _bottomBarKeyboardGap = 10.0;
  static const _railGap = 12.0;
  static const _railWidth = 48.0;
  static const _railEdge = 24.0;
  static const double _railStrip = _railGap + _railWidth + _railEdge;
  static const _compactRailWidth = 44.0;

  /// Distance of a rail's controls from the window's top and bottom edges,
  /// which is their distance from its side.
  static double _railEnd(bool compactHeight) =>
      _railEdge + (compactHeight ? (_railWidth - _compactRailWidth) / 2 : 0);

  /// The window's horizontal margins around a bottom tab bar. A short window's
  /// are measured from its edge, over the sensor housing's inset.
  static ({double left, double right}) tabBarSides(
    EdgeInsets viewPadding, {
    required bool compactHeight,
  }) => compactHeight
      ? (
          left: _compactSideMargin - viewPadding.left,
          right: _compactSideMargin - viewPadding.right,
        )
      : (left: _tabBarMargin, right: _tabBarMargin);

  double get _tabBarBottom => !iOS
      ? viewPadding.bottom + 10
      : compactTabBar
      ? _compactBottomMargin
      : _tabBarMargin;

  double get _defaultTabBarWidth => !compactTabBar
      ? _tabBarMaxWidth
      : accessoryKind == null
      ? double.infinity
      : _compactAccessoryMaxWidth;
  static const _railActionsTopPortrait = 170.0;
  static const _railActionsTopLandscape = 120.0;

  @override
  void performLayout(Size size) {
    final rail = placement.isRail;
    final right = placement == PrismChromePlacement.rightRail;
    var top = NavigationBarRow.topOf(
      sheet: sheet,
      corner: corner,
      viewPadding: viewPadding,
      contentPadding: contentPadding,
      compactRail: rail && compactHeight,
    );
    final naturalTop = top;
    final rtl = textDirection == TextDirection.rtl;
    final railLeft = viewPadding.left;
    final railRight = size.width - viewPadding.right;
    const sidebarWidth = NativeSidebar.width;
    final shown = sidebar == null ? 0.0 : reveal.value.clamp(0.0, 1.0);
    final occupied = overlaySidebar ? 0.0 : shown;
    var contentLeft = sidebar == AxisDirection.left
        ? railLeft + (math.max(railLeft, sidebarWidth) - railLeft) * occupied
        : railLeft;
    var contentRight = sidebar == AxisDirection.right
        ? railRight -
              (railRight - math.min(railRight, size.width - sidebarWidth)) *
                  occupied
        : railRight;
    final pageLeft = sidebar == AxisDirection.left
        ? sidebarWidth * occupied
        : 0.0;
    final pageRight = sidebar == AxisDirection.right
        ? size.width - sidebarWidth * occupied
        : size.width;
    final barRow = topBar ? titleRowHeight + contentPadding.bottom : 0.0;
    final lead = expandedHeight > 0 ? barFrameClearance : 0.0;
    final expanded = expandedHeight + lead;
    final collapse = collapseExtent == 0
        ? (scrollOffset.value > 0 ? 1.0 : 0.0)
        : (scrollOffset.value / (collapseExtent + lead)).clamp(0.0, 1.0);
    final gap = expandedHeight > 0 || !topBar ? 0.0 : searchGap;
    final largeHeight = searchGap > 0
        ? expanded - math.min(scrollOffset.value, expandedHeight)
        : expanded * (1 - collapse);
    final rowScrolled = rowLeaves
        ? math.min(scrollOffset.value, barRow + gap)
        : 0.0;
    final header = barRow + gap + largeHeight - rowScrolled;
    final lift = searchLift.value;
    final lifted = searchLift.travel(header, resting: barRow + gap + expanded);
    final headerHeight = header * (1 - lift);

    var covered = EdgeInsets.only(
      top: topBar || accessoryHeight > 0
          ? top +
                barRow +
                expanded +
                gap +
                accessoryHeight +
                (expandedHeight > 0 && accessoryHeight == 0
                    ? 0
                    : contentSpacing)
          : top,
    );
    var topDockHeight = 0.0;
    var refreshHeaderBottom = naturalTop;
    final dockMargin = style.tabBarMargin?.resolve(textDirection);
    final dockAlignment = (style.tabBarAlignment ?? Alignment.center).resolve(
      textDirection,
    );
    final sideDock =
        tabDock == PrismTabBarPlacement.leading ||
        tabDock == PrismTabBarPlacement.trailing;
    if (hasChild(_Slot.tabBar) &&
        (sideDock || tabDock == PrismTabBarPlacement.top)) {
      final margin = dockMargin ?? const EdgeInsets.all(12);
      final dockTop = searchGap > 0
          ? math.max(naturalTop, top + headerHeight) + accessoryHeight
          : top + barRow + largeHeight + accessoryHeight;
      final availableHeight = math.max<double>(
        0,
        size.height -
            math.max(keyboard, viewPadding.bottom) -
            dockTop -
            margin.vertical,
      );
      final availableWidth = math.max<double>(
        0,
        contentRight - contentLeft - margin.horizontal,
      );
      final bar = layoutChild(
        _Slot.tabBar,
        BoxConstraints.loose(
          Size(
            math.min(availableWidth, style.tabBarMaxWidth ?? _tabBarMaxWidth),
            availableHeight,
          ),
        ),
      );
      if (sideDock) {
        final left = (tabDock == PrismTabBarPlacement.leading) != rtl;
        final x = left
            ? contentLeft + margin.left
            : contentRight - margin.right - bar.width;
        final y =
            dockTop +
            margin.top +
            (availableHeight - bar.height) * (dockAlignment.y + 1) / 2;
        positionChild(_Slot.tabBar, Offset(x, y));
        if (left) {
          contentLeft += bar.width + margin.horizontal;
        } else {
          contentRight -= bar.width + margin.horizontal;
        }
      } else {
        positionChild(
          _Slot.tabBar,
          Offset(
            contentLeft +
                margin.left +
                (availableWidth - bar.width) * (dockAlignment.x + 1) / 2,
            dockTop +
                margin.top -
                (barRow +
                        (accessoryHeight == 0 ? contentSpacing : 0) +
                        bar.height +
                        margin.vertical +
                        (slidesOff ? naturalTop : 0)) *
                    minimization.value,
          ),
        );
        refreshHeaderBottom = dockTop + margin.top + bar.height;
        topDockHeight = bar.height + margin.vertical;
        covered = covered.copyWith(top: covered.top + topDockHeight);
      }
    }

    final minimizedExtent =
        barRow + (accessoryHeight == 0 ? contentSpacing : 0) + topDockHeight;
    final travel = minimizedExtent + (slidesOff ? naturalTop : 0);
    onMinimizationExtent(travel);
    final least = searchGap > 0
        ? naturalTop + accessoryHeight + contentSpacing + topDockHeight
        : naturalTop;
    covered = covered.copyWith(top: math.max(least, covered.top - lifted));
    final moved = travel * minimization.value;
    top -= moved;

    final scrollTop = covered.top;
    final collapsed = topBar || accessoryHeight > 0
        ? math.max<double>(
            0,
            expanded -
                largeHeight -
                (expandedHeight > 0 && accessoryHeight == 0
                    ? contentSpacing
                    : 0) +
                rowScrolled,
          )
        : 0.0;
    shownTop.value = math.max(
      least,
      scrollTop - math.min(moved, minimizedExtent) - collapsed,
    );
    if (adjustsMinimizationInsets) {
      covered = covered.copyWith(
        top: math.max(least, covered.top - math.min(moved, minimizedExtent)),
      );
    }

    if (hasChild(_Slot.scrollEdge)) {
      final barBottom = top + headerHeight;
      final full = math.max<double>(
        0,
        (accessoryHeight > 0 ? math.max(naturalTop, barBottom) : barBottom) +
            accessoryHeight +
            topDockHeight +
            edgeFrame -
            edgeInset -
            (accessoryHeight == 0 ? math.min(lead, largeHeight) : 0),
      );

      final height = !fullEdge
          ? compactEdgeHeight
          : !compactWhenHidden
          ? full
          : revealed.value
          ? math.max(
              compactEdgeHeight,
              compactEdgeHeight +
                  (full - compactEdgeHeight) * (1 - minimization.value),
            )
          : compactEdgeHeight;
      layoutChild(
        _Slot.scrollEdge,
        BoxConstraints.tight(
          Size(pageRight - pageLeft, math.max<double>(0, height)),
        ),
      );
      positionChild(_Slot.scrollEdge, Offset(pageLeft, 0));
    }
    if (hasChild(_Slot.accessory)) {
      refreshHeaderBottom = math.max(
        refreshHeaderBottom,
        math.max(naturalTop, top + headerHeight) + accessoryHeight,
      );
      layoutChild(
        _Slot.accessory,
        BoxConstraints.tightFor(
          width: math.max<double>(0, contentRight - contentLeft),
          height: accessoryHeight,
        ),
      );
      positionChild(
        _Slot.accessory,
        Offset(
          contentLeft,
          math.max(naturalTop, top + headerHeight) +
              (largeHeight > 0 ? overscroll.value * (1 - lift) : 0),
        ),
      );
    }

    if (hasChild(_Slot.sidebarScrim)) {
      layoutChild(_Slot.sidebarScrim, BoxConstraints.tight(size));
      positionChild(_Slot.sidebarScrim, Offset.zero);
    }
    if (hasChild(_Slot.sidebar)) {
      layoutChild(
        _Slot.sidebar,
        BoxConstraints.tight(Size(sidebarWidth, size.height)),
      );
      final hidden = sidebarWidth * (1 - shown);
      positionChild(
        _Slot.sidebar,
        Offset(
          sidebar == AxisDirection.right
              ? size.width - sidebarWidth + hidden
              : -hidden,
          0,
        ),
      );
    }

    final row = NavigationBarRow(
      this,
      size: size,
      textDirection: textDirection,
      placement: placement,
      contentLeft: contentLeft,
      contentRight: contentRight,
      padding: contentPadding,
      corner: corner,
      overhang: !rail && compactHeight && !sheet
          ? EdgeInsets.only(
              left: math.max(0, viewPadding.left - _compactRowInset),
              right: math.max(0, viewPadding.right - _compactRowInset),
            )
          : EdgeInsets.zero,
      top: top - rowScrolled,
      controlHeight: topBar ? controlRowHeight : 0.0,
      gutter: titleGutter,
      gap: titleGap,
    );
    void track(Rect? frame) {
      if (frame != null) {
        refreshHeaderBottom = math.max(refreshHeaderBottom, frame.bottom);
      }
    }

    if (hasChild(_Slot.sidebarToggle)) {
      row.edgeControl(
        _Slot.sidebarToggle,
        onRight:
            sidebar == AxisDirection.right ||
            (sidebar == null &&
                (placement == PrismChromePlacement.leftRail || rtl)),
        inset: NativeSidebar.toggleInset,
        top: top,
      );
    }
    double railX(double width) => right
        ? railRight + _railGap + (_railWidth - width) / 2
        : railLeft - _railGap - _railWidth + (_railWidth - width) / 2;

    var railTop = actionsTop;
    if (rail && hasChild(_Slot.leading)) {
      final child = layoutChild(
        _Slot.leading,
        BoxConstraints.loose(Size(_railWidth, size.height)),
      );
      positionChild(_Slot.leading, Offset(railX(child.width), railTop));
      if (!child.isEmpty) railTop += child.height + _railGap;
    }

    if (hasChild(_Slot.actions)) {
      if (rail) {
        final actions = layoutChild(_Slot.actions, BoxConstraints.loose(size));
        positionChild(_Slot.actions, Offset(railX(actions.width), railTop));
      } else {
        track(row.trailing(_Slot.actions, reserve: actionsReserve));
      }
    }
    if (hasChild(_Slot.barActions)) track(row.trailing(_Slot.barActions));
    if (hasChild(_Slot.trailing)) track(row.trailing(_Slot.trailing));
    if (!rail && hasChild(_Slot.leading)) track(row.leading(_Slot.leading));
    if (hasChild(_Slot.barLeading)) track(row.leading(_Slot.barLeading));
    if (hasChild(_Slot.title)) {
      track(row.title(_Slot.title, alignment: titleAlignment, height: barRow));
    }
    if (hasChild(_Slot.largeTitle)) {
      row.largeTitle(
        _Slot.largeTitle,
        top +
            barRow +
            lead +
            largeTitleTop -
            math.min(scrollOffset.value, expandedHeight + lead),
      );
    }

    var railFloor = railBottom;
    Rect? tabBarRect;
    double? tabBarRow;
    double? tabBarStart;
    var tabBarShift = 0.0;
    if (hasChild(_Slot.tabBar) &&
        !sideDock &&
        tabDock != PrismTabBarPlacement.top) {
      if (rail && tabDock == null) {
        final bar = layoutChild(
          _Slot.tabBar,
          BoxConstraints.loose(
            Size(size.width, math.max<double>(0, railBottom - naturalTop)),
          ),
        );
        final origin = Offset(railX(bar.width), railBottom - bar.height);
        positionChild(_Slot.tabBar, origin);
        tabBarRect = origin & bar;
        if (!bar.isEmpty) railFloor = railBottom - bar.height - _railGap;
      } else {
        final sides = tabBarSides(viewPadding, compactHeight: compactTabBar);
        final margin =
            dockMargin ??
            EdgeInsets.fromLTRB(sides.left, 0, sides.right, _tabBarBottom);
        final width = math.max<double>(
          0,
          contentRight - contentLeft - margin.horizontal,
        );
        tabBarRow = width;
        final bar = layoutChild(
          _Slot.tabBar,
          BoxConstraints.loose(
            Size(
              math.min(width, style.tabBarMaxWidth ?? _defaultTabBarWidth),
              math.max<double>(0, size.height - covered.top - margin.vertical),
            ),
          ),
        );
        final origin = Offset(
          contentLeft +
              margin.left +
              (width - bar.width) * (dockAlignment.x + 1) / 2,
          size.height - margin.bottom - bar.height,
        );
        tabBarRect = origin & bar;
        tabBarStart = rtl
            ? contentLeft + margin.left + width - tabBarRect.right
            : contentLeft + margin.left - tabBarRect.left;
        covered = covered.copyWith(
          bottom: margin.vertical + bar.height + _tabBarContentGap,
        );
      }
    }

    var toastFloor = size.height - math.max(viewPadding.bottom, searchKeyboard);
    if (hasChild(_Slot.tabBarSearch)) {
      final (
        rect: field,
        :gap,
        :openWidth,
        :closeOnRail,
        :apart,
      ) = _searchField(
        size,
        tabBarRect,
        row: tabBarRow,
        contentLeft: contentLeft,
        contentRight: contentRight,
        rtl: rtl,
      );
      if (apart) tabBarShift = (tabBarStart ?? 0) * searchProgress.value;
      layoutChild(_Slot.tabBarSearch, SearchFieldConstraints(field.size, gap));
      positionChild(_Slot.tabBarSearch, field.topLeft);
      if (searchProgress.value > 0) {
        toastFloor = math.min(toastFloor, field.top);
      }
      final close = math.min(
        (field.height + gap) *
            TabBarSearchProgress.contentOf(searchProgress.value),
        field.width,
      );
      final input = Rect.fromLTRB(
        field.left + (rtl ? close : 0),
        field.top,
        field.right - (rtl ? 0 : close),
        field.bottom,
      );
      onSearchField(searchProgress.value > 0 ? input : null);
      if (hasChild(_Slot.searchSuggestions)) {
        _layoutSuggestions(
          size,
          closeOnRail ? input : field,
          openWidth: openWidth,
          headerBottom: top + barRow,
        );
      }
    }

    if (tabBarStart != null) {
      positionChild(_Slot.tabBar, tabBarRect!.topLeft + Offset(tabBarShift, 0));
    }

    if (hasChild(_Slot.tabBarAccessory)) {
      final target = _accessoryRect(
        size,
        tabBarRect,
        row: tabBarRow,
        contentLeft: contentLeft,
        contentRight: contentRight,
        rtl: rtl,
      );
      final rect = accessory.place(target);
      layoutChild(_Slot.tabBarAccessory, BoxConstraints.tight(rect.size));
      positionChild(_Slot.tabBarAccessory, rect.topLeft);
      toastFloor = math.min(toastFloor, rect.top);
      final rail =
          accessoryKind == TabBarAccessoryKind.rail && tabBarRect != null;
      final clearance = accessory.state == TabBarAccessoryState.inline
          ? 0.0
          : size.height - target.top + (rail ? 0 : _tabBarContentGap);
      covered = covered.copyWith(bottom: math.max(covered.bottom, clearance));
    }

    if (hasChild(_Slot.railBottom)) {
      final group = layoutChild(
        _Slot.railBottom,
        BoxConstraints.loose(
          Size(_railWidth, math.max<double>(0, railFloor - railTop)),
        ),
      );
      positionChild(
        _Slot.railBottom,
        Offset(railX(group.width), railFloor - group.height),
      );
    }

    final bottomMargin = style.bottomBarMargin?.resolve(textDirection);
    double bottomFloor() {
      final resting = covered.bottom > 0
          ? covered.bottom + (bottomMargin?.bottom ?? 8)
          : bottomMargin?.bottom ??
                (!iOS
                    ? viewPadding.bottom
                    : compactHeight
                    ? _compactBottomBarGap
                    : corner != null
                    ? _duoBottomBarGap
                    : _bottomBarGap);
      if (keyboard <= 0) return resting;
      return math.max(
        resting,
        keyboard + (bottomMargin?.bottom ?? (iOS ? _bottomBarKeyboardGap : 0)),
      );
    }

    if (hasChild(_Slot.bottomFlight)) {
      layoutChild(_Slot.bottomFlight, BoxConstraints.tight(Size.zero));
      positionChild(
        _Slot.bottomFlight,
        Offset((contentLeft + contentRight) / 2, size.height - bottomFloor()),
      );
    }
    if (hasChild(_Slot.bottomBar)) {
      final margin = bottomMargin;
      final floor = bottomFloor();
      final width = math.max<double>(
        0,
        contentRight - contentLeft - (margin?.horizontal ?? 0),
      );
      final bar = layoutChild(
        _Slot.bottomBar,
        BoxConstraints.loose(
          Size(
            math.min(width, style.bottomBarMaxWidth ?? double.infinity),
            math.max<double>(
              0,
              size.height - floor - covered.top - (margin?.top ?? 0),
            ),
          ),
        ),
      );
      bottomBarExtent.value = bar.height;
      final barTop = size.height - floor - bar.height;
      final alignment = (style.bottomBarAlignment ?? Alignment.center).resolve(
        textDirection,
      );
      positionChild(
        _Slot.bottomBar,
        Offset(
          contentLeft +
              (margin?.left ?? 0) +
              (width - bar.width) * (alignment.x + 1) / 2,
          barTop,
        ),
      );
      covered = covered.copyWith(
        bottom: size.height - barTop + (margin?.top ?? 0),
      );
      if (hasChild(_Slot.bottomScrollEdge)) {
        layoutChild(
          _Slot.bottomScrollEdge,
          BoxConstraints.tight(
            Size(pageRight - pageLeft, size.height - barTop),
          ),
        );
        positionChild(_Slot.bottomScrollEdge, Offset(pageLeft, barTop));
      }
    } else {
      bottomBarExtent.value = 0;
    }
    covered = covered.copyWith(
      bottom: math.max(covered.bottom, keyboard),
      left: contentLeft,
      right: size.width - contentRight,
    );
    refreshBoundary.value = Rect.fromLTRB(
      contentLeft,
      math.min(refreshHeaderBottom, covered.top),
      contentRight,
      covered.top,
    );
    final toastTop = math.max(
      viewPadding.top,
      math.max(
            refreshHeaderBottom,
            top + headerHeight + accessoryHeight + topDockHeight,
          ) +
          (largeHeight > 0 ? overscroll.value * (1 - lift) : 0),
    );
    toastFloor = math.min(toastFloor, size.height - covered.bottom);
    layoutChild(
      _Slot.toasts,
      ToastConstraints(
        size,
        EdgeInsets.fromLTRB(
          contentLeft,
          toastTop,
          size.width - contentRight,
          size.height - toastFloor,
        ),
      ),
    );
    positionChild(_Slot.toasts, Offset.zero);
    layoutChild(_Slot.body, _BodyConstraints(size, covered, scrollTop));
    positionChild(_Slot.body, Offset.zero);
  }

  Rect _accessoryRect(
    Size size,
    Rect? bar, {
    required double? row,
    required double contentLeft,
    required double contentRight,
    required bool rtl,
  }) {
    const height = TabBarMetrics.accessoryHeight;
    const gap = TabBarMetrics.accessoryBarGap;
    if (bar != null && accessoryKind == TabBarAccessoryKind.rail) {
      final leftRail = placement == PrismChromePlacement.leftRail;
      final row = accessory.state == TabBarAccessoryState.search
          ? bar.bottom - height - gap - height
          : bar.bottom - height;
      return Rect.fromLTWH(
        contentLeft +
            (leftRail
                ? TabBarMetrics.accessoryRailInner
                : TabBarMetrics.accessoryRailOuter),
        row,
        math.max<double>(
          0,
          contentRight -
              contentLeft -
              TabBarMetrics.accessoryRailInner -
              TabBarMetrics.accessoryRailOuter,
        ),
        height,
      );
    }
    if (bar != null && accessoryKind == TabBarAccessoryKind.bar) {
      final inset = TabBarMetrics.minimizedInset(
        bar.height,
        group: bar.width,
        row: row,
      );
      final top = bar.center.dy - TabBarMetrics.minimizedExtent / 2;
      switch (accessory.state) {
        case TabBarAccessoryState.expanded:
          return Rect.fromLTWH(
            bar.left,
            bar.top - gap - height,
            bar.width,
            height,
          );
        case TabBarAccessoryState.search:
          return Rect.fromLTRB(
            bar.left + inset,
            top - gap - height,
            bar.right - inset,
            top - gap,
          );
        case TabBarAccessoryState.inline:
          final lead =
              inset +
              TabBarMetrics.collapsedExtent(bar.height) +
              TabBarMetrics.accessoryInlineGap;
          final trail = accessoryTrailing ? lead : inset;
          final left = bar.left + (rtl ? trail : lead);
          return Rect.fromLTRB(
            left,
            top,
            math.max(left, bar.right - (rtl ? lead : trail)),
            top + height,
          );
      }
    }
    final room = math.max<double>(
      0,
      contentRight - contentLeft - 2 * _tabBarMargin,
    );
    final width = math.min(room, style.tabBarMaxWidth ?? _tabBarMaxWidth);
    final left = contentLeft + _tabBarMargin + (room - width) / 2;
    return Rect.fromLTWH(
      left,
      size.height - _tabBarBottom - height,
      width,
      height,
    );
  }

  /// Room above the field below which suggestions may cover the bar's row.
  static const _suggestionsMinHeight = 120.0;

  /// Places suggestions beside [field] as it is now; their rows are laid out
  /// for [openWidth], the width it has once open.
  void _layoutSuggestions(
    Size size,
    Rect field, {
    required double openWidth,
    required double headerBottom,
  }) {
    final placement = suggestionsPlace.resolve(
      _placeSuggestions(
        size,
        field,
        openWidth: openWidth,
        headerBottom: headerBottom,
      ),
    );
    final panel = layoutChild(_Slot.searchSuggestions, placement.constraints);
    positionChild(_Slot.searchSuggestions, placement.offsetOf(panel));
  }

  SearchSuggestionsPlacement _placeSuggestions(
    Size size,
    Rect field, {
    required double openWidth,
    required double headerBottom,
  }) {
    var ceiling = math.max(viewPadding.top, suggestionsGap);
    var floor = size.height - math.max(viewPadding.bottom, searchKeyboard);
    if (levelFold case final fold?) {
      if (fold.bottom <= field.top) ceiling = math.max(ceiling, fold.bottom);
      if (fold.top >= field.bottom) floor = math.min(floor, fold.top);
    }
    var above = field.top - suggestionsGap - math.max(ceiling, headerBottom);
    if (above < _suggestionsMinHeight) {
      above = field.top - suggestionsGap - ceiling;
    }
    final below = floor - field.bottom - suggestionsGap;
    final onTop = above >= below;
    return SearchSuggestionsPlacement(
      field: field,
      openWidth: openWidth,
      gap: suggestionsGap,
      room: onTop ? above : below,
      above: onTop,
    );
  }

  /// The field and close button, the gap between them, the width suggestions
  /// have once it is fully open, and whether the button is over the rail,
  /// which suggestions keep clear of.
  ({Rect rect, double gap, double openWidth, bool closeOnRail, bool apart})
  _searchField(
    Size size,
    Rect? bar, {
    required double? row,
    required double contentLeft,
    required double contentRight,
    required bool rtl,
  }) {
    final rail = placement.isRail && tabDock == null;
    final extent = rail || bar == null
        ? TabBarMetrics.minimizedExtent
        : TabBarMetrics.collapsedExtent(bar.height);
    final progress = searchProgress.value;
    final keyboardTop =
        size.height - searchKeyboard - TabBarMetrics.searchKeyboardGap;
    if (bar == null) {
      return (
        rect: Rect.fromLTRB(
          contentLeft,
          keyboardTop - extent,
          contentRight,
          keyboardTop,
        ),
        gap: SearchFieldSpans.raisedGap,
        openWidth: math.max(0, contentRight - contentLeft),
        closeOnRail: false,
        apart: false,
      );
    }
    final spans = SearchFieldSpans(
      window: size,
      region: placement.isRail && !rail
          ? (left: contentLeft, right: contentRight)
          : (left: 0, right: size.width),
      viewPadding: viewPadding,
      rail: !rail
          ? null
          : placement == PrismChromePlacement.rightRail
          ? AxisDirection.right
          : AxisDirection.left,
      rtl: rtl,
      occlusions: occlusions,
      fold: fold,
      openMargin: compactTabBar && !rail
          ? _compactSideMargin
          : SearchFieldSpans.wideMargin,
    );
    final Rect circle;
    final double loweredTop;
    final ({double left, double right}) lowered;
    var apart = false;
    if (rail) {
      circle = Rect.fromLTWH(
        bar.left,
        bar.bottom - bar.width,
        bar.width,
        bar.width,
      );
      loweredTop = size.height - _railEdge - extent;
      lowered = spans.loweredOnRail(loweredTop, loweredTop + extent);
    } else {
      circle = rtl
          ? Rect.fromLTWH(bar.left, bar.top, bar.height, bar.height)
          : Rect.fromLTWH(
              bar.right - bar.height,
              bar.top,
              bar.height,
              bar.height,
            );
      loweredTop = circle.center.dy - extent / 2;
      final inset = TabBarMetrics.minimizedInset(
        bar.height,
        group: bar.width,
        row: row,
      );
      final beside = spans.loweredBesideTab(
        bar,
        lead: inset + extent + TabBarMetrics.searchTabGap,
        inset: inset,
        safeLeft: contentLeft,
        safeRight: contentRight,
        accessory: accessoryKind == TabBarAccessoryKind.bar,
      );
      apart = beside.apart;
      lowered = (left: beside.left, right: beside.right);
    }
    final raised = spans.raised();
    final open = searchKeyboard > 0 ? raised : lowered;
    final openGap = searchKeyboard > 0
        ? SearchFieldSpans.raisedGap
        : SearchFieldSpans.loweredGap;
    final closeLeft = rtl ? open.left : open.right - extent;
    final closeOnRail =
        rail && closeLeft < bar.right && closeLeft + extent > bar.left;
    final height = lerpDouble(circle.height, extent, progress)!;
    final rowTop =
        lerpDouble(circle.center.dy, loweredTop + extent / 2, progress)! -
        height / 2;
    final top = math.min(rowTop, keyboardTop - height);
    final risen = SearchFieldSpans.spread(rowTop - top);
    final openLeft = lerpDouble(lowered.left, raised.left, risen)!;
    final openRight = lerpDouble(lowered.right, raised.right, risen)!;
    final left = lerpDouble(circle.left, openLeft, progress)!;
    final right = lerpDouble(circle.right, openRight, progress)!;
    return (
      rect: Rect.fromLTRB(left, top, math.max(left, right), top + height),
      gap: lerpDouble(
        SearchFieldSpans.loweredGap,
        SearchFieldSpans.raisedGap,
        risen,
      )!,
      openWidth: math.max(
        0,
        open.right - open.left - (closeOnRail ? openGap + extent : 0),
      ),
      closeOnRail: closeOnRail,
      apart: apart,
    );
  }

  @override
  bool shouldRelayout(_ChromeLayout old) =>
      placement != old.placement ||
      fullEdge != old.fullEdge ||
      compactEdgeHeight != old.compactEdgeHeight ||
      compactWhenHidden != old.compactWhenHidden ||
      revealed != old.revealed ||
      minimization != old.minimization ||
      adjustsMinimizationInsets != old.adjustsMinimizationInsets ||
      slidesOff != old.slidesOff ||
      onMinimizationExtent != old.onMinimizationExtent ||
      tabDock != old.tabDock ||
      style != old.style ||
      viewPadding != old.viewPadding ||
      keyboard != old.keyboard ||
      searchKeyboard != old.searchKeyboard ||
      !listEquals(occlusions, old.occlusions) ||
      fold != old.fold ||
      compactHeight != old.compactHeight ||
      compactTabBar != old.compactTabBar ||
      levelFold != old.levelFold ||
      suggestionsGap != old.suggestionsGap ||
      searchProgress != old.searchProgress ||
      accessory != old.accessory ||
      accessoryKind != old.accessoryKind ||
      accessoryTrailing != old.accessoryTrailing ||
      textDirection != old.textDirection ||
      iOS != old.iOS ||
      topBar != old.topBar ||
      accessoryHeight != old.accessoryHeight ||
      overscroll != old.overscroll ||
      titleRowHeight != old.titleRowHeight ||
      controlRowHeight != old.controlRowHeight ||
      contentSpacing != old.contentSpacing ||
      titleAlignment != old.titleAlignment ||
      contentPadding != old.contentPadding ||
      expandedHeight != old.expandedHeight ||
      largeTitleTop != old.largeTitleTop ||
      collapseExtent != old.collapseExtent ||
      scrollOffset != old.scrollOffset ||
      searchGap != old.searchGap ||
      rowLeaves != old.rowLeaves ||
      searchLift != old.searchLift ||
      titleGutter != old.titleGutter ||
      titleGap != old.titleGap ||
      actionsTop != old.actionsTop ||
      railBottom != old.railBottom ||
      sheet != old.sheet ||
      edgeFrame != old.edgeFrame ||
      edgeInset != old.edgeInset ||
      corner != old.corner ||
      sidebar != old.sidebar ||
      overlaySidebar != old.overlaySidebar ||
      reveal != old.reveal;
}
