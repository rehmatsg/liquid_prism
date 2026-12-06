import 'dart:async';

import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_icon.dart';
import 'package:material_ui/material_ui.dart';

/// Presents menu models with Flutter when native menus are unavailable.
final class FallbackMenu {
  new _();

  static ({BuildContext owner, Route<Object?> route})? _open;

  /// Presents a menu and completes with the first selected value on dismissal.
  static Future<Object?> show(
    BuildContext context,
    PrismMenu menu,
    PrismMenuAnchor anchor,
  ) async {
    final position = _position(context, anchor);
    final material = Localizations.of<MaterialLocalizations>(
      context,
      MaterialLocalizations,
    );
    if (material != null) {
      return await _present(context, context, menu, position);
    }
    return await _MaterialLocalizationsHost.run(
      context,
      (host) => _present(context, host, menu, position),
    );
  }

  /// Closes the open popup if [owner] opened it.
  static void dismissFor(BuildContext owner) {
    final open = _open;
    if (open == null || open.owner != owner) return;
    _open = null;
    scheduleMicrotask(() {
      if (open.route.isActive) open.route.navigator!.removeRoute(open.route);
    });
  }

  static RelativeRect _position(BuildContext context, PrismMenuAnchor anchor) {
    final overlay =
        Overlay.of(context, rootOverlay: true).context.findRenderObject()!
            as RenderBox;
    final rect = switch (anchor) {
      PrismMenuPointAnchor(:final position) => position & Size.zero,
      PrismMenuRectAnchor(:final rect) => rect,
    };
    return RelativeRect.fromRect(
      Rect.fromPoints(
        overlay.globalToLocal(rect.topLeft),
        overlay.globalToLocal(rect.bottomRight),
      ),
      Offset.zero & overlay.size,
    );
  }

  static Future<Object?> _present(
    BuildContext caller,
    BuildContext host,
    PrismMenu menu,
    RelativeRect position,
  ) async {
    final items = await _entries(host, menu.children);
    if (items.isEmpty || !caller.mounted || !host.mounted) return null;
    final selected = await showMenu<Object?>(
      context: host,
      positionBuilder: (context, _) {
        _open = (owner: caller, route: ModalRoute.of(context)!);
        return position;
      },
      items: items,
      useRootNavigator: true,
    );
    if (_open?.owner == caller) _open = null;
    switch (selected) {
      case _SubmenuJump(:final submenu):
        if (!caller.mounted || !host.mounted) return null;
        return await _present(
          caller,
          host,
          PrismMenu(
            children: [
              PrismMenuSection(
                singleSelection: submenu.singleSelection,
                children: submenu.children,
              ),
            ],
          ),
          position,
        );
      case final PrismMenuAction<Object?> action:
        action.onSelected?.call();
        return action.value;
      default:
        return null;
    }
  }

  static Future<List<PopupMenuEntry<Object?>>> _entries(
    BuildContext context,
    List<PrismMenuElement> children,
  ) {
    final theme = Theme.of(context);
    return _entriesWithTheme(
      theme,
      theme.textTheme.bodySmall!.copyWith(
        color: PrismColors.of(context).secondaryLabel,
      ),
      children,
    );
  }

  static Future<List<PopupMenuEntry<Object?>>> _entriesWithTheme(
    ThemeData theme,
    TextStyle subtitleStyle,
    List<PrismMenuElement> children, {
    bool exclusive = false,
  }) async {
    final entries = <PopupMenuEntry<Object?>>[];
    for (final element in children) {
      switch (element) {
        case final PrismMenuAction<Object?> action:
          if (action.hidden) break;
          entries.add(_actionEntry(theme, subtitleStyle, action, exclusive));
        case PrismMenuDivider():
          if (entries.isNotEmpty) entries.add(const PopupMenuDivider());
        case final PrismMenuSection section:
          if (entries.isNotEmpty) entries.add(const PopupMenuDivider());
          if (section.title.isNotEmpty) {
            entries.add(_headerEntry(theme, section.title));
          }
          entries.addAll(
            await _entriesWithTheme(
              theme,
              subtitleStyle,
              section.children,
              exclusive: section.singleSelection,
            ),
          );
        case final PrismSubmenu submenu:
          entries.add(_submenuEntry(subtitleStyle, submenu));
        case final PrismMenuDeferred deferred:
          try {
            final resolved = await deferred.loader();
            entries.addAll(
              await _entriesWithTheme(
                theme,
                subtitleStyle,
                resolved,
                exclusive: exclusive,
              ),
            );
          } on Object catch (_) {}
      }
    }
    return entries;
  }

