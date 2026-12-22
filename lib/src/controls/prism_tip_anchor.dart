import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/callout.dart';
import 'package:liquid_prism/src/controls/prism_tip.dart';
import 'package:liquid_prism/src/controls/prism_tip_sequence.dart';
import 'package:liquid_prism/src/controls/prism_tip_style.dart';
import 'package:liquid_prism/src/controls/tip_content.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

/// A tip and when to show it, for a control that shows it itself.
///
/// {@category Controls}
@immutable
class PrismTipPresentation with Diagnosticable {
  /// Shows [tip] while [visible].
  const new({
    required this.tip,
    this.visible = true,
    this.onDismissed,
    this.side,
    this.style,
  }) : sequence = null,
       step = null;

  /// Shows [tip] while it is [step]'s turn in [sequence].
  const new sequence({
    required PrismTipSequence<Object> this.sequence,
    required Object this.step,
    required this.tip,
    this.onDismissed,
    this.side,
    this.style,
  }) : visible = false;

  /// What the tip says.
  final PrismTip tip;

  /// Whether the tip is shown; the app turns it off in [onDismissed].
  final bool visible;

  /// Called when the person dismisses the tip.
  final ValueChanged<PrismTipDismissal>? onDismissed;

  /// Preferred side; null takes the one with room, below first.
  final PrismTipSide? side;

  /// Visual overrides merged over the tip theme.
  final PrismTipStyle? style;

  /// Sequence the tip is a step of.
  final PrismTipSequence<Object>? sequence;

