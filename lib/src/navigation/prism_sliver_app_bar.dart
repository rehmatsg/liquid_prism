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
import 'package:liquid_prism/src/navigation/sliver_bar_layout.dart';
import 'package:liquid_prism/src/navigation/system_chrome_data.dart';
import 'package:liquid_prism/src/navigation/toolbar_back_button.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

part 'sliver_bar.dart';

/// Scroll-aware navigation chrome for a custom sliver scroll view.
///
/// {@category Navigation & Chrome}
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
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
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
        if (systemChromeScopeOf(context) case final scope?) {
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
    final toolbarStyle = prismToolbarStyleFor(
      context,
      PrismToolbarSize.navigation,
    );
    final principal = prismToolbarAt(toolbar, PrismToolbarPlacement.principal);
    final suppliedTitle = principal.isEmpty
        ? title
        : PrismToolbar(content: principal, style: toolbarStyle);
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
        (accessory?.preferredSize.height ?? 0) +
        (bottom.isEmpty ? 0 : prismBottomToolbarHeight);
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
              SizedBox(
                height: prismBottomToolbarHeight,
                child: PrismToolbar(content: bottom),
              ),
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
        ? prismTitleExtentOf(
            inlineTitle,
            (navigation.titleCapsule ?? const PrismTitleStyle()).merge(
              inlineTitle.style,
            ),
            titleLine,
            controlHeight: toolbarStyle.height ?? prismNavigationToolbarHeight,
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
              scaler.scale(
                        largeTitleStyle.fontSize ??
                            NavigationBarRow.largeTitleFontSize,
                      ) *
                      (largeTitleStyle.height ?? 1.2) +
                  NavigationBarRow.largeTitleRowPadding +
                  (subtitle == null
                      ? 0
                      : scaler.scale(largeSubtitleStyle.fontSize ?? 11) * 1.2 +
                            NavigationBarRow.largeSubtitleRowPadding);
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
                  style: toolbarStyle,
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
          delegate: SliverBarDelegate(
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
            largeTitleTop: subtitle == null
                ? NavigationBarRow.largeTitleTop
                : NavigationBarRow.largeTitleTopWithSubtitle,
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
