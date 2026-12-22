import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions.dart';
import 'package:liquid_prism/src/controls/prism_segmented_control.dart';
import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart';
import 'package:liquid_prism/src/controls/search_bar_scope.dart';
import 'package:liquid_prism/src/controls/search_metrics.dart';
import 'package:liquid_prism/src/controls/search_suggestions_overlay.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';
import 'package:liquid_prism/src/controls/search_token_chip.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Wraps the search capsule without remounting the editor.
///
/// {@category Controls}
typedef PrismSearchFieldBuilder = Widget Function(
  BuildContext context,
  Widget field,
);

/// Builds trailing content from the available clear action.
///
/// {@category Controls}
typedef PrismSearchSuffixBuilder = Widget? Function(
  BuildContext context,
  Widget? clearButton,
);

/// Scope choices shown in a segmented bar under an active search field.
///
/// {@category Controls}
@immutable
class PrismSearchScopes<T extends Object> with Diagnosticable {
  /// Creates parent-controlled scope choices.
  const new({
    required this.children,
    required this.selectedValue,
    required this.onValueChanged,
    this.label,
  });

  /// Scope labels in display order.
  final Map<T, Widget> children;

  /// Parent-owned selected scope.
  final T selectedValue;

  /// Proposes a scope; null disables the bar.
  final ValueChanged<T>? onValueChanged;

  /// Accessible name for the scope bar.
  final String? label;

  Widget _bar(PrismSegmentedStyle style) => PrismSegmentedControl<T>(
    selectedValue: selectedValue,
    onValueChanged: onValueChanged,
    label: label,
    style: style,
    children: children,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Map<T, Widget>>('children', children))
      ..add(DiagnosticsProperty<T>('selectedValue', selectedValue))
      ..add(
        ObjectFlagProperty<ValueChanged<T>>.has(
          'onValueChanged',
          onValueChanged,
        ),
      )
      ..add(StringProperty('label', label, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchScopes<T> &&
          mapEquals(other.children, children) &&
          other.selectedValue == selectedValue &&
          other.onValueChanged == onValueChanged &&
          other.label == label;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(children.keys),
    selectedValue,
    onValueChanged,
    label,
  );
}

/// A glass search editor that preserves borrowed controller ownership.
///
/// {@category Controls}
class PrismSearchField extends StatefulWidget {
  /// Creates a search field with optional borrowed editing resources.
  const new({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.onCancel,
    this.enabled = true,
    this.autofocus = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.search,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.readOnly = false,
    this.textAlign = TextAlign.start,
    this.onTap,
    this.onEditingComplete,
    this.onCleared,
    this.prefix,
    this.suffix,
    this.suffixBuilder,
    this.fieldBuilder,
    this.onFocusChange,
    this.onTapOutside,
    this.groupId = EditableText,
    this.clearLabel,
    this.cancelLabel,
    this.scopes,
    this.suggestions,
    this.onTokenRemoved,
    this.minimized = false,
    this.scrollPadding = const EdgeInsets.all(20),
    this.style,
  });

  /// Borrowed editor controller; a [PrismSearchController] adds tokens.
  final TextEditingController? controller;

  /// Borrowed focus node; null uses an owned node.
  final FocusNode? focusNode;

  /// Placeholder while empty; null uses [PrismLocalizations].
  final String? placeholder;

  /// Accessible name for the clear action; null uses [PrismLocalizations].
  final String? clearLabel;

  /// Accessible name for the cancel action; null uses [PrismLocalizations].
  final String? cancelLabel;

  /// Called when the user edits text.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits text.
  final ValueChanged<String>? onSubmitted;

  /// Called after clearing text and dismissing keyboard focus.
  final VoidCallback? onCancel;

  /// Whether editing is enabled.
  final bool enabled;

  /// Whether to request focus when mounted.
  final bool autofocus;

  /// Visual overrides merged over the search theme.
  final PrismSearchStyle? style;

