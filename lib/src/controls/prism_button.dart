import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_selection.dart';
import 'package:liquid_prism/src/core/diagnostics.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_region.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/rendering/surface_content.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

export 'prism_button_style.dart' show PrismButtonRole, PrismButtonVariant;

/// A glass or flat action with text, icons, loading, and native menus.
///
/// Defaults to [PrismButtonVariant.regular] glass with label-colored content,
/// intrinsic sizing, and size-adaptive press growth. Pass `onPressed: null`
/// (or `enabled: false`) to disable interaction.
///
/// ```dart
/// PrismButton(
///   label: 'Save',
///   variant: PrismButtonVariant.prominent,
///   onPressed: save,
/// )
/// ```
///
/// {@category Controls}
class PrismButton extends StatefulWidget {
  /// Creates an action with generated or custom content.
  const new({
    super.key,
    required this.onPressed,
    this.label,
    this.child,
    Widget? icon,
    this.trailingIcon,
    this.enabled = true,
    this.onLongPress,
    this.isLoading = false,
    this.autoLoading = false,
    this.role,
    this.selected = false,
    this.semanticLabel,
    this.variant,
    this.size,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : assert(
         child == null || icon == null,
         'Child and icon are mutually exclusive.',
       ),
       assert(
         label != null || (child != null && semanticLabel != null),
         'A button needs a label, or a child and a semanticLabel.',
       ),
       assert(
         child == null || trailingIcon == null,
         'Child and trailingIcon are mutually exclusive.',
       ),
       icon =
           icon ??
           (child == null && role == PrismButtonRole.close
               ? const PrismCloseGlyph()
               : null),
       _iconOnly = false,
       _toggle = false,
       onChanged = null,
       menu = null,
       onSelected = null;

  /// Creates an icon-only action; the close role supplies its icon.
  const new icon({
    super.key,
    required this.onPressed,
    required String this.label,
    Widget? icon,
    this.enabled = true,
    this.onLongPress,
    this.isLoading = false,
    this.autoLoading = false,
    this.role,
    this.selected = false,
    this.semanticLabel,
    this.variant,
    this.size,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : assert(
         icon != null || role == PrismButtonRole.close,
         'Icon is required unless the role is close.',
       ),
       icon = icon ?? const PrismCloseGlyph(),
       child = null,
       trailingIcon = null,
       _iconOnly = true,
       _toggle = false,
       onChanged = null,
       menu = null,
       onSelected = null;

  /// Creates a button that opens a native menu, or runs [primaryAction] on tap.
  ///
  /// With a [primaryAction], a tap runs it and a long press opens the menu.
  const new menu({
    super.key,
    required PrismMenu this.menu,
    this.label,
    this.child,
    Widget? icon,
    this.trailingIcon,
    this.onSelected,
    VoidCallback? primaryAction,
    this.enabled = true,
    this.isLoading = false,
    this.role,
    this.selected = false,
    this.semanticLabel,
    this.variant,
    this.size,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : assert(
         child == null || icon == null,
         'Child and icon are mutually exclusive.',
       ),
       assert(
         label != null || (child != null && semanticLabel != null),
         'A button needs a label, or a child and a semanticLabel.',
       ),
       assert(
         child == null || trailingIcon == null,
         'Child and trailingIcon are mutually exclusive.',
       ),
       icon =
           icon ??
           (child == null && role == PrismButtonRole.close
               ? const PrismCloseGlyph()
               : null),
       _iconOnly = false,
       _toggle = false,
       onChanged = null,
       onPressed = primaryAction,
       onLongPress = null,
       autoLoading = false;

  /// Creates an on/off button: regular glass when off, prominent when on.
  const new toggle({
    super.key,
    required this.selected,
    required this.onChanged,
    this.label,
    this.child,
    this.icon,
    this.trailingIcon,
    this.enabled = true,
    this.onLongPress,
    this.isLoading = false,
    this.role,
    this.semanticLabel,
    this.size,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : assert(
         child == null || icon == null,
         'Child and icon are mutually exclusive.',
       ),
       assert(
         label != null || (child != null && semanticLabel != null),
         'A button needs a label, or a child and a semanticLabel.',
       ),
       assert(
         child == null || trailingIcon == null,
         'Child and trailingIcon are mutually exclusive.',
       ),
       variant = selected
           ? PrismButtonVariant.prominent
           : PrismButtonVariant.regular,
       _iconOnly = false,
       _toggle = true,
       onPressed = null,
       autoLoading = false,
       menu = null,
       onSelected = null;

  /// Tap action, or a menu button's primary action; null disables an action.
  final FutureOr<void> Function()? onPressed;

  /// Long-press action, ignored while disabled or loading.
  final VoidCallback? onLongPress;

  /// Visible label and default accessible name; a [child] with a
  /// [semanticLabel] can stand in for it.
  final String? label;

  /// Custom content replacing the generated label and icons.
  final Widget? child;

  /// Leading icon for generated content.
  final Widget? icon;

  /// Trailing icon for generated content.
  final Widget? trailingIcon;

  /// Whether the button can activate.
  final bool enabled;

  /// Whether to show progress and ignore activation.
  final bool isLoading;

  /// Whether to show progress while the returned future is pending.
  final bool autoLoading;

  /// What this action does; sets its default look and glyph.
  final PrismButtonRole? role;

  /// Accessible name overriding [label]; required for a [child] without one.
  final String? semanticLabel;

  /// Material treatment overriding the resolved style.
  final PrismButtonVariant? variant;

  /// Size preset overriding the resolved style.
  final PrismControlSize? size;

  /// Visual overrides merged over the component theme.
  final PrismButtonStyle? style;

  /// Whether accessibility reports this button as selected, or a toggle is on.
  final bool selected;

  /// Proposes the opposite of [selected] for a toggle button; null disables it.
  final ValueChanged<bool>? onChanged;

  /// Borrowed focus node; the caller retains ownership.
  final FocusNode? focusNode;

  /// Whether to request focus when mounted.
  final bool autofocus;

  /// Callback for changes to keyboard focus.
  final ValueChanged<bool>? onFocusChange;

  /// Cursor shown while hovering over the button.
  final MouseCursor? mouseCursor;

  /// Native menu presented by the menu constructor.
  final PrismMenu? menu;

  /// Callback with the native menu result after dismissal.
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
  final ValueChanged<Object?>? onSelected;
  final bool _iconOnly;
  final bool _toggle;

  @override
  State<PrismButton> createState() => _PrismButtonState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null))
      ..add(EnumProperty('variant', variant))
      ..add(EnumProperty('size', size))
      ..add(DiagnosticsProperty<PrismButtonStyle>('style', style))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(FlagProperty('isLoading', value: isLoading, ifTrue: 'loading'))
      ..add(
        FlagProperty('autoLoading', value: autoLoading, ifTrue: 'autoLoading'),
      )
      ..add(EnumProperty('role', role))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..addCallback('onPressed', onPressed)
      ..addCallback('onLongPress', onLongPress)
      ..addCallback('onChanged', onChanged)
      ..addOptional('menu', menu)
      ..addCallback('onSelected', onSelected)
      ..addFocusProperties(
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
      );
  }
}

@internal
typedef PrismProminentLook = ({
  PrismGlass glass,
  Color foreground,
  bool disabledProminent,
});

@internal
PrismProminentLook prismProminentLook(
  BuildContext context, {
  required PrismGlass base,
  required bool enabled,
  Color? tintColor,
  Color? foregroundColor,
  bool destructive = false,
}) {
  final resolver = PrismColorResolver.of(context);
  final colors = PrismTheme.colorsOf(context);
  final tint = resolver.maybe(tintColor);
  final native = tint == null && base.tintColor == null;
  return (
    glass: tint != null
        ? base.tint(tint)
        : native
        ? base.tint(destructive ? colors.red : PrismTheme.tintOf(context))
        : base,
    foreground: !enabled
        ? colors.disabledLabel
        : resolver.maybe(foregroundColor) ??
              (resolver.highContrast && resolver.dark
                  ? const Color(0xFF000000)
                  : const Color(0xFFFFFFFF)),
    disabledProminent: !enabled && native,
  );
}

class _PrismButtonState extends State<PrismButton> {
  int _pending = 0;

  bool get _loading => widget.isLoading || _pending > 0;

  static void _ignore() {}

  void _activate() {
    if (widget.onChanged case final toggle?) return toggle(!widget.selected);
    final result = widget.onPressed!();
    if (!widget.autoLoading || result is! Future<void>) return;
    setState(() => _pending++);
    unawaited(
      result.whenComplete(() {
        if (mounted) setState(() => _pending--);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = PrismTheme.of(context);
    final resolver = PrismColorResolver.of(context);
    final appearance = (theme.button ?? const PrismButtonStyle())
        .merge(widget.style)
        .resolve(resolver);
    final role = widget.role;
    final variant =
        widget.variant ??
        (role == PrismButtonRole.confirm
            ? PrismButtonVariant.prominent
            : null) ??
        appearance.variant ??
        PrismButtonVariant.regular;
    final metrics = _ButtonMetrics.resolve(
      widget.size ?? appearance.size ?? PrismControlSize.large,
    );
    final menu = widget.menu;
    final enabled =
        widget.enabled &&
        (menu != null || widget.onPressed != null || widget.onChanged != null);
    final loading = _loading;
    VoidCallback? action(VoidCallback activate) =>
        !enabled ? null : (loading ? _ignore : activate);
    VoidCallback? longPress(VoidCallback? handler) =>
        !enabled || loading || handler == null
        ? null
        : () {
            dispatchPrismHaptic(
              context,
              const PrismHapticEvent(
                PrismHapticComponent.button,
                PrismHapticKind.longPress,
              ),
            );
            handler();
          };
    final alignment = appearance.alignment ?? Alignment.center;
    final bounds = BoxConstraints(
      minWidth:
          appearance.minimumSize?.width ??
          (widget._iconOnly ? metrics.iconExtent : 0),
      minHeight:
          appearance.minimumSize?.height ??
          (widget._iconOnly ? metrics.iconExtent : 0),
      maxWidth: appearance.maximumSize?.width ?? double.infinity,
      maxHeight: appearance.maximumSize?.height ?? double.infinity,
    );
    final body = _body(
      appearance,
      variant,
      metrics,
      alignment,
      enabled: enabled,
      loading: loading,
    );

    Widget button(
      VoidCallback? onPressed,
      VoidCallback? onLongPress, [
      double? fillWidth,
    ]) => PrismPressable.glass(
      label: widget.semanticLabel ?? widget.label ?? '',
      semanticValue: loading
          ? PrismLocalizations.of(context).loadingButtonValue
          : null,
      motion: appearance.motion,
      selected: widget.selected,
      toggled: widget._toggle ? widget.selected : null,
      onPressed: onPressed,
      onLongPress: onLongPress,
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onFocusChange: widget.onFocusChange,
      mouseCursor: widget.mouseCursor,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: NativeControl.hitExtent,
          minHeight: NativeControl.hitExtent,
        ),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          alignment: alignment,
          child: ConstrainedBox(
            constraints: fillWidth == null
                ? bounds
                : bounds.tighten(width: fillWidth),
            child: body,
          ),
        ),
      ),
    );
    Widget sized(VoidCallback? onPressed, VoidCallback? onLongPress) =>
        appearance.sizing != PrismButtonSizing.fill
        ? button(onPressed, onLongPress)
        : LayoutBuilder(
            builder: (context, constraints) => button(
              onPressed,
              onLongPress,
              constraints.hasBoundedWidth ? constraints.maxWidth : null,
            ),
          );
    if (menu == null) {
      return sized(action(_activate), longPress(widget.onLongPress));
    }
    final primary = widget.onPressed != null;
    return PrismMenuRegion.builder(
      menu: menu,
      anchor: .triggerRect,
      trigger: !primary
          ? .tap
          : enabled && !loading
          ? .longPress
          : null,
      onSelected: widget.onSelected,
      builder: (_, show) => primary
          ? sized(action(_activate), longPress(show))
          : sized(action(show), null),
    );
  }

  Widget _body(
    PrismButtonStyle appearance,
    PrismButtonVariant variant,
    _ButtonMetrics metrics,
    AlignmentGeometry alignment, {
    required bool enabled,
    required bool loading,
  }) {
    final theme = PrismTheme.of(context);
    final resolver = PrismColorResolver.of(context);
    final colors = PrismTheme.colorsOf(context);
    final destructive = widget.role == PrismButtonRole.destructive;
    final local = widget.style;
    final directForeground = resolver.maybe(
      local?.foregroundColor ?? local?.textStyle?.color,
    );
    final themedForeground = resolver.maybe(
      theme.button?.foregroundColor ?? theme.button?.textStyle?.color,
    );
    final base = appearance.glass ?? theme.glass ?? PrismGlass.regular;
    final themedTint = destructive ? null : theme.button?.tintColor;
    final tintColor = resolver.maybe(local?.tintColor ?? themedTint);
    final prominent = variant == PrismButtonVariant.prominent
        ? prismProminentLook(
            context,
            base: base,
            enabled: enabled,
            tintColor: tintColor,
            foregroundColor: directForeground ?? themedForeground,
            destructive: destructive,
          )
        : null;
    final glass = switch (variant) {
      PrismButtonVariant.regular =>
        tintColor != null ? base.tint(tintColor) : base,
      PrismButtonVariant.prominent => prominent!.glass,
      _ => null,
    };
    final tint = tintColor ?? (destructive ? colors.red : null);
    final foreground =
        prominent?.foreground ??
        (!enabled
            ? colors.disabledLabel
            : directForeground ??
                  switch (variant) {
                    PrismButtonVariant.bordered ||
                    PrismButtonVariant.borderless =>
                      (destructive ? null : themedForeground) ??
                          tint ??
                          PrismTheme.tintOf(context),
                    PrismButtonVariant.inset =>
                      (destructive ? null : themedForeground) ??
                          tint ??
                          colors.label,
                    _ =>
                      destructive
                          ? colors.red
                          : themedForeground ?? colors.label,
                  });
    final fill = variant != PrismButtonVariant.bordered
        ? null
        : NativeButton.borderedFill(colors, enabled ? tint : null);
    final iconSize =
        appearance.iconSize ??
        (widget.child != null
            ? null
            : widget._iconOnly
            ? metrics.iconSize
            : metrics.fontSize);
    final content = _content(appearance);
    final shown = Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: loading ? 0 : 1, child: content),
        if (loading)
          appearance.loadingIndicator ??
              _PrismActivityIndicator(
                size: widget._iconOnly ? metrics.iconSize : metrics.fontSize,
              ),
      ],
    );
    final face = Padding(
      padding: appearance.padding ?? metrics.padding(widget._iconOnly),
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        alignment: alignment,
        child: DefaultTextStyle.merge(
          style: prismTextStyle(
            context,
            TextStyle(fontSize: metrics.fontSize, fontWeight: FontWeight.w400),
          ).merge(appearance.textStyle).copyWith(color: foreground),
          child: IconTheme.merge(
            data: IconThemeData(color: foreground, size: iconSize),
            child: shown,
          ),
        ),
      ),
    );
    final shape =
        appearance.shape ?? (widget._iconOnly ? PrismShape.circle : null);
    if (glass != null) {
      return RawPrismSurface(
        glass: glass.interactive(false),
        shape: shape,
        optics: appearance.optics,
        blur: appearance.blur,
        role: PrismRole.button,
        disabledProminent: prominent?.disabledProminent ?? false,
        child: face,
      );
    }
    final outline = shape ?? theme.shape ?? PrismShape.capsule;
    return variant == PrismButtonVariant.inset
        ? _InsetButtonFace(shape: outline, blur: appearance.blur, child: face)
        : _FlatButtonFace(fill: fill, shape: outline, child: face);
  }

  Widget _content(PrismButtonStyle appearance) {
    final main = _labelAndIcon(appearance);
    final trailing = widget.trailingIcon;
    if (trailing == null) return main;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: main),
        SizedBox(width: appearance.spacing ?? 8),
        trailing,
      ],
    );
  }

  Widget _labelAndIcon(PrismButtonStyle appearance) {
    if (widget.child case final child?) return child;
    final icon = widget.icon;
    if (widget._iconOnly) return icon!;
    final text = Text(
      widget.label ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (icon == null) return text;
    final placement = appearance.labelPlacement ?? PrismLabelPlacement.trailing;
    final vertical =
        placement == PrismLabelPlacement.above ||
        placement == PrismLabelPlacement.below;
    final labelFirst =
        placement == PrismLabelPlacement.leading ||
        placement == PrismLabelPlacement.above;
    final labelWidget = vertical ? text : Flexible(child: text);
    final gap = appearance.spacing ?? 8;
    final children = <Widget>[
      if (labelFirst) labelWidget else icon,
      SizedBox(width: vertical ? 0 : gap, height: vertical ? gap : 0),
      if (labelFirst) icon else labelWidget,
    ];
    return Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

@internal
abstract final class NativeButton {
  static const pressedOpacity = .5;

  static double heldOpacity(BuildContext context) =>
      1 -
      (1 - pressedOpacity) *
          (PrismPressFeedback.of(context) / NativeMotion.buttonGlowOpacity);

  static Color borderedFill(PrismColors colors, Color? tint) => tint == null
      ? colors.tertiarySystemFill
      : tint.withValues(alpha: tint.a * colors.tertiarySystemFill.a);
}

class _FlatButtonFace extends StatelessWidget {
  const new({required this.fill, required this.shape, required this.child});

  final Color? fill;
  final PrismShape shape;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fill = this.fill;
    return Opacity(
      opacity: NativeButton.heldOpacity(context),
      child: fill == null
          ? child
          : CustomPaint(painter: _ShapeFill(shape, fill), child: child),
    );
  }
}

class _InsetButtonFace extends StatelessWidget {
  const new({required this.shape, required this.blur, required this.child});

  final PrismShape shape;
  final double? blur;
  final Widget child;

  @override
  Widget build(BuildContext context) => PrismStretchBox(
    held: PrismPressFeedback.stretchOf(context),
    geometry: null,
    presence: null,
    child: PrismSelection(
      selected: true,
      shape: shape,
      blur:
          blur ??
          FrostPass.selectionSigmaOver(
            PrismSurfaceContent.frostOf(context) ?? 0,
          ),
      child: Opacity(
        opacity: prismReducedMotionOf(context)
            ? NativeButton.heldOpacity(context)
            : 1,
        child: child,
      ),
    ),
  );
}

class _ShapeFill extends CustomPainter {
  const new(this.shape, this.color);

  final PrismShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawPath(shape.path(size), Paint()..color = color);

  @override
  bool shouldRepaint(_ShapeFill old) =>
      old.shape != shape || old.color != color;
}

class _PrismActivityIndicator extends StatefulWidget {
  const new({required this.size});

  final double size;

  @override
  State<_PrismActivityIndicator> createState() =>
      _PrismActivityIndicatorState();
}

class _PrismActivityIndicatorState extends State<_PrismActivityIndicator>
    with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    excludeSemantics: true,
    child: SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(
        painter: _SpokesPainter(
          _spin,
          IconTheme.of(context).color ?? const Color(0xFF8E8E93),
        ),
      ),
    ),
  );
}

