import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoIcons, CupertinoScrollbar;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/prism_search_state.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions_style.dart';
import 'package:liquid_prism/src/controls/search_metrics.dart';
import 'package:liquid_prism/src/controls/search_suggestions_session.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Passes hardware keys from the search field to the panel.
@internal
class SearchSuggestionsKeys {
  KeyEventResult Function(KeyEvent event)? _handler;

  KeyEventResult handle(FocusNode node, KeyEvent event) =>
      _handler?.call(event) ?? KeyEventResult.ignored;
}

/// Where a panel goes beside its field.
@internal
class SearchSuggestionsPlacement {
  const new({
    required this.field,
    required this.gap,
    required this.room,
    required this.above,
  });

  final Rect field;
  final double gap;
  final double room;
  final bool above;

  SearchSuggestionsConstraints get constraints => SearchSuggestionsConstraints(
    width: field.width,
    maxHeight: math.max(0, room),
    above: above,
  );

  Offset offsetOf(Size panel) => Offset(
    field.left,
    above ? field.top - gap - panel.height : field.bottom + gap,
  );
}

/// Keeps a leaving panel where it was while its field moves away.
@internal
class SearchSuggestionsPlace {
  bool _held = false;
  SearchSuggestionsPlacement? _last;

  SearchSuggestionsPlacement resolve(
    SearchSuggestionsPlacement Function() place,
  ) => _held ? _last ??= place() : _last = place();
}

/// The search field a panel belongs to.
@internal
class SearchSuggestionsHost {
  const new({
    required this.controller,
    required this.focusNode,
    required this.keys,
    required this.place,
    required this.open,
    required this.onChanged,
    required this.onSubmitted,
    this.groupId = EditableText,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final SearchSuggestionsKeys keys;
  final SearchSuggestionsPlace place;
  final bool open;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// The field's tap region group; taps in the panel are inside it.
  final Object groupId;

  /// Puts [text] in the field as if it had been typed.
  void fill(String text, {required bool submit}) {
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged?.call(text);
    if (!submit) return;
    onSubmitted?.call(text);
    focusNode.unfocus();
  }

  void insertToken(PrismSearchToken<Object> token, {required bool submit}) {
    final controller = this.controller;
    assert(
      controller is PrismSearchController,
      'A suggestion with a token needs a PrismSearchController.',
    );
    if (controller is! PrismSearchController) return;
    controller.insertToken(token);
    fill('', submit: submit);
  }
}

/// The room beside the search field: its width and the most height.
@internal
class SearchSuggestionsConstraints extends BoxConstraints {
  const new({
    required double width,
    required super.maxHeight,
    required this.above,
  }) : super(minWidth: width, maxWidth: width);

  /// Whether the panel is above the field, so its bottom edge is fixed.
  final bool above;

  @override
  bool operator ==(Object other) =>
      other is SearchSuggestionsConstraints &&
      above == other.above &&
      super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, above);
}

@internal
class SearchSuggestionsPanel<T extends Object> extends StatefulWidget {
  const new({super.key, required this.suggestions, required this.host});

  static const double defaultGap = 8;

  final PrismSearchSuggestions<T> suggestions;
  final SearchSuggestionsHost host;

