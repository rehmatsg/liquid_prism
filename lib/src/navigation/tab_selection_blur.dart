import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
double selectionBlur(
  BuildContext context, {
  required double? blur,
  required PrismOptics? optics,
  required PrismGlass? glass,
}) {
  final theme = PrismTheme.of(context);
  final explicit = blur ?? (optics != null ? optics.frost : theme.blur);
  if (explicit != null) return FrostPass.selectionSigmaOver(explicit);
  final recipe =
      PrismRecipe.resolve(
        glass ?? theme.glass ?? PrismGlass.regular,
        PrismTheme.materialBrightnessOf(context),
        PrismRole.tabBar,
        customOptics: false,
        highContrast: PrismColorResolver.of(context).highContrast,
      ).withTint(
        GlassTint.resolve(
          theme.glassTint,
          PrismSystemChrome.deviceGlassTintAmount.value,
        ),
      );
  return FrostPass.selectionSigmaOver(
    FrostPass.effectiveSigma(
      FrostPass.resolve(
        kind: recipe.kind,
        dark: recipe.dark,
        frost: recipe.optics.frost,
        tint: recipe.tintAmount,
      ),
    ),
  );
}
