import 'package:flutter/foundation.dart';

/// A native menu lifecycle or selection event.
///
/// {@category Menus}
@immutable
sealed class PrismMenuEvent with Diagnosticable {
  /// Creates a PrismMenuEvent.
  const new({required this.menuId});

  /// The identifier of the menu associated with this event.
  final String menuId;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('menuId', menuId));
  }
}

/// Reports that the system began presenting a menu.
///
/// {@category Menus}
@immutable
final class PrismMenuPresented extends PrismMenuEvent {
  /// Creates a PrismMenuPresented.
  const new({required super.menuId});

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuPresented &&
          runtimeType == other.runtimeType &&
          menuId == other.menuId);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, menuId);
}

/// Reports that a menu finished dismissing.
///
/// {@category Menus}
@immutable
final class PrismMenuDismissed extends PrismMenuEvent {
  /// Creates a PrismMenuDismissed.
  const new({required super.menuId});

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuDismissed &&
          runtimeType == other.runtimeType &&
          menuId == other.menuId);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, menuId);
}

/// Reports a row selection, including repeated selections.
///
/// {@category Menus}
@immutable
final class PrismMenuActionEvent extends PrismMenuEvent {
  /// Creates a PrismMenuActionEvent.
  const new({required super.menuId, required this.actionId});

  /// The selected action wire identifier.
  final String actionId;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('actionId', actionId));
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuActionEvent &&
          runtimeType == other.runtimeType &&
          menuId == other.menuId &&
          actionId == other.actionId);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, menuId, actionId);
}
