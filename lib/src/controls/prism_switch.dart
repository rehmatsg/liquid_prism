import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/control_interaction.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/controls/prism_switch_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// A parent-controlled switch with a lifted glass thumb.
class PrismSwitch extends StatelessWidget {
  /// Creates a controlled switch.
  const new({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.onChangeStart,
    this.onChangeEnd,
    this.style,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  });

  /// Parent-owned toggle value.
  final bool value;

  /// Proposes a toggle value; null disables all input.
  final ValueChanged<bool>? onChanged;

  /// Accessible name for the switch.
  final String? label;

  /// Visual and motion overrides merged over the component theme.
  final PrismSwitchStyle? style;

  /// Called when user input starts.
  final ValueChanged<bool>? onChangeStart;

  /// Called when user input ends.
  final ValueChanged<bool>? onChangeEnd;

  /// Optional focus node for keyboard focus.
  final FocusNode? focusNode;

  /// Whether the switch requests focus on mount.
  final bool autofocus;

  /// Called when keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// Pointer cursor; null defers to the cursor of the region behind it.
  final MouseCursor? mouseCursor;

  @override
  Widget build(BuildContext context) {
    final theme = PrismTheme.of(context);
    final resolver = PrismColorResolver.of(context);
    final appearance = (theme.switchStyle ?? const PrismSwitchStyle())
        .merge(style)
        .resolve(resolver);
    final timing = (theme.controlMotion ?? const PrismControlMotion()).merge(
      appearance.motion,
    );
    final scale = appearance.scale ?? 1;
    final width = (appearance.width ?? 63) * scale;
    final trackHeight = (appearance.trackHeight ?? 28) * scale;
    final hitWidth = math.max<double>(44, width);
    final hitHeight = math.max<double>(
      44,
      (appearance.hitHeight ?? 44) * scale,
    );
    final inset = (appearance.inset ?? 2) * scale;
    final thumb = (appearance.thumbSize ?? const Size(37, 24)) * scale;
    final held =
        (appearance.liftedThumbSize ?? const Size(58, 115 / 3)) * scale;
    assert(
      thumb.width > 0 && thumb.height > 0 && held.width > 0 && held.height > 0,
      'Resting and lifted thumb dimensions must be positive.',
    );
    assert(
      width > thumb.width + 2 * inset,
      'Switch width must leave room for thumb travel.',
    );
    final travel = width - thumb.width - 2 * inset;
    final start = inset + thumb.width / 2;
    final offset = (hitWidth - width) / 2;
    final feedback = appearance.haptics ?? true;
    final colors = PrismTheme.colorsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final labels = MediaQuery.onOffSwitchLabelsOf(context);
    return SizedBox(
      width: hitWidth,
      height: hitHeight,
      child: ControlInteraction(
        value: value ? 1 : 0,
        toggle: true,
        steps: 1,
        onChanged: onChanged == null ? null : (v) => onChanged!(v >= .5),
        onChangeStart: onChangeStart == null
            ? null
            : (v) => onChangeStart!(v >= .5),
        onChangeEnd: onChangeEnd == null ? null : (v) => onChangeEnd!(v >= .5),
        onSelectionFeedback:
            feedback && (theme.haptics != null || PrismPlatform.isIOS)
            ? () => dispatchPrismHaptic(
                context,
                const PrismHapticEvent(
                  PrismHapticComponent.switchControl,
                  PrismHapticKind.toggle,
                ),
              )
            : null,
        label: label,
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
        travel: travel,
        positionAt: (x) =>
            ((rtl ? width - (x - offset) : x - offset) - start) / travel,
        motion: timing,

        spring: timing.travel?.description ?? NativeControl.switchTravel,
        trackingSpring:
            timing.tracking?.description ?? NativeControl.switchTravel,
        liftSpring: timing.lift?.description ?? NativeControl.smallLift,
        releaseSpring:
            timing.release?.description ?? NativeControl.smallRelease,
        hangTime: timing.minimumLiftDuration ?? NativeControl.switchHangTime,
        builder: (context, position, lift, stretch, activate) {
          final p = position.clamp(0.0, 1.0);
          final physical = rtl ? 1 - p : p;
          final thumbWidth = thumb.width + (held.width - thumb.width) * lift;
          final thumbHeight =
              thumb.height + (held.height - thumb.height) * lift;
          return ControlDisabled(
            enabled: onChanged != null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: (hitHeight - trackHeight) / 2,
                  left: offset,
                  width: width,
                  height: trackHeight,
                  child: ControlTrack(
                    shape: appearance.trackShape ?? PrismShape.capsule,
                    color: Color.lerp(
                      appearance.inactiveColor ?? colors.tertiaryLabel,
                      appearance.activeColor ??
                          resolver.maybe(PrismTheme.of(context).tint) ??
                          colors.green,
                      p,
                    )!,
                  ),
                ),
                if (labels)
                  Positioned(
                    top: (hitHeight - trackHeight) / 2,
                    left: offset,
                    width: width,
                    height: trackHeight,
                    child: CustomPaint(
                      painter: _SwitchLabels(
                        rtl: rtl,
                        presence: PrismPresence.of(context),
                      ),
                    ),
                  ),
                Positioned(
                  left: offset + start + travel * physical - thumbWidth / 2,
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

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        FlagProperty(
          'value',
          value: value,
          ifTrue: 'on',
          ifFalse: 'off',
          showName: true,
        ),
      )
      ..add(ObjectFlagProperty<ValueChanged<bool>>.has('onChanged', onChanged))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSwitchStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<bool>>.has(
          'onChangeStart',
          onChangeStart,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueChanged<bool>>.has('onChangeEnd', onChangeEnd),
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

class _SwitchLabels extends CustomPainter {
  const new({required this.rtl, required this.presence});

  static const _native = Size(63, 28);
  static const _onColor = Color(0xFFFFFFFF);
  static const _offColor = Color(0xFFB3B3B3);

  final bool rtl;
  final double presence;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / _native.width;
    final y = size.height / _native.height;
    final on = 14.5 * x;
    final off = size.width - 15.2 * x;
    final middle = size.height / 2;
    canvas
      ..drawRect(
        Rect.fromCenter(
          center: Offset(rtl ? size.width - on : on, middle),
          width: y,
          height: 10 * y,
        ),
        Paint()..color = _onColor.withValues(alpha: presence),
      )
      ..drawCircle(
        Offset(rtl ? size.width - off : off, middle),
        4.5 * y,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = y
          ..color = _offColor.withValues(alpha: presence),
      );
  }

  @override
  bool shouldRepaint(_SwitchLabels old) =>
      old.rtl != rtl || old.presence != presence;
}
