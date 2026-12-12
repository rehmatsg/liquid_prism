import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_event.dart';
import 'package:liquid_prism/src/menu/menu_icon.dart';

/// Reports [error] from a native bridge call unless it is a platform failure.
///
/// Callers fall back either way; platform failures are expected off iOS or
/// when the plugin is missing, anything else is a bug worth surfacing.
@internal
void reportBridgeError(Object error, StackTrace stack, String context) {
  if (error is PlatformException || error is MissingPluginException) return;
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'liquid_prism',
      context: ErrorDescription(context),
    ),
  );
}

/// Encodes a menu child for the native bridge.
@internal
typedef MenuChildEncoder = Map<String, Object?> Function(
  PrismMenuElement element,
);

/// The native wire fields of [menu], encoding each child with [child].
@internal
Map<String, Object?> menuToWire(PrismMenu menu, MenuChildEncoder child) =>
    _menuBody(
      title: menu.title,
      image: menu.image,
      identifier: menu.identifier,
      size: menu.preferredElementSize,
      options: const {},
      children: menu.children,
      child: child,
    );

Map<String, Object?> _menuBody({
  required String title,
  required PrismMenuIcon? image,
  required PrismMenuElementSize size,
  required Map<String, Object?> options,
  required List<PrismMenuElement> children,
  required MenuChildEncoder child,
  String? subtitle,
  String? identifier,
}) => {
  'title': title,
  'subtitle': ?subtitle,
  'image': ?menuIconToWire(image),
  'identifier': ?identifier,
  'elementSize': size.name,
  'options': options,
  'items': [for (final e in children) child(e)],
};

/// The native wire fields of [element], encoding nested children with [child].
@internal
Map<String, Object?> menuElementToWire(
  PrismMenuElement element,
  MenuChildEncoder child,
) => switch (element) {
  PrismMenuAction<Object?>() => {
    'type': 'action',
    'id': ?element.id,
    'title': element.title,
    'subtitle': ?element.subtitle,
    'icon': ?menuIconToWire(element.icon),
    if (element.state != .off) 'state': element.state.name,
    if (element.destructive) 'destructive': true,
    if (!element.enabled) 'disabled': true,
    if (element.hidden) 'hidden': true,
    if (element.keepsMenuPresented) 'keepsMenuPresented': true,
    'discoverabilityTitle': ?element.discoverabilityTitle,
  },
  PrismMenuDivider() => {'type': 'divider'},
  PrismMenuSection() => {
    'type': 'section',
    'menu': _menuBody(
      title: element.title,
      image: element.icon,
      size: element.preferredElementSize,
      options: {
        if (element.singleSelection) 'singleSelection': true,
        if (element.palette) 'palette': true,
      },
      children: element.children,
      child: child,
    ),
  },
  PrismSubmenu() => {
    'type': 'submenu',
    'menu': _menuBody(
      title: element.title,
      subtitle: element.subtitle,
      image: element.icon,
      size: element.preferredElementSize,
      options: {
        if (element.destructive) 'destructive': true,
        if (element.singleSelection) 'singleSelection': true,
      },
      children: element.children,
      child: child,
    ),
  },
  PrismMenuDeferred() => {
    'type': 'deferred',
    'id': ?element.id,
    'subtitle': ?element.subtitle,
  },
};

/// The native wire fields of [icon], or null when UIKit draws no image for it.
@internal
Map<String, Object?>? menuIconToWire(PrismMenuIcon? icon) => switch (icon) {
  null || PrismMenuIconData() => null,
  PrismMenuSfSymbol(
    :final name,
    :final weight,
    :final scale,
    :final renderingMode,
    :final palette,
  ) =>
    {
      'kind': 'sfSymbol',
      'name': name,
      if (weight != null) 'weight': weight.name,
      if (scale != null) 'scale': scale.name,
      if (renderingMode != .automatic) 'renderingMode': renderingMode.name,
      if (palette.isNotEmpty)
        'palette': [for (final c in palette) c.toARGB32()],
    },
  PrismMenuImage(:final bytes, :final templated, :final pixelRatio) => {
    'kind': 'image',
    'bytes': bytes,
    'templated': templated,
    'pixelRatio': pixelRatio,
  },
};

/// The native wire fields of [anchor].
@internal
Map<String, Object?> menuAnchorToWire(PrismMenuAnchor anchor) =>
    switch (anchor) {
      PrismMenuPointAnchor(:final position) => {
        'type': 'point',
        'x': position.dx,
        'y': position.dy,
      },
      PrismMenuRectAnchor(:final rect) => {
        'type': 'rect',
        'x': rect.left,
        'y': rect.top,
        'width': rect.width,
        'height': rect.height,
      },
    };

/// Decodes a native menu event, ignoring unknown event types.
@internal
PrismMenuEvent? menuEventFromWire(Map<Object?, Object?> map) {
  final menuId = map['menuId'] as String?;
  if (menuId == null) return null;
  return switch (map['event']) {
    'presented' => PrismMenuPresented(menuId: menuId),
    'dismissed' => PrismMenuDismissed(menuId: menuId),
    'action' => PrismMenuActionEvent(
      menuId: menuId,
      actionId: map['actionId'] as String? ?? '',
    ),
    _ => null,
  };
}
