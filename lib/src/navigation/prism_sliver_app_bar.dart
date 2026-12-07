import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_minimization.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_row.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';
import 'package:liquid_prism/src/navigation/navigation_history.dart';
import 'package:liquid_prism/src/navigation/navigation_title_motion.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge_style.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/prism_title.dart';
import 'package:liquid_prism/src/navigation/prism_title_style.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/scaffold/prism_scaffold.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Scroll-aware navigation chrome for a custom sliver scroll view.
class PrismSliverAppBar extends StatelessWidget {
  /// Creates adaptive navigation chrome within a sliver scroll view.
  const new({
    super.key,
    this.title,
    this.historyTitle,
    this.titleMenu,
    this.onTitleMenuSelected,
    this.largeTitle,
    this.subtitle,
    this.sheet = false,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.toolbar = const [],
    this.trailing,
    this.accessory,
    this.backgroundColor,
    this.scrollEdge = true,
    this.scrollEdgeStyle,
    this.navigationBarStyle,
  });

  /// Compact navigation title.
  final Widget? title;

  /// Names this page in the back button's history menu on pages above it.
  ///
  /// Null uses the route's title, such as `CupertinoPageRoute.title`.
  final String? historyTitle;

  /// Menu the inline title opens on tap, marked with the native chevron.
  ///
  /// Ignored when the title is a [PrismTitle] or principal toolbar items.
  /// The large title stays a plain heading.
  final PrismMenu? titleMenu;

  /// Called after the title menu closes with the selected value, or null.
  final ValueChanged<Object?>? onTitleMenuSelected;

  /// Expanded navigation title.
  final Widget? largeTitle;

  /// Secondary text below the navigation title.
  final Widget? subtitle;

  /// Whether to use navigation spacing for a presented route.
  final bool sheet;

  /// Leading navigation control or inline title content.
  final Widget? leading;

  /// Whether to infer a back button from the current route.
  final bool automaticallyImplyLeading;

  /// Toolbar content assigned to scaffold regions.
  final List<PrismToolbarContent> toolbar;

  /// Additional trailing navigation content.
  final Widget? trailing;

  /// Fixed-height content beneath the navigation controls.
  final PreferredSizeWidget? accessory;

  /// Page background and scroll-edge fade color.
  final Color? backgroundColor;

  /// Whether navigation scroll-edge effects are enabled.
  final bool scrollEdge;

  /// Appearance and timing overrides for scroll edges.
  final PrismScrollEdgeStyle? scrollEdgeStyle;

  /// Navigation typography, layout, and minimization overrides.
  final PrismNavigationBarStyle? navigationBarStyle;

  @override
  Widget build(BuildContext context) {
    PrismNavigationHistory.declare(context, historyTitle);
    return _TitleRow(
      builder: (context, row) {
        if (PrismSystemChrome.scopeOf(context) case final scope?) {
          return _build(context, scope.chrome, row);
        }
        return ValueListenableBuilder<PrismSystemChromeData?>(
          valueListenable: PrismSystemChrome.listenable,
          builder: (context, system, _) => _build(context, system, row),
        );
      },
    );
  }

