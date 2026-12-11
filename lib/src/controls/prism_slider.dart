import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/control_interaction.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/controls/prism_slider_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// A tick mark at a value of a `PrismSlider`.
@immutable
class PrismSliderTick with Diagnosticable {
  /// Creates a tick at [value], which must lie in the slider's range.
  const new(this.value);

  /// Value the tick marks, in the slider's range.
  final double value;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<double>('value', value));
  }

  @override
  bool operator ==(Object other) =>
      other is PrismSliderTick && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A parent-controlled slider with continuous endpoint fill blending.
class PrismSlider extends StatelessWidget {
  /// Creates a controlled slider over an inclusive numeric range.
  const new({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.neutralValue,
    this.enabledMin,
    this.enabledMax,
    this.ticks,
    this.snapsToTicks = false,
    this.minimumValueLabel,
    this.maximumValueLabel,
    this.onChangeStart,
    this.onChangeEnd,
    this.label,
    this.semanticFormatterCallback,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : assert(min <= max, 'Min must not exceed max.'),
       assert(
         value >= min && value <= max,
         'Value must be within min and max.',
       ),
       assert(
         divisions == null || divisions > 0,
         'Divisions must be positive.',
       ),
       assert(
         neutralValue == null || (neutralValue >= min && neutralValue <= max),
         'Neutral value must be within min and max.',
       ),
       assert(
         (enabledMin ?? min) >= min &&
             (enabledMax ?? max) <= max &&
             (enabledMin ?? min) <= (enabledMax ?? max),
         'The enabled range must be an ordered range within min and max.',
       ),
       assert(!snapsToTicks || ticks != null, 'Snapping needs ticks.');

  /// Parent-owned value within the inclusive slider range.
  final double value;

  /// Inclusive lower bound of the slider range.
  final double min;

  /// Inclusive upper bound of the slider range.
  final double max;

  /// Number of equal value divisions; null enables continuous input.
  final int? divisions;

  /// Value the fill grows from toward the thumb; null fills from [min].
  final double? neutralValue;

  /// Lowest value input can reach; the track below it stays visible but inert.
  final double? enabledMin;

  /// Highest value input can reach; the track above it stays visible but inert.
  final double? enabledMax;

  /// Tick marks drawn under the track instead of one per division.
  final List<PrismSliderTick>? ticks;

  /// Whether input only proposes tick values inside the enabled range.
  final bool snapsToTicks;

  /// Decorative widget before the track, on the leading side.
  final Widget? minimumValueLabel;

  /// Decorative widget after the track, on the trailing side.
  final Widget? maximumValueLabel;

  /// Proposes a value; null disables all input.
  final ValueChanged<double>? onChanged;

  /// Called when user input starts.
  final ValueChanged<double>? onChangeStart;

  /// Called when user input ends.
  final ValueChanged<double>? onChangeEnd;

  /// Accessible name for the slider.
  final String? label;

  /// Visual and motion overrides merged over the component theme.
  final PrismSliderStyle? style;

  /// Formats actual range values, including accessibility step previews.
  final String Function(double value)? semanticFormatterCallback;

  /// Optional focus node for keyboard focus.
  final FocusNode? focusNode;

  /// Whether the slider requests focus on mount.
  final bool autofocus;

  /// Called when keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// Pointer cursor; null defers to the cursor of the region behind it.
  final MouseCursor? mouseCursor;

  @override
  Widget build(BuildContext context) {
    final theme = PrismTheme.of(context);
    final appearance = (theme.slider ?? const PrismSliderStyle())
        .merge(style)
        .resolve(PrismColorResolver.of(context));
    final timing = (theme.controlMotion ?? const PrismControlMotion()).merge(
      appearance.motion,
    );
    final scale = appearance.scale ?? 1;
    final hitHeight = math.max<double>(
      44,
      (appearance.hitHeight ?? 44) * scale,
    );
    final trackHeight = (appearance.trackHeight ?? 6) * scale;
    final desiredThumb = (appearance.thumbSize ?? const Size(37, 24)) * scale;
    assert(
      desiredThumb.width > 0 && desiredThumb.height > 0,
      'Thumb dimensions must be positive.',
    );
    final heldScale = appearance.heldScale ?? 1.55;
    final colors = PrismTheme.colorsOf(context);
    double fraction(double value) =>
        max == min ? 0 : (value - min) / (max - min);
    final lower = max > min ? fraction(enabledMin ?? min) : 0.0;
    final upper = max > min ? fraction(enabledMax ?? max) : 1.0;
    bool reachable(double fraction) =>
        fraction >= lower - 1e-9 && fraction <= upper + 1e-9;
    final showsTicks =
        appearance.showTicks ??
        (ticks != null || NativeControl.sliderShowsTicks);
    final marks = switch ((ticks, divisions)) {
      (final ticks?, _) => [for (final tick in ticks) fraction(tick.value)],
      (null, final divisions?) when showsTicks => [
        for (var i = 0; i <= divisions; i++) i / divisions,
      ],
      _ => const <double>[],
    };
    assert(
      ticks?.every((tick) => tick.value >= min && tick.value <= max) ?? true,
      'Ticks must be within min and max.',
    );
    final stops = snapsToTicks
        ? (marks.where(reachable).toList()..sort())
        : null;
    assert(
      stops == null || stops.isNotEmpty,
      'Snapping needs a tick inside the enabled range.',
    );
    assert(
      stops != null ||
          divisions == null ||
          (lower * divisions! - 1e-9).ceil() <=
              (upper * divisions! + 1e-9).floor(),
      'The enabled range must contain a division value.',
    );
    final drawsTicks = showsTicks && marks.isNotEmpty;
    final tickDiameter = NativeControl.sliderTickDiameter * scale;
    final tickColor = appearance.tickColor ?? colors.opaqueSeparator;
    final neutral = neutralValue == null ? 0.0 : fraction(neutralValue!);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final enabled = onChanged != null && max > min;
    final feedback = appearance.haptics ?? true;
    final semanticRange = max == min ? 1 : max - min;
    double actual(double fraction) => min + fraction * (max - min);
    Widget slider(double width) {
      if (width <= 0) return const SizedBox.shrink();
      final thumb = desiredThumb * math.min(1, width / desiredThumb.width);
      final travel = width - thumb.width;
      final center = thumb.width / 2;
      double trackX(double fraction) {
        final edgeBlend =
            ((.02 - fraction) / .02).clamp(0.0, 1.0) +
            ((fraction - .98) / .02).clamp(0.0, 1.0);
        final centered = center + travel * fraction;
        return centered + (width * fraction - centered) * edgeBlend;
      }

      return SizedBox(
        width: width,
        height: hitHeight,
        child: ControlInteraction(
          value: fraction(value),
          continuous: true,
          steps: divisions,
          stops: stops,
          lower: lower,
          upper: upper,
          travel: math.max(travel, .001),
          motion: timing,
          label: label,
          focusNode: focusNode,
          autofocus: autofocus,
          onFocusChange: onFocusChange,
          mouseCursor: mouseCursor,
          semanticFormatter: semanticFormatterCallback == null
              ? null
              : (v) => semanticFormatterCallback!(actual(v)),
          semanticValue:
              semanticFormatterCallback?.call(value) ??
              '${((value - min) / semanticRange * 100).round()}%',
          onChanged: enabled ? (v) => onChanged!(actual(v)) : null,
          onChangeStart: onChangeStart == null
              ? null
              : (v) => onChangeStart!(actual(v)),
          onChangeEnd: onChangeEnd == null
              ? null
              : (v) => onChangeEnd!(actual(v)),
          onEdgeFeedback:
              feedback &&
                  (theme.haptics != null ||
                      defaultTargetPlatform == TargetPlatform.iOS)
              ? () => dispatchPrismHaptic(
                  context,
                  const PrismHapticEvent(
                    PrismHapticComponent.slider,
                    PrismHapticKind.limitReached,
                  ),
                )
              : null,
          positionAt: (x) =>
              (((rtl ? width - x : x) - center) / math.max(travel, .001)).clamp(
                0.0,
                1.0,
              ),
          spring: timing.travel?.description ?? NativeControl.sliderTravel,
          trackingSpring:
              timing.tracking?.description ?? NativeControl.sliderTracking,
          liftSpring: timing.lift?.description ?? NativeControl.smallLift,
          releaseSpring:
              timing.release?.description ?? NativeControl.smallRelease,
          hangTime: timing.minimumLiftDuration ?? Duration.zero,
          grabExtent: math.max(22, thumb.width * heldScale / 2),
          builder: (context, position, lift, stretch, activate) {
            final p = position.clamp(0.0, 1.0);
            final x = center + travel * (rtl ? 1 - p : p);
            final thumbWidth = thumb.width * (1 + (heldScale - 1) * lift);
            final thumbHeight = thumb.height * (1 + (heldScale - 1) * lift);
            final fillStart = trackX(math.min(neutral, p));
            final fillEnd = trackX(math.max(neutral, p));
            final track = ControlTrack(
              shape: appearance.trackShape ?? PrismShape.capsule,
              color: appearance.inactiveColor ?? colors.sliderTrack,
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: rtl ? null : fillStart,
                    right: rtl ? fillStart : null,
                    width: fillEnd - fillStart,
                    child: ControlTrack(
                      shape: appearance.trackShape ?? PrismShape.capsule,
                      color:
                          appearance.activeColor ?? PrismTheme.tintOf(context),
                    ),
                  ),
                ],
              ),
            );
            return ControlDisabled(
              enabled: enabled,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: (hitHeight - trackHeight) / 2,
                    width: width,
                    height: trackHeight,
                    child: lower > 0 || upper < 1
                        ? _InertTrack(
                            start: trackX(lower),
                            end: trackX(upper),
                            rtl: rtl,
                            track: track,
                          )
                        : track,
                  ),
                  if (drawsTicks)
                    Positioned(
                      left: 0,
                      top:
                          (hitHeight + trackHeight) / 2 +
                          NativeControl.sliderTickGap * scale,
                      width: width,
                      height: tickDiameter,
                      child: CustomPaint(
                        painter: _SliderTicks(
                          marks: marks,
                          inset: center,
                          rtl: rtl,
                          lower: lower,
                          upper: upper,
                          color: tickColor.withValues(
                            alpha: tickColor.a * PrismPresence.of(context),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: x - thumbWidth / 2,
                    top: hitHeight / 2 - thumbHeight / 2,
                    width: thumbWidth,
                    height: thumbHeight,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.diagonal3Values(
                        1 + stretch,
                        1 - stretch,
                        1,
                      ),
                      child: ControlThumb(
                        restingShadow: true,
                        minifyUnderlay: false,
                        lift: lift,
                        color: appearance.thumbColor,
                        style: appearance.lens,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    final preferredWidth = (appearance.width ?? 300) * scale;
    if (minimumValueLabel == null && maximumValueLabel == null) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            slider(constraints.constrainWidth(preferredWidth)),
      );
    }
    final gap =
        (appearance.valueLabelSpacing ?? NativeControl.sliderValueLabelGap) *
        scale;
    Widget valueLabel(Widget label) => ExcludeSemantics(
      child: ControlDisabled(
        enabled: enabled,
        child: Opacity(
          opacity: PrismPresence.of(context),
          child: IconTheme.merge(
            data: IconThemeData(color: colors.label),
            child: DefaultTextStyle.merge(
              style: prismTextStyle(
                context,
                TextStyle(fontSize: 17, color: colors.label),
              ),
              child: label,
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        width: constraints.constrainWidth(preferredWidth),
        child: Row(
          children: [
            if (minimumValueLabel case final label?) ...[
              valueLabel(label),
              SizedBox(width: gap),
            ],
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => slider(constraints.maxWidth),
              ),
            ),
            if (maximumValueLabel case final label?) ...[
              SizedBox(width: gap),
              valueLabel(label),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('value', value))
      ..add(DiagnosticsProperty<double>('min', min, defaultValue: 0))
      ..add(DiagnosticsProperty<double>('max', max, defaultValue: 1))
      ..add(IntProperty('divisions', divisions, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'neutralValue',
          neutralValue,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'enabledMin',
          enabledMin,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'enabledMax',
          enabledMax,
          defaultValue: null,
        ),
      )
      ..add(
        IterableProperty<PrismSliderTick>('ticks', ticks, defaultValue: null),
      )
      ..add(
        FlagProperty(
          'snapsToTicks',
          value: snapsToTicks,
          ifTrue: 'snapsToTicks',
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<double>>.has('onChanged', onChanged),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<double>>.has(
          'onChangeStart',
          onChangeStart,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<double>>.has(
          'onChangeEnd',
          onChangeEnd,
        ),
      )
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSliderStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<String Function(double value)>.has(
          'semanticFormatterCallback',
          semanticFormatterCallback,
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

class _InertTrack extends StatelessWidget {
  const new({
    required this.start,
    required this.end,
    required this.rtl,
    required this.track,
  });

  final double start;
  final double end;
  final bool rtl;
  final Widget track;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipPath(
        clipper: _TrackSpan(start: start, end: end, rtl: rtl, inside: false),
        child: ControlDisabled(enabled: false, child: track),
      ),
      ClipPath(
        clipper: _TrackSpan(start: start, end: end, rtl: rtl, inside: true),
        child: track,
      ),
    ],
  );
}

class _TrackSpan extends CustomClipper<Path> {
  const new({
    required this.start,
    required this.end,
    required this.rtl,
    required this.inside,
  });

  final double start;
  final double end;
  final bool rtl;
  final bool inside;

  @override
  Path getClip(Size size) {
    Rect span(double from, double to) => rtl
        ? Rect.fromLTRB(size.width - to, 0, size.width - from, size.height)
        : Rect.fromLTRB(from, 0, to, size.height);
    final path = Path();
    if (inside) {
      path.addRect(span(start, end));
    } else {
      path
        ..addRect(span(0, start))
        ..addRect(span(end, size.width));
    }
    return path;
  }

  @override
  bool shouldReclip(_TrackSpan old) =>
      old.start != start ||
      old.end != end ||
      old.rtl != rtl ||
      old.inside != inside;
}

class _SliderTicks extends CustomPainter {
  const new({
    required this.marks,
    required this.inset,
    required this.rtl,
    required this.lower,
    required this.upper,
    required this.color,
  });

  final List<double> marks;
  final double inset;
  final bool rtl;
  final double lower;
  final double upper;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final active = Paint()..color = color;
    final inert = Paint()
      ..color = color.withValues(alpha: color.a * ControlDisabled.opacity);
    final radius = size.height / 2;
    final span = size.width - 2 * inset;
    for (final mark in marks) {
      canvas.drawCircle(
        Offset(inset + span * (rtl ? 1 - mark : mark), radius),
        radius,
        mark < lower - 1e-9 || mark > upper + 1e-9 ? inert : active,
      );
    }
  }

  @override
  bool shouldRepaint(_SliderTicks old) =>
      !listEquals(old.marks, marks) ||
      old.inset != inset ||
      old.rtl != rtl ||
      old.lower != lower ||
      old.upper != upper ||
      old.color != color;
}
