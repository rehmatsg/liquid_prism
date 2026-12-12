part of 'prism_scaffold.dart';

final class _ScaffoldChromeMetrics {
  const new({
    required this.features,
    required this.titles,
    required this.inlineTitle,
    required this.expandedTitle,
    required this.largeInRow,
    required this.navigation,
    required this.contentPadding,
    required this.top,
    required this.fill,
    required this.titleStyle,
    required this.largeTitleStyle,
    required this.subtitleStyle,
    required this.largeSubtitleStyle,
    required this.rowTitleStyle,
    required this.rowSubtitleStyle,
    required this.nativeDuoRow,
    required this.scaler,
    required this.controlRowHeight,
    required this.titleControlHeight,
    required this.titleRowHeight,
    required this.expandedHeight,
    required this.extent,
    required this.edgeStyle,
    required this.revealExtent,
    required this.swaps,
    required this.hidesOnScrollDown,
    required this.scrollsAway,
    required this.minimizes,
    required this.edges,
    required this.fullEdge,
    required this.compactEdge,
    required this.compactWhenHidden,
    required this.sharedTitle,
    required this.titleBlur,
    required this.topBar,
    required this.hasChrome,
    required this.titleAlignment,
  });

  final List<DisplayFeature> features;
  final PrismNavigationTitles titles;
  final Widget? inlineTitle;
  final Widget? expandedTitle;
  final bool largeInRow;
  final PrismNavigationBarStyle navigation;
  final EdgeInsets contentPadding;
  final double top;
  final Color? fill;
  final TextStyle titleStyle;
  final TextStyle largeTitleStyle;
  final TextStyle subtitleStyle;
  final TextStyle largeSubtitleStyle;
  final TextStyle rowTitleStyle;
  final TextStyle rowSubtitleStyle;
  final bool nativeDuoRow;
  final TextScaler scaler;
  final double controlRowHeight;
  final double titleControlHeight;
  final double titleRowHeight;
  final double expandedHeight;
  final double extent;
  final PrismScrollEdgeStyle edgeStyle;
  final double revealExtent;
  final bool swaps;
  final bool hidesOnScrollDown;
  final bool scrollsAway;
  final bool minimizes;
  final bool edges;
  final bool fullEdge;
  final ({double target, double height, PrismScrollEdgeStyle style})
  compactEdge;
  final bool compactWhenHidden;
  final bool sharedTitle;
  final double titleBlur;
  final bool topBar;
  final bool hasChrome;
  final PrismTitleAlignment titleAlignment;
}