  Widget _build(
    BuildContext context,
    PrismSystemChromeData? system,
    TitleRowHeight row,
  ) {
    final systemPlacement = prismSystemChromePlacement(
      PrismChrome.viewPaddingOf(context),
      system,
    );
    final placement = PrismScaffold.placementOf(context) ?? systemPlacement;
    final rail = placement.isRail;
    final merged =
        (PrismTheme.of(context).navigationBar ??
                const PrismNavigationBarStyle())
            .merge(navigationBarStyle)
            .resolve(PrismColorResolver.of(context));
    final principal = prismToolbarAt(toolbar, PrismToolbarPlacement.principal);
    final suppliedTitle = principal.isEmpty
        ? title
        : PrismToolbar(
            content: principal,
            style: prismToolbarStyleFor(context, PrismToolbarSize.navigation),
          );
    final corner = prismTopChromeCorner(MediaQuery.sizeOf(context), [
      for (final region in system?.occlusions ?? const <PrismReservedRegion>[])
        if (region.active) region.frame,
    ]);
    final horizontalDuo = !rail && (systemPlacement.isRail || corner != null);
    final titles = PrismNavigationTitles(
      title: suppliedTitle,
      largeTitle: rail && principal.isNotEmpty ? null : largeTitle,
      style: merged,
      rail: rail,
      horizontalDuo: horizontalDuo,
      customTitle: suppliedTitle is PrismTitle || principal.isNotEmpty,
      menu: titleMenu,
    );
    final inlineTitle = titles.inRow;
    final expandedTitle = titles.expanded;
    final largeInRow = titles.largeInRow != null;
    final navigation = resolveNavigationMinimization(
      merged,
      rail: rail,
      hasTitle: inlineTitle != null || expandedTitle != null,
    );
    final colors = PrismColors.of(context);
    final titleStyle = prismNavigationTitleTypography(
      context,
      large: false,
      rail: rail,
      hasSubtitle: subtitle != null && inlineTitle is! PrismTitle,
      color: colors.label,
      override: titles.compactStyle,
    );
    final largeTitleStyle = prismNavigationTitleTypography(
      context,
      large: true,
      rail: rail && largeInRow,
      hasSubtitle: subtitle != null,
      color: colors.label,
      override: titles.largeStyle,
    );
    final nativeDuoRow =
        (rail || horizontalDuo) &&
        inlineTitle != null &&
        inlineTitle is! PrismTitle;
    final scaler = MediaQuery.textScalerOf(context);
    final insets = (navigation.contentPadding ?? EdgeInsets.zero).resolve(
      Directionality.of(context),
    );
    final barCorner = rail || sheet ? null : corner;
    final top = NavigationBarRow.topOf(
      sheet: sheet,
      corner: barCorner,
      viewPadding: MediaQuery.paddingOf(context),
      contentPadding: insets,
    );
    final bottom = prismBottomToolbarContent(toolbar);
    final accessoryHeight =
        (accessory?.preferredSize.height ?? 0) + (bottom.isEmpty ? 0 : 48);
    final barAccessory = bottom.isEmpty
        ? accessory
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (accessory != null)
                SizedBox(
                  height: accessory!.preferredSize.height,
                  child: accessory,
                ),
              SizedBox(height: 48, child: PrismToolbar(content: bottom)),
            ],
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
    final rowHeight =
        navigation.controlRowHeight ??
        (nativeDuoRow ? 48.0 : PrismScaffold.topBarHeight);
    final titleLine =
        scaler.scale(rowTitleStyle.fontSize!) * (rowTitleStyle.height ?? 1.2);
    final subtitleLine = subtitle == null
        ? 0.0
        : scaler.scale(rowSubtitleStyle.fontSize!) *
              (rowSubtitleStyle.height ?? 1.2);
    final capsuleHeight = inlineTitle is PrismTitle
        ? PrismTitle.extentOf(
            inlineTitle,
            (navigation.titleCapsule ?? const PrismTitleStyle()).merge(
              inlineTitle.style,
            ),
            titleLine,
            controlHeight:
                prismToolbarStyleFor(
                  context,
                  PrismToolbarSize.navigation,
                ).height ??
                44,
            subtitleHeight: subtitle == null
                ? 0
                : PrismTitleLayout.subtitleExtent(rowSubtitleStyle, scaler),
          )
        : 0.0;
    final controlRow = inlineTitle == null
        ? rowHeight
        : math.max(
            rowHeight,
            titleLine +
                8 +
                (nativeDuoRow ? subtitleLine - barFrameClearance : 0),
          );
    final barRow =
        math.max(
          controlRow,
          row.follow(
            math.max(controlRow, capsuleHeight),
            immediate:
                prismReducedMotionOf(context) || inlineTitle is! PrismTitle,
          ),
        ) +
        insets.bottom;
    final largeRow = expandedTitle == null
        ? 0.0
        : navigation.largeTitleExtent ??
              scaler.scale(largeTitleStyle.fontSize ?? 34) *
                      (largeTitleStyle.height ?? 1.2) +
                  11.33 +
                  (subtitle == null
                      ? 0
                      : scaler.scale(largeSubtitleStyle.fontSize ?? 11) * 1.2 +
                            6.13);
    final lead = expandedTitle == null ? 0.0 : barFrameClearance;
    final clearance =
        navigation.contentSpacing ??
        (accessoryHeight == 0 && (nativeDuoRow || lead > 0)
            ? barFrameClearance
            : nativeDuoRow
            ? 16.0
            : PrismScaffold.topBarClearance);
    final minExtent = top + barRow + accessoryHeight + clearance;
    final maxExtent = expandedTitle == null
        ? minExtent
        : top +
              barRow +
              lead +
              largeRow +
              accessoryHeight +
              (accessoryHeight == 0 ? 0 : clearance);
    final route = ModalRoute.of(context);
    final impliedLeading =
        leading ??
        (automaticallyImplyLeading && route != null && route.canPop
            ? PrismBackButton(
                close: route is PageRoute && route.fullscreenDialog,
              )
            : null);
    final leadingContent = prismToolbarAt(
      toolbar,
      PrismToolbarPlacement.topLeading,
    );
    final barLeading = leadingContent.isEmpty
        ? impliedLeading
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (impliedLeading != null) ...[
                impliedLeading,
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
    final minimizingExtent = barRow + (accessoryHeight == 0 ? clearance : 0);

    final travel =
        minimizingExtent +
        (navigation.minimizationBehavior ==
                PrismMinimizationBehavior.onScrollDown
            ? top
            : 0);
    return _MinimizingSliverBar(
      style: navigation,
      collapseExtent: expandedTitle == null ? 0 : largeRow + lead,
      extent: travel,
      builder: (minimization, revealed) {
        final reduction =
            navigation.minimizationSafeArea == PrismMinimizationSafeArea.enabled
            ? math.min(travel * minimization.value, minimizingExtent)
            : 0.0;
        return SliverPersistentHeader(
          pinned: true,
          delegate: _SliverBarDelegate(
            bar: this,
            minimization: minimization,
            revealed: revealed,
            leading: barLeading,
            inlineTitle: inlineTitle,
            expandedTitle: expandedTitle,
            compactTitle: titles.compact,
            titleMenu: titles.menu,
            largeInRow: largeInRow,
            placement: placement,
            corner: barCorner,
            accessory: barAccessory,
            insets: insets,
            titleStyle: titleStyle,
            largeTitleStyle: largeTitleStyle,
            subtitleStyle: subtitleStyle,
            largeSubtitleStyle: largeSubtitleStyle,
            navigation: navigation,
            top: top,
            controlRow: controlRow,
            barRow: barRow,
            clearance: clearance,
            largeRow: largeRow,
            lead: lead,
            largeTitleTop: subtitle == null ? 3.67 : 6.67,
            accessoryHeight: accessoryHeight,
            minExtent: minExtent - reduction,

            maxExtent: maxExtent,
            titleCollapseExtent: maxExtent - minExtent,
          ),
        );
      },
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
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
        DiagnosticsProperty<bool>(
          'automaticallyImplyLeading',
          automaticallyImplyLeading,
          defaultValue: true,
        ),
      )
      ..add(IterableProperty<PrismToolbarContent>('toolbar', toolbar))
      ..add(
        ColorProperty('backgroundColor', backgroundColor, defaultValue: null),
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
        DiagnosticsProperty<PrismNavigationBarStyle>(
          'navigationBarStyle',
          navigationBarStyle,
          defaultValue: null,
        ),
      );
  }
}

