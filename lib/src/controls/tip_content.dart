import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_tip.dart';
import 'package:liquid_prism/src/controls/prism_tip_style.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Native defaults of a tip.
@internal
abstract final class TipMetrics {
  static const Size arrow = Size(26, 13);
  static const double radius = 34;
  static const double margin = 10;
  static const double maxWidth = 382;
  static const double imageSize = 38;
  static const double spacing = 12;
  static const padding = EdgeInsetsDirectional.symmetric(
    horizontal: 22,
    vertical: 18,
  );
  static const openSpring = PrismSpring(
    response: Duration(milliseconds: 330),
    bounce: .2,
  );
  static const closeSpring = PrismSpring(
    response: Duration(milliseconds: 330),
    bounce: 0,
  );
}

@internal
PrismTipStyle tipStyleOf(BuildContext context, PrismTipStyle? style) =>
    (PrismTheme.of(context).tip ?? const PrismTipStyle())
        .merge(style)
        .resolve(PrismColorResolver.of(context));

/// The image, text, close button and actions of a tip.
@internal
class TipContent extends StatelessWidget {
  const new({
    super.key,
    required this.tip,
    required this.style,
    required this.onDismiss,
  });

  static const double _closeSize = 26;
  static const double _closeTarget = 44;
  static const double _closeCentre = 27;
  static const double _actionInset = 16;
  static const double _actionSpacing = 8;

  final PrismTip tip;
  final PrismTipStyle style;
  final ValueChanged<PrismTipDismissal> onDismiss;

  @override
  Widget build(BuildContext context) {
    if (tip.builder case final builder?) {
      return builder(context, () => onDismiss(PrismTipDismissal.action));
    }
    final colors = PrismTheme.colorsOf(context);
    final padding = style.padding ?? TipMetrics.padding;
    final size = style.imageSize ?? TipMetrics.imageSize;
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            end: tip.showsCloseButton ? _closeSize : 0,
          ),
          child: Semantics(
            header: true,
            child: Text(
              tip.title!,
              style: prismTextStyle(
                context,
                TextStyle(
                  fontSize: 17,
                  height: 22 / 17,
                  fontWeight: FontWeight.w600,
                  color: colors.label,
                ),
              ).merge(style.titleStyle),
            ),
          ),
        ),
        if (tip.message case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              message,
              style: prismTextStyle(
                context,
                TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  color: colors.secondaryLabel,
                ),
              ).merge(style.messageStyle),
            ),
          ),
      ],
    );
    final body = Padding(
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tip.image case final image?) ...[
            ExcludeSemantics(
              child: IconTheme.merge(
                data: IconThemeData(
                  size: size,
                  color: style.imageColor ?? PrismTheme.tintOf(context),
                ),
                child: SizedBox(
                  width: size,
                  child: Center(heightFactor: 1, child: image),
                ),
              ),
            ),
            SizedBox(width: style.spacing ?? TipMetrics.spacing),
          ],
          Flexible(child: text),
        ],
      ),
    );
    return SingleChildScrollView(
      primary: false,
      child: Stack(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              body,
              if (tip.actions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _actionInset,
                    0,
                    _actionInset,
                    _actionInset,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: _actionSpacing,
                    children: [
                      for (final (index, action) in tip.actions.indexed)
                        SizedBox(
                          width: double.infinity,
                          child: PrismButton(
                            label: action.label,
                            variant: index == 0
                                ? PrismButtonVariant.prominent
                                : PrismButtonVariant.bordered,
                            style: const PrismButtonStyle(
                              sizing: PrismButtonSizing.fill,
                            ).merge(style.actionStyle),
                            onPressed: () {
                              action.onPressed();
                              if (action.dismisses) {
                                onDismiss(PrismTipDismissal.action);
                              }
                            },
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          if (tip.showsCloseButton)
            PositionedDirectional(
              top: _closeCentre - _closeTarget / 2,
              end: _closeCentre - _closeTarget / 2,
              child: PrismPressable(
                label: PrismLocalizations.of(context).closeTipButtonLabel,
                onPressed: () => onDismiss(PrismTipDismissal.close),
                child: SizedBox.square(
                  dimension: _closeTarget,
                  child: Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.tertiarySystemFill,
                      ),
                      child: SizedBox.square(
                        dimension: _closeSize,
                        child: Icon(
                          CupertinoIcons.xmark,
                          size: 12,
                          fontWeight: FontWeight.w800,
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