class _SpokesPainter extends CustomPainter {
  new(this.progress, this.color) : super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  static const _count = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..strokeWidth = radius * .22
      ..strokeCap = StrokeCap.round;
    final head = (progress.value * _count).floor();
    canvas.translate(size.width / 2, size.height / 2);
    for (var i = 0; i < _count; i++) {
      final age = (head - i) % _count;
      paint.color = color.withValues(alpha: color.a * (1 - age / _count * .8));
      canvas
        ..save()
        ..rotate(i * 2 * math.pi / _count)
        ..drawLine(
          Offset(0, -radius * .45),
          Offset(0, -radius + paint.strokeWidth / 2),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_SpokesPainter old) =>
      old.color != color || old.progress != progress;
}

class _ButtonMetrics {
  const new(
    this.fontSize,
    this.horizontal,
    this.vertical,
    this.iconSize,
    this.iconExtent,
  );
  factory resolve(PrismControlSize size) => switch (size) {
    PrismControlSize.mini ||
    PrismControlSize.small => const _ButtonMetrics(15, 10, 5, 16, 28),
    PrismControlSize.regular => const _ButtonMetrics(17, 12, 7, 18, 32),
    PrismControlSize.large ||
    PrismControlSize.extraLarge => const _ButtonMetrics(17, 20, 15, 24, 48),
  };

  final double fontSize;
  final double horizontal;
  final double vertical;
  final double iconSize;
  final double iconExtent;
  EdgeInsets padding(bool iconOnly) => iconOnly
      ? EdgeInsets.all((iconExtent - iconSize) / 2)
      : EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
}