class _TitleRow extends StatefulWidget {
  const new({required this.builder});
  final Widget Function(BuildContext context, TitleRowHeight row) builder;

  @override
  State<_TitleRow> createState() => _TitleRowState();
}

class _TitleRowState extends State<_TitleRow>
    with SingleTickerProviderStateMixin {
  late final _row = TitleRowHeight(
    vsync: this,
    onChanged: () {
      if (mounted) setState(() {});
    },
  );

  @override
  void dispose() {
    _row.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _row);
}

class _MinimizingSliverBar extends StatefulWidget {
  const new({
    required this.style,
    required this.collapseExtent,
    required this.extent,
    required this.builder,
  });
  final PrismNavigationBarStyle style;
  final double collapseExtent;
  final double extent;
  final Widget Function(Animation<double> minimization, bool revealed) builder;

  @override
  State<_MinimizingSliverBar> createState() => _MinimizingSliverBarState();
}

class _MinimizingSliverBarState extends State<_MinimizingSliverBar>
    with SingleTickerProviderStateMixin {
  late final _minimization = NavigationBarMinimization(vsync: this);
  ScrollPosition? _position;

  void _configure() => _minimization.configure(
    widget.style,
    extent: widget.extent,
    collapseExtent: widget.collapseExtent,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configure();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_track);
      _position = position?..addListener(_track);
      _track();
    }
  }

  @override
  void didUpdateWidget(_MinimizingSliverBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _configure();
  }

  void _track() {
    final position = _position;
    if (position != null && position.hasContentDimensions) {
      _minimization.update(position);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_track);
    _minimization.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      _minimization.progress,
      _minimization.revealed,
    ]),
    builder: (context, _) =>
        widget.builder(_minimization.progress, _minimization.revealed.value),
  );
}

