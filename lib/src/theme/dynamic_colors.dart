import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoDynamicColor,
        CupertinoUserInterfaceLevel,
        CupertinoUserInterfaceLevelData;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_form_style.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
import 'package:liquid_prism/src/controls/prism_slider_style.dart';
import 'package:liquid_prism/src/controls/prism_switch_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/controls/prism_tip_style.dart';
import 'package:liquid_prism/src/controls/prism_tooltip_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_toast_style.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/rendering/edge_blur.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
final class PrismColorResolver {
  const new({
    this.dark = false,
    this.highContrast = false,
    this.elevated = false,
    this.reduceTransparency = false,
  });

  factory of(BuildContext context) => PrismColorResolver(
    dark: PrismTheme.brightnessOf(context) == Brightness.dark,
    highContrast: MediaQuery.highContrastOf(context),
    elevated:
        CupertinoUserInterfaceLevel.maybeOf(context) ==
        CupertinoUserInterfaceLevelData.elevated,
    reduceTransparency:
        PrismTheme.of(context).reduceTransparency ??
        PrismSystemChrome.reduceTransparency.value,
  );

  final bool dark;
  final bool highContrast;
  final bool elevated;
  final bool reduceTransparency;

  Color call(Color color) => color is! CupertinoDynamicColor
      ? color
      : switch ((dark, highContrast, elevated)) {
          (false, false, false) => color.color,
          (false, true, false) => color.highContrastColor,
          (false, false, true) => color.elevatedColor,
          (false, true, true) => color.highContrastElevatedColor,
          (true, false, false) => color.darkColor,
          (true, true, false) => color.darkHighContrastColor,
          (true, false, true) => color.darkElevatedColor,
          (true, true, true) => color.darkHighContrastElevatedColor,
        };

  Color? maybe(Color? color) => color == null ? null : this(color);

  TextStyle? text(TextStyle? style) => style?.copyWith(
    color: maybe(style.color),
    backgroundColor: maybe(style.backgroundColor),
    decorationColor: maybe(style.decorationColor),
  );
}

@internal
class ResolvedColorsBuilder extends StatelessWidget {
  const new({super.key, required this.builder});

  final Widget Function(BuildContext context, PrismColorResolver colors)
  builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: PrismSystemChrome.reduceTransparency,
    builder: (context, _, _) =>
        builder(context, PrismColorResolver.of(context)),
  );
}

@internal
extension PrismGlassColors on PrismGlass {
  PrismGlass resolve(PrismColorResolver colors) =>
      tint(colors.maybe(tintColor));
}

@internal
extension PrismOpticsColors on PrismOptics {
  PrismOptics resolve(PrismColorResolver colors) =>
      copyWith(tint: colors(tint));
}

@internal
extension PrismEdgeBlurStripColors on PrismEdgeBlurStrip {
  PrismEdgeBlurStrip resolve(PrismColorResolver colors) => copyWith(
    fadeColor: colors.maybe(fadeColor),
    sigma: colors.reduceTransparency ? 0 : null,
    haze: colors.reduceTransparency ? 0 : null,
  );
}

@internal
extension PrismButtonStyleColors on PrismButtonStyle {
  PrismButtonStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    foregroundColor: colors.maybe(foregroundColor),
    tintColor: colors.maybe(tintColor),
  );
}

@internal
extension PrismFormStyleColors on PrismFormStyle {
  PrismFormStyle resolve(PrismColorResolver colors) => copyWith(
    backgroundColor: colors.maybe(backgroundColor),
    separatorColor: colors.maybe(separatorColor),
    headerStyle: colors.text(headerStyle),
    footerStyle: colors.text(footerStyle),
    labelStyle: colors.text(labelStyle),
    errorStyle: colors.text(errorStyle),
  );
}

