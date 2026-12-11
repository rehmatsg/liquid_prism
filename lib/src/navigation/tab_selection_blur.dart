import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

const double _nativeSelectionBlur = 2 * FrostPass.engineSigmaScale;

const double _coveringFrost = 3;

double _selectionBlurOver(double barFrost) =>
    barFrost >= _coveringFrost ? 0 : _nativeSelectionBlur;

@internal
double selectionBlur(
  BuildContext context, {
  required double? blur,
  required PrismOptics? optics,
  required PrismGlass? glass,
}) {
  final theme = PrismTheme.of(context);
  final explicit = blur ?? (optics != null ? optics.frost : theme.blur);
  if (explicit != null) return _selectionBlurOver(explicit);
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
  return _selectionBlurOver(
    FrostPass.effectiveSigma(
      FrostPass.resolve(
        kind: recipe.kind,
        dark: recipe.dark,
        frost: recipe.optics(0).frost,
        fillFrost: PrismRecipe.blurFillFrost,
        tint: recipe.tintAmount,
      ),
    ),
  );
}
