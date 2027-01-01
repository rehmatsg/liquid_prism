import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/controls/prism_button.dart' show NativeButton;
import 'package:liquid_prism/src/rendering/recipe.dart' show FrostPass;
import 'package:liquid_prism/testing.dart';

import '../support/rendering.dart';
import '../support/view.dart';

final Finder _pill = find.byType(PrismSelection);

Widget _app(
  Widget child, {
  PrismThemeData theme = const PrismThemeData(),
  bool reduceMotion = false,
}) => CupertinoApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: PrismTheme(
      data: theme,
      child: Center(child: child),
    ),
  ),
);

Widget _favorite({
  VoidCallback? onPressed,
  bool isLoading = false,
  PrismButtonStyle? style,
}) => PrismButton.icon(
  label: 'Favorite',
  icon: const Icon(CupertinoIcons.heart),
  variant: PrismButtonVariant.inset,
  isLoading: isLoading,
  style: style,
  onPressed: onPressed,
);

void main() {
  tearDown(PrismTesting.reset);

  testWidgets('the pill blur follows the frost of the glass it sits on', (
    tester,
  ) async {
    const native = 2 * FrostPass.engineSigmaScale;
    Future<double> blur({
      double tint = .5,
      double? themeBlur,
      PrismOptics? themeOptics,
      double? surfaceBlur,
      PrismOptics? surfaceOptics,
      PrismButtonStyle? style,
    }) async {
      await tester.pumpWidget(
        _app(
          PrismSurface(
            blur: surfaceBlur,
            optics: surfaceOptics,
            child: _favorite(onPressed: () {}, style: style),
          ),
          theme: PrismThemeData(
            glassTint: tint,
            blur: themeBlur,
            optics: themeOptics,
          ),
        ),
      );
      return tester.widget<PrismSelection>(_pill).blur;
    }

    final frosted = PrismOptics.clear.copyWith(frost: 8);
    final sharp = PrismOptics.clear.copyWith(frost: 0);
    expect(await blur(), native);
    expect(await blur(tint: 1), 0);
    expect(await blur(themeBlur: 6), 0);
    expect(await blur(themeOptics: frosted), 0);
    expect(await blur(themeOptics: sharp, tint: 1), native);
    expect(await blur(surfaceBlur: 6), 0);
    expect(await blur(surfaceBlur: 0, tint: 1), native);
    expect(await blur(surfaceOptics: frosted), 0);
    expect(await blur(tint: 1, style: const PrismButtonStyle(blur: 5)), 5);
  });

  testWidgets('the pill blur follows the device Liquid Glass setting live', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(PrismSurface(child: _favorite(onPressed: () {}))),
    );
    double blur() => tester.widget<PrismSelection>(_pill).blur;
    expect(blur(), greaterThan(0));
    PrismTesting.setSystemChrome(null, glassTintAmount: 1);
    await tester.pump();
    await tester.pump();
    expect(blur(), 0);
  }, variant: iOS);

  testWidgets('nothing above the pill turns translucent', (tester) async {
    void expectOpaque(String reason) => expect(
      tester
          .widgetList<Opacity>(
            find.ancestor(of: _pill, matching: find.byType(Opacity)),
          )
          .where((widget) => widget.opacity < 1),
      isEmpty,
      reason: reason,
    );
    Iterable<double> contentOpacities() => tester
        .widgetList<Opacity>(
          find.descendant(of: _pill, matching: find.byType(Opacity)),
        )
        .map((widget) => widget.opacity);

    for (final reduceMotion in [false, true]) {
      await tester.pumpWidget(
        _app(
          PrismSurface(child: _favorite(onPressed: () {})),
          reduceMotion: reduceMotion,
        ),
      );
      final hold = await tester.startGesture(tester.getCenter(_pill));
      await tester.pumpAndSettle();
      expectOpaque('held, reduceMotion: $reduceMotion');
      expect(
        stretchesAbove(tester, _pill).any((stretch) => !stretch.isIdentity),
        !reduceMotion,
      );
      expect(
        contentOpacities().contains(NativeButton.pressedOpacity),
        reduceMotion,
      );
      await hold.up();
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      _app(PrismSurface(child: _favorite(onPressed: () {}, isLoading: true))),
    );
    expectOpaque('loading');
    await tester.pumpWidget(_app(PrismSurface(child: _favorite())));
    expectOpaque('disabled');
  });

  testWidgets('a disabled or loading button ignores taps', (tester) async {
    var taps = 0;
    Future<void> tap({bool enabled = true, bool isLoading = false}) async {
      await tester.pumpWidget(
        _app(
          PrismSurface(
            child: PrismButton(
              label: 'Favorite',
              variant: PrismButtonVariant.inset,
              enabled: enabled,
              isLoading: isLoading,
              onPressed: () => taps++,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(PrismButton));
      await tester.pump(const Duration(seconds: 1));
    }

    await tap(enabled: false);
    await tap(isLoading: true);
    expect(taps, 0);
    await tap();
    expect(taps, 1);
  });
}
