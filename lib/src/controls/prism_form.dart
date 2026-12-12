import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_form_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Marks descendants as rows of a grouped form section.
@internal
class PrismFormScope extends InheritedWidget {
  /// Creates a scope carrying the resolved section [style].
  const new({
    super.key,
    required this.style,
    required super.child,
    this.inRow = false,
  });

  /// Resolved section appearance.
  final PrismFormStyle style;

  /// Whether a row already supplies padding and height.
  final bool inRow;

  /// Returns the enclosing form scope, if any.
  static PrismFormScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismFormScope>();

  @override
  bool updateShouldNotify(PrismFormScope oldWidget) =>
      style != oldWidget.style || inRow != oldWidget.inRow;
}

abstract final class _NativeForm {
  static const sectionMargin = 20.0;
  static const sectionCornerRadius = 26.0;
  static const rowMinHeight = 52.0;
  static const rowContentInset = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 15,
  );
  static const separatorInset = 20.0;
  static const headerRowPadding = EdgeInsetsDirectional.fromSTEB(
    20,
    10,
    20,
    10,
  );
  static const footerRowPadding = EdgeInsetsDirectional.fromSTEB(20, 8, 20, 5);
  static const headerlessGap = 35.0;
}

PrismFormStyle _resolve(
  BuildContext context,
  PrismFormStyle? local, [
  PrismFormStyle? scoped,
]) => (scoped ?? PrismTheme.of(context).form ?? const PrismFormStyle())
    .merge(local)
    .resolve(PrismColorResolver.of(context));

Color _separatorColor(PrismColors colors) =>
    colors.brightness == Brightness.dark
    ? const Color.from(
        alpha: .5,
        red: 84 / 255,
        green: 84 / 255,
        blue: 88 / 255,
      )
    : const Color.from(
        alpha: .12,
        red: 60 / 255,
        green: 60 / 255,
        blue: 67 / 255,
      );

typedef _Section = ({
  PrismFormStyle style,
  EdgeInsetsGeometry margin,
  Radius radius,
  Color background,
  Widget top,
  Widget? footer,
  Widget? separator,
});

_Section _section(
  BuildContext context,
  PrismFormStyle? local,
  Widget? header,
  Widget? footer,
) {
  final colors = PrismTheme.colorsOf(context);
  final style = _resolve(context, local);
  final secondary = prismTextStyle(
    context,
    TextStyle(color: colors.secondaryLabel),
  );
  return (
    style: style,
    margin:
        style.margin ??
        const EdgeInsets.symmetric(horizontal: _NativeForm.sectionMargin),
    radius: Radius.circular(
      style.cornerRadius ?? _NativeForm.sectionCornerRadius,
    ),
    background:
        style.backgroundColor ??
        (colors.brightness == Brightness.dark
            ? const Color(0xFF1C1C1E)
            : const Color(0xFFFFFFFF)),
    top: header == null
        ? SizedBox(height: style.sectionSpacing ?? _NativeForm.headerlessGap)
        : Padding(
            padding: _NativeForm.headerRowPadding,
            child: DefaultTextStyle.merge(
              style: secondary
                  .copyWith(fontSize: 17, fontWeight: FontWeight.w600)
                  .merge(style.headerStyle),
              child: header,
            ),
          ),
    footer: footer == null
        ? null
        : Padding(
            padding: _NativeForm.footerRowPadding,
            child: DefaultTextStyle.merge(
              style: secondary
                  .copyWith(fontSize: 13, height: 1.3)
                  .merge(style.footerStyle),
              child: footer,
            ),
          ),
    separator: style.showSeparators ?? true
        ? Padding(
            padding: EdgeInsets.symmetric(
              horizontal: style.separatorInset ?? _NativeForm.separatorInset,
            ),
            child: SizedBox(
              height: 1 / MediaQuery.devicePixelRatioOf(context),
              child: ColoredBox(
                color: style.separatorColor ?? _separatorColor(colors),
              ),
            ),
          )
        : null,
  );
}

/// An inset grouped section of form rows with an optional header and footer.
///
/// {@category Controls}
class PrismFormSection extends StatelessWidget {
  /// Creates a grouped section from [children].
  const new({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.style,
  });

  /// Rows separated by hairlines.
  final List<Widget> children;

  /// Content above the section, typically a short title.
  final Widget? header;

  /// Explanatory content below the section.
  final Widget? footer;

  /// Visual overrides merged over the form theme.
  final PrismFormStyle? style;

  @override
  Widget build(BuildContext context) {
    final section = _section(context, style, header, footer);
    return PrismFormScope(
      style: section.style,
      child: Padding(
        padding: section.margin,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section.top,
            ClipRSuperellipse(
              borderRadius: BorderRadius.all(section.radius),
              child: ColoredBox(
                color: section.background,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < children.length; index++) ...[
                      if (index > 0) ?section.separator,
                      children[index],
                    ],
                  ],
                ),
              ),
            ),
            ?section.footer,
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<PrismFormStyle>('style', style, defaultValue: null),
    );
  }
}

