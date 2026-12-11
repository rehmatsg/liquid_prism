import 'package:flutter/foundation.dart';

import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_event.dart';
import 'package:liquid_prism/src/menu/menu_icon.dart';

/// Encodes a menu child for the native bridge.
@internal
typedef MenuChildEncoder = Map<String, Object?> Function(
  PrismMenuElement element,
);

/// The native wire fields of [menu], encoding each child with [child].
@internal
Map<String, Object?> menuToWire(PrismMenu menu, MenuChildEncoder child) => {
  'title': menu.title,
  'image': ?menuIconToWire(menu.image),
  if (menu.identifier != null) 'identifier': menu.identifier,
  'elementSize': menu.preferredElementSize.name,
  'options': const <String, Object?>{},
  'items': [for (final e in menu.children) child(e)],
};

/// The native wire fields of [element], encoding nested children with [child].
@internal
Map<String, Object?> menuElementToWire(
  PrismMenuElement element,
  MenuChildEncoder child,
) => switch (element) {
  PrismMenuAction<Object?>() => {
    'type': 'action',
    if (element.id != null) 'id': element.id,
    'title': element.title,
    if (element.subtitle != null) 'subtitle': element.subtitle,
    'icon': ?menuIconToWire(element.icon),
    if (element.state != .off) 'state': element.state.name,
    if (element.destructive) 'destructive': true,
    if (!element.enabled) 'disabled': true,
    if (element.hidden) 'hidden': true,
    if (element.keepsMenuPresented) 'keepsMenuPresented': true,
    if (element.discoverabilityTitle != null)
      'discoverabilityTitle': element.discoverabilityTitle,
  },
  PrismMenuDivider() => {'type': 'divider'},
  PrismMenuSection() => {
    'type': 'section',
    'menu': {
      'title': element.title,
      'image': ?menuIconToWire(element.icon),
      'elementSize': element.preferredElementSize.name,
      'options': {
        if (element.singleSelection) 'singleSelection': true,
        if (element.palette) 'palette': true,
      },
      'items': [for (final e in element.children) child(e)],
    },
  },
  PrismSubmenu() => {
    'type': 'submenu',
    'menu': {
      'title': element.title,
      if (element.subtitle != null) 'subtitle': element.subtitle,
      'image': ?menuIconToWire(element.icon),
      'elementSize': element.preferredElementSize.name,
      'options': {
        if (element.destructive) 'destructive': true,
        if (element.singleSelection) 'singleSelection': true,
      },
      'items': [for (final e in element.children) child(e)],
    },
  },
  PrismMenuDeferred() => {
    'type': 'deferred',
    if (element.id != null) 'id': element.id,
    if (element.subtitle != null) 'subtitle': element.subtitle,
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
  PrismMenuImage(:final bytes, :final templated) => {
    'kind': 'image',
    'bytes': bytes,
    'templated': templated,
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
