import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/src/controls/prism_form.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/core/diagnostics.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart'
    show PrismChromeInsetsScope;
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// A text editor on a glass surface, or plain inside a form section.
///
/// {@category Controls}
class PrismTextField extends StatefulWidget {
  /// Creates a text field with optional borrowed editing resources.
  const new({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.label,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.onTapOutside,
    this.onFocusChange,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.autofillHints,
    this.textAlign = TextAlign.start,
    this.prefix,
    this.suffix,
    this.clearLabel,
    this.groupId = EditableText,
    this.keyboardAppearance,
    this.contextMenuBuilder = prismTextFieldContextMenu,
    this.scrollPadding = const EdgeInsets.all(20),
    this.style,
  }) : assert(maxLines == null || maxLines > 0, 'maxLines must be positive.'),
       assert(minLines == null || minLines > 0, 'minLines must be positive.'),
       assert(
         maxLines == null || minLines == null || maxLines >= minLines,
         'minLines cannot exceed maxLines.',
       ),
       assert(
         !obscureText || maxLines == 1,
         'Obscured fields must be single-line.',
       ),
       assert(
         maxLength == null || maxLength > 0,
         'maxLength must be positive.',
       );

  /// Borrowed editor controller; null uses an owned controller.
  final TextEditingController? controller;

  /// Borrowed focus node; null uses an owned node.
  final FocusNode? focusNode;

  /// Placeholder displayed while the editor is empty.
  final String? placeholder;

  /// Accessible name; null falls back to the placeholder.
  final String? label;

  /// Called when the user edits text.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits text.
  final ValueChanged<String>? onSubmitted;

  /// Called when the user finishes editing.
  final VoidCallback? onEditingComplete;

  /// Called when the editor is tapped.
  final VoidCallback? onTap;

  /// Handles pointer contact outside the editor.
  final TapRegionCallback? onTapOutside;

  /// Reports editor focus changes after they occur.
  final ValueChanged<bool>? onFocusChange;

  /// Whether editing is enabled.
  final bool enabled;

  /// Whether the editor prevents text changes.
  final bool readOnly;

  /// Whether to request focus when mounted.
  final bool autofocus;

  /// Whether to hide the entered text.
  final bool obscureText;

  /// Maximum visible lines; null grows without limit.
  final int? maxLines;

  /// Minimum visible lines.
  final int? minLines;

  /// Maximum number of characters accepted.
  final int? maxLength;

  /// Keyboard layout requested by the editor.
  final TextInputType? keyboardType;

  /// Action displayed by the software keyboard.
  final TextInputAction? textInputAction;

  /// Formatters applied to user edits.
  final List<TextInputFormatter>? inputFormatters;

  /// Keyboard capitalization behavior.
  final TextCapitalization textCapitalization;

  /// Whether to enable automatic text correction.
  final bool autocorrect;

  /// Whether to show text suggestions.
  final bool enableSuggestions;

  /// Autofill hints passed to the platform.
  final Iterable<String>? autofillHints;

  /// Alignment of editor text.
  final TextAlign textAlign;

  /// Widget before the editor.
  final Widget? prefix;

  /// Widget after the editor, replacing the clear action.
  final Widget? suffix;

  /// Accessible name for the clear action; null uses [PrismLocalizations].
  final String? clearLabel;

  /// Tap region group whose taps do not count as taps outside the field.
  final Object groupId;

  /// Keyboard brightness on iOS; null follows the ambient brightness.
  final Brightness? keyboardAppearance;

  /// Builds the selection context menu; null shows none.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  /// Margin around the caret kept visible when scrolled into view.
  ///
  /// Inside a vertical scrollable in a `PrismScaffold`, the scaffold's applied
  /// bottom inset is added automatically so the caret stays above the bottom
  /// bar and keyboard.
  final EdgeInsets scrollPadding;

  /// Visual overrides merged over the text field theme.
  final PrismTextFieldStyle? style;

