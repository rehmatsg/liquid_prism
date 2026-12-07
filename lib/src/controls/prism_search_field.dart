import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_segmented_control.dart';
import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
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
import 'package:liquid_prism/src/theme/typography.dart';

/// Wraps the search capsule without remounting the editor.
typedef PrismSearchFieldBuilder = Widget Function(
  BuildContext context,
  Widget field,
);

/// Builds trailing content from the available clear action.
typedef PrismSearchSuffixBuilder = Widget? Function(
  BuildContext context,
  Widget? clearButton,
);

/// Scope choices shown in a segmented bar under an active search field.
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
    this.onTokenRemoved,
    this.minimized = false,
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
      ..add(FlagProperty('minimized', value: minimized, ifTrue: 'minimized'));
  }
}

Widget? _defaultSuffix(BuildContext context, Widget? clearButton) =>
    clearButton;

Widget _plainField(BuildContext context, Widget field) => field;

abstract final class _SearchMetrics {
  static const double textOffset = 40 + 1 / 3;
  static const filledReduction = 36.0;
  static const minimumQueryWidth = 64.0;
  static const tokenHeight = 28.0;
  static const tokenPadding = 10.0;
  static const tokenSpacing = 4.0;
  static const tokenIconSize = 15.0;
  static const scopeSpacing = 12.0;
  static const actionWidth = 38.0;
}

