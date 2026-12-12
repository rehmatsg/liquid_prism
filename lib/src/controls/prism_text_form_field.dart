import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_form.dart';
import 'package:liquid_prism/src/controls/prism_form_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// A [PrismTextField] that takes part in a [Form] with validation.
///
/// {@category Controls}
class PrismTextFormField extends FormField<String> {
  /// Creates a validated text field; pass [controller] or [initialValue].
  new({
    super.key,
    this.controller,
    String? initialValue,
    super.validator,
    super.onSaved,
    super.autovalidateMode,
    super.enabled,
    super.restorationId,
    FocusNode? focusNode,
    String? placeholder,
    String? label,
    Widget? rowLabel,
    Widget? leading,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onEditingComplete,
    bool readOnly = false,
    bool autofocus = false,
    bool obscureText = false,
    int? maxLines = 1,
    int? minLines,
    int? maxLength,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool autocorrect = true,
    bool enableSuggestions = true,
    Iterable<String>? autofillHints,
    TextAlign? textAlign,
    Widget? prefix,
    Widget? suffix,
    String? clearLabel,
    VoidCallback? onTap,
    TapRegionCallback? onTapOutside,
    ValueChanged<bool>? onFocusChange,
    Object groupId = EditableText,
    Brightness? keyboardAppearance,
    EditableTextContextMenuBuilder? contextMenuBuilder =
        prismTextFieldContextMenu,
    PrismTextFieldStyle? style,
    PrismFormStyle? formStyle,
  }) : assert(
         controller == null || initialValue == null,
         'Provide a controller or an initial value, not both.',
       ),
       super(
         initialValue: controller?.text ?? initialValue ?? '',
         builder: (state) {
           final field = state as _PrismTextFormFieldState;
           final context = field.context;
           final inForm = PrismFormScope.maybeOf(context) != null;
           final editor = PrismTextField(
             controller: field._effective,
             focusNode: focusNode,
             placeholder: placeholder,
             label: label,
             onChanged: (value) {
               field.didChange(value);
               onChanged?.call(value);
             },
             onSubmitted: onSubmitted,
             onEditingComplete: onEditingComplete,
             enabled: field.widget.enabled,
             readOnly: readOnly,
             autofocus: autofocus,
             obscureText: obscureText,
             maxLines: maxLines,
             minLines: minLines,
             maxLength: maxLength,
             keyboardType: keyboardType,
             textInputAction: textInputAction,
             inputFormatters: inputFormatters,
             textCapitalization: textCapitalization,
             autocorrect: autocorrect,
             enableSuggestions: enableSuggestions,
             autofillHints: autofillHints,
             textAlign:
                 textAlign ??
                 (inForm && rowLabel != null ? TextAlign.end : TextAlign.start),
             prefix: prefix,
             suffix: suffix,
             clearLabel: clearLabel,
             onTap: onTap,
             onTapOutside: onTapOutside,
             onFocusChange: onFocusChange,
             groupId: groupId,
             keyboardAppearance: keyboardAppearance,
             contextMenuBuilder: contextMenuBuilder,
             style: style,
           );
           if (inForm) {
             return PrismFormRow(
               leading: leading,
               label: rowLabel,
               error: field.errorText,
               style: formStyle,
               child: editor,
             );
           }
           final error = field.errorText;
           if (error == null) return editor;
           final colors = PrismTheme.colorsOf(context);
           final appearance = resolvePrismFormStyle(context, formStyle);
           return Column(
             mainAxisSize: MainAxisSize.min,
             crossAxisAlignment: CrossAxisAlignment.stretch,
             children: [
               editor,
               Padding(
                 padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 0),
                 child: Text(
                   error,
                   style: prismTextStyle(
                     context,
                     TextStyle(fontSize: 13, color: colors.red),
                   ).merge(appearance.errorStyle),
                 ),
               ),
             ],
           );
         },
       );

  /// Borrowed editor controller; null uses an owned controller.
  final TextEditingController? controller;

  @override
  FormFieldState<String> createState() => _PrismTextFormFieldState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<TextEditingController>(
        'controller',
        controller,
        defaultValue: null,
      ),
    );
  }
}

class _PrismTextFormFieldState extends FormFieldState<String> {
  TextEditingController? _owned;

  PrismTextFormField get _field => widget as PrismTextFormField;

  TextEditingController get _effective => _field.controller ?? _owned!;

  @override
  void initState() {
    super.initState();
    if (_field.controller == null) {
      _owned = TextEditingController(text: widget.initialValue);
    } else {
      _field.controller!.addListener(_fromController);
    }
  }

  @override
  void didUpdateWidget(PrismTextFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == _field.controller) return;
    oldWidget.controller?.removeListener(_fromController);
    _field.controller?.addListener(_fromController);
    if (oldWidget.controller != null && _field.controller == null) {
      _owned = TextEditingController.fromValue(oldWidget.controller!.value);
    }
    if (_field.controller != null) {
      setValue(_field.controller!.text);
      _owned?.dispose();
      _owned = null;
    }
  }

  @override
  void didChange(String? value) {
    super.didChange(value);
    if (_effective.text != value) _effective.text = value ?? '';
  }

  @override
  void reset() {
    _effective.text = widget.initialValue ?? '';
    super.reset();
  }

  void _fromController() {
    if (_effective.text != value) didChange(_effective.text);
  }

  @override
  void dispose() {
    _field.controller?.removeListener(_fromController);
    _owned?.dispose();
    super.dispose();
  }
}
