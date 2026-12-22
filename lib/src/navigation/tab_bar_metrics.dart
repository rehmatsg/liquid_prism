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
  static const double searchKeyboardGap = 8;
  static const double accessoryHeight = 48;
  static const double accessoryBarGap = 8;
  static const double accessoryInlineGap = 14;
  static const double accessoryRailOuter = 50;
  static const double accessoryRailInner = 42;

  static const double inlineLabelGap = 8;

  /// How far the pill reaches past its tab's slot, both sides together.
  static double pillOutset({required bool inline}) => inline ? -4 : 8;

  /// Side of the circles a bar of [barHeight] collapses into.
  static double collapsedExtent(double barHeight) =>
      math.min(minimizedExtent, barHeight);

  static double minimizedInset(
    double barHeight, {
    required double group,
    double? row,
  }) => row == null || group >= row - .5
      ? (barHeight - collapsedExtent(barHeight)) / 2
      : 0;

  static double labelWidth(
    BuildContext context,
    String label,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: style.copyWith(fontWeight: style.fontWeight ?? FontWeight.w600),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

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
    double textHeight,
    bool inline,
  })
  of(
    BuildContext context,
    PrismTabBarStyle style,
    List<PrismTab> tabs, {
    required bool vertical,
    bool? compactHeight,
  }) {
    final chrome = PrismChrome.maybeOf(context);
    final systemRail = vertical && (chrome?.systemTabRail ?? false);
    final compact =
        (compactHeight ?? chrome?.compactHeight ?? false) &&
        (!vertical || systemRail || compactHeight != null);
    final padding =
        (style.padding ??
                (vertical
                    ? const EdgeInsets.symmetric(horizontal: 2, vertical: 6)
                    : EdgeInsets.symmetric(
                        horizontal: compact ? 2 : 8,
                        vertical: 4,
                      )))
            .resolve(Directionality.of(context));
    final labels = systemRail
        ? PrismTabLabelBehavior.never
        : style.labelBehavior ??
              (vertical
                  ? PrismTabLabelBehavior.never
                  : PrismTabLabelBehavior.always);
    final labeled = labels != PrismTabLabelBehavior.never;
    final inline = compact && !vertical && labeled;
    final iconSize = style.iconSize ?? (compact && !vertical ? 18 : 25);
    final textStyle = prismTextStyle(
      context,
      TextStyle(fontSize: inline ? 12 : 10, height: 1.2),
    ).merge(style.labelStyle);
    final textHeight =
        MediaQuery.textScalerOf(context).scale(textStyle.fontSize ?? 10) *
        (textStyle.height ?? 1.2);
    final labelHeight = labeled ? textHeight + 2 : 0.0;
    var height = vertical
        ? math.max<double>(compact ? 40 : 44, iconSize + 8)
        : inline
        ? math.max(style.height ?? 36, math.max(iconSize, textHeight) + 8)
        : math.max(
            style.height ?? (compact ? 36 : 54),
            iconSize + labelHeight + 8,
          );
    final lensStyle = (PrismTheme.of(context).lens ?? const PrismLensStyle())
        .merge(style.lens);
    final selectionShape =
        style.selectionShape ?? lensStyle.shape ?? PrismShape.capsule;
    var contentWidth = inline ? 0.0 : iconSize;
    if (labeled) {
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
    if (vertical && labeled) {
      height = math.max(height, contentWidth + 16);
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final slot = vertical
        ? math.max<double>(
            compact ? 46 : 50,
            iconSize + (compact ? 21 : 25) + labelHeight,
          )
        : math.max(
            style.minimumTabWidth ?? (compact ? 0 : 86),
            (contentWidth * dpr).ceil() / dpr +
                (inline ? iconSize + inlineLabelGap : 0) +
                (style.labelPadding ?? (inline ? 22 : 32)),
          );
    final mainPadding = vertical ? padding.vertical : padding.horizontal;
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
      textHeight: textHeight,
      inline: inline,
    );
  }
}
