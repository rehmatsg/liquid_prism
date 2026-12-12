part of 'prism_tab_bar.dart';

extension _TabBarItems on _PrismTabBarState {
  Widget _arrows(
    int index, {
    required bool enabled,
    required bool vertical,
    required Widget child,
  }) => CallbackShortcuts(
    bindings: {
      SingleActivator(
        vertical ? LogicalKeyboardKey.arrowDown : LogicalKeyboardKey.arrowRight,
      ): () {
        if (enabled) _keyboardStep(index, _mirrored ? -1 : 1);
      },
      SingleActivator(
        vertical ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowLeft,
      ): () {
        if (enabled) _keyboardStep(index, _mirrored ? 1 : -1);
      },
    },
    child: child,
  );

  Widget _tab(
    int index,
    double height,
    double iconSize,
    TextStyle labelStyle,
    PrismTabLabelBehavior labels,
    PrismColors colors,
    Color selectedAccent,
    PrismTabBarStyle style, {
    required bool window,
    required bool vertical,
    bool badgeLayer = false,
    bool selectedCopy = false,
    bool decorative = false,
    bool hideIcon = false,
    double magnify = 1,
  }) {
    final committed = widget.selectedIndex == index;
    final selected = selectedCopy || (committed && !window);
    final enabled = widget.onSelected != null;
    final tab = widget.tabs[index];
    final icon = selected ? tab.selectedIcon ?? tab.icon : tab.icon;
    final color = !enabled
        ? colors.disabledLabel
        : selected
        ? selectedAccent
        : style.unselectedColor ?? colors.label;

    Widget hidden(Widget child) => badgeLayer || hideIcon
        ? Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: child,
          )
        : child;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTheme.merge(
          data: IconThemeData(size: iconSize, color: color),
          child: PrismBadgedIcon(
            badge: badgeLayer ? tab.badge : null,
            color: style.badgeColor,
            textStyle: style.badgeTextStyle,
            child: hidden(icon),
          ),
        ),
        if (labels != PrismTabLabelBehavior.never &&
            (labels != PrismTabLabelBehavior.selected || selected)) ...[
          const SizedBox(height: 2),
          if (badgeLayer)
            hidden(
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle.copyWith(
                  fontWeight:
                      labelStyle.fontWeight ??
                      (selected ? FontWeight.w600 : FontWeight.w500),
                ),
              ),
            )
          else
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: labelStyle.copyWith(
                color: labelStyle.color ?? color,
                fontWeight:
                    labelStyle.fontWeight ??
                    (selected ? FontWeight.w600 : FontWeight.w500),
              ),
            ),
        ],
      ],
    );
    if (badgeLayer || selectedCopy || decorative) {
      return SizedBox(
        width: vertical ? height : null,
        height: vertical ? null : height,
        child: Center(
          child: magnify == 1
              ? content
              : Transform.scale(scale: magnify, child: content),
        ),
      );
    }
    return Semantics(
      container: true,
      button: true,
      selected: committed,
      enabled: enabled,
      label: tab.label,
      value: tab.badge?.semanticLabelOf(context),
      sortKey: _circled == null
          ? null
          : OrdinalSortKey(index.toDouble(), name: _semanticOrder),
      excludeSemantics: true,
      onTap: enabled ? () => _commit(index) : null,
      onLongPress: enabled && widget.onLongPressed != null
          ? () {
              _cancelled = false;
              _longPress(index);
            }
          : null,
      child: _arrows(
        index,
        enabled: enabled,
        vertical: vertical,
        child: FocusableActionDetector(
          focusNode: _focusNodes[index],
          enabled: enabled,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _commit(index);
                return null;
              },
            ),
          },
          child: SizedBox(
            width: vertical ? height : null,
            height: vertical ? null : height,
            child: Center(child: content),
          ),
        ),
      ),
    );
  }
}
