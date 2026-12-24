part of 'prism_scaffold.dart';

class _BodyConstraints extends BoxConstraints {
  new(super.size, this.covered, this.scrollTop, this.restingTop)
    : super.tight();
  final EdgeInsets covered;
  final double scrollTop;
  final double restingTop;

  @override
  bool operator ==(Object other) =>
      other is _BodyConstraints &&
      covered == other.covered &&
      scrollTop == other.scrollTop &&
      restingTop == other.restingTop &&
      super == other;

  @override
  int get hashCode =>
      Object.hash(super.hashCode, covered, scrollTop, restingTop);
}

class _HoldContent extends SingleChildRenderObjectWidget {
  const new({required this.top, required this.hold, super.child});
  final double top;
  final ValueChanged<double> hold;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHoldContent(top, hold);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHoldContent renderObject,
  ) {
    renderObject
      ..top = top
      ..hold = hold;
  }
}

class _RenderHoldContent extends RenderProxyBox {
  new(this._top, this.hold);
  double _top;
  ValueChanged<double> hold;

  double get top => _top;
  set top(double value) {
    if (value == _top) return;
    _top = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    hold(_top);
    super.performLayout();
  }
}

final class _ShownTop {
  double value = 0;
}

class _ShownTopScope extends InheritedWidget {
  const new({required this.top, required super.child});
  final _ShownTop top;

  static double? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ShownTopScope>()?.top.value;

  @override
  bool updateShouldNotify(_ShownTopScope old) => false;
}

class _InsetBody extends StatelessWidget {
  const new({
    required this.features,
    required this.child,
    required this.consumeKeyboard,
    required this.ownsScrollView,
    required this.shownTop,
    required this.hold,
  });
  final bool consumeKeyboard;
  final bool ownsScrollView;
  final List<DisplayFeature> features;
  final _ShownTop shownTop;
  final ValueChanged<double> hold;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final media = MediaQuery.of(context);
      final body = constraints as _BodyConstraints;
      final covered = body.covered;
      final scrollTop = math.max(media.padding.top, body.scrollTop);
      final padding = EdgeInsets.fromLTRB(
        math.max(media.padding.left, covered.left),
        ownsScrollView ? math.max(media.padding.top, covered.top) : scrollTop,
        math.max(media.padding.right, covered.right),
        math.max(media.padding.bottom, covered.bottom),
      );
      return MediaQuery(
        data: media.copyWith(
          viewInsets: consumeKeyboard
              ? media.viewInsets.copyWith(bottom: 0)
              : media.viewInsets,
          padding: padding,
          displayFeatures: features.isEmpty
              ? null
              : [...media.displayFeatures, ...features],
          viewPadding: padding.clamp(
            media.viewPadding,
            EdgeInsetsGeometry.infinity,
          ) as EdgeInsets,
        ),
        child: PrismChromeInsetsScope(
          insets: padding,
          child: _ShownTopScope(
            top: shownTop,
            child: _ScaffoldScrollInset(
              extent: scrollTop,
              child: _HoldContent(
                top: body.restingTop,
                hold: hold,
                child: child,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _ScaffoldScrollInset extends InheritedWidget {
  const new({required this.extent, required super.child});
  final double extent;

  static double of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_ScaffoldScrollInset>()!
      .extent;

  @override
  bool updateShouldNotify(_ScaffoldScrollInset old) => extent != old.extent;
}

class _SliverPage extends StatefulWidget {
  const new({
    required this.slivers,
    required this.header,
    required this.controller,
    required this.onHeaderExtent,
  });
  final List<Widget> slivers;
  final Widget? header;
  final ScrollController? controller;
  final ValueChanged<double> onHeaderExtent;

  @override
  State<_SliverPage> createState() => _SliverPageState();
}

class _SliverPageState extends State<_SliverPage> {
  PrismTabReselection? _reselection;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reselection = PrismTabReselection.maybeOf(context);
    if (reselection != _reselection) {
      _reselection?.removeListener(_toTop);
      _reselection = reselection?..addListener(_toTop);
    }
  }

  @override
  void dispose() {
    _reselection?.removeListener(_toTop);
    super.dispose();
  }

  void _toTop() {
    if (!mounted || !TickerMode.valuesOf(context).enabled) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final controller =
        widget.controller ?? PrimaryScrollController.maybeOf(context);
    if (controller == null || !controller.hasClients) return;
    if (prismReducedMotionOf(context)) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  static List<Widget> _inset(List<Widget> slivers) {
    final result = <Widget>[];
    var run = <Widget>[];
    void flush() {
      result.add(
        SliverSafeArea(
          top: false,
          bottom: false,
          sliver: SliverMainAxisGroup(slivers: run),
        ),
      );
      run = <Widget>[];
    }

    for (final sliver in slivers) {
      if (sliver is PrismSliverEdgeToEdge) {
        if (run.isNotEmpty) flush();
        result.add(sliver);
      } else {
        run.add(sliver);
      }
    }
    if (run.isNotEmpty || result.isEmpty) flush();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final header = widget.header;
    return CustomScrollView(
      controller: widget.controller,
      primary: widget.controller == null ? true : null,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _TopInset(
            MediaQuery.paddingOf(context).top,
            _ScaffoldScrollInset.of(context),
          ),
        ),
        MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: SliverSafeArea(
            top: false,
            left: false,
            right: false,
            sliver: SliverMainAxisGroup(
              slivers: _inset([
                if (header != null)
                  SliverToBoxAdapter(
                    child: _SizeReporter(
                      onHeight: widget.onHeaderExtent,
                      child: header,
                    ),
                  ),
                ...widget.slivers,
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopInset extends SliverPersistentHeaderDelegate {
  new(this.minExtent, this.maxExtent);
  @override
  final double minExtent;
  @override
  final double maxExtent;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      const SizedBox.expand();
  @override
  bool shouldRebuild(_TopInset old) =>
      old.minExtent != minExtent || old.maxExtent != maxExtent;
}

class _SizeReporter extends SingleChildRenderObjectWidget {
  const new({required this.onHeight, required super.child});
  final ValueChanged<double> onHeight;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSizeReporter(onHeight);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSizeReporter renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderSizeReporter extends RenderProxyBox {
  new(this.onHeight);
  ValueChanged<double> onHeight;
  double? _reported;
  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}
