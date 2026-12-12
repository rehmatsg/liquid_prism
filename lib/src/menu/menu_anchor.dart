import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show BuildContext;

/// The global bounds of [context]'s laid-out box, or null before layout.
@internal
Rect? globalBoundsOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return Rect.fromPoints(
    box.localToGlobal(Offset.zero),
    box.localToGlobal(box.size.bottomRight(Offset.zero)),
  );
}

/// A menu attachment point or rectangle in global coordinates.
///
/// {@category Menus}
@immutable
sealed class PrismMenuAnchor with Diagnosticable {
  /// Creates a PrismMenuAnchor.
  const new();

  /// Creates an anchor at a global point.
  const factory point(Offset position) = PrismMenuPointAnchor;

  /// Creates an anchor at global bounds.
  const factory rect(Rect rect) = PrismMenuRectAnchor;
}

/// Anchors a menu at a global point.
///
/// {@category Menus}
@immutable
final class PrismMenuPointAnchor extends PrismMenuAnchor {
  /// Creates a PrismMenuPointAnchor.
  const new(this.position);

  /// The attachment point in global coordinates.
  final Offset position;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Offset>('position', position));
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuPointAnchor &&
          runtimeType == other.runtimeType &&
          position == other.position);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, position);
}

/// Anchors a menu to global bounds.
///
/// {@category Menus}
@immutable
final class PrismMenuRectAnchor extends PrismMenuAnchor {
  /// Creates a PrismMenuRectAnchor.
  const new(this.rect);

  /// The attachment bounds in global coordinates.
  final Rect rect;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Rect>('rect', rect));
  }

  /// Whether another value has the same type and fields.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrismMenuRectAnchor &&
          runtimeType == other.runtimeType &&
          rect == other.rect);

  /// The hash of this value and its fields.
  @override
  int get hashCode => Object.hash(runtimeType, rect);
}
