import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/diagnostics.dart';

/// What a search field near [BuildContext] is doing, and ways to drive it.
///
/// A scaffold with a `tabBarSearch` provides it to its whole subtree, so a page
/// can show its own content while search is open:
///
/// ```dart
/// final search = PrismSearchState.maybeOf(context);
/// return search != null && search.isOpen && search.query.isEmpty
///     ? const BrowseCategories()
///     : const Results();
/// ```
///
/// {@category Controls}
@immutable
class PrismSearchState with Diagnosticable {
  /// Creates a snapshot; the scaffold or field that owns search builds it.
  @internal
  const new({
    required this.isOpen,
    required this.isFocused,
    required this.query,
    required this.fieldRect,
    required this._onClose,
    required this._onFill,
  });

  /// The state of the enclosing search, or null outside one.
  static PrismSearchState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismSearchScope>()?.state;

  /// The state of the enclosing search.
  static PrismSearchState of(BuildContext context) {
    final state = maybeOf(context);
    assert(state != null, 'No search field encloses this context.');
    return state!;
  }

  /// Whether the search field is showing, focused or not.
  final bool isOpen;

  /// Whether the field is being edited, which is when suggestions show.
  final bool isFocused;

  /// Current text of the field.
  final String query;

  /// Bounds of the field, or null while search is closed.
  ///
  /// Under a scaffold with a `tabBarSearch` they are in the scaffold's
  /// coordinates and leave out the close button. In a `PrismSearchField`'s own
  /// suggestions they are in the overlay's and take in the cancel button. They
  /// follow the field one frame behind while it moves.
  final ValueListenable<Rect?> fieldRect;

  final VoidCallback _onClose;
  final void Function(String text, {required bool submit}) _onFill;

  /// Closes search as the field's close button does.
  void close() => _onClose();

  /// Replaces the field's text and reports it as if the user had typed it.
  ///
  /// With [submit] it also submits the text and dismisses the keyboard.
  void fill(String text, {bool submit = false}) =>
      _onFill(text, submit: submit);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('isOpen', value: isOpen, ifTrue: 'open'))
      ..add(FlagProperty('isFocused', value: isFocused, ifTrue: 'focused'))
      ..add(StringProperty('query', query))
      ..add(DiagnosticsProperty<ValueListenable<Rect?>>('fieldRect', fieldRect))
      ..addCallback('onClose', _onClose)
      ..addCallback('onFill', _onFill);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchState &&
          other.isOpen == isOpen &&
          other.isFocused == isFocused &&
          other.query == query &&
          other.fieldRect == fieldRect;

  @override
  int get hashCode => Object.hash(isOpen, isFocused, query, fieldRect);
}

@internal
class PrismSearchScope extends InheritedWidget {
  const new({super.key, required this.state, required super.child});

  final PrismSearchState? state;

  @override
  bool updateShouldNotify(PrismSearchScope oldWidget) =>
      state != oldWidget.state;
}