  /// This tip's step in [sequence].
  final Object? step;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismTip>('tip', tip))
      ..add(FlagProperty('visible', value: visible, ifTrue: 'visible'))
      ..add(
        ObjectFlagProperty<ValueChanged<PrismTipDismissal>>.has(
          'onDismissed',
          onDismissed,
        ),
      )
      ..add(EnumProperty<PrismTipSide>('side', side, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismTipStyle>('style', style, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismTipSequence<Object>>(
          'sequence',
          sequence,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<Object>('step', step, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTipPresentation &&
          other.tip == tip &&
          other.visible == visible &&
          other.onDismissed == onDismissed &&
          other.side == side &&
          other.style == style &&
          other.sequence == sequence &&
          other.step == step;

  @override
  int get hashCode =>
      Object.hash(tip, visible, onDismissed, side, style, sequence, step);
}

/// Shows a tip on Liquid Glass that points at [child].
///
/// The bubble grows out of its arrow's point and shrinks back into it. It takes
/// the side with room, below first, and keeps clear of the screen's edges, the
/// keyboard and an active fold. Touching anything else dismisses it and reaches
/// what was touched.
///
/// ```dart
/// PrismTipAnchor(
///   tip: const PrismTip(
///     title: 'Save as a favorite',
///     message: 'Favorites are always at the top of the list.',
///     image: Icon(CupertinoIcons.star),
///   ),
///   visible: showsTip,
///   onDismissed: (_) => setState(() => showsTip = false),
///   child: favoriteButton,
/// )
/// ```
///
/// {@category Controls}
class PrismTipAnchor extends StatefulWidget {
  /// Shows [tip] beside [child] while [visible].
  new({
    super.key,
    required PrismTip tip,
    required this.child,
    bool visible = true,
    ValueChanged<PrismTipDismissal>? onDismissed,
    PrismTipSide? side,
    PrismTipStyle? style,
    this.useRootOverlay = false,
  }) : presentation = PrismTipPresentation(
         tip: tip,
         visible: visible,
         onDismissed: onDismissed,
         side: side,
         style: style,
       );

  /// Shows [tip] beside [child] while it is [step]'s turn in [sequence].
  new sequence({
    super.key,
    required PrismTipSequence<Object> sequence,
    required Object step,
    required PrismTip tip,
    required this.child,
    ValueChanged<PrismTipDismissal>? onDismissed,
    PrismTipSide? side,
    PrismTipStyle? style,
    this.useRootOverlay = false,
  }) : presentation = PrismTipPresentation.sequence(
         sequence: sequence,
         step: step,
         tip: tip,
         onDismissed: onDismissed,
         side: side,
         style: style,
       );

  /// Shows a [presentation] made elsewhere beside [child].
  const new presentation({
    super.key,
    required this.presentation,
    required this.child,
    this.useRootOverlay = false,
  });

  /// The tip and when it shows.
  final PrismTipPresentation presentation;

  /// Whether the tip shows in the root overlay, above chrome in nested ones.
  final bool useRootOverlay;

  /// The control the tip points at.
  final Widget child;

  @override
  State<PrismTipAnchor> createState() => _PrismTipAnchorState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismTipPresentation>('presentation', presentation),
      )
      ..add(
        FlagProperty(
          'useRootOverlay',
          value: useRootOverlay,
          ifTrue: 'useRootOverlay',
        ),
      );
  }
}

class _PrismTipAnchorState extends State<PrismTipAnchor>
    with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  late final _open = RetargetablePrismSpring(vsync: this)
    ..addStatusListener(_settled);
  late final Animation<double> _fade = _open.drive(
    Animatable<double>.fromCallback((progress) => progress.clamp(0.0, 1.0)),
  );
  bool _shown = false;
  PrismTipSequence<Object>? _counted;
  Animation<double>? _route;
  Rect _target = Rect.zero;

  PrismTipPresentation get _presentation => widget.presentation;
  bool get _wanted => switch (_presentation.sequence) {
    null => _presentation.visible,
    final sequence => sequence.current == _presentation.step,
  };

  @override
  void initState() {
    super.initState();
    _presentation.sequence?.addListener(_sync);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context)?.animation;
    if (route != _route) {
      _route?.removeStatusListener(_routeChanged);
      _route = route?..addStatusListener(_routeChanged);
    }
    _sync();
  }

  @override
  void didUpdateWidget(PrismTipAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.presentation.sequence;
    if (old != _presentation.sequence) {
      old?.removeListener(_sync);
      _presentation.sequence?.addListener(_sync);
    }
    _sync();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _presentation.sequence?.removeListener(_sync);
    _route?.removeStatusListener(_routeChanged);
    _uncount();
    _open.dispose();
    super.dispose();
  }

  void _routeChanged(AnimationStatus status) => _sync();

  /// Opens and closes after the frame, once the page has arrived.
  void _sync() {
    if (_wanted == _shown) return;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _wanted == _shown) return;
        final arriving = _route?.status == AnimationStatus.forward;
        if (_wanted && arriving) return;
        _show(shown: _wanted);
      })
      ..ensureVisualUpdate();
  }

  void _show({required bool shown}) {
    setState(() => _shown = shown);
    final style = tipStyleOf(context, _presentation.style);
    if (shown) {
      if (!_portal.isShowing) _portal.show();
      _counted ??= _presentation.sequence?..opened();
      final view = View.of(context);
      unawaited(
        SemanticsService.sendAnnouncement(
          view,
          _presentation.tip.announcement,
          Directionality.of(context),
        ),
      );
    }
    springPrism(
      _open,
      shown ? 1 : 0,
      (shown
              ? style.openSpring ?? TipMetrics.openSpring
              : style.closeSpring ?? TipMetrics.closeSpring)
          .description,
    );
  }

  void _settled(AnimationStatus status) {
    if (_shown || _open.isAnimating || _open.value > .001) return;
    if (_portal.isShowing) _portal.hide();
    _uncount();
  }

  void _uncount() {
    final counted = _counted;
    _counted = null;
    counted?.closed();
  }

  void _dismiss(PrismTipDismissal reason) {
    if (!_shown) return;
    final presentation = _presentation;
    if (presentation.sequence case final sequence?
        when sequence.current == presentation.step) {
      sequence.next();
    }
    presentation.onDismissed?.call(reason);
  }

  bool _onKey(KeyEvent event) {
    if (!_shown ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    _dismiss(PrismTipDismissal.escape);
    return true;
  }

  Rect _bounds(
    BuildContext context,
    Rect target,
    RenderBox overlay,
    double margin,
  ) {
    final view = MediaQueryData.fromView(View.of(context));
    final safe = view.viewPadding.copyWith(
      bottom: math.max(view.viewPadding.bottom, view.viewInsets.bottom),
    );
    Rect local(Rect rect) => Rect.fromPoints(
      overlay.globalToLocal(rect.topLeft),
      overlay.globalToLocal(rect.bottomRight),
    );
    var bounds = local(safe.deflateRect(Offset.zero & view.size))
        .intersect(Offset.zero & overlay.size)
        .deflate(margin);
    final folds = PrismSystemChrome.of(context)?.divisions ?? const [];
    for (final fold in folds) {
      if (!fold.active) continue;
      final frame = local(fold.frame);
      if (frame.height > frame.width) {
        bounds = target.center.dx < frame.center.dx
            ? Rect.fromLTRB(
                bounds.left,
                bounds.top,
                math.min(bounds.right, frame.left),
                bounds.bottom,
              )
            : Rect.fromLTRB(
                math.max(bounds.left, frame.right),
                bounds.top,
                bounds.right,
                bounds.bottom,
              );
      } else {
        bounds = target.center.dy < frame.center.dy
            ? Rect.fromLTRB(
                bounds.left,
                bounds.top,
                bounds.right,
                math.min(bounds.bottom, frame.top),
              )
            : Rect.fromLTRB(
                bounds.left,
                math.max(bounds.top, frame.bottom),
                bounds.right,
                bounds.bottom,
              );
      }
    }
    return bounds;
  }

  Widget _bubble(BuildContext context, OverlayChildLayoutInfo info) {
    final presentation = _presentation;
    final style = tipStyleOf(context, presentation.style);
    final overlay =
        Overlay.of(
              context,
              rootOverlay: widget.useRootOverlay,
            ).context.findRenderObject()!
            as RenderBox;
    final target = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );
    _target = target;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final geometry = CalloutGeometry(
      target: target,
      bounds: _bounds(
        context,
        target,
        overlay,
        style.margin ?? TipMetrics.margin,
      ),
      arrow: style.arrowSize ?? TipMetrics.arrow,
      radius: style.cornerRadius ?? TipMetrics.radius,
      gap: style.gap ?? 0,
      preferred: switch (presentation.side) {
        null => null,
        PrismTipSide.above => CalloutSide.above,
        PrismTipSide.below => CalloutSide.below,
        PrismTipSide.leading => rtl ? CalloutSide.right : CalloutSide.left,
        PrismTipSide.trailing => rtl ? CalloutSide.left : CalloutSide.right,
      },
    );
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: CalloutLayout(
          geometry: geometry,
          maxWidth: style.maxWidth ?? TipMetrics.maxWidth,
        ),
        child: PrismGroupScope(
          data: null,
          child: PrismUnionScope(
            id: null,
            child: CalloutGrowth(
              geometry: geometry,
              progress: prismReducedMotionOf(context)
                  ? kAlwaysCompleteAnimation
                  : _open,
              child: IgnorePointer(
                ignoring: !_shown,
                child: ExcludeSemantics(
                  excluding: !_shown,
                  child: TapRegion(
                    enabled: _shown,
                    onTapOutside: (event) => _dismiss(
                      _target.contains(overlay.globalToLocal(event.position))
                          ? PrismTipDismissal.target
                          : PrismTipDismissal.outside,
                    ),
                    child: PrismVisibility.driven(
                      progress: _fade,
                      materialize: false,
                      contentBlur: 0,
                      child: Semantics(
                        container: true,
                        explicitChildNodes: true,
                        onDismiss: () => _dismiss(PrismTipDismissal.escape),
                        child: PrismSurface(
                          glass: style.glass ?? PrismGlass.regular,
                          optics: style.optics,
                          blur: style.blur,
                          shape: PrismShape.custom(CalloutBorder(geometry)),
                          child: Padding(
                            padding: EdgeInsets.all(geometry.inset),
                            child: TipContent(
                              tip: presentation.tip,
                              style: style,
                              onDismiss: _dismiss,
                            ),
                          ),
                        ),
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
  }

  @override
  Widget build(BuildContext context) => OverlayPortal.overlayChildLayoutBuilder(
    controller: _portal,
    overlayLocation: widget.useRootOverlay
        ? OverlayChildLocation.rootOverlay
        : OverlayChildLocation.nearestOverlay,
    overlayChildBuilder: _bubble,
    child: widget.child,
  );
}
