part of 'prism_scaffold.dart';

/// Chooses which scroll views drive the enclosing [PrismScaffold]'s bar.
///
/// A scaffold follows one scroll view for its scroll edges, title collapse,
/// navigation bar minimization, tab bar minimization and pull to refresh.
/// Without a source that is the view at the scaffold's `scrollDepth`. Wrap
/// each page of a kept-alive in-page tab view, or any subtree that stays
/// mounted while hidden, in a source and pass [active] for the one showing:
///
/// ```dart
/// PrismScaffold(
///   title: const Text('Library'),
///   accessory: tabStrip,
///   body: TabBarView(
///     controller: tabs,
///     children: [
///       for (final (index, page) in pages.indexed)
///         PrismScrollSource(active: index == selected, child: page),
///     ],
///   ),
/// )
/// ```
///
/// While [active], scroll views inside the source drive the bar as if they
/// sat at the scaffold's `scrollDepth`, counted from the source rather than
/// from the scaffold's body, so lists directly inside a tab view's pages
/// drive it with the default `scrollDepth` of 0. While inactive, its scroll
/// views never move the bar or start a refresh, though they keep scrolling
/// and their notifications still reach other listeners.
///
/// When a source becomes active, the scaffold takes the position of the
/// scroll view inside it without waiting for a scroll: the edge effects,
/// large title and tab bar follow it, and a hidden bar returns. Sources nest;
/// a source drives the bar only while every source above it is active, and
/// the innermost active source's scroll view is the one the bar follows.
///
/// {@category Navigation & Chrome}
class PrismScrollSource extends StatefulWidget {
  /// Wraps [child] as a source that drives the bar while [active].
  const new({super.key, required this.active, required this.child});

  /// Whether this subtree's scroll views drive the scaffold's bar.
  final bool active;

  /// The subtree whose scroll views this source covers.
  final Widget child;

  @override
  State<PrismScrollSource> createState() => _PrismScrollSourceState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(FlagProperty('active', value: active, ifFalse: 'inactive'));
  }
}

class _ScrollSourceHost extends InheritedWidget {
  const new({
    required this.scaffold,
    required this.depth,
    required super.child,
  });

  final _PrismScaffoldState scaffold;
  final int depth;

  @override
  bool updateShouldNotify(_ScrollSourceHost old) =>
      scaffold != old.scaffold || depth != old.depth;
}

class _ScrollSourceParent extends InheritedWidget {
  const new({required this.source, required super.child});

  final _PrismScrollSourceState source;

  @override
  bool updateShouldNotify(_ScrollSourceParent old) => source != old.source;
}

class _PrismScrollSourceState extends State<PrismScrollSource> {
  _ScrollSourceHost? _host;
  _PrismScrollSourceState? _parent;
  final _children = <_PrismScrollSourceState>{};
  ScrollMetrics? _metrics;
  ScrollPosition? _position;

  bool get _active => widget.active && (_parent?._active ?? true);

  ScrollMetrics? get _drivingMetrics {
    for (final child in _children) {
      if (child.widget.active) return child._drivingMetrics;
    }
    return _metrics;
  }

  ScrollPosition? get _drivingPosition {
    for (final child in _children) {
      if (child.widget.active) return child._drivingPosition;
    }
    return _position;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = context
        .dependOnInheritedWidgetOfExactType<_ScrollSourceHost>();
    final enclosing = context
        .dependOnInheritedWidgetOfExactType<_ScrollSourceParent>()
        ?.source;
    final parent = enclosing?._host?.scaffold == host?.scaffold
        ? enclosing
        : null;
    final registry = parent?._children ?? host?.scaffold._sources;
    final previous = _parent?._children ?? _host?.scaffold._sources;
    if (!identical(registry, previous)) {
      previous?.remove(this);
      registry?.add(this);
    }
    _host = host;
    _parent = parent;
  }

  @override
  void didUpdateWidget(PrismScrollSource old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && (_parent?._active ?? true)) {
      _host?.scaffold._sourceActivated(this);
    }
  }

  @override
  void dispose() {
    (_parent?._children ?? _host?.scaffold._sources)?.remove(this);
    super.dispose();
  }

  bool _claim(
    Notification notification,
    ScrollMetrics metrics,
    int depth,
    BuildContext? origin,
  ) {
    final host = _host;
    if (host == null) return false;
    final claims = host.scaffold._sourceClaims;
    if (claims[notification] != null) return false;
    final drives = depth == host.depth && metrics.axis == Axis.vertical;
    if (drives) {
      _metrics = metrics.copyWith();
      _position = _scrollPositionOf(origin);
    }
    claims[notification] = drives && _active;
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _claim(n, n.metrics, n.depth, n.context),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _claim(n, n.metrics, n.depth, n.context),
          child: _ScrollSourceParent(source: this, child: widget.child),
        ),
      );
}

ScrollPosition? _scrollPositionOf(BuildContext? context) =>
    context?.findAncestorStateOfType<ScrollableState>()?.position;
