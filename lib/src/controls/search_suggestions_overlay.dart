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
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Hosts a standalone field's suggestions in the page's overlay.
@internal
class SearchSuggestionsOverlay extends StatefulWidget {
  const new({
    super.key,
    required this.suggestions,
    required this.host,
    required this.onClose,
    required this.openWidth,
    required this.child,
  });

  final PrismSearchSuggestions<Object>? suggestions;
  final SearchSuggestionsHost host;
  final VoidCallback onClose;

  /// Width of the field once it is open, which it may still be growing to.
  final double Function() openWidth;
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
        oldWidget.host.open != widget.host.open ||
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
    if (widget.suggestions == null || !widget.host.open || !_focus.hasFocus) {
      return;
    }
    if (!_portal.isShowing) _portal.show();
  }

  /// Takes the panel out of the overlay once it has gone from the screen.
  void _gone() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _focus.hasFocus || !_portal.isShowing) return;
    _portal.hide();
    _laidOut = null;
    _fieldRect.value = null;
  });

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
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    double local(double y) => overlay.globalToLocal(Offset(0, y)).dy;
    final keyboard = view.viewInsets.bottom;
    final field = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    _report(field);
    final host = widget.host;
    final fold = prismLevelFold(
      PrismSystemChrome.of(context)?.divisions ?? const [],
    );
    final placed = CustomSingleChildLayout(
      delegate: _Placement(
        place: host.place,
        field: field,
        openWidth: math.max(field.width, widget.openWidth()),
        gap:
            suggestions.style?.gap ??
            PrismTheme.of(context).searchSuggestions?.gap ??
            SearchSuggestionsPanel.defaultGap,
        ceiling: local(view.viewPadding.top),
        floor: local(
          view.size.height - math.max(view.viewPadding.bottom, keyboard),
        ),
        expectedFloor: keyboard > 0
            ? local(view.size.height * (1 - _Placement.keyboardShare(view)))
            : double.infinity,
        fold: fold == null
            ? null
            : (top: local(fold.top), bottom: local(fold.bottom)),
      ),
      child: ListenableBuilder(
        listenable: Listenable.merge([host.controller, host.focusNode]),
        child: suggestions.panel(host, onGone: _gone),
        builder: (context, child) => PrismSearchScope(
          state: PrismSearchState(
            isOpen: host.open,
            isFocused: host.open && host.focusNode.hasFocus,
            query: host.controller.text,
            fieldRect: _fieldRect,
            onClose: widget.onClose,
            onFill: (text, {required submit}) =>
                widget.host.fill(text, submit: submit),
          ),
          child: child!,
        ),
      ),
    );
    final scaler = SearchBarGlass.maybeOf(context)?.textScaler;
    return PrismGroupScope(
      data: null,
      child: PrismUnionScope(
        id: null,
        child: scaler == null
            ? placed
            : MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: scaler),
                child: placed,
              ),
      ),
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
      child: TapRegion(groupId: widget.host.groupId, child: field),
    );
  }
}

class _Placement extends SingleChildLayoutDelegate {
  const new({
    required this.place,
    required this.field,
    required this.openWidth,
    required this.gap,
    required this.ceiling,
    required this.floor,
    required this.expectedFloor,
    required this.fold,
  });

  /// Room below the field under which a roomier side above is used.
  static const double _minimumBelow = 120;
  static const double _shortWindow = 500;

  /// Share of the window a keyboard takes at most, so that the side is chosen
  /// before it has risen.
  static double keyboardShare(MediaQueryData view) =>
      view.size.height < _shortWindow ? .6 : .4;

  final SearchSuggestionsPlace place;
  final Rect field;
  final double openWidth;
  final double gap;
  final double ceiling;
  final double floor;

  /// Where a rising keyboard is expected to stop.
  final double expectedFloor;
  final ({double top, double bottom})? fold;

  SearchSuggestionsPlacement _resolve(Size size) =>
      place.resolve(_beside(size));

  SearchSuggestionsPlacement _beside(Size size) {
    var top = math.max(ceiling, gap);
    var bottom = math.min(floor, size.height - gap);
    if (fold case final fold?) {
      if (fold.bottom <= field.top) top = math.max(top, fold.bottom);
      if (fold.top >= field.bottom) bottom = math.min(bottom, fold.top);
    }
    final above = field.top - gap - top;
    final below = bottom - field.bottom - gap;
    final expected = math.min(bottom, expectedFloor) - field.bottom - gap;
    final onTop = expected < _minimumBelow && above > expected;
    return SearchSuggestionsPlacement(
      field: field,
      openWidth: openWidth,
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
      openWidth != old.openWidth ||
      gap != old.gap ||
      ceiling != old.ceiling ||
      floor != old.floor ||
      expectedFloor != old.expectedFloor ||
      fold != old.fold;
}