  /// Margin around the caret kept visible when scrolled into view.
  ///
  /// Inside a vertical scrollable in a `PrismScaffold`, the scaffold's applied
  /// bottom inset is added automatically so the caret stays above the bottom
  /// bar and keyboard.
  final EdgeInsets scrollPadding;

  /// Keyboard layout requested by the editor.
  final TextInputType keyboardType;

  /// Action displayed by the software keyboard.
  final TextInputAction textInputAction;

  /// Formatters applied to user edits.
  final List<TextInputFormatter>? inputFormatters;

  /// Keyboard capitalization behavior.
  final TextCapitalization textCapitalization;

  /// Whether to enable automatic text correction.
  final bool autocorrect;

  /// Whether to show text suggestions.
  final bool enableSuggestions;

  /// Whether the editor prevents text changes.
  final bool readOnly;

  /// Alignment of editor text.
  final TextAlign textAlign;

  /// Called when the editor is tapped.
  final VoidCallback? onTap;

  /// Called when the user finishes editing.
  final VoidCallback? onEditingComplete;

  /// Called after clearing the editor.
  final VoidCallback? onCleared;

  /// Custom widget before the editor.
  final Widget? prefix;

  /// Custom widget after the editor.
  final Widget? suffix;

  /// Builds trailing content unless an explicit suffix is supplied.
  final PrismSearchSuffixBuilder? suffixBuilder;

  /// Wraps the capsule; keep its structure stable to preserve editor state.
  final PrismSearchFieldBuilder? fieldBuilder;

  /// Reports editor focus changes after they occur.
  final ValueChanged<bool>? onFocusChange;

  /// Handles pointer contact outside the editor tap region group.
  final TapRegionCallback? onTapOutside;

  /// Tap region group shared by the editor and its overlays.
  final Object groupId;

  /// Scope bar shown under the field while search is active.
  final PrismSearchScopes<Object>? scopes;

  /// Suggestions shown under the field while it is edited, or above it when
  /// there is little room below.
  ///
  /// Tapping elsewhere then ends editing, unless [onTapOutside] is set.
  final PrismSearchSuggestions<Object>? suggestions;

  /// Called after the user deletes or clears a token.
  final ValueChanged<PrismSearchToken<Object>>? onTokenRemoved;

  /// Whether idle search rests as a toolbar button that expands on tap.
  final bool minimized;

