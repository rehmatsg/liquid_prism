import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_search_field.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart'
    show editorFontSize, editorLinePadding;
import 'package:liquid_prism/src/controls/search_bar_scope.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';

/// A page's search field: a plain fill at rest, Liquid Glass over content.
///
/// As a scaffold's `accessory` it scrolls with the page and sticks at the top,
/// where it turns to glass over the content. The large title shares the bar's
/// row with its buttons and scrolls off with them; a page with a back button
/// keeps the row over the field.
///
/// Tapping it starts a search: the field turns to glass, moves up into the
/// bar's place beside its cancel button, and the title and the bar's buttons
/// fade away until the search is cancelled. Submitting keeps the search open
/// while the field has text.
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
/// A field in the bar itself, as a scaffold's `title`, is a plain
/// [PrismSearchField]: it is glass throughout, like the buttons beside it.
///
/// {@category Controls}
class PrismSearchBar extends StatefulWidget implements PreferredSizeWidget {
  /// Creates a bar around [field].
  new({super.key, required this.field})
    : assert(
        field.scopes == null,
        'A search bar has a fixed height, without room for scopes.',
      );

  /// Height of a field whose own style sets none.
  static const double defaultHeight = 44;

  /// The field; its style's height is the bar's.
  final PrismSearchField field;

  double get _fieldHeight => field.style?.height ?? defaultHeight;

  @override
  Size get preferredSize => Size.fromHeight(_fieldHeight);

  @override
  State<PrismSearchBar> createState() => _PrismSearchBarState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<PrismSearchField>('field', field));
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
  bool _engaged = false;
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
    if (_engaged) _report(searching: false);
    _glass.dispose();
    super.dispose();
  }

  void _update() {
    final raised = _engaged || (_pin?.stuck ?? false);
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

  /// The scaffold moves its bar for a search, which it cannot do while it
  /// builds or unmounts this one.
  void _report({required bool searching}) {
    final pin = _pin;
    if (pin == null) return;
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      pin.onSearching(this, searching: searching);
      return;
    }
    scheduler.addPostFrameCallback(
      (_) => pin.onSearching(this, searching: searching && _engaged),
    );
  }

  void _engagedChanged(bool engaged) {
    if (engaged == _engaged) return;
    _engaged = engaged;
    _report(searching: engaged);
    _update();
  }

  @override
  void didUpdateWidget(PrismSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!Widget.canUpdate(oldWidget.field, widget.field)) {
      _engagedChanged(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _pin?.gutter ?? _margin),
      child: SearchBarGlass(
        progress: _glass,
        height: widget._fieldHeight,
        onEngaged: _engagedChanged,
        textScaler: MediaQuery.textScalerOf(context),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: math.max(
            1,
            (widget._fieldHeight - editorLinePadding) /
                (widget.field.style?.textStyle?.fontSize ?? editorFontSize),
          ),
          child: widget.field,
        ),
      ),
    );
  }
}
