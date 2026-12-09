import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_customization.dart';
import 'package:liquid_prism/src/navigation/prism_tab_section.dart';
import 'package:liquid_prism/src/navigation/sidebar_edit.dart';
import 'package:liquid_prism/src/navigation/sidebar_section.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/foreground.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Preferred floating dock or sidebar placement for scaffold tabs.
enum PrismTabBarPlacement {
  /// Chooses the tab placement from context.
  automatic,

  /// Places tabs in the bottom dock.
  bottom,

  /// Places tabs at the top.
  top,

  /// Places tabs along the leading edge.
  leading,

  /// Places tabs along the trailing edge.
  trailing,

  /// Places tabs in the sidebar.
  sidebar,
}

@internal
abstract final class NativeSidebar {
  static const width = 280.0;
  static const rowInset = 20.0;
  static const rowHeight = 44.0;
  static const rowGap = 9.0;
  static const labelStart = 54.0;

  static const iconCentre = 30.0;
  static const toggleSize = 48.0;

  static const toggleInset = 20.0;

  static final spring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 350),
  );

  static const toggleEntryScale = 1.2;

  static ui.ImageFilter material(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final sigma = dark ? 12.0 : 13.0;
    final (luma, chroma) = dark ? (.374, .558) : (.403, .911);
    final offset = dark
        ? const [25.0, 29.4, 32.5]
        : const [131.4, 136.2, 139.4];
    const weights = [.2126, .7152, .0722];
    return ui.ImageFilter.compose(
      outer: ui.ColorFilter.matrix([
        for (var row = 0; row < 3; row++) ...[
          for (var column = 0; column < 3; column++)
            (luma - chroma) * weights[column] + (row == column ? chroma : 0),
          0,
          offset[row],
        ],
        0,
        0,
        0,
        1,
        0,
      ]),
      inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    );
  }

  static (Color, BlendMode) selection(Brightness brightness) =>
      brightness == Brightness.dark
      ? (const Color(0xFF151515), BlendMode.plus)
      : (const Color(0x16000000), BlendMode.srcOver);
}

/// A sidebar presentation of a controlled tab bar.
@internal
class PrismSidebar extends StatefulWidget {
  /// Creates a sidebar using the supplied tab bar's selection contract.
  const new({
    super.key,
    required this.tabBar,
    required this.top,
    required this.onHide,
    this.onSelect,
    this.hideLabel,
  });

  /// Tab bar displayed by the scaffold or sidebar.
  final PrismTabBar tabBar;

  /// Top of the navigation bar, where the hide toggle sits.
  final double top;

  /// Callback that hides the sidebar.
  final VoidCallback onHide;

  /// Called after a destination is selected.
  final VoidCallback? onSelect;

  /// Accessible name of the hide toggle; null uses [PrismLocalizations].
  final String? hideLabel;

  @override
  State<PrismSidebar> createState() => _PrismSidebarState();
}