  @override
  State<PrismTextField> createState() => _PrismTextFieldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..addOptional('controller', controller)
      ..addOptional('focusNode', focusNode)
      ..add(StringProperty('placeholder', placeholder, defaultValue: null))
      ..add(StringProperty('label', label, defaultValue: null))
      ..addCallback('onChanged', onChanged)
      ..addCallback('onSubmitted', onSubmitted)
      ..addCallback('onEditingComplete', onEditingComplete)
      ..addCallback('onTap', onTap)
      ..addCallback('onTapOutside', onTapOutside)
      ..addCallback('onFocusChange', onFocusChange)
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(FlagProperty('readOnly', value: readOnly, ifTrue: 'readOnly'))
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        FlagProperty('obscureText', value: obscureText, ifTrue: 'obscureText'),
      )
      ..add(IntProperty('maxLines', maxLines, defaultValue: null))
      ..add(IntProperty('minLines', minLines, defaultValue: null))
      ..add(IntProperty('maxLength', maxLength, defaultValue: null))
      ..addOptional('keyboardType', keyboardType)
      ..add(
        EnumProperty<TextInputAction>(
          'textInputAction',
          textInputAction,
          defaultValue: null,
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
      ..add(
        IterableProperty<String>(
          'autofillHints',
          autofillHints,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<TextAlign>(
          'textAlign',
          textAlign,
          defaultValue: TextAlign.start,
        ),
      )
      ..add(StringProperty('clearLabel', clearLabel, defaultValue: null))
      ..add(
        DiagnosticsProperty<Object>(
          'groupId',
          groupId,
          defaultValue: EditableText,
        ),
      )
      ..add(
        EnumProperty<Brightness>(
          'keyboardAppearance',
          keyboardAppearance,
          defaultValue: null,
        ),
      )
      ..addCallback('contextMenuBuilder', contextMenuBuilder)
      ..add(
        DiagnosticsProperty<EdgeInsets>(
          'scrollPadding',
          scrollPadding,
          defaultValue: const EdgeInsets.all(20),
        ),
      )
      ..addOptional('style', style);
  }
}

class _PrismTextFieldState extends State<PrismTextField>
    with EditorResources<PrismTextField> {
  @override
  EditorInputs inputsOf(PrismTextField widget) => (
    controller: widget.controller,
    focusNode: widget.focusNode,
    enabled: widget.enabled,
  );

  @override
  void editorChanged() {
    if (mounted) setState(() {});
  }

  @override
  void focusNodeChanged() => editorChanged();

  @override
  void focusChanged(bool focused) => widget.onFocusChange?.call(focused);

  void _clear() {
    if (editor.text.isEmpty) return;
    editor.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    final appearance =
        (PrismTheme.of(context).textField ?? const PrismTextFieldStyle())
            .merge(widget.style)
            .resolve(PrismColorResolver.of(context));
    final form = PrismFormScope.maybeOf(context);
    final plain = appearance.plain ?? form != null;
    final multiline = widget.maxLines != 1;
    final (:style, :height) = editorMetrics(
      context,
      enabled: widget.enabled,
      textStyle: appearance.textStyle,
      height: appearance.height,
    );
    final clear =
        widget.enabled &&
            !widget.readOnly &&
            (appearance.showClearButton ?? false) &&
            focusNode.hasFocus &&
            editor.text.isNotEmpty
        ? PrismPressable(
            label:
                widget.clearLabel ??
                PrismLocalizations.of(context).clearTextButtonLabel,
            onPressed: _clear,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: 8,
                end: plain ? 0 : 12,
              ),
              child: Icon(
                CupertinoIcons.clear_thick_circled,
                size: 20,
                color: appearance.clearColor ?? colors.secondaryLabel,
              ),
            ),
          )
        : null;
    final input = CupertinoTextField(
      controller: editor,
      focusNode: focusNode,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      inputFormatters: widget.inputFormatters,
      textCapitalization: widget.textCapitalization,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      autofillHints: widget.autofillHints,
      textAlign: widget.textAlign,
      textAlignVertical: multiline ? null : TextAlignVertical.center,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onEditingComplete: widget.onEditingComplete,
      onTap: widget.onTap,
      onTapOutside: widget.onTapOutside,
      groupId: widget.groupId,
      keyboardAppearance: widget.keyboardAppearance,
      contextMenuBuilder: widget.contextMenuBuilder,
      scrollPadding: prismScrollPadding(context, widget.scrollPadding),
      placeholder: widget.placeholder,
      placeholderStyle: style
          .copyWith(color: colors.tertiaryLabel)
          .merge(appearance.placeholderStyle),
      style: style,
      cursorColor: appearance.cursorColor ?? PrismTheme.tintOf(context),
      decoration: null,
      padding:
          appearance.padding ??
          (plain
              ? EdgeInsets.zero
              : EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: multiline ? 14 : 0,
                )),
      prefix: widget.prefix,
      suffix: widget.suffix ?? clear,
    );
    final field = Semantics(
      container: true,
      label: widget.label ?? (editor.text.isEmpty ? null : widget.placeholder),
      child: input,
    );
    if (plain) {
      return form == null || form.inRow ? field : PrismFormRow(child: field);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.enabled ? focusNode.requestFocus : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: ChromeMaterial(
          height: height,
          role: PrismRole.searchField,
          glass: appearance.glass,
          optics: appearance.optics,
          blur: appearance.blur,
          shape:
              appearance.shape ??
              (multiline ? const PrismShape.rect() : PrismShape.capsule),
          child: multiline ? field : SizedBox(height: height, child: field),
        ),
      ),
    );
  }
}