@internal
extension PrismSearchStyleColors on PrismSearchStyle {
  PrismSearchStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    placeholderStyle: colors.text(placeholderStyle),
    iconColor: colors.maybe(iconColor),
    cursorColor: colors.maybe(cursorColor),
    clearColor: colors.maybe(clearColor),
    restingColor: colors.maybe(restingColor),
    tokenColor: colors.maybe(tokenColor),
    selectedTokenColor: colors.maybe(selectedTokenColor),
  );
}

@internal
extension PrismSegmentedStyleColors on PrismSegmentedStyle {
  PrismSegmentedStyle resolve(PrismColorResolver colors) => copyWith(
    labelStyle: colors.text(labelStyle),
    backgroundColor: colors.maybe(backgroundColor),
    thumbColor: colors.maybe(thumbColor),
    foregroundColor: colors.maybe(foregroundColor),
    selectedForegroundColor: colors.maybe(selectedForegroundColor),
  );
}

@internal
extension PrismSliderStyleColors on PrismSliderStyle {
  PrismSliderStyle resolve(PrismColorResolver colors) => copyWith(
    activeColor: colors.maybe(activeColor),
    inactiveColor: colors.maybe(inactiveColor),
    thumbColor: colors.maybe(thumbColor),
    tickColor: colors.maybe(tickColor),
  );
}

@internal
extension PrismSwitchStyleColors on PrismSwitchStyle {
  PrismSwitchStyle resolve(PrismColorResolver colors) => copyWith(
    activeColor: colors.maybe(activeColor),
    inactiveColor: colors.maybe(inactiveColor),
    thumbColor: colors.maybe(thumbColor),
  );
}

@internal
extension PrismTextFieldStyleColors on PrismTextFieldStyle {
  PrismTextFieldStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    placeholderStyle: colors.text(placeholderStyle),
    cursorColor: colors.maybe(cursorColor),
    clearColor: colors.maybe(clearColor),
  );
}

@internal
extension PrismToastStyleColors on PrismToastStyle {
  PrismToastStyle resolve(PrismColorResolver colors) => copyWith(
    backgroundColor: colors.maybe(backgroundColor),
    accentColor: colors.maybe(accentColor),
    titleStyle: colors.text(titleStyle),
    textStyle: colors.text(textStyle),
  );
}

@internal
extension PrismTipStyleColors on PrismTipStyle {
  PrismTipStyle resolve(PrismColorResolver colors) => copyWith(
    cardColor: colors.maybe(cardColor),
    imageColor: colors.maybe(imageColor),
    titleStyle: colors.text(titleStyle),
    messageStyle: colors.text(messageStyle),
  );
}

@internal
extension PrismTooltipStyleColors on PrismTooltipStyle {
  PrismTooltipStyle resolve(PrismColorResolver colors) =>
      copyWith(textStyle: colors.text(textStyle));
}

@internal
extension PrismTabBarStyleColors on PrismTabBarStyle {
  PrismTabBarStyle resolve(PrismColorResolver colors) => copyWith(
    labelStyle: colors.text(labelStyle),
    badgeColor: colors.maybe(badgeColor),
    badgeTextStyle: colors.text(badgeTextStyle),
    selectedColor: colors.maybe(selectedColor),
    unselectedColor: colors.maybe(unselectedColor),
    selectionColor: colors.maybe(selectionColor),
  );
}

@internal
extension PrismToolbarStyleColors on PrismToolbarStyle {
  PrismToolbarStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    foregroundColor: colors.maybe(foregroundColor),
    badgeColor: colors.maybe(badgeColor),
    badgeTextStyle: colors.text(badgeTextStyle),
    pressedColor: colors.maybe(pressedColor),
  );
}

@internal
extension PrismNavigationBarStyleColors on PrismNavigationBarStyle {
  PrismNavigationBarStyle resolve(PrismColorResolver colors) => copyWith(
    titleStyle: colors.text(titleStyle),
    largeTitleStyle: colors.text(largeTitleStyle),
    subtitleStyle: colors.text(subtitleStyle),
    largeSubtitleStyle: colors.text(largeSubtitleStyle),
  );
}
