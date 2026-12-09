import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

@internal
abstract final class TabBarMetrics {
  static const double prominentGap = 8;
  static const double railProminentGap = 12;
  static const double minimizedExtent = 48;
  static const double searchTabGap = 12;
  static const double searchFieldGap = 8;
  static const double searchKeyboardGap = 8;
  static const double searchMargin = 8;
  static const double searchMaxWidth = 548.58;
  static const double accessoryHeight = 48;
  static const double accessoryBarGap = 8;
  static const double accessoryInlineGap = 14;
  static const double accessoryRailOuter = 50;
  static const double accessoryRailInner = 42;

  static double minimizedInset(
    double barHeight, {
    required double group,
    double? row,
  }) =>
      row == null || group >= row - .5 ? (barHeight - minimizedExtent) / 2 : 0;

  static ({
    EdgeInsets padding,
    PrismTabLabelBehavior labels,
    double iconSize,
    TextStyle textStyle,
    double height,
    PrismLensStyle lensStyle,
    PrismShape selectionShape,
    double mainPadding,
    double slot,
    double preferredWidth,
    double textHeight,
  })
  of(
    BuildContext context,
    PrismTabBarStyle style,
    List<PrismTab> tabs, {
    required bool vertical,
  }) {
    final padding =
        (style.padding ??
                (vertical
                    ? const EdgeInsets.symmetric(horizontal: 2, vertical: 6)
                    : const EdgeInsets.symmetric(horizontal: 8, vertical: 4)))
            .resolve(Directionality.of(context));
    final systemRail =
        vertical && (PrismChrome.maybeOf(context)?.systemTabRail ?? false);
    final labels = systemRail
        ? PrismTabLabelBehavior.never
        : style.labelBehavior ??
              (vertical
                  ? PrismTabLabelBehavior.never
                  : PrismTabLabelBehavior.always);
    final iconSize = style.iconSize ?? 25;
    final textStyle = prismTextStyle(
      context,
      const TextStyle(fontSize: 10, height: 1.2),
    ).merge(style.labelStyle);
    final textHeight =
        MediaQuery.textScalerOf(context).scale(textStyle.fontSize ?? 10) *
        (textStyle.height ?? 1.2);
    var height = vertical
        ? math.max<double>(44, iconSize + 8)
        : math.max(
            style.height ?? 54,
            iconSize +
                (labels == PrismTabLabelBehavior.never ? 0 : textHeight + 2) +
                8,
          );
    final lensStyle = (PrismTheme.of(context).lens ?? const PrismLensStyle())
        .merge(style.lens);
    final selectionShape =
        style.selectionShape ?? lensStyle.shape ?? PrismShape.capsule;
    var contentWidth = iconSize;
    if (labels != PrismTabLabelBehavior.never) {
      final effectiveStyle = textStyle.copyWith(
        fontWeight: textStyle.fontWeight ?? FontWeight.w500,
      );
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      );
      for (final tab in tabs) {
        painter
          ..text = TextSpan(text: tab.label, style: effectiveStyle)
          ..layout();
        contentWidth = math.max(contentWidth, painter.width);
      }
      painter.dispose();
    }
    if (vertical && labels != PrismTabLabelBehavior.never) {
      height = math.max(height, contentWidth + 16);
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final slot = vertical
        ? math.max<double>(
            50,
            iconSize +
                25 +
                (labels == PrismTabLabelBehavior.never ? 0 : textHeight + 2),
          )
        : math.max(
            style.minimumTabWidth ?? 86.0,
            (contentWidth * dpr).ceil() / dpr + (style.labelPadding ?? 32),
          );
    final mainPadding = vertical ? padding.vertical : padding.horizontal;
    final preferredWidth = slot * tabs.length + mainPadding;
    return (
      padding: padding,
      labels: labels,
      iconSize: iconSize,
      textStyle: textStyle,
      height: height,
      lensStyle: lensStyle,
      selectionShape: selectionShape,
      mainPadding: mainPadding,
      slot: slot,
      preferredWidth: preferredWidth,
      textHeight: textHeight,
    );
  }
}
