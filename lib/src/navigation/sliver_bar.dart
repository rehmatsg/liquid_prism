import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_row.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';
import 'package:liquid_prism/src/navigation/navigation_title_motion.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge_style.dart';
import 'package:liquid_prism/src/navigation/prism_sliver_app_bar.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/prism_title.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/scaffold/prism_scaffold.dart';
import 'package:liquid_prism/src/navigation/sliver_bar_layout.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
class SliverBarDelegate extends SliverPersistentHeaderDelegate {
  new({
    required this.bar,
    required this.minimization,
    required this.revealed,
    required this.leading,
    required this.inlineTitle,
    required this.expandedTitle,
    required this.compactTitle,
    required this.titleMenu,
    required this.largeInRow,
    required this.placement,
    required this.corner,
    required this.accessory,
    required this.insets,
    required this.titleStyle,
    required this.largeTitleStyle,
    required this.subtitleStyle,
    required this.largeSubtitleStyle,
    required this.navigation,
    required this.top,
    required this.controlRow,
    required this.barRow,
    required this.clearance,
    required this.largeRow,
    required this.lead,
    required this.largeTitleTop,
    required this.accessoryHeight,
    required this.minExtent,
    required this.maxExtent,
    required this.titleCollapseExtent,
  }) : minimizationValue = minimization.value;
  final double minimizationValue;
  final bool revealed;
  final PrismSliverAppBar bar;
  final Animation<double> minimization;
  final Widget? leading;
  final Widget? inlineTitle;
  final Widget? expandedTitle;
  final Widget? compactTitle;
  final PrismMenu? titleMenu;
  final Widget? accessory;
  final bool largeInRow;
  final PrismChromePlacement placement;
  final Rect? corner;
  final double clearance;
  final EdgeInsets insets;
  final TextStyle titleStyle;
  final TextStyle largeTitleStyle;
  final TextStyle subtitleStyle;
  final TextStyle largeSubtitleStyle;
  final PrismNavigationBarStyle navigation;
  final double top;
  final double controlRow;
  final double barRow;
  final double largeRow;
  final double lead;
  final double largeTitleTop;
  final double accessoryHeight;
  @override
  final double minExtent;
  @override
  final double maxExtent;
  final double titleCollapseExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => RepaintBoundary(
    child: _SliverBar(delegate: this, shrinkOffset: shrinkOffset),
  );

  @override
  bool shouldRebuild(SliverBarDelegate old) =>
      old.bar != bar ||
      old.minimization != minimization ||
      old.minimizationValue != minimizationValue ||
      old.revealed != revealed ||
      old.leading != leading ||
      old.inlineTitle != inlineTitle ||
      old.expandedTitle != expandedTitle ||
      old.compactTitle != compactTitle ||
      old.titleMenu != titleMenu ||
      old.largeInRow != largeInRow ||
      old.placement != placement ||
      old.corner != corner ||
      old.clearance != clearance ||
      old.accessory != accessory ||
      old.insets != insets ||
      old.titleStyle != titleStyle ||
      old.largeTitleStyle != largeTitleStyle ||
      old.subtitleStyle != subtitleStyle ||
      old.largeSubtitleStyle != largeSubtitleStyle ||
      old.navigation != navigation ||
      old.top != top ||
      old.controlRow != controlRow ||
      old.barRow != barRow ||
      old.largeRow != largeRow ||
      old.lead != lead ||
      old.largeTitleTop != largeTitleTop ||
      old.accessoryHeight != accessoryHeight ||
      old.minExtent != minExtent ||
      old.maxExtent != maxExtent ||
      old.titleCollapseExtent != titleCollapseExtent;
}

class _SliverBar extends StatefulWidget {
  const new({required this.delegate, required this.shrinkOffset});
  final SliverBarDelegate delegate;
  final double shrinkOffset;

  @override
  State<_SliverBar> createState() => _SliverBarState();
}

class _SliverBarState extends State<_SliverBar> with TickerProviderStateMixin {
  final GlobalKey<State<StatefulWidget>> _sharedTitleKey = GlobalKey();
  late final _largeFade = RetargetablePrismSpring(vsync: this);
  late final _inlineFade = RetargetablePrismSpring(vsync: this);
  bool _collapsed = false;