extension _ScaffoldChromeMetricsBuilder on _PrismScaffoldState {
  _ScaffoldChromeMetrics _resolveChromeMetrics(
    BuildContext context,
    PrismSystemChromeData? system,
    _ScaffoldPlacement p,
    _ScaffoldToolbars t, {
    required bool addFeatures,
    required bool clearOfRail,
  }) {
    final rail = p.rail;
    final features = addFeatures
        ? system?.displayFeatures ?? const []
        : const <DisplayFeature>[];
    final merged =
        (PrismTheme.of(context).navigationBar ??
                const PrismNavigationBarStyle())
            .merge(widget.navigationBarStyle)
            .resolve(PrismColorResolver.of(context));
    final horizontalDuo =
        !rail &&
        (clearOfRail ||
            p.corner != null ||
            prismSystemChromePlacement(p.viewPadding, system).isRail);
    final titles = PrismNavigationTitles(
      title: t.suppliedTitle,
      largeTitle: rail && t.principal.isNotEmpty ? null : widget.largeTitle,
      style: merged,
      rail: rail,
      horizontalDuo: horizontalDuo,
      sheet: widget.sheet,
      menu: widget.titleMenu,
      customTitle:
          t.suppliedTitle is PrismTitle ||
          t.principal.isNotEmpty ||
          widget.header != null,
    );
    final inlineTitle = titles.inRow;
    final expandedTitle = titles.expanded;
    final largeInRow = titles.largeInRow != null;
    final navigation = resolveNavigationMinimization(
      merged,
      rail: rail,
      hasTitle:
          widget.header == null &&
          (inlineTitle != null || expandedTitle != null),
    );
    final contentPadding = (navigation.contentPadding ?? EdgeInsets.zero)
        .resolve(Directionality.of(context));
    final top = NavigationBarRow.topOf(
      sheet: widget.sheet,
      corner: p.corner,
      viewPadding: p.padding,
      contentPadding: contentPadding,
    );
    final colors = PrismColors.of(context);
    final resolver = PrismColorResolver.of(context);
    final background = resolver(
      widget.backgroundColor ??
          p.scaffoldStyle.backgroundColor ??
          (resolver.dark && resolver.elevated
              ? _elevatedDarkSystemBackground
              : colors.systemBackground),
    );
    final fill = background.a == 0 ? null : background;
    final hasSubtitle = widget.subtitle != null;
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
        (rail || nativeDuoRow ? 48.0 : PrismScaffold.topBarHeight);
    final subtitleLine = hasSubtitle
        ? scaler.scale(rowSubtitleStyle.fontSize!) *
              (rowSubtitleStyle.height ?? 1.2)
        : 0.0;
    final controlRowHeight = inlineTitle == null
        ? barHeight
        : math.max(
            barHeight,
            titleLine +
                8 +
                (nativeDuoRow ? subtitleLine - barFrameClearance : 0),
          );
    final titleControlHeight =
        prismToolbarStyleFor(context, t.topControlSize).height ??
        (t.topControlSize == PrismToolbarSize.bottom
            ? prismBottomToolbarHeight
            : prismNavigationToolbarHeight);
    final targetTitleRowHeight = switch (inlineTitle) {
      final PrismTitle title => math.max(
        controlRowHeight,
        prismTitleExtentOf(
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
        immediate: prismReducedMotionOf(context) || inlineTitle is! PrismTitle,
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
                  (widget.subtitle == null
                      ? 0
                      : scaler.scale(largeSubtitleStyle.fontSize ?? 11) * 1.2 +
                            NavigationBarRow.largeSubtitleRowPadding);
    final extent = navigation.revealExtent ?? expandedHeight;
    _layoutCap = math.max(extent, expandedHeight) + barFrameClearance + 1;
    _layoutOffset.value = math.min(_scrollOffset.value, _layoutCap);
    final edgeStyle = resolvePrismScrollEdgeStyle(
      context,
      widget.scrollEdgeStyle,
    );
    final revealExtent =
        edgeStyle.revealExtent ?? PrismScrollEdgeDefaults.revealExtent;
    final swaps = expandedTitle != null || widget.header != null;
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
    final edges = widget.scrollEdge || !_edgePresence.isDismissed;
    final fullEdge =
        widget.accessory != null ||
        inlineTitle != null ||
        expandedTitle != null;
    final compactEdge = _compactEdge(
      context,
      p.viewPadding,
      statusBarAboveContent:
          !widget.sheet &&
          p.corner == null &&
          !(system?.hasVerticalBar ?? (rail && p.viewPadding.top == 0)),
    );
    final compactWhenHidden =
        hidesOnScrollDown && widget.accessory == null && compactEdge.target > 0;
    final collapseAt = widget.header != null
        ? (_headerExtent > 0 ? _headerExtent : double.infinity)
        : expandedTitle == null
        ? double.infinity
        : extent;
    if (_collapseAt != collapseAt) {
      _collapseAt = collapseAt;
      _collapsed =
          _scrollOffset.value > 0 && _scrollOffset.value >= _collapseAt;
      _largeFade.value = _inlineFade.value = _collapsed ? 1 : 0;
    }
    final sharedTitle =
        expandedTitle != null && identical(expandedTitle, inlineTitle);
    final titleBlur = PrismTheme.of(context).transition?.contentBlur ?? 4;
    final topBar =
        inlineTitle != null ||
        expandedTitle != null ||
        (!rail && t.leading != null) ||
        widget.trailing != null ||
        p.sidebarTabs != null ||
        (!rail && prismToolbarHasContent(t.content)) ||
        prismToolbarHasContent(t.barLeading) ||
        prismToolbarHasContent(t.barActions);
    final hasChrome =
        inlineTitle != null ||
        expandedTitle != null ||
        t.leading != null ||
        widget.trailing != null ||
        widget.accessory != null ||
        prismToolbarHasContent(t.content) ||
        prismToolbarHasContent(t.barLeading) ||
        prismToolbarHasContent(t.barActions);
    _minimization.configure(
      navigation,
      collapseExtent: expandedTitle == null ? 0 : extent + barFrameClearance,
    );
    final titleAlignment = prismDefaultTitleAlignment(
      requested: largeInRow && widget.largeTitle != null
          ? navigation.largeTitleAlignment ?? navigation.titleAlignment
          : navigation.titleAlignment,
      glassTitle: inlineTitle is PrismTitle,
      actions:
          prismToolbarItemCount(t.trailing) + (widget.trailing != null ? 1 : 0),
      foldedRail: rail && !p.regular,
      sheet: widget.sheet,
    );

    return _ScaffoldChromeMetrics(
      features: features,
      titles: titles,
      inlineTitle: inlineTitle,
      expandedTitle: expandedTitle,
      largeInRow: largeInRow,
      navigation: navigation,
      contentPadding: contentPadding,
      top: top,
      fill: fill,
      titleStyle: titleStyle,
      largeTitleStyle: largeTitleStyle,
      subtitleStyle: subtitleStyle,
      largeSubtitleStyle: largeSubtitleStyle,
      rowTitleStyle: rowTitleStyle,
      rowSubtitleStyle: rowSubtitleStyle,
      nativeDuoRow: nativeDuoRow,
      scaler: scaler,
      controlRowHeight: controlRowHeight,
      titleControlHeight: titleControlHeight,
      titleRowHeight: titleRowHeight,
      expandedHeight: expandedHeight,
      extent: extent,
      edgeStyle: edgeStyle,
      revealExtent: revealExtent,
      swaps: swaps,
      hidesOnScrollDown: hidesOnScrollDown,
      scrollsAway: scrollsAway,
      minimizes: minimizes,
      edges: edges,
      fullEdge: fullEdge,
      compactEdge: compactEdge,
      compactWhenHidden: compactWhenHidden,
      sharedTitle: sharedTitle,
      titleBlur: titleBlur,
      topBar: topBar,
      hasChrome: hasChrome,
      titleAlignment: titleAlignment,
    );
  }

  Widget _wrapScaffoldHost(
    BuildContext context,
    _ScaffoldPlacement p,
    _ScaffoldToolbars t,
    _ScaffoldChromeMetrics m,
    Widget layout,
  ) {
    Widget hosted = Listener(
      onPointerDown: (event) => _statusBarTap.startAppPointer(event.pointer),
      onPointerUp: (event) => _statusBarTap.endAppPointer(event.pointer),
      onPointerCancel: (event) => _statusBarTap.endAppPointer(event.pointer),
      child: PrismGroupHost(
        spacing: prismToolbarMergeSpacing,
        mergeRoles: const {PrismRole.toolbar},
        child: Stack(
          children: [
            Positioned.fill(child: layout),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: math.max<double>(1, p.viewPadding.top),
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
    hosted = Stack(
      children: [
        Positioned.fill(child: hosted),
        Positioned.fill(
          child: PrismRefreshLayer(
            key: _refreshKey,
            onRefresh: widget.onRefresh,
            controller: widget.refreshController,
            announcement: widget.refreshingAnnouncement,
            belowHeader:
                !m.swaps && (m.inlineTitle != null || widget.accessory != null),
            headerBoundary: _refreshBoundary,
            contentDisplacement: _refreshDisplacement,
            sideInsets: EdgeInsets.only(
              left: p.padding.left,
              right: p.padding.right,
            ),
            barCenter: p.rail || p.corner != null
                ? null
                : m.top + m.controlRowHeight / 2,
            sensorHousing: !widget.sheet && !t.isolated,
          ),
        ),
      ],
    );
    final page = CustomPaint(
      painter: m.fill == null ? null : _Background(m.fill!),
      child: PrismTabReselection.scope(
        reselection: widget.tabBar == null
            ? PrismTabReselection.maybeOf(context) ?? _reselection
            : _reselection,
        child: hosted,
      ),
    );
    if (!t.outermost || p.scaffoldStyle.setsSystemOverlayStyle == false) {
      return page;
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          p.scaffoldStyle.systemOverlayStyle ??
          _statusBarStyle(PrismTheme.brightnessOf(context)),
      child: page,
    );
  }
}
