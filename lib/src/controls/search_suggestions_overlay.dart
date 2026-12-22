import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_search_state.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions.dart';
import 'package:liquid_prism/src/controls/search_bar_scope.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Hosts a standalone field's suggestions in the page's overlay.
@internal
class SearchSuggestionsOverlay extends StatefulWidget {
  const new({
    super.key,
    required this.suggestions,
    required this.host,
    required this.onClose,
    required this.child,
  });

  final PrismSearchSuggestions<Object>? suggestions;
  final SearchSuggestionsHost host;
  final VoidCallback onClose;
  final Widget child;

  @override
  State<SearchSuggestionsOverlay> createState() =>
      _SearchSuggestionsOverlayState();
}

class _SearchSuggestionsOverlayState extends State<SearchSuggestionsOverlay>
    with WidgetsBindingObserver {
  final _portal = OverlayPortalController();
  final GlobalKey _child = GlobalKey();
  final _fieldRect = ValueNotifier<Rect?>(null);
  Rect? _laidOut;

  FocusNode get _focus => widget.host.focusNode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(_focusChanged);
    _focusChanged();
  }

  @override
  void didUpdateWidget(SearchSuggestionsOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.host.focusNode != _focus) {
      oldWidget.host.focusNode.removeListener(_focusChanged);
      _focus.addListener(_focusChanged);
    }
    if (oldWidget.host.focusNode != _focus ||
        (widget.suggestions == null) != (oldWidget.suggestions == null)) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusChanged();
      });
    }
  }

  @override
  void didChangeMetrics() {
    if (_portal.isShowing) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.removeListener(_focusChanged);
    _fieldRect.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (widget.suggestions == null || !_focus.hasFocus) return;
    if (!_portal.isShowing) _portal.show();
  }

  void _report(Rect rect) {
    if (rect == _laidOut) return;
    _laidOut = rect;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fieldRect.value = _laidOut;
    });
  }

  Widget _panel(BuildContext context, OverlayChildLayoutInfo info) {
    final suggestions = widget.suggestions!;
    final view = MediaQueryData.fromView(View.of(context));
    final field = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    _report(field);
    final host = widget.host;
    final placed = CustomSingleChildLayout(
      delegate: _Placement(
        place: host.place,
        field: field,
        gap:
            suggestions.style?.gap ??
            PrismTheme.of(context).searchSuggestions?.gap ??
            SearchSuggestionsPanel.defaultGap,
        insets: view.viewPadding.copyWith(
          bottom: math.max(view.viewPadding.bottom, view.viewInsets.bottom),
        ),
        keyboard: view.viewInsets.bottom,
        fold: prismLevelFold(
          PrismSystemChrome.of(context)?.divisions ?? const [],
        ),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([host.controller, host.focusNode]),
        child: suggestions.panel(host),
        builder: (context, child) => PrismSearchScope(
          state: PrismSearchState(
            isOpen: host.open,
            isFocused: host.open && host.focusNode.hasFocus,
            query: host.controller.text,
            fieldRect: _fieldRect,
            onClose: widget.onClose,
            onFill: host.fill,
          ),
          child: child!,
        ),
      ),
    );
    final scaler = SearchBarGlass.maybeOf(context)?.textScaler;
    return scaler == null
        ? placed
        : MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: placed,
          );
  }

  /// The portal is a semantics node of its own, so only a field with
  /// suggestions has one; the key keeps the editor when they come and go.
  @override
  Widget build(BuildContext context) {
    final field = Focus(
      key: _child,
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onKeyEvent: widget.host.keys.handle,
      child: widget.child,
    );
    if (widget.suggestions == null) return field;
    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portal,
      overlayChildBuilder: _panel,
      child: field,
    );
  }
}

class _Placement extends SingleChildLayoutDelegate {
  const new({
    required this.place,
    required this.field,
    required this.gap,
    required this.insets,
    required this.keyboard,
    required this.fold,
  });

  /// Room below the field under which a roomier side above is used.
  static const double _minimumBelow = 120;

  /// Share of the window a rising keyboard is expected to take, so the side is
  /// chosen before it arrives.
  static const double _keyboardShare = .4;

  final SearchSuggestionsPlace place;
  final Rect field;
  final double gap;
  final EdgeInsets insets;
  final double keyboard;
  final Rect? fold;

  SearchSuggestionsPlacement _resolve(Size size) =>
      place.resolve(_beside(size));

  SearchSuggestionsPlacement _beside(Size size) {
    var ceiling = math.max(insets.top, gap);
    var floor = size.height - math.max(insets.bottom, gap);
    if (fold case final fold?) {
      if (fold.bottom <= field.top) ceiling = math.max(ceiling, fold.bottom);
      if (fold.top >= field.bottom) floor = math.min(floor, fold.top);
    }
    final above = field.top - gap - ceiling;
    final below = floor - field.bottom - gap;
    final expected = keyboard > 0
        ? math.max(0, size.height * _keyboardShare - insets.bottom)
        : 0;
    final onTop = below - expected < _minimumBelow && above > below - expected;
    return SearchSuggestionsPlacement(
      field: field,
      openWidth: field.width,
      gap: gap,
      room: onTop ? above : below,
      above: onTop,
    );
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      _resolve(constraints.biggest).constraints;

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      _resolve(size).offsetOf(childSize);

  @override
  bool shouldRelayout(_Placement old) =>
      place != old.place ||
      field != old.field ||
      gap != old.gap ||
      insets != old.insets ||
      keyboard != old.keyboard ||
      fold != old.fold;
}
