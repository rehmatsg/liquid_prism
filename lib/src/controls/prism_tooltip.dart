import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/callout.dart';
import 'package:liquid_prism/src/controls/prism_tooltip_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Shows a glass bubble describing [child] on a hold or pointer hover.
///
/// {@category Controls}
class PrismTooltip extends StatefulWidget {
  /// Creates a tooltip with a plain [message].
  const new({
    super.key,
    required String this.message,
    required this.child,
    this.enabled = true,
    this.useRootOverlay = false,
    this.style,
  }) : richMessage = null;

  /// Creates a tooltip with custom [richMessage] content.
  const new rich({
    super.key,
    required Widget this.richMessage,
    required this.child,
    this.message,
    this.enabled = true,
    this.useRootOverlay = false,
    this.style,
  });

  /// Text shown in the bubble and announced while [enabled].
  final String? message;

  /// Custom bubble content shown instead of [message].
  final Widget? richMessage;

  /// Target the bubble describes.
  final Widget child;

  /// Whether a hold or hover shows the bubble and [message] is announced.
  final bool enabled;

  /// Whether the bubble shows in the root overlay, above chrome in nested ones.
  final bool useRootOverlay;

  /// Visual and timing overrides merged over the tooltip theme.
  final PrismTooltipStyle? style;

  @override
  State<PrismTooltip> createState() => PrismTooltipState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('message', message, defaultValue: null))
      ..add(FlagProperty('enabled', value: enabled, ifFalse: 'disabled'))
      ..add(
        FlagProperty(
          'useRootOverlay',
          value: useRootOverlay,
          ifTrue: 'useRootOverlay',
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTooltipStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }
}

/// State that can show or hide its tooltip programmatically.
///
/// {@category Controls}
class PrismTooltipState extends State<PrismTooltip> {
  /// Creates the mutable state for a [PrismTooltip].
  new();

  final _portal = OverlayPortalController();
  Timer? _wait;
  Timer? _dismiss;
  int? _pointer;
  Offset _down = Offset.zero;
  bool _visible = false;

  /// Whether the bubble is mounted at no size and grows from the next frame.
  bool _entering = false;
  bool _hovering = false;

  PrismTooltipStyle get _appearance =>
      (PrismTheme.of(context).tooltip ?? const PrismTooltipStyle()).merge(
        widget.style,
      );

