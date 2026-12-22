import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions.dart';

/// Search field a scaffold shows when its search tab is selected.
///
/// The scaffold dismisses the field's keyboard when the user taps outside the
/// field or starts dragging a scroll view in the page; the search tab stays
/// selected.
///
/// {@category Navigation & Chrome}
@immutable
final class PrismTabBarSearch with Diagnosticable {
  /// Creates the field configuration; null resources are owned by the field.
  const new({
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.suggestions,
    this.style,
  });

  /// Borrowed editor controller; a `PrismSearchController` adds tokens.
  final TextEditingController? controller;

  /// Borrowed focus node, focused when search opens.
  final FocusNode? focusNode;

  /// Placeholder while empty; null uses `PrismLocalizations`.
  final String? placeholder;

  /// Called when the user edits text.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits text.
  final ValueChanged<String>? onSubmitted;

  /// Suggestions shown beside the field while it is edited.
  ///
  /// The page can tell whether search is open or edited from
  /// `PrismSearchState.of`.
  final PrismSearchSuggestions<Object>? suggestions;

  /// Visual overrides merged over the search theme.
  final PrismSearchStyle? style;

  /// Returns a copy with the given fields replaced.
  PrismTabBarSearch copyWith({
    TextEditingController? controller,
    FocusNode? focusNode,
    String? placeholder,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    PrismSearchSuggestions<Object>? suggestions,
    PrismSearchStyle? style,
  }) => PrismTabBarSearch(
    controller: controller ?? this.controller,
    focusNode: focusNode ?? this.focusNode,
    placeholder: placeholder ?? this.placeholder,
    onChanged: onChanged ?? this.onChanged,
    onSubmitted: onSubmitted ?? this.onSubmitted,
    suggestions: suggestions ?? this.suggestions,
    style: style ?? this.style,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<TextEditingController>(
          'controller',
          controller,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('placeholder', placeholder, defaultValue: null))
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has(
          'onSubmitted',
          onSubmitted,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchSuggestions<Object>>(
          'suggestions',
          suggestions,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTabBarSearch &&
          other.controller == controller &&
          other.focusNode == focusNode &&
          other.placeholder == placeholder &&
          other.onChanged == onChanged &&
          other.onSubmitted == onSubmitted &&
          other.suggestions == suggestions &&
          other.style == style;

  @override
  int get hashCode => Object.hash(
    controller,
    focusNode,
    placeholder,
    onChanged,
    onSubmitted,
    suggestions,
    style,
  );
}