/// What an editor widget may borrow from its caller.
@internal
typedef EditorInputs = ({
  TextEditingController? controller,
  FocusNode? focusNode,
  bool enabled,
});

/// Owns the controller and focus node an editor's caller does not lend it, and
/// listens to the ones in use.
@internal
mixin EditorResources<T extends StatefulWidget> on State<T> {
  final _ownedEditor = TextEditingController();
  final _ownedFocusNode = FocusNode(debugLabel: '$T');
  late bool _reportedFocus;

  EditorInputs inputsOf(T widget);

  /// The text, selection or tokens of [editor] changed.
  void editorChanged();

  /// [focusNode] notified, whether or not it gained or lost focus.
  void focusNodeChanged();

  /// The editor gained or lost focus.
  void focusChanged(bool focused);

  /// Another controller took over; an owned one starts from the old value.
  void editorReplaced() {}

  TextEditingController get editor =>
      inputsOf(widget).controller ?? _ownedEditor;
  FocusNode get focusNode => inputsOf(widget).focusNode ?? _ownedFocusNode;

  void _focusNodeChanged() {
    focusNodeChanged();
    final focused = focusNode.hasFocus;
    if (focused == _reportedFocus) return;
    _reportedFocus = focused;
    focusChanged(focused);
  }

  @override
  void initState() {
    super.initState();
    editor.addListener(editorChanged);
    focusNode.addListener(_focusNodeChanged);
    _reportedFocus = focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = inputsOf(oldWidget);
    final inputs = inputsOf(widget);
    if (old.controller != inputs.controller) {
      final previous = (old.controller ?? _ownedEditor)
        ..removeListener(editorChanged);
      if (inputs.controller == null) _ownedEditor.value = previous.value;
      editor.addListener(editorChanged);
      editorReplaced();
    }
    if (old.focusNode != inputs.focusNode) {
      (old.focusNode ?? _ownedFocusNode).removeListener(_focusNodeChanged);
      focusNode.addListener(_focusNodeChanged);
      _reportedFocus = focusNode.hasFocus;
    }
    if (!inputs.enabled) focusNode.unfocus();
  }

  @override
  void dispose() {
    editor.removeListener(editorChanged);
    focusNode.removeListener(_focusNodeChanged);
    _ownedEditor.dispose();
    _ownedFocusNode.dispose();
    super.dispose();
  }
}

@internal
const double editorFontSize = 17;

/// Least height an editor needs around its font size.
@internal
const double editorLinePadding = 25;

/// The editor text style over the native default, and the single-line height
/// that fits it: [height] or the native default, grown for larger text.
@internal
({TextStyle style, double height}) editorMetrics(
  BuildContext context, {
  required bool enabled,
  required TextStyle? textStyle,
  required double? height,
}) {
  const fontSize = editorFontSize;
  final colors = PrismTheme.colorsOf(context);
  final style = prismTextStyle(
    context,
    TextStyle(
      fontSize: fontSize,
      color: enabled ? colors.label : colors.disabledLabel,
    ),
  ).merge(textStyle);
  final line = MediaQuery.textScalerOf(context)
      .scale(style.fontSize ?? fontSize);
  return (
    style: style,
    height: math.max(height ?? 48.0, line + editorLinePadding),
  );
}

@internal
EdgeInsets prismScrollPadding(BuildContext context, EdgeInsets scrollPadding) {
  final scrollable = Scrollable.maybeOf(context);
  if (scrollable == null ||
      axisDirectionToAxis(scrollable.axisDirection) != Axis.vertical) {
    return scrollPadding;
  }
  final bottom = math.max(
    PrismChromeInsetsScope.of(context).bottom,
    MediaQuery.maybePaddingOf(scrollable.context)?.bottom ?? 0,
  );
  if (bottom <= 0) return scrollPadding;
  return scrollPadding.copyWith(bottom: scrollPadding.bottom + bottom);
}

@internal
Widget prismTextFieldContextMenu(
  BuildContext context,
  EditableTextState editableTextState,
) => SystemContextMenu.isSupportedByField(editableTextState)
    ? SystemContextMenu.editableText(editableTextState: editableTextState)
    : CupertinoAdaptiveTextSelectionToolbar.editableText(
        editableTextState: editableTextState,
      );