  ScrollPosition? _position;
  final _scrolled = ValueNotifier<double>(0);

  SliverBarDelegate get _d => widget.delegate;

  double get _titleBlur => PrismTheme.of(context).transition?.contentBlur ?? 4;

  late final _edgePresence =
      AnimationController(
        vsync: this,
        duration: PrismScaffold.scrollEdgeFadeDuration,
        value: _d.bar.scrollEdge ? 1 : 0,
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
    _collapsed = _isCollapsed;
    _largeFade.value = _inlineFade.value = _collapsed ? 1 : 0;
  }

  bool get _isCollapsed {
    final reveal = _d.navigation.revealExtent ?? _d.largeRow;
    return _d.expandedTitle != null &&
        widget.shrinkOffset >= math.min(reveal, _d.largeRow) - .01 &&
        widget.shrinkOffset > 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_track);
      _position = position?..addListener(_track);
      _track();
    }
  }

  @override
  void didUpdateWidget(_SliverBar old) {
    super.didUpdateWidget(old);
    final edge = _d.bar.scrollEdge;
    if (old.delegate.bar.scrollEdge != edge) {
      if (prismReducedMotionOf(context)) {
        _edgePresence.value = edge ? 1 : 0;
      } else if (edge) {
        _edgePresence.forward();
      } else {
        _edgePresence.reverse();
      }
    }
    final collapsed = _isCollapsed;
    if (collapsed == _collapsed) return;
    _collapsed = collapsed;
    animateNavigationTitle(
      large: _largeFade,
      inline: _inlineFade,
      style: _d.navigation,
      collapsed: collapsed,
      immediate: prismReducedMotionOf(context),
      isMounted: () => mounted,
    );
  }

  void _track() {
    final position = _position;
    if (position == null || !position.hasPixels) return;
    final scrolled = position.hasContentDimensions
        ? position.extentBefore
        : position.pixels;
    _scrolled.value = math.max<double>(0, scrolled - _d.titleCollapseExtent);
  }

  @override
  void dispose() {
    _position?.removeListener(_track);
    _scrolled.dispose();
    _edgeStrength.dispose();
    _edgePresence.dispose();
    _largeFade.dispose();
    _inlineFade.dispose();
    super.dispose();
  }

  Widget _header(Widget child, TextStyle style, {required bool large}) {
    final text = prismNavigationHeading(
      child,
      style,
      menu: large ? null : _d.titleMenu,
      onMenuSelected: _d.bar.onTitleMenuSelected,
    );
    final swaps = _d.expandedTitle != null;
    final minimizes = switch (_d.navigation.minimizationBehavior) {
      PrismMinimizationBehavior.onScrollDown ||
      PrismMinimizationBehavior.onScrollUp => true,
      _ => false,
    };
    if (!swaps && !minimizes) return text;
    return AnimatedBuilder(
      animation: Listenable.merge([_largeFade, _inlineFade, _d.minimization]),
      builder: (context, child) {
        final eligible =
            large ||
            !swaps ||
            _d.navigation.minimizationBehavior !=
                PrismMinimizationBehavior.onScrollDown ||
            _d.revealed;
        final visible =
            eligible && (!swaps || (large ? !_collapsed : _collapsed));
        final inline = _inlineFade.value;

        final opacity =
            (swaps ? (large ? 1 - _largeFade.value : inline) : 1.0) *
            (_d.navigation.minimizationBehavior ==
                    PrismMinimizationBehavior.onScrollDown
                ? 1.0
                : 1 - _d.minimization.value) *
            (eligible ? 1 : 0);
        final moved = large || !swaps
            ? child!
            : Transform.translate(
                offset: Offset(0, 15 * (1 - inline)),
                child: child,
              );
        final presentation = !large && _d.inlineTitle is PrismTitle
            ? PrismPresence(
                progress: AlwaysStoppedAnimation(opacity),
                contentBlur: _titleBlur,
                materialize: !prismReducedMotionOf(context),
                child: moved,
              )
            : PrismContentPresence(
                presence: opacity,
                blur: large ? 0 : _titleBlur,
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

  @override
  Widget build(BuildContext context) {
    final bar = _d.bar;
    final hidesOnScrollDown =
        _d.navigation.minimizationBehavior ==
        PrismMinimizationBehavior.onScrollDown;
    final scrollsAway =
        hidesOnScrollDown &&
        _d.navigation.minimizationRestoration ==
            PrismMinimizationRestoration.atScrollEdge;
    final content = prismToolbarAt(
      bar.toolbar,
      PrismToolbarPlacement.topTrailing,
    );
    final shrink = widget.shrinkOffset.clamp(0.0, _d.titleCollapseExtent);
    final system = PrismSystemChrome.of(context);
    final regular = switch (system?.horizontalSizeClass) {
      PrismSizeClass.regular => true,
      PrismSizeClass.compact => false,
      null => MediaQuery.sizeOf(context).width >= 700,
    };
    final titleAlignment = prismDefaultTitleAlignment(
      requested: _d.largeInRow && bar.largeTitle != null
          ? _d.navigation.largeTitleAlignment ?? _d.navigation.titleAlignment
          : _d.navigation.titleAlignment,
      glassTitle: _d.inlineTitle is PrismTitle,
      actions: prismToolbarItemCount(content) + (bar.trailing != null ? 1 : 0),
      foldedRail: _d.placement.isRail && !regular,
      sheet: bar.sheet,
    );
    final edgeStyle = PrismScrollEdgeStyle.resolve(
      context,
      bar.scrollEdgeStyle,
    );
    double edgePresence() {
      if (_d.accessory != null) return 1;
      if (hidesOnScrollDown && !_d.revealed) return 0;
      return 1 - _d.minimization.value;
    }

    final toolbarStyle = prismToolbarStyleFor(
      context,
      PrismToolbarSize.navigation,
    );
    final titleControlHeight =
        toolbarStyle.height ?? prismNavigationToolbarHeight;
    final largeTitleAlignment =
        _d.navigation.largeTitleAlignment ?? PrismTitleAlignment.leading;
    final sharedTitle =
        _d.expandedTitle != null && identical(_d.expandedTitle, _d.inlineTitle);
    Widget titleContent(Widget title) =>
        sharedTitle ? KeyedSubtree(key: _sharedTitleKey, child: title) : title;
    return PrismGroup(
      child: CustomMultiChildLayout(
        delegate: SliverBarLayout(
          textDirection: Directionality.of(context),
          placement: _d.placement,
          corner: _d.corner,
          sidePadding: MediaQuery.paddingOf(context),
          titleAlignment: titleAlignment,
          insets: _d.insets,
          top:
              _d.top -
              (_d.barRow +
                      (_d.accessoryHeight > 0 ? 0 : _d.clearance) +
                      (hidesOnScrollDown ? _d.top : 0)) *
                  _d.minimization.value,
          safeTop: _d.top,
          controlRow: _d.controlRow,
          barRow: _d.barRow,
          largeRow: _d.largeRow,
          lead: _d.lead,
          largeTitleTop: _d.largeTitleTop,
          shrink: shrink,
          accessoryHeight: _d.accessoryHeight,
          gutter: NavigationBarRow.gutterOf(
            _d.navigation,
            system,
            sheet: bar.sheet,
          ),
          gap: _d.navigation.controlGap ?? NavigationBarRow.controlGap,
          edgeFrame:
              bar.accessory == null &&
                  edgeStyle.variant == PrismScrollEdgeVariant.hard
              ? barFrameClearance
              : 0,
          edgeInset: topEdgeInset(
            _d.inlineTitle,
            bareRows: _d.accessoryHeight > 0 || _d.expandedTitle != null,
            style: edgeStyle,
          ),
        ),
        children:
            [
              if ((bar.scrollEdge || !_edgePresence.isDismissed) &&
                  (_d.inlineTitle != null || _d.expandedTitle != null))
                LayoutId(
                  id: Slot.edge,
                  child: IgnorePointer(
                    child: ScrollEdgeProgressBuilder(
                      listenable: Listenable.merge([
                        _scrolled,
                        _edgeStrength,
                        _d.minimization,
                      ]),
                      progress: () =>
                          _edgeStrength.value *
                          edgePresence() *
                          PrismScrollEdge.progressFor(
                            _scrolled.value,
                            revealExtent:
                                edgeStyle.revealExtent ??
                                PrismScrollEdgeStyle.defaultRevealExtent,
                          ),
                      builder: (context, progress) => PrismScrollEdge(
                        progress: progress,
                        color: bar.backgroundColor,
                        style: navigationScrollEdgeStyle(
                          edgeStyle,
                          edgePresence(),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_d.expandedTitle case final large?
                  when !sharedTitle || !_collapsed)
                LayoutId(
                  id: Slot.largeTitle,
                  child: Align(
                    alignment: prismTitleBoxAlignment(largeTitleAlignment),
                    child: _header(
                      prismTitled(
                        titleContent(large),
                        bar.subtitle,
                        _d.largeSubtitleStyle,
                        large: true,
                        alignment: largeTitleAlignment,
                        subtitleOffset:
                            MediaQuery.textScalerOf(context).scale(
                              _d.largeTitleStyle.fontSize ??
                                  NavigationBarRow.largeTitleFontSize,
                            ) *
                            NavigationBarRow.largeTitleLineHeight /
                            NavigationBarRow.largeTitleFontSize,
                      ),
                      _d.largeTitleStyle,
                      large: true,
                    ),
                  ),
                ),
              if (_d.accessory case final accessory?)
                LayoutId(id: Slot.accessory, child: accessory),
              if (_d.inlineTitle case final title?
                  when !(_d.expandedTitle != null && scrollsAway) &&
                      (!sharedTitle || _collapsed))
                LayoutId(
                  id: Slot.title,
                  child:
                      _d.largeInRow &&
                          !hidesOnScrollDown &&
                          _d.navigation.minimizationBehavior !=
                              PrismMinimizationBehavior.onScrollUp
                      ? ValueListenableBuilder<double>(
                          valueListenable: _scrolled,
                          builder: (context, offset, _) =>
                              prismNavigationPinnedTitle(
                                title: title,
                                compact: _d.compactTitle ?? title,
                                subtitle: bar.subtitle,
                                largeStyle: _d.largeTitleStyle,
                                compactStyle: _d.titleStyle,
                                largeSubtitleStyle: _d.largeSubtitleStyle,
                                compactSubtitleStyle: _d.subtitleStyle,
                                alignment: titleAlignment,
                                collapsed:
                                    offset > 0 &&
                                    offset >=
                                        (_d.navigation.revealExtent ??
                                            NavigationBarRow
                                                .pinnedTitleRevealExtent),
                                controlHeight: titleControlHeight,
                                decorate: (child, style) =>
                                    _header(child, style, large: false),
                                menu: _d.titleMenu != null,
                              ),
                        )
                      : _header(
                          prismTitled(
                            prismNavigationMenuTitle(
                              titleContent(title),
                              menu: _d.titleMenu != null,
                            ),
                            bar.subtitle,
                            _d.largeInRow
                                ? _d.largeSubtitleStyle
                                : _d.subtitleStyle,
                            large: false,
                            controlHeight: titleControlHeight,
                            alignment: prismTitleTextAlignment(titleAlignment),
                          ),
                          _d.largeInRow ? _d.largeTitleStyle : _d.titleStyle,
                          large: false,
                        ),
                ),
              if (_d.leading case final leading?)
                LayoutId(id: Slot.leading, child: leading),
              if (content.isNotEmpty)
                LayoutId(
                  id: Slot.actions,
                  child: PrismToolbar(content: content, style: toolbarStyle),
                ),
              if (bar.trailing case final trailing?)
                LayoutId(id: Slot.trailing, child: trailing),
            ].map((child) {
              final pinned =
                  child.id == Slot.accessory || child.id == Slot.edge;
              return pinned
                  ? child
                  : LayoutId(
                      id: child.id,
                      child: NavigationBarPresence(
                        progress: _d.minimization,
                        fades: !hidesOnScrollDown,
                        child: child.child,
                      ),
                    );
            }).toList(),
      ),
    );
  }
}