  @override
  State<SearchSuggestionsPanel<T>> createState() =>
      _SearchSuggestionsPanelState<T>();
}

class _SearchSuggestionsPanelState<T extends Object>
    extends State<SearchSuggestionsPanel<T>>
    with SingleTickerProviderStateMixin {
  static const double _rowMinHeight = 52;
  static const double _visibleRows = 5.5;
  static const double _loadMoreExtent = 200;
  static const int _placeholderRows = 4;
  static const _shape = PrismShape.rect(cornerRadius: 24);
  static const _padding = EdgeInsets.symmetric(vertical: 6);
  static const _rowPadding = EdgeInsetsDirectional.fromSTEB(18, 8, 16, 8);

  /// Centres the leading slot under the field's magnifier.
  static const _leadingRowPadding = EdgeInsetsDirectional.fromSTEB(
    SearchMetrics.iconStart + (SearchMetrics.iconSize - _leadingSize) / 2,
    8,
    16,
    8,
  );

  /// Time the field and the keyboard need to arrive before the panel opens.
  static const _arrival = Duration(milliseconds: 300);
  static const _transition = PrismTransitionStyle(
    enterSpring: PrismSpring(response: Duration(milliseconds: 320), bounce: .1),
    exitSpring: PrismSpring(response: Duration(milliseconds: 180), bounce: 0),
    materializeScale: .92,
  );

  /// How far from its place, towards the field, the panel starts.
  static const double _slideDistance = 14;

  /// Field height the panel takes its glass from.
  static const double _materialHeight = 48;
  static const _resize = Duration(milliseconds: 200);

  late final _session = SearchSuggestionsSession<T>(() => widget.suggestions)
    ..addListener(_changed);
  final _scroll = ScrollController();
  late final _arrived = AnimationController(vsync: this, duration: _arrival)
    ..addStatusListener((_) => _changed());
  int? _highlighted;
  Widget? _shown;
  bool _editing = false;

  SearchSuggestionsHost get _host => widget.host;
  PrismSearchSuggestions<T> get _suggestions => widget.suggestions;

  List<T> get _items => _suggestions.items ?? _session.items;

  bool get _active => _host.open && _host.focusNode.hasFocus;

  @override
  void initState() {
    super.initState();
    _attach(_host);
    _suggestions.refresh?.addListener(_session.refresh);
    _editing = _active;
    _host.place._held = !_editing;
    if (_editing) {
      _arrived.forward();
      _query(immediately: true);
    }
  }

  @override
  void didUpdateWidget(SearchSuggestionsPanel<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.suggestions.refresh != _suggestions.refresh) {
      oldWidget.suggestions.refresh?.removeListener(_session.refresh);
      _suggestions.refresh?.addListener(_session.refresh);
    }
    final old = oldWidget.host;
    if (old.controller != _host.controller ||
        old.focusNode != _host.focusNode ||
        old.keys != _host.keys) {
      _detach(old);
      _attach(_host);
    }
    _focusChanged();
  }

  void _attach(SearchSuggestionsHost host) {
    host.controller.addListener(_textChanged);
    host.focusNode.addListener(_focusChanged);
    host.keys._handler = _onKey;
  }

  void _detach(SearchSuggestionsHost host) {
    host.controller.removeListener(_textChanged);
    host.focusNode.removeListener(_focusChanged);
    if (host.keys._handler == _onKey) host.keys._handler = null;
  }

