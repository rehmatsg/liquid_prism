import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/callout.dart';
import 'package:liquid_prism/src/controls/prism_tip.dart';
import 'package:liquid_prism/src/controls/prism_tip_style.dart';
import 'package:liquid_prism/src/controls/tip_content.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// A tip as a card in the page, beside what it is about.
///
/// The page closes the space it leaves when it is dismissed. An [arrow] points
/// at a neighbour.
///
/// ```dart
/// PrismTipCard(
///   tip: const PrismTip(title: 'Swipe a chat to pin it'),
///   visible: showsTip,
///   onDismissed: (_) => setState(() => showsTip = false),
///   arrow: PrismTipSide.below,
/// )
/// ```
///
/// {@category Controls}
class PrismTipCard extends StatefulWidget {
  /// Creates a card with [tip].
  const new({
    super.key,
    required this.tip,
    this.visible = true,
    this.onDismissed,
    this.arrow,
    this.arrowAlignment = 0,
    this.style,
  }) : assert(
         arrowAlignment >= -1 && arrowAlignment <= 1,
         'Arrow alignment must be between -1 and 1.',
       );

  /// What the card says.
  final PrismTip tip;

  /// Whether the card is in the page.
  final bool visible;

  /// Called when the person closes the card or chooses an action.
  final ValueChanged<PrismTipDismissal>? onDismissed;

  /// Side of the card its arrow is on; null has none.
  final PrismTipSide? arrow;

  /// Place of the arrow along its side, from -1 at the start to 1 at the end.
  final double arrowAlignment;

  /// Visual overrides merged over the tip theme.
  final PrismTipStyle? style;

  @override
  State<PrismTipCard> createState() => _PrismTipCardState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismTip>('tip', tip))
      ..add(FlagProperty('visible', value: visible, ifFalse: 'hidden'))
      ..add(
        ObjectFlagProperty<ValueChanged<PrismTipDismissal>>.has(
          'onDismissed',
          onDismissed,
        ),
      )
      ..add(EnumProperty<PrismTipSide>('arrow', arrow, defaultValue: null))
      ..add(DoubleProperty('arrowAlignment', arrowAlignment, defaultValue: 0))
      ..add(
        DiagnosticsProperty<PrismTipStyle>('style', style, defaultValue: null),
      );
  }
}

class _PrismTipCardState extends State<PrismTipCard>
    with SingleTickerProviderStateMixin {
  static const double _leavingScale = .96;

  late final _presence = RetargetablePrismSpring(vsync: this)
    ..value = widget.visible ? 1 : 0;

  @override
  void didUpdateWidget(PrismTipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visible == widget.visible) return;
    final style = tipStyleOf(context, widget.style);
    springPrism(
      _presence,
      widget.visible ? 1 : 0,
      (widget.visible
              ? style.openSpring ?? TipMetrics.openSpring
              : style.closeSpring ?? TipMetrics.closeSpring)
          .description,
      immediate: prismReducedMotionOf(context),
    );
  }

  @override
  void dispose() {
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = tipStyleOf(context, widget.style);
    final arrow = style.arrowSize ?? TipMetrics.arrow;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final side = switch (widget.arrow) {
      null => null,
      PrismTipSide.above => CalloutSide.below,
      PrismTipSide.below => CalloutSide.above,
      PrismTipSide.leading => rtl ? CalloutSide.left : CalloutSide.right,
      PrismTipSide.trailing => rtl ? CalloutSide.right : CalloutSide.left,
    };
    final horizontal = side == CalloutSide.above || side == CalloutSide.below;
    final dark = PrismTheme.brightnessOf(context) == Brightness.dark;
    final card = CustomPaint(
      painter: CalloutFill(
        shape: CalloutCardBorder(
          side: side ?? CalloutSide.below,
          alignment: horizontal && rtl
              ? -widget.arrowAlignment
              : widget.arrowAlignment,
          arrow: side == null ? Size.zero : arrow,
          radius: style.cornerRadius ?? TipMetrics.radius,
        ),
        color:
            style.cardColor ??
            (dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7)),
      ),
      child: Padding(
        padding: switch (side) {
          null => EdgeInsets.zero,
          CalloutSide.below => EdgeInsets.only(top: arrow.height),
          CalloutSide.above => EdgeInsets.only(bottom: arrow.height),
          CalloutSide.left => EdgeInsets.only(right: arrow.height),
          CalloutSide.right => EdgeInsets.only(left: arrow.height),
        },
        child: SizedBox(
          width: double.infinity,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: TipContent(
              tip: widget.tip,
              style: style,
              onDismiss: (reason) {
                if (widget.visible) widget.onDismissed?.call(reason);
              },
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _presence,
      child: card,
      builder: (context, child) {
        final presence = _presence.value.clamp(0.0, 1.0);
        if (presence == 0 && !widget.visible) return const SizedBox.shrink();
        return ClipRect(
          clipBehavior: presence == 1 ? Clip.none : Clip.hardEdge,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: presence,
            child: IgnorePointer(
              ignoring: !widget.visible,
              child: ExcludeSemantics(
                excluding: !widget.visible,
                child: Opacity(
                  opacity: presence,
                  child: Transform.scale(
                    scale: _leavingScale + (1 - _leavingScale) * presence,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