class _PrismSidebarState extends State<PrismSidebar>
    with TickerProviderStateMixin {
  late final RetargetablePrismSpring _layout =
      RetargetablePrismSpring(vsync: this)..addStatusListener((status) {
        if (!status.isAnimating && _layout.value == 0 && mounted) {
          setState(() {});
        }
      });
  late final _accessories = RetargetablePrismSpring(vsync: this);
  PrismTabCustomization? _draft;

  PrismTabBar get tabBar => widget.tabBar;

  @override
  void didUpdateWidget(PrismSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_draft != null && tabBar.customization == null) {
      _draft = null;
      _layout.value = 0;
      _accessories.value = 0;
    }
  }

  @override
  void dispose() {
    _layout.dispose();
    _accessories.dispose();
    super.dispose();
  }

  void _setEditing(PrismTabCustomization? draft) {
    final editing = draft != null;
    final reduced = prismReducedMotionOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    setState(() => _draft = draft);
    springPrism(
      _layout,
      editing ? 1 : 0,
      editing
          ? NativeMotion.sidebarEditLayoutIn
          : NativeMotion.sidebarEditLayoutOut,
      immediate: reduced,
      precision: PrismSettle.precision(
        pixelsPerUnit: NativeSidebarEdit.hintHeight * ratio,
      ),
    );
    springPrism(
      _accessories,
      editing ? 1 : 0,
      editing
          ? NativeMotion.sidebarEditAccessoriesIn
          : NativeMotion.sidebarEditAccessoriesOut,
      immediate: reduced,
      delay: NativeMotion.sidebarEditAccessoriesDelay,
      precision: PrismSettle.precision(
        pixelsPerUnit: NativeSidebarEdit.slide * ratio,
      ),
    );
  }

  void _edit() => _setEditing(tabBar.customization?.value);

  void _done() {
    final draft = _draft;
    _setEditing(null);
    final controller = tabBar.customization;
    if (controller != null && draft != null) controller.value = draft;
  }

  void _reset() => setState(() => _draft = PrismTabCustomization());

  void _toggle(PrismTab tab) {
    final draft = _draft;
    final id = tab.id;
    if (draft == null || id == null) return;
    setState(
      () => _draft = draft.copyWith(
        hiddenTabs: draft.hiddenTabs.contains(id)
            ? ({...draft.hiddenTabs}..remove(id))
            : {...draft.hiddenTabs, id},
      ),
    );
  }

  void _reorder(PrismTabSection section, List<int> order) {
    final draft = _draft;
    final id = section.id;
    if (draft == null || id == null) return;
    setState(
      () => _draft = draft.copyWith(
        sectionOrder: {
          ...draft.sectionOrder,
          id: [for (final index in order) ?tabBar.tabs[index].id],
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (tabBar.customization) {
    final customization? => ListenableBuilder(
      listenable: customization,
      builder: (context, _) => _sidebar(context, customization.value),
    ),
    null => _sidebar(context, null),
  };

  Widget _sidebar(BuildContext context, PrismTabCustomization? committed) {
    final colors = PrismTheme.colorsOf(context);
    final accent = prismAccentForeground(context);
    final strings = PrismLocalizations.of(context);
    assert(
      debugCheckTabs(tabBar.tabs, tabBar.sections),
      'Sections must lie inside the tabs and not overlap.',
    );
    final draft = _draft;
    final layout = sidebarLayout(
      tabBar.tabs,
      tabBar.sections,
      draft ?? committed,
    );
    bool hidden(int index) => isTabHidden(tabBar.tabs[index], committed);
    final editable = committed != null;
    Widget row(int index, {bool handle = false, bool unfold = true}) {
      final child = _row(context, index, colors, accent, handle: handle);
      if (!unfold || !hidden(index)) return child;
      return _Unfolding(progress: _layout, child: child);
    }

    final loose = [
      for (final index in layout.loose)
        if (draft != null || !hidden(index) || _layout.value > 0) index,
    ];
    final unfolding = draft != null || _layout.value > 0;
    final groups = [
      for (final group in layout.groups)
        if (unfolding || !group.tabs.every(hidden))
          (
            section: group.section,
            tabs: [
              for (final index in group.tabs)
                if (unfolding || !hidden(index)) index,
            ],
          ),
    ];
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ResolvedColorsBuilder(
            builder: (context, resolved) => resolved.reduceTransparency
                ? ColoredBox(
                    color: NativeOpaqueGlass.bar(
                      dark: colors.brightness == Brightness.dark,
                    ),
                  )
                : BackdropFilter(
                    filter: NativeSidebar.material(colors.brightness),
                    child: const SizedBox(),
                  ),
          ),
          Padding(
            padding: EdgeInsets.only(top: widget.top),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: NativeSidebar.toggleSize,
                  child: Stack(
                    children: [
                      if (editable)
                        PositionedDirectional(
                          start: NativeSidebarEdit.editInset,
                          top: 0,
                          bottom: 0,
                          child: draft == null
                              ? SidebarEditButton(
                                  key: const ValueKey('prism-sidebar-edit'),
                                  label: strings.editSidebarButtonLabel,
                                  height: NativeSidebar.toggleSize,
                                  onPressed: _edit,
                                )
                              : SidebarEditButton.done(
                                  key: const ValueKey('prism-sidebar-done'),
                                  label: strings.doneEditingButtonLabel,
                                  height: NativeSidebar.toggleSize,
                                  onPressed: _done,
                                ),
                        ),
                      PositionedDirectional(
                        end: NativeSidebar.toggleInset,
                        top: 0,
                        bottom: 0,
                        child: draft == null
                            ? SidebarToggle(
                                label:
                                    widget.hideLabel ??
                                    strings.hideSidebarButtonLabel,
                                onPressed: widget.onHide,
                              )
                            : SidebarEditButton(
                                key: const ValueKey('prism-sidebar-reset'),
                                label: strings.resetSidebarButtonLabel,
                                height: NativeSidebar.toggleSize,
                                onPressed: _reset,
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: NativeSidebar.rowGap),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      NativeSidebar.rowInset,
                      0,
                      NativeSidebar.rowInset,
                      MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      if (editable) SidebarEditHint(progress: _layout),
                      for (final index in loose) row(index),
                      for (final (position, group) in groups.indexed)
                        _Unfolding(
                          progress: group.tabs.every(hidden) ? _layout : null,
                          child: SidebarSection(
                            key: ValueKey((
                              group.section.title,
                              group.section.start,
                            )),
                            section: group.section,
                            rowExtent: NativeSidebar.rowHeight,
                            gap: position > 0 || loose.isNotEmpty,
                            rows: [
                              for (final index in group.tabs)
                                row(
                                  index,
                                  unfold: !group.tabs.every(hidden),
                                  handle:
                                      group.section.id != null &&
                                      tabBar.tabs[index].id != null,
                                ),
                            ],
                            rowTabs: group.tabs,
                            reorder: draft != null && group.section.id != null
                                ? SidebarReorder(
                                    progress: _accessories,
                                    movable: [
                                      for (final index in group.tabs)
                                        tabBar.tabs[index].id != null,
                                    ],
                                    labels: [
                                      for (final index in group.tabs)
                                        tabBar.tabs[index].label,
                                    ],
                                    onReorder: (order) =>
                                        _reorder(group.section, order),
                                  )
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    int index,
    PrismColors colors,
    Color accent, {
    bool handle = false,
  }) {
    final tab = tabBar.tabs[index];
    final draft = _draft;
    final editing = draft != null;
    final shown = !isTabHidden(tab, draft ?? tabBar.customization?.value);
    final selected = index == tabBar.selectedIndex && shown;
    final onSelected = tabBar.onSelected;
    final enabled = editing ? tab.id != null : onSelected != null;
    void select() {
      if (editing) {
        _toggle(tab);
        return;
      }
      if (onSelected == null) return;
      if (!selected &&
          ((PrismTheme.of(context).tabBar?.merge(tabBar.style) ?? tabBar.style)
                  ?.haptics ??
              true)) {
        dispatchPrismHaptic(
          context,
          const PrismHapticEvent(
            PrismHapticComponent.tabBar,
            PrismHapticKind.selectionChange,
          ),
        );
      }
      onSelected(index);
      widget.onSelect?.call();
    }

    void longPress() {
      if (onSelected == null || tabBar.onLongPressed == null) return;
      final style =
          PrismTheme.of(context).tabBar?.merge(tabBar.style) ?? tabBar.style;
      if (style?.haptics ?? true) {
        dispatchPrismHaptic(
          context,
          const PrismHapticEvent(
            PrismHapticComponent.tabBar,
            PrismHapticKind.longPress,
          ),
        );
      }
      tabBar.onLongPressed!(index);
    }

    final hold = !editing && onSelected != null && tabBar.onLongPressed != null
        ? longPress
        : null;
    final tabStyle =
        PrismTheme.of(context).tabBar?.merge(tabBar.style) ?? tabBar.style;
    final edited = editing || _accessories.value > 0;
    return Semantics(
      onLongPress: hold,
      container: true,
      button: true,
      selected: !editing && selected,
      checked: editing && tab.id != null ? shown : null,
      enabled: enabled,
      label: tab.label,
      value: tab.badge?.semanticLabelOf(context),
      excludeSemantics: true,
      onTap: enabled ? select : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: SystemMouseCursors.click,
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              select();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? select : null,
          onLongPress: hold,
          child: AnimatedBuilder(
            animation: _accessories,
            builder: (context, child) {
              final progress = edited ? _accessories.value : 0.0;
              final appear = progress.clamp(0.0, 1.0);
              final fill = selected
                  ? NativeSidebar.selection(colors.brightness)
                  : appear > 0
                  ? (
                      colors.quaternarySystemFill.withValues(
                        alpha: colors.quaternarySystemFill.a * appear,
                      ),
                      BlendMode.srcOver,
                    )
                  : null;
              final shift = NativeSidebarEdit.contentShift * progress;
              final slide = NativeSidebarEdit.slide * (1 - progress);
              return CustomPaint(
                painter: fill == null ? null : _SelectionPainter(fill),
                child: SizedBox(
                  height: NativeSidebar.rowHeight,
                  child: Stack(
                    children: [
                      if (appear > 0 && tab.id != null)
                        PositionedDirectional(
                          start: NativeSidebarEdit.checkStart - slide,
                          width: NativeSidebarEdit.checkSize,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: Opacity(
                              opacity: appear,
                              child: CustomPaint(
                                key: ValueKey('prism-sidebar-check-$index'),
                                size: const Size.square(
                                  NativeSidebarEdit.checkSize,
                                ),
                                painter: SidebarCheckGlyph(
                                  color: accent,
                                  checked: shown,
                                ),
                              ),
                            ),
                          ),
                        ),
                      PositionedDirectional(
                        start:
                            NativeSidebar.iconCentre -
                            NativeSidebar.rowHeight / 2 +
                            shift,
                        width: NativeSidebar.rowHeight,
                        top: 0,
                        bottom: 0,
                        child: Center(
                          child: IconTheme.merge(
                            data: IconThemeData(
                              size: 22,
                              color: onSelected == null
                                  ? colors.disabledLabel
                                  : accent,
                            ),
                            child: PrismBadgedIcon(
                              badge: tab.badge,
                              color: PrismColorResolver.of(context)
                                  .maybe(tabStyle?.badgeColor),
                              textStyle: PrismColorResolver.of(context)
                                  .text(tabStyle?.badgeTextStyle),
                              child: selected
                                  ? tab.selectedIcon ?? tab.icon
                                  : tab.icon,
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        start: NativeSidebar.labelStart + shift,
                        end:
                            12 +
                            (handle
                                ? (NativeSidebarEdit.handleEnd +
                                          NativeSidebarEdit.handleSize.width) *
                                      appear
                                : 0),
                        top: 0,
                        bottom: 0,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: prismTextStyle(
                              context,
                              TextStyle(
                                fontSize: 17,
                                fontWeight: selected
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: onSelected == null
                                    ? colors.disabledLabel
                                    : colors.label,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Unfolding extends StatelessWidget {
  const new({required this.progress, required this.child});

  final Animation<double>? progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final progress = this.progress;
    if (progress == null) return child;
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final shown = progress.value.clamp(0.0, 1.0);
        return ClipRect(
          clipBehavior: shown < 1 ? Clip.hardEdge : Clip.none,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: shown,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _SelectionPainter extends CustomPainter {
  const new(this.fill);
  final (Color, BlendMode) fill;

  @override
  void paint(Canvas canvas, Size size) {
    final (color, mode) = fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(size.height / 2),
      ),
      Paint()
        ..color = color
        ..blendMode = mode,
    );
  }

  @override
  bool shouldRepaint(_SelectionPainter oldDelegate) => fill != oldDelegate.fill;
}

/// A glass button that shows or hides the sidebar.
@internal
class SidebarToggle extends StatelessWidget {
  /// Creates a sidebar visibility control.
  const new({super.key, required this.label, required this.onPressed});

  /// Accessible label, also displayed when an icon is omitted.
  final String label;

  /// Activation callback; null disables the action.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: NativeSidebar.toggleSize,
    child: PrismButton(
      label: label,
      style: PrismButtonStyle(
        shape: PrismShape.circle,
        padding: EdgeInsets.zero,
        foregroundColor: PrismTheme.colorsOf(context).label,
      ),
      onPressed: onPressed,
      child: Center(
        child: Builder(
          builder: (context) => CustomPaint(
            size: const Size(22, 18),
            painter: _SidebarGlyph(
              IconTheme.of(context).color ?? PrismTheme.colorsOf(context).label,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SidebarGlyph extends CustomPainter {
  const new(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;
    final frame = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(.8),
      const Radius.circular(4),
    );
    canvas.drawRRect(frame, paint);
    final column = size.width * .36;
    canvas.drawLine(Offset(column, 1), Offset(column, size.height - 1), paint);
    for (final y in [.32, .5]) {
      canvas.drawLine(
        Offset(size.width * .14, size.height * y),
        Offset(column - size.width * .1, size.height * y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SidebarGlyph oldDelegate) => color != oldDelegate.color;
}
