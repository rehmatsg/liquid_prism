import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/color_picker_bridge.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/controls/prism_color_well_style.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Well geometry, pending a native `UIColorWell` capture.
@internal
abstract final class NativeColorWell {
  static const double size = 28;
  static const double ringWidth = 3;
  static const double ringGap = 2;
  static const double checkerSquare = 4;
  static const Color checkerLight = Color(0xFFFFFFFF);
  static const Color checkerDark = Color(0xFFCCCCCC);
  static const List<Color> hues = [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];
}

/// A color swatch that opens the native iOS color picker.
///
/// {@category Controls}
class PrismColorWell extends StatefulWidget {
  /// Creates a well showing [color]; a null [onChanged] disables it.
  const new({
    super.key,
    required this.color,
    required this.onChanged,
    this.onChangeEnd,
    this.supportsAlpha = true,
    this.title,
    this.label,
    this.onFallback,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  });

  /// The color shown in the well and selected when the picker opens.
  final Color color;

  /// Called with each selection while the picker is up.
  final ValueChanged<Color>? onChanged;

  /// Called with the final selection when the picker closes.
  final ValueChanged<Color>? onChangeEnd;

  /// Whether the picker offers an opacity slider.
  final bool supportsAlpha;

  /// Title shown at the top of the picker.
  final String? title;

  /// Accessible name; defaults to [title], then a localized generic name.
  final String? label;

  /// Runs on tap without the native picker; off iOS, null disables the well.
  final VoidCallback? onFallback;

  /// Local geometry overrides merged over the theme's.
  final PrismColorWellStyle? style;

  /// Optional focus node for keyboard focus.
  final FocusNode? focusNode;

  /// Whether this well requests focus on mount.
  final bool autofocus;

  /// Called when keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// Pointer cursor; null defers to the cursor of the region behind it.
  final MouseCursor? mouseCursor;

  @override
  State<PrismColorWell> createState() => _PrismColorWellState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('color', color))
      ..add(
        FlagProperty(
          'supportsAlpha',
          value: supportsAlpha,
          ifFalse: 'opaque only',
        ),
      )
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(ObjectFlagProperty<ValueChanged<Color>>.has('onChanged', onChanged))
      ..add(
        ObjectFlagProperty<ValueChanged<Color>>.has('onChangeEnd', onChangeEnd),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onFallback', onFallback))
      ..add(
        DiagnosticsProperty<PrismColorWellStyle>(
          'style',
          style,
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
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        ObjectFlagProperty<ValueChanged<bool>>.has(
          'onFocusChange',
          onFocusChange,
        ),
      )
      ..add(
        DiagnosticsProperty<MouseCursor>(
          'mouseCursor',
          mouseCursor,
          defaultValue: null,
        ),
      );
  }
}

class _PrismColorWellState extends State<PrismColorWell> {
  ColorPickerEngine get _picker => ColorPickerEngine.instance;

  final GlobalKey _swatch = GlobalKey();

  Future<void> _present() async {
    final presented = await _picker.present(
      owner: context,
      color: widget.color,
      supportsAlpha: widget.supportsAlpha,
      title: widget.title,
      anchor: .rect(globalBoundsOf(_swatch.currentContext!) ?? Rect.zero),
      appearance: PrismTheme.brightnessOf(context),
      onChanged: _changed,
      onDismissed: _dismissed,
    );
    if (!presented && mounted) widget.onFallback?.call();
  }

  void _changed(Color color) {
    if (mounted) widget.onChanged?.call(color);
  }

  void _dismissed(Color color) {
    if (mounted) widget.onChangeEnd?.call(color);
  }

  @override
  void didUpdateWidget(PrismColorWell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null) _picker.dismissFor(context);
  }

  @override
  void dispose() {
    _picker.dismissFor(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style =
        (PrismTheme.of(context).colorWell ?? const PrismColorWellStyle()).merge(
          widget.style,
        );
    final enabled =
        widget.onChanged != null &&
        (ColorPickerPlatform.instance.isAvailable || widget.onFallback != null);
    final localizations = PrismLocalizations.of(context);
    return MergeSemantics(
      child: Semantics(
        value: localizations.colorWellValue(widget.color),
        child: PrismPressable(
          label: widget.label ?? widget.title ?? localizations.colorWellLabel,
          onPressed: enabled ? _present : null,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onFocusChange: widget.onFocusChange,
          mouseCursor: widget.mouseCursor,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: NativeControl.hitExtent,
              minHeight: NativeControl.hitExtent,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ControlDisabled(
                enabled: enabled,
                child: SizedBox.square(
                  key: _swatch,
                  dimension: style.size ?? NativeColorWell.size,
                  child: CustomPaint(
                    painter: _ColorWellPainter(
                      color: widget.color,
                      ringWidth: style.ringWidth ?? NativeColorWell.ringWidth,
                      ringGap: style.ringGap ?? NativeColorWell.ringGap,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorWellPainter extends CustomPainter {
  const new({
    required this.color,
    required this.ringWidth,
    required this.ringGap,
  });

  final Color color;
  final double ringWidth;
  final double ringGap;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    if (ringWidth > 0) {
      canvas.drawCircle(
        center,
        outer - ringWidth / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth
          ..shader = const SweepGradient(
            colors: NativeColorWell.hues,
            transform: GradientRotation(-math.pi / 2),
          ).createShader(Rect.fromCircle(center: center, radius: outer)),
      );
    }
    final radius = outer - ringWidth - ringGap;
    if (radius <= 0) return;
    final swatch = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..save()
      ..clipPath(Path()..addOval(swatch));
    if (color.a < 1) _paintChecker(canvas, swatch);
    canvas
      ..drawRect(swatch, Paint()..color = color)
      ..restore();
  }

  void _paintChecker(Canvas canvas, Rect rect) {
    const square = NativeColorWell.checkerSquare;
    canvas.drawRect(rect, Paint()..color = NativeColorWell.checkerLight);
    final dark = Paint()..color = NativeColorWell.checkerDark;
    final columns = (rect.width / square).ceil();
    final rows = (rect.height / square).ceil();
    for (var row = 0; row < rows; row++) {
      for (var column = row.isEven ? 1 : 0; column < columns; column += 2) {
        canvas.drawRect(
          Rect.fromLTWH(
            rect.left + column * square,
            rect.top + row * square,
            square,
            square,
          ),
          dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ColorWellPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.ringWidth != ringWidth ||
      oldDelegate.ringGap != ringGap;
}
