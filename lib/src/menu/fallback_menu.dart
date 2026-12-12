import 'dart:async';

import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_icon.dart';
import 'package:material_ui/material_ui.dart';

const double _iconSize = 18;
const double _iconGap = 12;

/// Presents menu models with Flutter when native menus are unavailable.
final class FallbackMenu {
  new _();

  static _Presentation? _open;

  /// Whether a fallback menu is open or loading its rows.
  static bool get isOpen => _open != null;

  /// Presents a menu and completes with the first selected value on dismissal.
  static Future<Object?> show(
    BuildContext context,
    PrismMenu menu,
    PrismMenuAnchor anchor,
  ) async {
    final position = _position(context, anchor);
    final presentation = _open = _Presentation(context);
    try {
      final material = Localizations.of<MaterialLocalizations>(
        context,
        MaterialLocalizations,
      );
      if (material != null) {
        return await _present(presentation, context, menu, position);
      }
      return await _MaterialLocalizationsHost.run(
        context,
        (host) => _present(presentation, host, menu, position),
      );
    } finally {
      if (identical(_open, presentation)) _open = null;
    }
  }

  /// Closes the open popup, if any.
  static void dismiss() => _open?.close();

  /// Closes the open popup if [owner] opened it.
  static void dismissFor(BuildContext owner) {
    if (_open?.owner == owner) dismiss();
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
    _Presentation presentation,
    BuildContext host,
    PrismMenu menu,
    RelativeRect position,
  ) async {
    final caller = presentation.owner;
    final items = await _entries(host, menu.title, menu.children);
    if (items.isEmpty || presentation.closed) return null;
    if (!caller.mounted || !host.mounted) return null;
    final selected = await showMenu<Object?>(
      context: host,
      positionBuilder: (context, _) {
        presentation.route ??= ModalRoute.of(context);
        return position;
      },
      items: items,
      useRootNavigator: true,
    );
    presentation.route = null;
    switch (selected) {
      case _SubmenuJump(:final submenu):
        if (presentation.closed || !caller.mounted || !host.mounted) {
          return null;
        }
        return await _present(
          presentation,
          host,
          PrismMenu(
            title: submenu.title,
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
    String title,
    List<PrismMenuElement> children,
  ) async {
    final theme = Theme.of(context);
    final entries = await _entriesWithTheme(
      theme,
      theme.textTheme.bodySmall!.copyWith(
        color: PrismColors.of(context).secondaryLabel,
      ),
      children,
    );
    if (title.isEmpty || entries.isEmpty) return entries;
    return [_headerEntry(theme, title), ...entries];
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
          entries.add(_submenuEntry(theme, subtitleStyle, submenu));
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
          } on Object catch (error, stack) {
            FlutterError.reportError(
              FlutterErrorDetails(
                exception: error,
                stack: stack,
                library: 'liquid_prism',
                context: ErrorDescription('while loading deferred menu items'),
              ),
            );
          }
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
    final icon = _icon(action.icon, color);
    return PopupMenuItem<Object?>(
      value: action,
      enabled: action.enabled,
      child: Semantics(
        checked: checkable ? action.state == .on : null,
        mixed: action.state == .mixed,
        inMutuallyExclusiveGroup: exclusive,
        child: Row(
          children: [
            if (icon != null) ...[icon, const SizedBox(width: _iconGap)],
            Expanded(
              child: _label(
                action.title,
                action.subtitle,
                TextStyle(color: color),
                subtitleStyle,
              ),
            ),
            if (action.state != .off) ...[
              const SizedBox(width: _iconGap),
              Icon(Icons.check, size: _iconSize, color: color),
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
    ThemeData theme,
    TextStyle subtitleStyle,
    PrismSubmenu submenu,
  ) {
    final color = submenu.destructive ? theme.colorScheme.error : null;
    final icon = _icon(submenu.icon, color);
    return PopupMenuItem<Object?>(
      value: _SubmenuJump(submenu),
      child: Row(
        children: [
          if (icon != null) ...[icon, const SizedBox(width: _iconGap)],
          Expanded(
            child: _label(
              submenu.title,
              submenu.subtitle,
              TextStyle(color: color),
              subtitleStyle,
            ),
          ),
          Icon(Icons.chevron_right, size: _iconSize, color: color),
        ],
      ),
    );
  }

  static Widget? _icon(PrismMenuIcon? icon, Color? color) => switch (icon) {
    null || PrismMenuSfSymbol(fallback: null) => null,
    PrismMenuSfSymbol(:final fallback?) ||
    PrismMenuIconData(
      icon: final fallback,
    ) => Icon(fallback, size: _iconSize, color: color),
    PrismMenuImage(:final bytes, :final pixelRatio) => Image.memory(
      bytes,
      scale: pixelRatio,
      width: _iconSize,
      height: _iconSize,
      color: color,
    ),
  };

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

final class _Presentation {
  new(this.owner);

  final BuildContext owner;
  Route<Object?>? route;
  bool closed = false;

  void close() {
    closed = true;
    if (identical(FallbackMenu._open, this)) FallbackMenu._open = null;
    final popup = route;
    if (popup == null) return;
    scheduleMicrotask(() {
      if (popup.isActive) popup.navigator!.removeRoute(popup);
    });
  }
}
