import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoDynamicColor,
        CupertinoUserInterfaceLevel,
        CupertinoUserInterfaceLevelData;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/navigation/system_chrome_data.dart';

@internal
final class PrismColorResolver {
  const new({
    this.dark = false,
    this.highContrast = false,
    this.elevated = false,
    this.reduceTransparency = false,
  });

  factory of(BuildContext context) => PrismColorResolver(
    dark: PrismAppearanceScope.brightnessOf(context) == Brightness.dark,
    highContrast: MediaQuery.highContrastOf(context),
    elevated:
        CupertinoUserInterfaceLevel.maybeOf(context) ==
        CupertinoUserInterfaceLevelData.elevated,
    reduceTransparency:
        PrismAppearanceScope.reduceTransparencyOf(context) ??
        SystemChromeListener.instance.reduceTransparency.value,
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
    valueListenable: SystemChromeListener.instance.reduceTransparency,
    builder: (context, _, _) =>
        builder(context, PrismColorResolver.of(context)),
  );
}