  /// Shows the bubble now and keeps it until [hide] or the show duration.
  void show({bool temporary = true}) {
    if (!mounted) return;
    _wait?.cancel();
    _dismiss?.cancel();
    final grows = !_portal.isShowing && (_appearance.showsArrow ?? false);
    if (!_portal.isShowing) _portal.show();
    if (grows) {
      _entering = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_entering) return;
        setState(() {
          _entering = false;
          _visible = true;
        });
      });
    } else if (!_visible && !_entering) {
      setState(() => _visible = true);
    }
    if (temporary) {
      _dismiss = Timer(
        _appearance.showDuration ?? const Duration(milliseconds: 1500),
        hide,
      );
    }
  }

  /// Hides the bubble with its exit transition.
  void hide() {
    _wait?.cancel();
    _dismiss?.cancel();
    if (_entering) {
      _entering = false;
      if (_portal.isShowing) _portal.hide();
    }
    if (mounted && _visible) setState(() => _visible = false);
  }

  void _schedule() {
    _wait?.cancel();
    _wait = Timer(
      _appearance.waitDuration ?? const Duration(milliseconds: 500),
      () => show(temporary: false),
    );
  }

  void _pointerDown(PointerDownEvent event) {
    if (!widget.enabled || event.kind == PointerDeviceKind.mouse) return;
    _pointer = event.pointer;
    _down = event.position;
    _schedule();
  }

  void _pointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.position - _down).distance > kTouchSlop) {
      _pointer = null;
      _wait?.cancel();
      if (_visible) hide();
    }
  }

  void _pointerEnd(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    _wait?.cancel();
    if (_visible) show();
  }

  void _hover(bool inside) {
    if (!widget.enabled || _hovering == inside) return;
    _hovering = inside;
    if (inside) {
      _schedule();
    } else {
      hide();
    }
  }

  @override
  void didUpdateWidget(PrismTooltip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) hide();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _dismiss?.cancel();
    super.dispose();
  }

  void _ended() {
    if (!_visible && _portal.isShowing) _portal.hide();
  }

  static const _arrow = Size(16, 8);

  Widget _bubble(BuildContext overlayContext, OverlayChildLayoutInfo info) {
    final appearance = _appearance.resolve(PrismColorResolver.of(context));
    final colors = PrismTheme.colorsOf(context);
    final overlay =
        Overlay.of(
              overlayContext,
              rootOverlay: widget.useRootOverlay,
            ).context.findRenderObject()!
            as RenderBox;
    final rect = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    final margin = appearance.margin ?? 12;
    final padding =
        appearance.padding ??
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    final gap = appearance.offset ?? 8;
    final view = MediaQueryData.fromView(View.of(overlayContext));
    final screen = view.padding.deflateRect(Offset.zero & view.size);
    final bounds = Rect.fromPoints(
      overlay.globalToLocal(screen.topLeft),
      overlay.globalToLocal(screen.bottomRight),
    ).intersect(Offset.zero & info.overlaySize);
    final below = appearance.preferBelow ?? false;
    final spaceAbove = rect.top - bounds.top - margin;
    final spaceBelow = bounds.bottom - margin - rect.bottom;
    const enoughRoom = 44.0;
    final placeBelow = below
        ? spaceBelow >= enoughRoom || spaceBelow >= spaceAbove
        : !(spaceAbove >= enoughRoom || spaceAbove >= spaceBelow);
    final content = DefaultTextStyle.merge(
      style: prismTextStyle(
        context,
        TextStyle(fontSize: 15, height: 1.25, color: colors.label),
      ).merge(appearance.textStyle),
      textAlign: TextAlign.center,
      child: widget.richMessage ?? Text(widget.message ?? ''),
    );
    if (appearance.showsArrow ?? false) {
      final geometry = CalloutGeometry(
        target: rect,
        bounds: bounds.deflate(margin),
        arrow: _arrow,
        radius: 14,
        gap: appearance.offset ?? 2,
        preferred: placeBelow ? CalloutSide.below : CalloutSide.above,
      );
      return Positioned.fill(
        child: IgnorePointer(
          child: CustomSingleChildLayout(
            delegate: CalloutLayout(
              geometry: geometry,
              maxWidth: appearance.maxWidth ?? 280,
            ),
            child: PrismVisibility(
              visible: _visible,
              style: const PrismTransitionStyle(materializeScale: 1),
              onEnd: _ended,
              child: Builder(
                builder: (context) => CalloutGrowth(
                  geometry: geometry,
                  progress: prismReducedMotionOf(context)
                      ? kAlwaysCompleteAnimation
                      : PrismPresence.maybeData(context)!.progress,
                  child: PrismSurface(
                    glass: appearance.glass ?? PrismGlass.regular,
                    optics: appearance.optics,
                    blur: appearance.blur,
                    shape: PrismShape.custom(CalloutBorder(geometry)),
                    child: Padding(
                      padding: EdgeInsets.all(geometry.inset),
                      child: Padding(padding: padding, child: content),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _TooltipLayout(
            target: rect,
            below: placeBelow,
            gap: gap,
            margin: margin,
            bounds: bounds,
          ),
          child: PrismVisibility(
            visible: _visible,
            onEnd: _ended,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: appearance.maxWidth ?? 280),
              child: PrismSurface(
                glass: appearance.glass ?? PrismGlass.regular,
                optics: appearance.optics,
                blur: appearance.blur,
                shape:
                    appearance.shape ?? const PrismShape.rect(cornerRadius: 14),
                child: Padding(padding: padding, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(
      !(_appearance.waitDuration?.isNegative ?? false),
      'Wait duration must be non-negative.',
    );
    assert(
      !(_appearance.showDuration?.isNegative ?? false),
      'Show duration must be non-negative.',
    );
    return Semantics(
      tooltip: widget.enabled ? widget.message : null,
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: (overlayContext, info) =>
            PrismGroupScope(data: null, child: _bubble(overlayContext, info)),
        overlayLocation: widget.useRootOverlay
            ? OverlayChildLocation.rootOverlay
            : OverlayChildLocation.nearestOverlay,
        child: MouseRegion(
          onEnter: (_) => _hover(true),
          onExit: (_) => _hover(false),
          child: Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: _pointerDown,
            onPointerMove: _pointerMove,
            onPointerUp: _pointerEnd,
            onPointerCancel: _pointerEnd,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _TooltipLayout extends SingleChildLayoutDelegate {
  const new({
    required this.target,
    required this.below,
    required this.gap,
    required this.margin,
    required this.bounds,
  });

  final Rect target;
  final bool below;
  final double gap;
  final double margin;
  final Rect bounds;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: math.max(0, bounds.width - 2 * margin),
        maxHeight: constraints.maxHeight,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final minX = bounds.left + margin;
    final maxX = math.max(minX, bounds.right - margin - childSize.width);
    final x = (target.center.dx - childSize.width / 2).clamp(minX, maxX);
    final y = below ? target.bottom + gap : target.top - gap - childSize.height;
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_TooltipLayout old) =>
      target != old.target ||
      below != old.below ||
      gap != old.gap ||
      margin != old.margin ||
      bounds != old.bounds;
}