/// A [PrismFormSection] for a [CustomScrollView] that builds rows lazily.
///
/// {@category Controls}
class PrismSliverFormSection extends StatelessWidget {
  /// Creates a grouped section of [itemCount] rows built by [itemBuilder].
  const new({
    super.key,
    required this.itemBuilder,
    required this.itemCount,
    this.header,
    this.footer,
    this.style,
  }) : assert(itemCount >= 0, 'Item count must be non-negative.');

  /// Builds the row at an index, only once it nears the viewport.
  final IndexedWidgetBuilder itemBuilder;

  /// Number of rows.
  final int itemCount;

  /// Content above the section, typically a short title.
  final Widget? header;

  /// Explanatory content below the section.
  final Widget? footer;

  /// Visual overrides merged over the form theme.
  final PrismFormStyle? style;

  @override
  Widget build(BuildContext context) {
    final section = _section(context, style, header, footer);
    Widget row(BuildContext context, int index) {
      final first = index == 0;
      final last = index == itemCount - 1;
      return ClipRSuperellipse(
        borderRadius: BorderRadius.vertical(
          top: first ? section.radius : Radius.zero,
          bottom: last ? section.radius : Radius.zero,
        ),
        clipBehavior: first || last ? Clip.antiAlias : Clip.none,
        child: itemBuilder(context, index),
      );
    }

    return PrismFormScope(
      style: section.style,
      child: SliverPadding(
        padding: section.margin,
        sliver: SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(child: section.top),
            DecoratedSliver(
              decoration: ShapeDecoration(
                color: section.background,
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(section.radius),
                ),
              ),
              sliver: switch (section.separator) {
                final separator? => SliverList.separated(
                  itemCount: itemCount,
                  itemBuilder: row,
                  separatorBuilder: (_, _) => separator,
                ),
                null => SliverList.builder(
                  itemCount: itemCount,
                  itemBuilder: row,
                ),
              },
            ),
            if (section.footer case final footer?)
              SliverToBoxAdapter(child: footer),
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('itemCount', itemCount))
      ..add(
        DiagnosticsProperty<PrismFormStyle>('style', style, defaultValue: null),
      );
  }
}

/// A form row; without [child] it is one accessibility element.
///
/// {@category Controls}
class PrismFormRow extends StatelessWidget {
  /// Creates a row; [child] fills the space after the label.
  const new({
    super.key,
    this.leading,
    this.label,
    this.child,
    this.trailing,
    this.error,
    this.onTap,
    this.style,
  });

  /// Widget before the label, such as an icon.
  final Widget? leading;

  /// Row title.
  final Widget? label;

  /// Main content, such as a text field or a value.
  final Widget? child;

  /// Widget pinned to the trailing edge, such as a switch.
  final Widget? trailing;

  /// Validation message displayed under the content.
  final String? error;

  /// Called when the row is tapped; null leaves the row inert.
  final VoidCallback? onTap;

  /// Visual overrides merged over the enclosing section and form theme.
  final PrismFormStyle? style;

  static const _contentGap = 12.0;

  static Widget _label(Widget label, TextStyle base, PrismFormStyle style) =>
      DefaultTextStyle.merge(style: base.merge(style.labelStyle), child: label);

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
    final scope = PrismFormScope.maybeOf(context);
    final appearance = _resolve(context, style, scope?.style);
    final base = prismTextStyle(
      context,
      TextStyle(fontSize: 17, color: colors.label),
    );
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final segments = [
          ?leading,
          if (label case final label?)
            if (child == null)
              Expanded(child: _label(label, base, appearance))
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * .6,
                ),
                child: _label(label, base, appearance),
              ),
          if (child != null || label == null)
            Expanded(
              child: DefaultTextStyle.merge(
                style: base.copyWith(color: colors.secondaryLabel),
                textAlign: label == null ? TextAlign.start : TextAlign.end,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ?trailing,
        ];
        return Row(
          children: [
            for (final (index, segment) in segments.indexed) ...[
              if (index > 0) const SizedBox(width: _contentGap),
              segment,
            ],
          ],
        );
      },
    );
    final row = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: appearance.rowMinHeight ?? _NativeForm.rowMinHeight,
      ),
      child: Padding(
        padding: appearance.rowPadding ?? _NativeForm.rowContentInset,
        child: error == null
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: 1,
                child: content,
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      error!,
                      style: base
                          .copyWith(fontSize: 13, color: colors.red)
                          .merge(appearance.errorStyle),
                    ),
                  ),
                ],
              ),
      ),
    );
    final scoped = PrismFormScope(style: appearance, inRow: true, child: row);
    final tap = onTap;
    final element = tap == null
        ? scoped
        : Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tap,
              child: scoped,
            ),
          );
    return child == null ? MergeSemantics(child: element) : element;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('error', error, defaultValue: null))
      ..add(ObjectFlagProperty<VoidCallback>.has('onTap', onTap))
      ..add(
        DiagnosticsProperty<PrismFormStyle>('style', style, defaultValue: null),
      );
  }
}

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
    EdgeInsets scrollPadding = const EdgeInsets.all(20),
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
             scrollPadding: scrollPadding,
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
           final appearance = _resolve(context, formStyle);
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
