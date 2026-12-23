import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/diagnostics.dart';

/// A removable search token drawn as a chip before the search text.
///
/// {@category Controls}
@immutable
class PrismSearchToken<T extends Object> with Diagnosticable {
  /// Creates a token for [value] titled [label].
  const new({required this.value, required this.label, this.icon});

  /// App value the token stands for.
  final T value;

  /// Visible and spoken title.
  final String label;

  /// Optional glyph before the label.
  final IconData? icon;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<T>('value', value))
      ..add(StringProperty('label', label))
      ..addOptional('icon', icon);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchToken<T> &&
          other.value == value &&
          other.label == label &&
          other.icon == icon;

  @override
  int get hashCode => Object.hash(value, label, icon);
}

/// A search text controller that also holds the field's tokens.
///
/// {@category Controls}
class PrismSearchController<T extends Object> extends TextEditingController {
  /// Creates a controller with initial [text] and [tokens].
  new({super.text, Iterable<PrismSearchToken<T>> tokens = const []})
    : _tokens = List.of(tokens);

  List<PrismSearchToken<T>> _tokens;

  /// Tokens in display order.
  List<PrismSearchToken<T>> get tokens => List.unmodifiable(_tokens);

  set tokens(List<PrismSearchToken<T>> value) {
    if (listEquals(value, _tokens)) return;
    _tokens = List.of(value);
    notifyListeners();
  }

  /// Inserts [token] at [index], or after the last token.
  void insertToken(PrismSearchToken<T> token, [int? index]) {
    _tokens.insert(index ?? _tokens.length, token);
    notifyListeners();
  }

  /// Clears the text and every token.
  @override
  void clear() {
    final before = value;
    final hadTokens = _tokens.isNotEmpty;
    _tokens = [];
    super.clear();
    if (hadTokens && value == before) notifyListeners();
  }

  /// Removes and returns the token at [index].
  PrismSearchToken<T> removeTokenAt(int index) {
    final token = _tokens.removeAt(index);
    notifyListeners();
    return token;
  }
}