  @override
  State<PrismSearchField> createState() => _PrismSearchFieldState();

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
      ..add(StringProperty('clearLabel', clearLabel, defaultValue: null))
      ..add(StringProperty('cancelLabel', cancelLabel, defaultValue: null))
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<String>>.has(
          'onSubmitted',
          onSubmitted,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onCancel', onCancel))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        DiagnosticsProperty<PrismSearchStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<TextInputType>(
          'keyboardType',
          keyboardType,
          defaultValue: TextInputType.text,
        ),
      )
      ..add(
        EnumProperty<TextInputAction>(
          'textInputAction',
          textInputAction,
          defaultValue: TextInputAction.search,
        ),
      )
      ..add(
        IterableProperty<TextInputFormatter>(
          'inputFormatters',
          inputFormatters,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<TextCapitalization>(
          'textCapitalization',
          textCapitalization,
          defaultValue: TextCapitalization.none,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'autocorrect',
          autocorrect,
          defaultValue: true,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'enableSuggestions',
          enableSuggestions,
          defaultValue: true,
        ),
      )
      ..add(FlagProperty('readOnly', value: readOnly, ifTrue: 'readOnly'))
      ..add(
        EnumProperty<TextAlign>(
          'textAlign',
          textAlign,
          defaultValue: TextAlign.start,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onTap', onTap))
      ..add(
        ObjectFlagProperty<VoidCallback>.has(
          'onEditingComplete',
          onEditingComplete,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onCleared', onCleared))
      ..add(
        ObjectFlagProperty<ValueChanged<bool>>.has(
          'onFocusChange',
          onFocusChange,
        ),
      )
      ..add(
        ObjectFlagProperty<TapRegionCallback>.has('onTapOutside', onTapOutside),
      )
      ..add(DiagnosticsProperty<Object>('groupId', groupId))
      ..add(
        DiagnosticsProperty<PrismSearchSuggestions<Object>>(
          'suggestions',
          suggestions,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchScopes<Object>>(
          'scopes',
          scopes,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<PrismSearchToken<Object>>>.has(
          'onTokenRemoved',
          onTokenRemoved,
        ),
      )
      ..add(FlagProperty('minimized', value: minimized, ifTrue: 'minimized'))
      ..add(
        DiagnosticsProperty<EdgeInsets>(
          'scrollPadding',
          scrollPadding,
          defaultValue: const EdgeInsets.all(20),
        ),
      );
  }
}

Widget? _defaultSuffix(BuildContext context, Widget? clearButton) =>
    clearButton;

Widget _plainField(BuildContext context, Widget field) => field;

class _PrismSearchFieldState extends State<PrismSearchField>
    with TickerProviderStateMixin {
  final _ownedController = TextEditingController();
  final _ownedFocus = FocusNode(debugLabel: 'Prism search');
  final _suggestionKeys = SearchSuggestionsKeys();
  final _suggestionsPlace = SearchSuggestionsPlace();
  double _openWidth = 0;
  late final _focus = RetargetablePrismSpring(vsync: this);
  late final _reveal = RetargetablePrismSpring(vsync: this);
  late final _expand = RetargetablePrismSpring(vsync: this);
  late final _collapse = ReverseAnimation(_expand);
  late final _deleteAction = _DeleteTokenAction(this);
  late TextEditingValue _lastValue;
  late List<PrismSearchToken<Object>> _lastTokens;
  late bool _reportedFocus;

  /// Whether a field in a search bar is searching, with or without focus.
  bool _engaged = false;
  int? _selectedToken;
  bool? _expandedTarget;

  TextEditingController get _controller =>
      widget.controller ?? _ownedController;
  FocusNode get _node => widget.focusNode ?? _ownedFocus;
  List<PrismSearchToken<Object>> get _tokens => switch (_controller) {
    PrismSearchController(:final tokens) => tokens,
    _ => const [],
  };
  PrismSearchStyle get _appearance =>
      (PrismTheme.of(context).search ?? const PrismSearchStyle()).merge(
        widget.style,
      );
  bool get _editable => widget.enabled && !widget.readOnly;
  bool get _searching => _node.hasFocus || _engaged;

  void _updateEngaged() {
    final bar = SearchBarGlass.maybeOf(context);
    final engaged =
        bar != null &&
        widget.enabled &&
        (_node.hasFocus || (_engaged && _filled));
    if (engaged == _engaged) return;
    _engaged = engaged;
    bar?.onEngaged(engaged);
    _focusChanged();
  }

  bool get _filled => _controller.text.isNotEmpty || _tokens.isNotEmpty;

  bool get _expanded => _node.hasFocus || _expandedWithoutFocus;

  bool get _expandedWithoutFocus =>
      !widget.minimized ||
      _filled ||
      _appearance.cancelVisibility == PrismSearchCancelVisibility.always;
  bool get _caretAtStart {
    final selection = _controller.selection;
    return selection.isCollapsed && selection.baseOffset <= 0;
  }

  SpringDescription get _focusSpring =>
      _appearance.focusSpring?.description ??
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
      );

  SpringDescription get _cancelSpring =>
      _appearance.cancelSpring?.description ??
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 520),
        bounce: .22,
      );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_textChanged);
    _node.addListener(_nodeChanged);
    _reportedFocus = _node.hasFocus;
    _focus.value = _reveal.value = _node.hasFocus ? 1 : 0;
    _lastValue = _controller.value;
    _lastTokens = _tokens;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateEngaged();
    _focusChanged();
  }

  @override
  void didUpdateWidget(PrismSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      final previous = (old.controller ?? _ownedController)
        ..removeListener(_textChanged);
      if (widget.controller == null) _ownedController.value = previous.value;
      _controller.addListener(_textChanged);
      _selectedToken = null;
      _lastValue = _controller.value;
      _lastTokens = _tokens;
    }
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownedFocus).removeListener(_nodeChanged);
      _node.addListener(_nodeChanged);
      _reportedFocus = _node.hasFocus;
    }
    if (!widget.enabled) _node.unfocus();
    _updateEngaged();
    _focusChanged();
  }

  void _textChanged() {
    final value = _controller.value;
    final tokens = _tokens;
    if (value.text != _lastValue.text ||
        !listEquals(tokens, _lastTokens) ||
        !_caretAtStart) {
      _selectedToken = null;
    }
    _lastValue = value;
    _lastTokens = tokens;
    if (!mounted) return;
    _updateEngaged();
    _expansionChanged();
    setState(() {});
  }

  void _nodeChanged() {
    _updateEngaged();
    _focusChanged();
    final focused = _node.hasFocus;
    if (focused == _reportedFocus) return;
    _reportedFocus = focused;
    if (!focused && _selectedToken != null) {
      setState(() => _selectedToken = null);
    }
    widget.onFocusChange?.call(focused);
  }

  void _expansionChanged() {
    final expanded = _expanded;
    if (expanded == _expandedTarget) return;
    final first = _expandedTarget == null;
    _expandedTarget = expanded;
    springPrism(
      _expand,
      expanded ? 1 : 0,
      _focusSpring,
      immediate: first || prismReducedMotionOf(context),
    );
  }

  void _focusChanged() {
    final focused = widget.enabled && _searching;
    final immediate = prismReducedMotionOf(context);
    final focusSpring = _focusSpring;
    springPrism(_focus, focused ? 1 : 0, focusSpring, immediate: immediate);
    springPrism(
      _reveal,
      focused ? 1 : 0,
      focused ? _cancelSpring : focusSpring,
      immediate: immediate,
    );
    _expansionChanged();
  }

  void _clear() {
    final text = _controller.text;
    final tokens = _tokens;
    if (text.isEmpty && tokens.isEmpty) return;
    _controller.clear();
    if (text.isNotEmpty) widget.onChanged?.call('');
    if (widget.onTokenRemoved case final removed?) tokens.forEach(removed);
    widget.onCleared?.call();
  }

  void _cancel() {
    _clear();
    _node.unfocus();
    widget.onCancel?.call();
  }

  bool _deletesToken(DeleteCharacterIntent intent) =>
      !intent.forward && _editable && _tokens.isNotEmpty && _caretAtStart;

  void _deleteBackward() {
    if (_selectedToken case final index?) {
      _removeToken(index);
    } else {
      setState(() => _selectedToken = _tokens.length - 1);
    }
  }

  void _removeToken(int index) {
    final token = (_controller as PrismSearchController).removeTokenAt(index);
    widget.onTokenRemoved?.call(token);
  }

  void _selectToken(int index) {
    _controller.selection = const TextSelection.collapsed(offset: 0);
    setState(() => _selectedToken = index);
    _node.requestFocus();
  }

  @override
  void dispose() {
    _controller.removeListener(_textChanged);
    _node.removeListener(_nodeChanged);
    _focus.dispose();
    _reveal.dispose();
    _expand.dispose();
    _ownedController.dispose();
    _ownedFocus.dispose();
    super.dispose();
  }

  Widget _tokenStrip(
    List<PrismSearchToken<Object>> tokens,
    double maxWidth,
    TextStyle style,
    PrismSearchStyle appearance,
  ) {
    final colors = PrismTheme.colorsOf(context);
    final deleteLabel = PrismLocalizations.of(context)
        .deleteSearchTokenActionLabel;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: math.max(0, maxWidth)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, token) in tokens.indexed)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: SearchMetrics.tokenSpacing,
                ),
                child: TokenChip(
                  token: token,
                  selected: index == _selectedToken,
                  style: style,
                  color: appearance.tokenColor ?? colors.tertiarySystemFill,
                  selectedColor:
                      appearance.selectedTokenColor ??
                      PrismTheme.tintOf(context),
                  deleteLabel: deleteLabel,
                  onSelect: _editable ? () => _selectToken(index) : null,
                  onDelete: _editable ? () => _removeToken(index) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appearance = _appearance.resolve(PrismColorResolver.of(context));
    final (:style, :height) = editorMetrics(
      context,
      enabled: widget.enabled,
      textStyle: appearance.textStyle,
      height: SearchBarGlass.maybeOf(context)?.height ?? appearance.height,
    );
    final capsule = (widget.fieldBuilder ?? _plainField)(
      context,
      _capsule(appearance, style, height),
    );
    final localizations = PrismLocalizations.of(context);
    final scopes = widget.scopes;
    return SearchSuggestionsOverlay(
      suggestions: widget.suggestions,
      host: SearchSuggestionsHost(
        controller: _controller,
        focusNode: _node,
        keys: _suggestionKeys,
        place: _suggestionsPlace,
        open: _editable,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        groupId: widget.groupId,
      ),
      onClose: _cancel,
      openWidth: () => _openWidth,
      child: AnimatedBuilder(
        animation: Listenable.merge([_focus, _reveal, _expand]),
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final progress = _focus.value.clamp(0.0, 1.0);
            final cancelWidth =
                appearance.cancelWidth ?? SearchMetrics.cancelWidth;
            final cancelGap =
                appearance.cancelSpacing ?? SearchMetrics.cancelSpacing;
            final fits =
                (appearance.showCancelButton ?? true) &&
                constraints.maxWidth >=
                    math.max(
                      160,
                      cancelWidth + cancelGap + SearchMetrics.minimumFieldWidth,
                    );
            _openWidth = constraints.hasBoundedWidth ? constraints.maxWidth : 0;
            final pinned =
                appearance.cancelVisibility ==
                PrismSearchCancelVisibility.always;
            final cancel = fits ? (pinned ? 1.0 : progress) : 0.0;
            final reveal = fits ? (pinned ? 1.0 : _reveal.value) : 0.0;
            final active = pinned || _searching;
            final outlastsFocus = pinned || (_engaged && _filled);
            final scoped = pinned ? 1.0 : progress;
            final expansion = _expand.value.clamp(0.0, 1.0);
            final expanded = _expandedTarget ?? true;
            assert(
              !widget.minimized || constraints.hasBoundedWidth,
              'A minimized PrismSearchField needs a bounded width.',
            );
            final width = widget.minimized
                ? ui.lerpDouble(height, constraints.maxWidth, expansion)!
                : constraints.maxWidth;
            final inset =
                math.min(
                  appearance.restingInset ?? 0,
                  math.max(0, (width - SearchMetrics.minimumFieldWidth) / 2),
                ) *
                (1 - progress);
            final rtl = Directionality.of(context) == TextDirection.rtl;
            final search = Padding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    height: height,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: capsule),
                        SizedBox(width: (cancelGap + cancelWidth) * cancel),
                      ],
                    ),
                  ),
                  if (reveal > .001)
                    PositionedDirectional(
                      end: 0,
                      top: 0,
                      width: cancelWidth,
                      height: height,
                      child: PrismPresence(
                        progress: pinned ? kAlwaysCompleteAnimation : _reveal,
                        materialize: false,
                        child: Transform.translate(
                          offset: Offset(
                            (1 - reveal) * cancelWidth * .6 * (rtl ? -1 : 1),
                            0,
                          ),
                          child: _whileActive(
                            active,
                            outlastsFocus: outlastsFocus,
                            _loneAction(
                              appearance,
                              height: height,
                              width: cancelWidth,
                              label:
                                  widget.cancelLabel ??
                                  localizations.cancelSearchButtonLabel,
                              icon: const Icon(CupertinoIcons.xmark, size: 17),
                              onPressed: _cancel,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
            final content = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                search,
                if (scopes != null && scoped > .001)
                  Align(
                    alignment: AlignmentDirectional.topStart,
                    heightFactor: scoped,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top:
                            appearance.scopeSpacing ??
                            SearchMetrics.scopeSpacing,
                      ),
                      child: PrismPresence(
                        progress: pinned ? kAlwaysCompleteAnimation : _focus,
                        materialize: false,
                        child: _whileActive(
                          active,
                          outlastsFocus: outlastsFocus,
                          scopes._bar(
                            const PrismSegmentedStyle(
                              variant: PrismSegmentedVariant.glass,
                              width: double.infinity,
                            ).merge(appearance.scopeStyle),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
            return Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: width,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IgnorePointer(
                        ignoring: !expanded,
                        child: ExcludeSemantics(
                          excluding: !expanded,
                          child: PrismPresence(
                            progress: _expand,
                            child: content,
                          ),
                        ),
                      ),
                      if (expansion < 1)
                        PositionedDirectional(
                          end: 0,
                          top: 0,
                          width: height,
                          height: height,
                          child: IgnorePointer(
                            ignoring: expanded,
                            child: ExcludeSemantics(
                              excluding: expanded,
                              child: ExcludeFocus(
                                excluding: expanded,
                                child: PrismPresence(
                                  progress: _collapse,
                                  child: _loneAction(
                                    appearance,
                                    height: height,
                                    width: height,
                                    label: localizations.searchButtonLabel,
                                    icon: const Icon(CupertinoIcons.search),
                                    onPressed: widget.enabled
                                        ? _node.requestFocus
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _material(PrismSearchStyle appearance, double height, Widget child) =>
      ChromeMaterial(
        height: height,
        role: PrismRole.searchField,
        glass: appearance.glass,
        optics: appearance.optics,
        blur: appearance.blur,
        shape: appearance.shape,
        child: child,
      );

  /// The plain fill of a field in a search bar, which gives way to glass.
  Widget _restingFill(
    PrismSearchStyle appearance,
    double height,
    Animation<double> glass,
  ) {
    final color =
        appearance.restingColor ??
        PrismTheme.colorsOf(context).tertiarySystemFill;
    return AnimatedBuilder(
      animation: glass,
      builder: (context, _) {
        final raised = glass.value.clamp(0.0, 1.0);
        final presence = PrismPresence.of(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (raised < 1)
              PrismShapeClip(
                shape: appearance.shape ?? PrismShape.capsule,
                child: ColoredBox(
                  color: color.withValues(
                    alpha: color.a * (1 - raised) * presence,
                  ),
                ),
              ),
            if (raised > 0)
              PrismPresence(
                progress: glass,
                contentBlur: 0,
                materialize: false,
                child: _material(appearance, height, const SizedBox.expand()),
              ),
          ],
        );
      },
    );
  }

  Widget _capsule(PrismSearchStyle appearance, TextStyle style, double height) {
    final colors = PrismTheme.colorsOf(context);
    final localizations = PrismLocalizations.of(context);
    final tokens = _tokens;
    final clearButton =
        widget.enabled &&
            appearance.showClearButton != false &&
            (_controller.text.isNotEmpty || tokens.isNotEmpty)
        ? PrismPressable(
            label: widget.clearLabel ?? localizations.clearSearchButtonLabel,
            onPressed: _clear,
            child: SizedBox(
              width: appearance.clearWidth ?? SearchMetrics.clearWidth,
              height: height,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 10 + 2 / 3),
                child: Icon(
                  CupertinoIcons.clear_thick_circled,
                  size: 20,
                  color: appearance.clearColor ?? colors.secondaryLabel,
                ),
              ),
            ),
          )
        : null;
    final leading =
        _affix(widget.prefix) ??
        Padding(
          padding:
              appearance.prefixPadding ??
              const EdgeInsetsDirectional.only(
                start: SearchMetrics.iconStart,
                end: SearchMetrics.iconEnd,
              ),
          child: ExcludeSemantics(
            child: Icon(
              CupertinoIcons.search,
              size: appearance.iconSize ?? SearchMetrics.iconSize,
              color: appearance.iconColor ?? colors.label,
            ),
          ),
        );
    final content = Semantics(
      container: true,
      child: Builder(
        builder: (context) => PrismContentPresence(
          presence: PrismPresence.of(context),
          blur: PrismPresence.maybeData(context)?.contentBlur ?? 0,
          child: LayoutBuilder(
            builder: (context, box) => Actions(
              actions: {DeleteCharacterIntent: _deleteAction},
              child: CupertinoTextField(
                controller: _controller,
                focusNode: _node,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                keyboardType: widget.keyboardType,
                inputFormatters: widget.inputFormatters,
                textCapitalization: widget.textCapitalization,
                autocorrect: widget.autocorrect,
                enableSuggestions: widget.enableSuggestions,
                readOnly: widget.readOnly,
                textAlign: widget.textAlign,
                onTap: widget.onTap,
                onEditingComplete: widget.onEditingComplete,
                onTapOutside:
                    widget.onTapOutside ??
                    (widget.suggestions == null
                        ? null
                        : (_) => _node.unfocus()),
                groupId: widget.groupId,
                scrollPadding: prismScrollPadding(
                  context,
                  widget.scrollPadding,
                ),
                placeholder: tokens.isNotEmpty
                    ? null
                    : widget.placeholder ??
                          localizations.searchFieldPlaceholder,
                placeholderStyle: style
                    .copyWith(color: colors.secondaryLabel)
                    .merge(appearance.placeholderStyle),
                style: style,
                cursorColor:
                    appearance.cursorColor ?? PrismTheme.tintOf(context),
                decoration: null,
                padding: appearance.padding ?? EdgeInsets.zero,
                textInputAction: widget.textInputAction,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                prefix: tokens.isEmpty
                    ? leading
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          leading,
                          _tokenStrip(
                            tokens,
                            box.maxWidth -
                                SearchMetrics.textOffset -
                                SearchMetrics.filledReduction -
                                SearchMetrics.minimumQueryWidth,
                            style,
                            appearance,
                          ),
                        ],
                      ),
                suffix: _affix(
                  widget.suffix ??
                      (widget.suffixBuilder ?? _defaultSuffix)(
                        context,
                        clearButton,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final bar = SearchBarGlass.maybeOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.enabled ? _node.requestFocus : null,
      child: bar == null
          ? _material(appearance, height, content)
          : Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: _restingFill(appearance, height, bar.progress),
                ),
                content,
              ],
            ),
    );
  }

  Widget _whileActive(
    bool active,
    Widget child, {
    required bool outlastsFocus,
  }) => ExcludeSemantics(
    excluding: !active,
    child: ExcludeFocus(
      excluding: !outlastsFocus,
      child: TapRegion(
        groupId: widget.groupId,
        child: IgnorePointer(ignoring: !active, child: child),
      ),
    ),
  );

  Widget? _affix(Widget? child) => child == null
      ? null
      : ExcludeFocus(excluding: !_expandedWithoutFocus, child: child);

  Widget _loneAction(
    PrismSearchStyle appearance, {
    required double height,
    required double width,
    required String label,
    required Widget icon,
    required VoidCallback? onPressed,
  }) => PrismToolbar.group(
    style: PrismToolbarStyle(
      glass: appearance.glass,
      optics: appearance.optics,
      blur: appearance.blur,
      height: height,
      inset: (width - SearchMetrics.actionWidth) / 2,
    ),
    items: [
      PrismToolbarItem(
        label: label,
        icon: icon,
        onPressed: onPressed,
        extent: SearchMetrics.actionWidth,
      ),
    ],
  );
}

class _DeleteTokenAction extends Action<DeleteCharacterIntent> {
  new(this._state);

  final _PrismSearchFieldState _state;

  @override
  bool isEnabled(DeleteCharacterIntent intent) =>
      _state._deletesToken(intent) ||
      (callingAction?.isEnabled(intent) ?? false);

  @override
  Object? invoke(DeleteCharacterIntent intent) {
    if (!_state._deletesToken(intent)) return callingAction?.invoke(intent);
    _state._deleteBackward();
    return null;
  }
}
