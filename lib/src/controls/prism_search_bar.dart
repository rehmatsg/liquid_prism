import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_search_field.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart'
    show editorFontSize, editorLinePadding;
import 'package:liquid_prism/src/controls/search_bar_scope.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';

/// A page's search field: a plain fill at rest, Liquid Glass over content.
///
/// As a scaffold's `accessory` it scrolls with the large title and sticks under
/// the bar, or under the status bar on a page without an inline title and bar
/// buttons. It turns to glass when it sticks, when content scrolls under it and
/// while it is edited, which also brings in the field's cancel button.
///
/// ```dart
/// PrismScaffold(
///   largeTitle: const Text('Search'),
///   accessory: PrismSearchBar(
///     field: PrismSearchField(
///       placeholder: 'Artists, songs and more',
///       onChanged: search,
///     ),
///   ),
///   slivers: results,
/// )
/// ```
///
/// It can also be a scaffold's `title`, with a [padding] of zero.
///
/// {@category Controls}
class PrismSearchBar extends StatefulWidget implements PreferredSizeWidget {
  /// Creates a bar around [field].
  new({super.key, required this.field, this.padding})
    : assert(
        field.scopes == null,
        'A search bar has a fixed height, without room for scopes.',
      );

  /// Height of a field whose own style sets none.
  static const double defaultHeight = 44;

  /// The field; its style's height is the bar's.
  final PrismSearchField field;

  /// Space around the field; null lines it up with the page's titles.
  final EdgeInsetsGeometry? padding;

  double get _fieldHeight => field.style?.height ?? defaultHeight;

  @override
  Size get preferredSize => Size.fromHeight(
    _fieldHeight + (padding?.resolve(TextDirection.ltr).vertical ?? 0),
  );

  @override
  State<PrismSearchBar> createState() => _PrismSearchBarState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismSearchField>('field', field))
      ..add(
        DiagnosticsProperty<EdgeInsetsGeometry>(
          'padding',
          padding,
          defaultValue: null,
        ),
      );
  }
}

class _PrismSearchBarState extends State<PrismSearchBar>
    with SingleTickerProviderStateMixin {
  static const _spring = PrismSpring(
    response: Duration(milliseconds: 260),
    bounce: 0,
  );

  static const double _margin = 16;

  late final _glass = RetargetablePrismSpring(vsync: this);
  SearchBarPin? _pin;
  bool _focused = false;
  bool? _raised;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pin = SearchBarPin.maybeOf(context);
    if (pin?.offset != _pin?.offset) {
      _pin?.offset.removeListener(_update);
      pin?.offset.addListener(_update);
    }
    _pin = pin;
    _update();
  }

  @override
  void dispose() {
    _pin?.offset.removeListener(_update);
    _glass.dispose();
    super.dispose();
  }

  void _update() {
    final raised = _focused || (_pin?.stuck ?? false);
    if (raised == _raised) return;
    final first = _raised == null;
    _raised = raised;
    springPrism(
      _glass,
      raised ? 1 : 0,
      _spring.description,
      immediate: first || prismReducedMotionOf(context),
    );
  }

  void _focusChanged(bool focused) {
    _focused = focused;
    _update();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          widget.padding ??
          EdgeInsets.symmetric(horizontal: _pin?.gutter ?? _margin),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: _focusChanged,
        child: SearchBarGlass(
          progress: _glass,
          height: widget._fieldHeight,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: math.max(
              1,
              (widget._fieldHeight - editorLinePadding) / editorFontSize,
            ),
            child: widget.field,
          ),
        ),
      ),
    );
  }
}