class _SliverBarDelegate extends SliverPersistentHeaderDelegate {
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
  bool shouldRebuild(_SliverBarDelegate old) =>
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
  final _SliverBarDelegate delegate;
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

  _SliverBarDelegate get _d => widget.delegate;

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

    final titleControlHeight =
        prismToolbarStyleFor(context, PrismToolbarSize.navigation).height ?? 44;
    final sharedTitle =
        _d.expandedTitle != null && identical(_d.expandedTitle, _d.inlineTitle);
    Widget titleContent(Widget title) =>
        sharedTitle ? KeyedSubtree(key: _sharedTitleKey, child: title) : title;
    return PrismGroup(
      child: CustomMultiChildLayout(
        delegate: _SliverBarLayout(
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
                  id: _Slot.edge,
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
                  id: _Slot.largeTitle,
                  child: Align(
                    alignment: prismTitleBoxAlignment(
                      _d.navigation.largeTitleAlignment ??
                          PrismTitleAlignment.leading,
                    ),
                    child: _header(
                      prismTitled(
                        titleContent(large),
                        bar.subtitle,
                        _d.largeSubtitleStyle,
                        large: true,
                        alignment:
                            _d.navigation.largeTitleAlignment ??
                            PrismTitleAlignment.leading,
                        subtitleOffset:
                            MediaQuery.textScalerOf(context)
                                .scale(_d.largeTitleStyle.fontSize ?? 34) *
                            38.33 /
                            34,
                      ),
                      _d.largeTitleStyle,
                      large: true,
                    ),
                  ),
                ),
              if (_d.accessory case final accessory?)
                LayoutId(id: _Slot.accessory, child: accessory),
              if (_d.inlineTitle case final title?
                  when !(_d.expandedTitle != null && scrollsAway) &&
                      (!sharedTitle || _collapsed))
                LayoutId(
                  id: _Slot.title,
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
                                        (_d.navigation.revealExtent ?? 52),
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
                            alignment:
                                titleAlignment == PrismTitleAlignment.automatic
                                ? PrismTitleAlignment.center
                                : titleAlignment,
                          ),
                          _d.largeInRow ? _d.largeTitleStyle : _d.titleStyle,
                          large: false,
                        ),
                ),
              if (_d.leading case final leading?)
                LayoutId(id: _Slot.leading, child: leading),
              if (content.isNotEmpty)
                LayoutId(
                  id: _Slot.actions,
                  child: PrismToolbar(
                    content: content,
                    style: prismToolbarStyleFor(
                      context,
                      PrismToolbarSize.navigation,
                    ),
                  ),
                ),
              if (bar.trailing case final trailing?)
                LayoutId(id: _Slot.trailing, child: trailing),
            ].map((child) {
              final pinned =
                  child.id == _Slot.accessory || child.id == _Slot.edge;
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

enum _Slot { edge, leading, actions, trailing, title, largeTitle, accessory }

class _SliverBarLayout extends MultiChildLayoutDelegate {
  new({
    required this.textDirection,
    required this.placement,
    required this.corner,
    required this.sidePadding,
    required this.titleAlignment,
    required this.insets,
    required this.top,
    required this.safeTop,
    required this.controlRow,
    required this.barRow,
    required this.largeRow,
    required this.lead,
    required this.largeTitleTop,
    required this.shrink,
    required this.accessoryHeight,
    required this.gutter,
    required this.gap,
    required this.edgeFrame,
    required this.edgeInset,
  });
  final TextDirection textDirection;
  final PrismChromePlacement placement;
  final Rect? corner;
  final EdgeInsets sidePadding;
  final PrismTitleAlignment titleAlignment;
  final EdgeInsets insets;
  final double top;
  final double controlRow;
  final double barRow;
  final double largeRow;
  final double shrink;
  final double accessoryHeight;
  final double gutter;
  final double gap;

  final double safeTop;

  final double lead;
  final double largeTitleTop;

  final double edgeFrame;

  final double edgeInset;

  @override
  void performLayout(Size size) {
    final largeHeight = math.max<double>(0, lead + largeRow - shrink);
    final row = NavigationBarRow(
      this,
      size: size,
      textDirection: textDirection,
      placement: placement,
      contentLeft: sidePadding.left,
      contentRight: size.width - sidePadding.right,
      padding: insets,
      corner: corner,
      top: top,
      controlHeight: controlRow,
      gutter: gutter,
      gap: gap,
    );

    if (hasChild(_Slot.edge)) {
      layoutChild(
        _Slot.edge,
        BoxConstraints.tight(
          Size(
            size.width,
            math.max<double>(
              0,
              (accessoryHeight > 0
                      ? math.max(safeTop, top + barRow + largeHeight)
                      : top + barRow + largeHeight) +
                  accessoryHeight +
                  edgeFrame -
                  edgeInset -
                  (accessoryHeight == 0 ? math.min(lead, largeHeight) : 0),
            ),
          ),
        ),
      );
      positionChild(_Slot.edge, Offset.zero);
    }
    if (hasChild(_Slot.actions)) row.trailing(_Slot.actions);
    if (hasChild(_Slot.trailing)) row.trailing(_Slot.trailing);
    if (hasChild(_Slot.leading)) row.leading(_Slot.leading);
    if (hasChild(_Slot.title)) {
      row.title(_Slot.title, alignment: titleAlignment, height: barRow);
    }
    if (hasChild(_Slot.largeTitle)) {
      row.largeTitle(
        _Slot.largeTitle,
        top + barRow + lead + largeTitleTop - shrink,
      );
    }
    if (hasChild(_Slot.accessory)) {
      layoutChild(
        _Slot.accessory,
        BoxConstraints.tightFor(width: size.width, height: accessoryHeight),
      );
      positionChild(
        _Slot.accessory,
        Offset(0, math.max(safeTop, top + barRow + largeHeight)),
      );
    }
  }

  @override
  bool shouldRelayout(_SliverBarLayout old) =>
      old.textDirection != textDirection ||
      old.placement != placement ||
      old.corner != corner ||
      old.sidePadding != sidePadding ||
      old.titleAlignment != titleAlignment ||
      old.insets != insets ||
      old.top != top ||
      old.safeTop != safeTop ||
      old.controlRow != controlRow ||
      old.barRow != barRow ||
      old.largeRow != largeRow ||
      old.lead != lead ||
      old.largeTitleTop != largeTitleTop ||
      old.shrink != shrink ||
      old.accessoryHeight != accessoryHeight ||
      old.gutter != gutter ||
      old.gap != gap ||
      old.edgeFrame != edgeFrame ||
      old.edgeInset != edgeInset;
}