class _PrismSearchFieldState extends State<PrismSearchField>
    with TickerProviderStateMixin {
  final _ownedController = TextEditingController();
  final _ownedFocus = FocusNode(debugLabel: 'Prism search');
  late final _focus = RetargetablePrismSpring(vsync: this);
  late final _reveal = RetargetablePrismSpring(vsync: this);
  late final _expand = RetargetablePrismSpring(vsync: this);
  late final _collapse = ReverseAnimation(_expand);
  late final _deleteAction = _DeleteTokenAction(this);
  late TextEditingValue _lastValue;
  late List<PrismSearchToken<Object>> _lastTokens;
  int? _selectedToken;
  bool? _expandedTarget;

  TextEditingController get _controller =>
      widget.controller ?? _ownedController;
  FocusNode get _node => widget.focusNode ?? _ownedFocus;
  List<PrismSearchToken<Object>> get _tokens => switch (_controller) {
    PrismSearchController(:final tokens) => tokens,
    _ => const [],
  };
  bool get _editable => widget.enabled && !widget.readOnly;
  bool get _expanded =>
      !widget.minimized ||
      _node.hasFocus ||
      _controller.text.isNotEmpty ||
      _tokens.isNotEmpty ||
      _appearance.cancelVisibility == PrismSearchCancelVisibility.always;
  bool get _caretAtStart {
    final selection = _controller.selection;
    return selection.isCollapsed && selection.baseOffset <= 0;
  }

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
    _expansionChanged();
    setState(() {});
  }

  PrismSearchStyle get _appearance =>
      (PrismTheme.of(context).search ?? const PrismSearchStyle()).merge(
        widget.style,
      );

  late bool _reportedFocus;

  void _nodeChanged() {
    _focusChanged();
    final focused = _node.hasFocus;
    if (focused == _reportedFocus) return;
    _reportedFocus = focused;
    if (!focused && _selectedToken != null) {
      setState(() => _selectedToken = null);
    }
    widget.onFocusChange?.call(focused);
  }

  SpringDescription get _focusSpring =>
      _appearance.focusSpring?.description ??
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 380),
      );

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
    final focused = widget.enabled && _node.hasFocus;
    final immediate = prismReducedMotionOf(context);
    final focusSpring = _focusSpring;
    springPrism(_focus, focused ? 1 : 0, focusSpring, immediate: immediate);
    springPrism(
      _reveal,
      focused ? 1 : 0,
      focused
          ? _appearance.cancelSpring?.description ??
                SpringDescription.withDurationAndBounce(
                  duration: const Duration(milliseconds: 520),
                  bounce: .22,
                )
          : focusSpring,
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
                  end: _SearchMetrics.tokenSpacing,
                ),
                child: _TokenChip(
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
    final colors = PrismTheme.colorsOf(context);
    final appearance = _appearance.resolve(PrismColorResolver.of(context));
    final style = prismTextStyle(
      context,
      TextStyle(
        fontSize: 17,
        color: widget.enabled ? colors.label : colors.disabledLabel,
      ),
    ).merge(appearance.textStyle);
    final height = math.max(
      appearance.height ?? 48.0,
      MediaQuery.textScalerOf(context).scale(style.fontSize ?? 17) + 28,
    );
    final tokens = _tokens;
    final clearButton =
        widget.enabled &&
            appearance.showClearButton != false &&
            (_controller.text.isNotEmpty || tokens.isNotEmpty)
        ? PrismPressable(
            label:
                widget.clearLabel ??
                PrismLocalizations.of(context).clearSearchButtonLabel,
            onPressed: _clear,
            child: SizedBox(
              width: appearance.clearWidth ?? 36,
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
        widget.prefix ??
        Padding(
          padding:
              appearance.prefixPadding ??
              const EdgeInsetsDirectional.only(start: 12, end: 8),
          child: ExcludeSemantics(
            child: Icon(
              CupertinoIcons.search,
              size: appearance.iconSize ?? 20 + 1 / 3,
              color: appearance.iconColor ?? colors.label,
            ),
          ),
        );
    final capsule = (widget.fieldBuilder ?? _plainField)(
      context,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.enabled ? _node.requestFocus : null,
        child: ChromeMaterial(
          height: height,
          role: PrismRole.searchField,
          glass: appearance.glass,
          optics: appearance.optics,
          blur: appearance.blur,
          shape: appearance.shape,
          child: Semantics(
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
                      onTapOutside: widget.onTapOutside,
                      groupId: widget.groupId,
                      placeholder: tokens.isNotEmpty
                          ? null
                          : widget.placeholder ??
                                PrismLocalizations.of(context)
                                    .searchFieldPlaceholder,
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
                                      _SearchMetrics.textOffset -
                                      _SearchMetrics.filledReduction -
                                      _SearchMetrics.minimumQueryWidth,
                                  style,
                                  appearance,
                                ),
                              ],
                            ),
                      suffix:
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
        ),
      ),
    );
    final scopes = widget.scopes;
    return AnimatedBuilder(
      animation: Listenable.merge([_focus, _reveal, _expand]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final progress = _focus.value.clamp(0.0, 1.0);
          final showCancel = appearance.showCancelButton ?? true;
          final cancelWidth = appearance.cancelWidth ?? 48;
          final cancelGap = appearance.cancelSpacing ?? 12;
          final fits =
              showCancel &&
              constraints.maxWidth >=
                  math.max(160, cancelWidth + cancelGap + 100);
          final pinned =
              (appearance.cancelVisibility) ==
              PrismSearchCancelVisibility.always;
          final cancel = fits ? (pinned ? 1.0 : progress) : 0.0;
          final reveal = fits ? (pinned ? 1.0 : _reveal.value) : 0.0;
          final active = pinned || _node.hasFocus;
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
                math.max(0, (width - 100) / 2),
              ) *
              (1 - progress);
          final field = SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: capsule),
                SizedBox(width: (cancelGap + cancelWidth) * cancel),
              ],
            ),
          );
          final rtl = Directionality.of(context) == TextDirection.rtl;
          final search = Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                field,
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
                        child: ExcludeSemantics(
                          excluding: !active,
                          child: TapRegion(
                            groupId: widget.groupId,
                            child: IgnorePointer(
                              ignoring: !active,
                              child: _loneAction(
                                appearance,
                                height: height,
                                width: cancelWidth,
                                label:
                                    widget.cancelLabel ??
                                    PrismLocalizations.of(context)
                                        .cancelSearchButtonLabel,
                                icon: const Icon(
                                  CupertinoIcons.xmark,
                                  size: 17,
                                ),
                                onPressed: _cancel,
                              ),
                            ),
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
                          _SearchMetrics.scopeSpacing,
                    ),
                    child: PrismPresence(
                      progress: pinned ? kAlwaysCompleteAnimation : _focus,
                      materialize: false,
                      child: ExcludeSemantics(
                        excluding: !active,
                        child: TapRegion(
                          groupId: widget.groupId,
                          child: IgnorePointer(
                            ignoring: !active,
                            child: scopes._bar(
                              const PrismSegmentedStyle(
                                variant: PrismSegmentedVariant.glass,
                                width: double.infinity,
                              ).merge(appearance.scopeStyle),
                            ),
                          ),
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
                        child: PrismPresence(progress: _expand, child: content),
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
                            child: PrismPresence(
                              progress: _collapse,
                              child: _loneAction(
                                appearance,
                                height: height,
                                width: height,
                                label: PrismLocalizations.of(context)
                                    .searchButtonLabel,
                                icon: const Icon(CupertinoIcons.search),
                                onPressed: widget.enabled
                                    ? _node.requestFocus
                                    : null,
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
    );
  }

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
      inset: (width - _SearchMetrics.actionWidth) / 2,
    ),
    items: [
      PrismToolbarItem(
        label: label,
        icon: icon,
        onPressed: onPressed,
        width: _SearchMetrics.actionWidth,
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

class _TokenChip extends StatelessWidget {
  const new({
    required this.token,
    required this.selected,
    required this.style,
    required this.color,
    required this.selectedColor,
    required this.deleteLabel,
    required this.onSelect,
    required this.onDelete,
  });

  final PrismSearchToken<Object> token;
  final bool selected;
  final TextStyle style;
  final Color color;
  final Color selectedColor;
  final String deleteLabel;
  final VoidCallback? onSelect;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? const Color(0xFFFFFFFF)
        : style.color ?? PrismTheme.colorsOf(context).label;
    return Semantics(
      label: token.label,
      selected: selected,
      customSemanticsActions: onDelete == null
          ? null
          : {CustomSemanticsAction(label: deleteLabel): onDelete!},
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: Container(
            height: _SearchMetrics.tokenHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: _SearchMetrics.tokenPadding,
            ),
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: selected ? selectedColor : color,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (token.icon case final icon?) ...[
                  Icon(
                    icon,
                    size: _SearchMetrics.tokenIconSize,
                    color: foreground,
                  ),
                  const SizedBox(width: _SearchMetrics.tokenSpacing),
                ],
                Text(
                  token.label,
                  maxLines: 1,
                  style: style.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
