part of 'prism_scaffold.dart';

extension _ScaffoldScroll on _PrismScaffoldState {
  void _systemChromeChanged() {
    if (mounted && !_hasChromeScope) _syncBarState();
  }

  void _islandChanged() {
    if (mounted) _rebuild();
  }

  ({double target, double height, PrismScrollEdgeStyle style}) _compactEdge(
    BuildContext context,
    EdgeInsets viewPadding, {
    required bool statusBarAboveContent,
  }) {
    final island = isSystemChromeIsolated(context)
        ? null
        : SystemChromeListener.instance.island.value;
    final target = !statusBarAboveContent
        ? 0.0
        : island != null
        ? island.bottom + math.max(0.0, island.top)
        : viewPadding.top;
    final extension = math.min(
      resolvePrismScrollEdgeStyle(context, widget.scrollEdgeStyle).extension ??
          PrismScrollEdgeDefaults.extension,
      target,
    );
    return (
      target: target,
      height: target - extension,
      style: (widget.scrollEdgeStyle ?? const PrismScrollEdgeStyle()).copyWith(
        variant: PrismScrollEdgeVariant.soft,
        extension: extension,
      ),
    );
  }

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
        widget.header != null ||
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
            .merge(widget.navigationBarStyle);
    animateNavigationTitle(
      large: _largeFade,
      inline: _inlineFade,
      style: navigation,
      collapsed: collapsed,
      immediate: prismReducedMotionOf(context),
      isMounted: () => mounted,
    );
  }

  void _setSidebarHidden(bool hidden) {
    if (_sidebarHidden == null && !hidden) _reveal.value = 0;
    _rebuild(() => _sidebarHidden = hidden);
    springPrism(
      _reveal,
      hidden ? 0 : 1,
      NativeSidebar.spring,
      immediate: prismReducedMotionOf(context),
    );
  }
}