  static PopupMenuEntry<Object?> _actionEntry(
    ThemeData theme,
    TextStyle subtitleStyle,
    PrismMenuAction<Object?> action,
    bool exclusive,
  ) {
    final color = action.destructive ? theme.colorScheme.error : null;
    final checkable = exclusive || action.state != .off;
    return PopupMenuItem<Object?>(
      value: action,
      enabled: action.enabled,
      child: Semantics(
        checked: checkable ? action.state == .on : null,
        mixed: action.state == .mixed,
        inMutuallyExclusiveGroup: exclusive,
        child: Row(
          children: [
            if (action.icon != null) ...[
              _FallbackIcon(icon: action.icon!, color: color),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: _label(
                action.title,
                action.subtitle,
                TextStyle(color: color),
                subtitleStyle,
              ),
            ),
            if (action.state != .off) ...[
              const SizedBox(width: 12),
              Icon(Icons.check, size: 18, color: color),
            ],
          ],
        ),
      ),
    );
  }

  static PopupMenuEntry<Object?> _headerEntry(ThemeData theme, String title) {
    return PopupMenuItem<Object?>(
      enabled: false,
      height: 28,
      child: Text(title, style: theme.textTheme.labelSmall),
    );
  }

  static PopupMenuEntry<Object?> _submenuEntry(
    TextStyle subtitleStyle,
    PrismSubmenu submenu,
  ) {
    return PopupMenuItem<Object?>(
      value: _SubmenuJump(submenu),
      child: Row(
        children: [
          if (submenu.icon != null) ...[
            _FallbackIcon(icon: submenu.icon!),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: _label(submenu.title, submenu.subtitle, null, subtitleStyle),
          ),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    );
  }

  static Widget _label(
    String title,
    String? subtitle,
    TextStyle? titleStyle,
    TextStyle subtitleStyle,
  ) {
    final text = Text(title, style: titleStyle);
    if (subtitle == null) return text;
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        text,
        Text(subtitle, style: subtitleStyle),
      ],
    );
  }
}

final class _MaterialLocalizationsHost {
  new _();

  static Future<Object?> run(
    BuildContext caller,
    Future<Object?> Function(BuildContext host) present,
  ) async {
    BuildContext? host;
    final scope = Localizations.override(
      context: caller,
      locale: const Locale('en'),
      delegates: const [DefaultMaterialLocalizations.delegate],
      child: InheritedTheme.captureAll(
        caller,
        Builder(
          builder: (context) {
            host = context;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    final entry = OverlayEntry(builder: (_) => scope);
    Overlay.of(caller, rootOverlay: true).insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final context = host;
      if (context == null || !context.mounted) return null;
      return await present(context);
    } finally {
      entry
        ..remove()
        ..dispose();
    }
  }
}

final class _SubmenuJump {
  const new(this.submenu);
  final PrismSubmenu submenu;
}

final class _FallbackIcon extends StatelessWidget {
  const new({required this.icon, this.color});

  final PrismMenuIcon icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return switch (icon) {
      PrismMenuSfSymbol() => Icon(Icons.circle, size: 14, color: color),
      PrismMenuImage(:final bytes) => Image.memory(
        bytes,
        width: 18,
        height: 18,
        color: color,
      ),
    };
  }
}
