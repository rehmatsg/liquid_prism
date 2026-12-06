import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart' show RawPrismSurface;

import '../support/rendering.dart';

void main() {
  group('PrismColors', () {
    test('uses the measured Increase Contrast variants', () {
      const light = PrismColors(Brightness.light, highContrast: true);
      const dark = PrismColors(Brightness.dark, highContrast: true);
      expect(light.blue, const Color(0xFF1E6EF4));
      expect(dark.blue, const Color(0xFF5CB8FF));
      expect(light.green, const Color(0xFF008932));
      expect(dark.green, const Color(0xFF4AD968));
      expect(light.tertiaryLabel.a, closeTo(.698, 1e-6));
      expect(dark.tertiaryLabel.a, closeTo(.549, 1e-6));
      expect(light.label, PrismColors.light.label);
      expect(light.sliderTrack, PrismColors.light.sliderTrack);
    });

    test('keeps the standard palette by default', () {
      expect(PrismColors.light.highContrast, isFalse);
      expect(
        const PrismColors(Brightness.light, highContrast: true),
        isNot(PrismColors.light),
      );
      expect(PrismColors.light.blue, const Color(0xFF0088FF));
      expect(PrismColors.dark.green, const Color(0xFF30D158));
    });

    testWidgets('PrismTheme.colorsOf follows Increase Contrast', (
      tester,
    ) async {
      late PrismColors colors;
      late Color tint;
      Future<void> pump({required bool highContrast}) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(highContrast: highContrast),
          child: PrismTheme(
            brightness: Brightness.dark,
            child: Builder(
              builder: (context) {
                colors = PrismTheme.colorsOf(context);
                tint = PrismTheme.tintOf(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await pump(highContrast: false);
      expect(colors, PrismColors.dark);
      expect(tint, const Color(0xFF0091FF));
      await pump(highContrast: true);
      expect(colors.highContrast, isTrue);
      expect(tint, const Color(0xFF5CB8FF));
    });
  });

  group('glass', () {
    PrismRecipe recipe({required bool dark, bool highContrast = false}) =>
        PrismRecipe.resolve(
          PrismGlass.regular,
          dark ? Brightness.dark : Brightness.light,
          PrismRole.button,
          customOptics: false,
          highContrast: highContrast,
        ).withTint(.5);

    test('takes the tinted body under Increase Contrast', () {
      final light = recipe(dark: false, highContrast: true);
      expect(light.tintAmount, 1);
      expect(light.faceFill, .5);
      final dark = recipe(dark: true, highContrast: true);
      expect(dark.tintAmount, 1);
      expect(dark.faceFill, GlassTint.increasedContrastDarkFill);
      expect(dark.faceGray, GlassTint.increasedContrastDarkGray);
    });

    test('high-contrast blue prominent glass uses its fitted matrix', () {
      for (final (dark, color) in [
        (false, const Color(0xFF1E6EF4)),
        (true, const Color(0xFF5CB8FF)),
      ]) {
        final tinted = PrismRecipe.resolve(
          PrismGlass.regular.tint(color),
          dark ? Brightness.dark : Brightness.light,
          PrismRole.button,
          customOptics: false,
          highContrast: true,
        );
        expect(
          tinted.tintMatrix,
          contrastTintMatrices[(dark, color.toARGB32() & 0xFFFFFF)],
        );
      }
    });

    testWidgets('surfaces resolve the contrast tint from MediaQuery', (
      tester,
    ) async {
      double resolvedTint() =>
          tester
                  .state(find.byType(RawPrismSurface))
                  .toDiagnosticsNode()
                  .getProperties()
                  .firstWhere((p) => p.name == 'glassTint')
                  .value!
              as double;
      Future<void> pump({required bool highContrast}) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(highContrast: highContrast),
          child: const PrismTheme(
            data: PrismThemeData(glassTint: .25),
            child: Center(
              child: SizedBox(width: 120, height: 44, child: PrismSurface()),
            ),
          ),
        ),
      );
      await pump(highContrast: false);
      expect(resolvedTint(), .25);
      await pump(highContrast: true);
      expect(resolvedTint(), 1);
    });
  });

  testWidgets('dark prominent labels turn black under Increase Contrast', (
    tester,
  ) async {
    Future<Color?> label({required bool highContrast}) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: GlobalKey(),
          child: MediaQuery(
            data: MediaQueryData(highContrast: highContrast),
            child: PrismTheme(
              brightness: Brightness.dark,
              child: PrismButton(
                label: 'Done',
                variant: PrismButtonVariant.prominent,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      return DefaultTextStyle.of(tester.element(find.text('Done'))).style.color;
    }

    expect(await label(highContrast: false), const Color(0xFFFFFFFF));
    expect(await label(highContrast: true), const Color(0xFF000000));
  });
}
