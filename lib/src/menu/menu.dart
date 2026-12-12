import 'package:flutter/foundation.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_icon.dart';

/// A native popup menu with ordered child elements.
///
/// {@category Menus}
@immutable
final class PrismMenu with Diagnosticable {
  /// Creates a PrismMenu.
  const new({
    this.title = '',
    this.image,
    this.identifier,
    this.children = const [],
    this.preferredElementSize = .automatic,
  });

  /// The row or menu header text.
  final String title;

  /// The menu header image.
  final PrismMenuIcon? image;

  /// The optional native menu identifier.
  final String? identifier;

  /// The ordered child elements.
  final List<PrismMenuElement> children;

  /// The preferred native row density.
  final PrismMenuElementSize preferredElementSize;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(
        DiagnosticsProperty<PrismMenuIcon>('image', image, defaultValue: null),
      )
      ..add(StringProperty('identifier', identifier, defaultValue: null))
      ..add(IterableProperty<PrismMenuElement>('children', children))
      ..add(
        EnumProperty<PrismMenuElementSize>(
          'preferredElementSize',
          preferredElementSize,
        ),
      );
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenu &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          image == other.image &&
          identifier == other.identifier &&
          listEquals(children, other.children) &&
          preferredElementSize == other.preferredElementSize);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(
    runtimeType,
    title,
    image,
    identifier,
    Object.hashAll(children),
    preferredElementSize,
  );
}