  @override
  void dispose() {
    _detach(_host);
    _suggestions.refresh?.removeListener(_session.refresh);
    _session.dispose();
    _arrived.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _focusChanged() {
    final active = _active;
    if (active == _editing) return;
    _editing = active;
    _host.place._held = !active;
    _highlighted = null;
    if (active) {
      _arrived.forward(from: 0);
    } else {
      _arrived.stop();
    }
    if (active) scheduleMicrotask(() => _query(immediately: true));
    _changed();
  }

  void _textChanged() {
    if (!_editing) return;
    _query(immediately: false);
    _changed();
  }

  void _query({required bool immediately}) {
    if (!mounted || _suggestions.load == null) return;
    final controller = _host.controller;
    _session.search(
      controller.text,
      tokens: controller is PrismSearchController
          ? controller.tokens
          : const [],
      immediately: immediately,
    );
    _highlighted = null;
  }

  PrismSearchSuggestion _describe(BuildContext context, T item) {
    if (_suggestions.itemBuilder case final builder?) {
      return builder(context, item);
    }
    return switch (item) {
      final PrismSearchSuggestion suggestion => suggestion,
      final String title => PrismSearchSuggestion(title: title),
      _ => throw FlutterError(
        'PrismSearchSuggestions<$T> needs an itemBuilder: only strings and '
        'PrismSearchSuggestions describe themselves.',
      ),
    };
  }

  void _select(T item) {
    final suggestion = _describe(context, item);
    if (suggestion.onPressed case final onPressed?) {
      onPressed();
    } else if (suggestion.token case final token?) {
      _host.insertToken(token, submit: _suggestions.submits);
    } else {
      _host.fill(
        suggestion.completion ?? suggestion.title,
        submit: _suggestions.submits,
      );
    }
    _suggestions.onSelected?.call(item);
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyUpEvent ||
        !_active ||
        _items.isEmpty ||
        _suggestions.builder != null) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final last = _items.length - 1;
    final now = _highlighted;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _highlighted = now == null || now >= last ? 0 : now + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => _highlighted = now == null || now <= 0 ? last : now - 1);
      return KeyEventResult.handled;
    }
    if (now == null || now > last) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _select(_items[now]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      setState(() => _highlighted = null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _loadMore() {
    if (_suggestions.load == null) {
      if (!_suggestions.isLoading) _suggestions.onLoadMore?.call();
    } else {
      _session.loadMore();
    }
  }

  bool get _hasMore => _suggestions.load == null
      ? _suggestions.onLoadMore != null
      : _session.hasMore;

  bool _onMetrics(ScrollMetrics metrics) {
    if (_editing && _hasMore && metrics.extentAfter < _loadMoreExtent) {
      scheduleMicrotask(() {
        if (mounted) _loadMore();
      });
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final style =
        (PrismTheme.of(context).searchSuggestions ??
                const PrismSearchSuggestionsStyle())
            .merge(_suggestions.style)
            .resolved(context);
    final content = _editing && _arrived.isCompleted
        ? _content(context, style)
        : null;
    if (content != null) _shown = content;
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final above =
            constraints is SearchSuggestionsConstraints && constraints.above;
        final reduced = prismReducedMotionOf(context);
        return TapRegion(
          groupId: _host.groupId,
          child: PrismVisibility(
            visible: content != null,
            style: _transition,
            onEnd: () {
              if (content == null && mounted) setState(() => _shown = null);
            },
            child: _Entrance(
              from: reduced ? 0 : (above ? _slideDistance : -_slideDistance),
              fades: !_suggestions.glass,
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                label: PrismLocalizations.of(context).searchSuggestionsLabel,
                child: _suggestions.builder != null && !_suggestions.glass
                    ? shown
                    : ChromeMaterial(
                        height: _materialHeight,
                        role: PrismRole.searchField,
                        glass: style.glass,
                        optics: style.optics,
                        blur: style.blur,
                        shape: style.shape ?? _shape,
                        child: PrismShapeClip(
                          shape: style.shape ?? _shape,
                          child: AnimatedSize(
                            duration: reduced ? Duration.zero : _resize,
                            curve: Curves.easeOutCubic,
                            alignment: above
                                ? Alignment.bottomCenter
                                : Alignment.topCenter,
                            child: shown,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget? _content(BuildContext context, PrismSearchSuggestionsStyle style) {
    if (_suggestions.builder case final builder?) {
      return builder(context, PrismSearchState.of(context));
    }
    final loads = _suggestions.load != null;
    final items = _items;
    final error = loads ? _session.error : _suggestions.error;
    if (error != null) {
      final retry = loads ? _session.retry : _suggestions.onRetry;
      return _padded(
        style,
        _suggestions.errorBuilder?.call(context, error, retry) ??
            _Failure(style: style, onRetry: retry),
      );
    }
    if (items.isEmpty) {
      final loading = loads ? _session.isLoading : _suggestions.isLoading;
      if (loading) {
        if (loads && !_session.isSlow) return null;
        return _padded(
          style,
          _suggestions.loadingBuilder?.call(context) ??
              _Placeholders(style: style, count: _placeholderRows),
        );
      }
      final empty = _suggestions.emptyBuilder;
      return empty == null ? null : _padded(style, empty(context));
    }
    return _list(style, items);
  }

  double _maxHeight(PrismSearchSuggestionsStyle style) =>
      style.maxHeight ??
      (style.rowMinHeight ?? _rowMinHeight) * _visibleRows + _padding.top;

  Widget _padded(PrismSearchSuggestionsStyle style, Widget child) =>
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: _maxHeight(style)),
        child: SingleChildScrollView(
          primary: false,
          padding: style.padding ?? _padding,
          child: child,
        ),
      );

  Widget _list(PrismSearchSuggestionsStyle style, List<T> items) {
    final header = _suggestions.header;
    final lead = header == null ? 0 : 1;
    final more = _suggestions.load == null
        ? _suggestions.isLoading
        : _session.isLoadingMore;
    final moreFailed = _session.moreError != null;
    final tail = more || moreFailed ? 1 : 0;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: _maxHeight(style)),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) => _onMetrics(notification.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) => _onMetrics(notification.metrics),
          child: CupertinoScrollbar(
            controller: _scroll,
            child: ListView.builder(
              controller: _scroll,
              padding: style.padding ?? _padding,
              shrinkWrap: true,
              itemCount: lead + items.length + tail,
              itemBuilder: (context, position) {
                final index = position - lead;
                if (index < 0) return header;
                if (index >= items.length) {
                  return moreFailed
                      ? _Failure(style: style, onRetry: _session.retry)
                      : const SizedBox(
                          height: _rowMinHeight,
                          child: Center(child: CupertinoActivityIndicator()),
                        );
                }
                return _row(context, style, items[index], index, items.length);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    PrismSearchSuggestionsStyle style,
    T item,
    int index,
    int count,
  ) {
    final suggestion = _suggestions.rowBuilder == null
        ? _describe(context, item)
        : null;
    final leading = suggestion?.leading;
    return _Row(
      style: style,
      highlighted: index == _highlighted,
      separated: index < count - 1,
      separatorInset: leading == null
          ? 0
          : (style.leadingSize ?? _leadingSize) + (style.spacing ?? _spacing),
      onPressed: () => _select(item),
      trailing: switch (suggestion?.trailing) {
        null => null,
        final action => _Action(
          action: action,
          style: style,
          onFill: () => _host.fill(
            suggestion!.completion ?? suggestion.title,
            submit: false,
          ),
        ),
      },
      child: switch (suggestion) {
        null => _suggestions.rowBuilder!(context, item),
        final suggestion => _SuggestionText(
          suggestion: suggestion,
          style: style,
        ),
      },
    );
  }
}

/// Slides a panel out of its field; glass fades what is on it by itself.
class _Entrance extends StatelessWidget {
  const new({required this.from, required this.fades, required this.child});

  final double from;
  final bool fades;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final presence = PrismPresence.of(context);
    return Transform.translate(
      offset: Offset(0, from * (1 - presence)),
      child: PrismContentPresence(
        presence: fades ? presence : 1,
        blur: 0,
        child: child,
      ),
    );
  }
}

const double _leadingSize = 24;

/// Starts the text of a row with a leading widget under the field's text.
const double _spacing =
    SearchMetrics.iconEnd - (_leadingSize - SearchMetrics.iconSize) / 2;

extension on PrismSearchSuggestionsStyle {
  PrismSearchSuggestionsStyle resolved(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    return PrismSearchSuggestionsStyle(
      titleStyle: prismTextStyle(
        context,
        TextStyle(fontSize: 17, height: 1.3, color: colors.label),
      ),
      subtitleStyle: prismTextStyle(
        context,
        TextStyle(fontSize: 13, height: 1.4, color: colors.secondaryLabel),
      ),
      iconColor: colors.secondaryLabel,
      highlightColor: colors.tertiarySystemFill,
      separatorColor: colors.quaternaryLabel,
    ).merge(this);
  }
}

class _SuggestionText extends StatelessWidget {
  const new({required this.suggestion, required this.style});

  final PrismSearchSuggestion suggestion;
  final PrismSearchSuggestionsStyle style;

  @override
  Widget build(BuildContext context) {
    final size = style.leadingSize ?? _leadingSize;
    return Row(
      children: [
        if (suggestion.leading case final leading?) ...[
          ExcludeSemantics(
            child: IconTheme.merge(
              data: IconThemeData(size: size * .85, color: style.iconColor),
              child: SizedBox(
                width: size,
                child: Center(child: leading),
              ),
            ),
          ),
          SizedBox(width: style.spacing ?? _spacing),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                suggestion.title,
                style: style.titleStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (suggestion.subtitle case final subtitle?)
                Text(
                  subtitle,
                  style: style.subtitleStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatefulWidget {
  const new({
    required this.style,
    required this.highlighted,
    required this.separated,
    required this.separatorInset,
    required this.onPressed,
    required this.trailing,
    required this.child,
  });

  final PrismSearchSuggestionsStyle style;
  final bool highlighted;
  final bool separated;
  final double separatorInset;
  final VoidCallback onPressed;
  final Widget? trailing;
  final Widget child;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  static const _highlightInset = EdgeInsets.symmetric(horizontal: 6);
  static const _highlightRadius = BorderRadius.all(Radius.circular(18));

  bool _pressed = false;
  bool _hovered = false;

  @override
  void didUpdateWidget(_Row oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.highlighted || oldWidget.highlighted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(context, alignmentPolicy: policy);
      }
    });
  }

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final padding =
        (style.rowPadding ??
                (widget.separatorInset > 0
                    ? _SearchSuggestionsPanelState._leadingRowPadding
                    : _SearchSuggestionsPanelState._rowPadding))
            .resolve(Directionality.of(context));
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final trailing = widget.trailing;
    final lit = _pressed || _hovered || widget.highlighted;
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight:
            style.rowMinHeight ?? _SearchSuggestionsPanelState._rowMinHeight,
      ),
      child: Padding(
        padding: trailing == null
            ? padding
            : rtl
            ? padding.copyWith(left: 0)
            : padding.copyWith(right: 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: widget.child,
        ),
      ),
    );
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        children: [
          if (lit)
            Positioned.fill(
              child: Padding(
                padding: _highlightInset,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: style.highlightColor,
                    borderRadius: _highlightRadius,
                  ),
                ),
              ),
            )
          else if (widget.separated)
            PositionedDirectional(
              start:
                  (rtl ? padding.right : padding.left) + widget.separatorInset,
              end: rtl ? padding.left : padding.right,
              bottom: 0,
              height: 1 / MediaQuery.devicePixelRatioOf(context),
              child: ColoredBox(color: style.separatorColor!),
            ),
          Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    button: true,
                    selected: widget.highlighted,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => _press(true),
                      onTapUp: (_) => _press(false),
                      onTapCancel: () => _press(false),
                      onTap: widget.onPressed,
                      child: content,
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const new({required this.action, required this.style, required this.onFill});

  static const double _extent = 44;
  static const double _iconSize = 17;

  final PrismSearchSuggestionAction action;
  final PrismSearchSuggestionsStyle style;
  final VoidCallback onFill;

  @override
  Widget build(BuildContext context) => PrismPressable(
    label:
        action.label ??
        PrismLocalizations.of(context).fillSearchSuggestionButtonLabel,
    onPressed: action.onPressed ?? onFill,
    child: SizedBox.square(
      dimension: _extent,
      child: IconTheme.merge(
        data: IconThemeData(size: _iconSize, color: style.iconColor),
        child: Center(
          child: action.onPressed == null
              ? Transform.flip(
                  flipX: Directionality.of(context) == TextDirection.rtl,
                  child: action.icon,
                )
              : action.icon,
        ),
      ),
    ),
  );
}

class _Failure extends StatelessWidget {
  const new({required this.style, required this.onRetry});

  final PrismSearchSuggestionsStyle style;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = PrismLocalizations.of(context);
    final tint = PrismTheme.tintOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight:
            style.rowMinHeight ?? _SearchSuggestionsPanelState._rowMinHeight,
      ),
      child: Padding(
        padding: style.rowPadding ?? _SearchSuggestionsPanelState._rowPadding,
        child: Row(
          children: [
            Icon(
              CupertinoIcons.exclamationmark_circle,
              size: 20,
              color: style.iconColor,
            ),
            const SizedBox(width: _spacing),
            Expanded(
              child: Text(
                localizations.searchSuggestionsFailedMessage,
                style: style.titleStyle?.copyWith(
                  fontSize: 15,
                  color: style.subtitleStyle?.color,
                ),
              ),
            ),
            if (onRetry != null)
              PrismPressable(
                label: localizations.retryButtonLabel,
                onPressed: onRetry,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      localizations.retryButtonLabel,
                      style: style.titleStyle?.copyWith(
                        fontSize: 15,
                        color: tint,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Placeholders extends StatelessWidget {
  const new({required this.style, required this.count});

  static const _widths = [.52, .7, .44, .62];

  final PrismSearchSuggestionsStyle style;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: PrismLocalizations.of(context).loadingButtonValue,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          SizedBox(
            height:
                style.rowMinHeight ??
                _SearchSuggestionsPanelState._rowMinHeight,
            child: Padding(
              padding:
                  style.rowPadding ?? _SearchSuggestionsPanelState._rowPadding,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: _widths[i % _widths.length],
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: style.highlightColor,
                      borderRadius: const BorderRadius.all(Radius.circular(6)),
                    ),
                    child: const SizedBox(height: 14),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
