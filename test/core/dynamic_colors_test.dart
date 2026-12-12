import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_form_style.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
import 'package:liquid_prism/src/controls/prism_slider_style.dart';
import 'package:liquid_prism/src/controls/prism_switch_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/controls/prism_tooltip_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/rendering/edge_blur.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart' show PrismFace;
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

CupertinoDynamicColor _dynamic(int id) => CupertinoDynamicColor(
  color: Color(0xFF000000 + id * 16),
  darkColor: Color(0xFF000001 + id * 16),
  highContrastColor: Color(0xFF000002 + id * 16),
  darkHighContrastColor: Color(0xFF000003 + id * 16),
  elevatedColor: Color(0xFF000004 + id * 16),
  darkElevatedColor: Color(0xFF000005 + id * 16),
  highContrastElevatedColor: Color(0xFF000006 + id * 16),
  darkHighContrastElevatedColor: Color(0xFF000007 + id * 16),
);

Color _darkHighContrast(int id) => Color(0xFF000003 + id * 16);

TextStyle _text(int id, Color Function(int) color) => TextStyle(
  fontSize: 13,
  color: color(id),
  backgroundColor: color(id + 1),
  decorationColor: color(id + 2),
);

Widget _app(Widget child) => WidgetsApp(
  color: const Color(0xFFFFFFFF),
  builder: (context, _) => Center(child: child),
);

void main() {
  const blue = CupertinoColors.systemBlue;

  group('PrismColorResolver', () {
    test('selects the variant for brightness, contrast and elevation', () {
      final color = _dynamic(0);
      Color pick({bool dark = false, bool contrast = false, bool up = false}) =>
          PrismColorResolver(dark: dark, highContrast: contrast, elevated: up)(
            color,
          );
      expect(pick(), color.color);
      expect(pick(dark: true), color.darkColor);
      expect(pick(contrast: true), color.highContrastColor);
      expect(pick(dark: true, contrast: true), color.darkHighContrastColor);
      expect(pick(up: true), color.elevatedColor);
      expect(pick(dark: true, up: true), color.darkElevatedColor);
      expect(pick(contrast: true, up: true), color.highContrastElevatedColor);
      expect(
        pick(dark: true, contrast: true, up: true),
        color.darkHighContrastElevatedColor,
      );
    });

    test('returns the identical instance for every non-dynamic colour', () {
      final plain = [
        const Color(0xFF3478F6),
        const Color.from(alpha: .5, red: .2, green: .4, blue: .6),
        CupertinoColors.white,
        const Color(0x00000000),
      ];
      for (final dark in [false, true]) {
        for (final highContrast in [false, true]) {
          for (final elevated in [false, true]) {
            final colors = PrismColorResolver(
              dark: dark,
              highContrast: highContrast,
              elevated: elevated,
            );
            for (final color in plain) {
              expect(identical(colors(color), color), isTrue);
              expect(identical(colors.maybe(color), color), isTrue);
            }
            expect(colors.maybe(null), isNull);
            expect(colors.text(null), isNull);
          }
        }
      }
    });

    testWidgets(
      'reads Prism brightness, high contrast and the interface level',
      (tester) async {
        late PrismColorResolver resolved;
        final probe = Builder(
          builder: (context) {
            resolved = PrismColorResolver.of(context);
            return const SizedBox();
          },
        );
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearAllTestValues);

        await tester.pumpWidget(_app(probe));
        expect(
          (resolved.dark, resolved.highContrast, resolved.elevated),
          (true, false, false),
        );

        await tester.pumpWidget(
          _app(PrismTheme(brightness: Brightness.light, child: probe)),
        );
        expect(resolved.dark, isFalse);

        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(highContrast: true);
        await tester.pumpWidget(
          _app(
            CupertinoUserInterfaceLevel(
              data: CupertinoUserInterfaceLevelData.elevated,
              child: probe,
            ),
          ),
        );
        expect(
          (resolved.dark, resolved.highContrast, resolved.elevated),
          (true, true, true),
        );
      },
    );
  });

  group('style resolution', () {
    const colors = PrismColorResolver(dark: true, highContrast: true);
    TextStyle text(int id) => _text(id, _dynamic);
    TextStyle resolved(int id) => _text(id, _darkHighContrast);
    const r = _darkHighContrast;
    const d = _dynamic;

    final cases = <String, (Object, Object)>{
      'PrismGlass': (
        PrismGlass.clear.tint(d(1)).interactive().resolve(colors),
        PrismGlass.clear.tint(r(1)).interactive(),
      ),
      'PrismOptics': (
        PrismOptics(frost: 4, tint: d(1)).resolve(colors),
        PrismOptics(frost: 4, tint: r(1)),
      ),
      'PrismEdgeBlurStrip': (
        PrismEdgeBlurStrip(
          edge: PrismEdge.top,
          extent: 40,
          fadeColor: d(1),
        ).resolve(colors),
        PrismEdgeBlurStrip(edge: PrismEdge.top, extent: 40, fadeColor: r(1)),
      ),
      'PrismButtonStyle': (
        PrismButtonStyle(
          iconSize: 20,
          textStyle: text(1),
          foregroundColor: d(4),
          tintColor: d(5),
        ).resolve(colors),
        PrismButtonStyle(
          iconSize: 20,
          textStyle: resolved(1),
          foregroundColor: r(4),
          tintColor: r(5),
        ),
      ),
      'PrismFormStyle': (
        PrismFormStyle(
          backgroundColor: d(1),
          separatorColor: d(2),
          headerStyle: text(3),
          footerStyle: text(6),
          labelStyle: text(9),
          errorStyle: text(12),
        ).resolve(colors),
        PrismFormStyle(
          backgroundColor: r(1),
          separatorColor: r(2),
          headerStyle: resolved(3),
          footerStyle: resolved(6),
          labelStyle: resolved(9),
          errorStyle: resolved(12),
        ),
      ),
      'PrismSearchStyle': (
        PrismSearchStyle(
          textStyle: text(1),
          placeholderStyle: text(4),
          iconColor: d(7),
          cursorColor: d(8),
          clearColor: d(9),
        ).resolve(colors),
        PrismSearchStyle(
          textStyle: resolved(1),
          placeholderStyle: resolved(4),
          iconColor: r(7),
          cursorColor: r(8),
          clearColor: r(9),
        ),
      ),
      'PrismSegmentedStyle': (
        PrismSegmentedStyle(
          labelStyle: text(1),
          backgroundColor: d(4),
          thumbColor: d(5),
          foregroundColor: d(6),
          selectedForegroundColor: d(7),
        ).resolve(colors),
        PrismSegmentedStyle(
          labelStyle: resolved(1),
          backgroundColor: r(4),
          thumbColor: r(5),
          foregroundColor: r(6),
          selectedForegroundColor: r(7),
        ),
      ),
      'PrismSliderStyle': (
        PrismSliderStyle(
          activeColor: d(1),
          inactiveColor: d(2),
          thumbColor: d(3),
          tickColor: d(4),
        ).resolve(colors),
        PrismSliderStyle(
          activeColor: r(1),
          inactiveColor: r(2),
          thumbColor: r(3),
          tickColor: r(4),
        ),
      ),
      'PrismSwitchStyle': (
        PrismSwitchStyle(
          activeColor: d(1),
          inactiveColor: d(2),
          thumbColor: d(3),
        ).resolve(colors),
        PrismSwitchStyle(
          activeColor: r(1),
          inactiveColor: r(2),
          thumbColor: r(3),
        ),
      ),
      'PrismTextFieldStyle': (
        PrismTextFieldStyle(
          textStyle: text(1),
          placeholderStyle: text(4),
          cursorColor: d(7),
          clearColor: d(8),
        ).resolve(colors),
        PrismTextFieldStyle(
          textStyle: resolved(1),
          placeholderStyle: resolved(4),
          cursorColor: r(7),
          clearColor: r(8),
        ),
      ),
      'PrismTooltipStyle': (
        PrismTooltipStyle(textStyle: text(1)).resolve(colors),
        PrismTooltipStyle(textStyle: resolved(1)),
      ),
      'PrismTabBarStyle': (
        PrismTabBarStyle(
          labelStyle: text(1),
          badgeColor: d(4),
          badgeTextStyle: text(5),
          selectedColor: d(8),
          unselectedColor: d(9),
          selectionColor: d(10),
        ).resolve(colors),
        PrismTabBarStyle(
          labelStyle: resolved(1),
          badgeColor: r(4),
          badgeTextStyle: resolved(5),
          selectedColor: r(8),
          unselectedColor: r(9),
          selectionColor: r(10),
        ),
      ),
      'PrismToolbarStyle': (
        PrismToolbarStyle(
          textStyle: text(1),
          foregroundColor: d(4),
          badgeColor: d(5),
          badgeTextStyle: text(6),
          pressedColor: d(9),
        ).resolve(colors),
        PrismToolbarStyle(
          textStyle: resolved(1),
          foregroundColor: r(4),
          badgeColor: r(5),
          badgeTextStyle: resolved(6),
          pressedColor: r(9),
        ),
      ),
      'PrismNavigationBarStyle': (
        PrismNavigationBarStyle(
          titleStyle: text(1),
          largeTitleStyle: text(4),
          subtitleStyle: text(7),
          largeSubtitleStyle: text(10),
        ).resolve(colors),
        PrismNavigationBarStyle(
          titleStyle: resolved(1),
          largeTitleStyle: resolved(4),
          subtitleStyle: resolved(7),
          largeSubtitleStyle: resolved(10),
        ),
      ),
    };
    for (final MapEntry(key: name, value: (actual, expected))
        in cases.entries) {
      test('$name resolves every colour and text colour', () {
        expect(actual, expected);
      });
    }
  });

  group('widgets', () {
    Color fill(WidgetTester tester, Finder of) => tester
        .widgetList<CustomPaint>(
          find.descendant(of: of, matching: find.byType(CustomPaint)),
        )
        .map((paint) => paint.painter)
        .whereType<PrismFace>()
        .single
        .color;

    Color label(WidgetTester tester) => tester
        .widget<RichText>(
          find.descendant(
            of: find.byType(PrismButton),
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!
        .color!;

    Future<Color> buttonTint(
      WidgetTester tester, {
      Brightness platform = Brightness.light,
      bool highContrast = false,
      Brightness? prism,
    }) async {
      tester.platformDispatcher
        ..platformBrightnessTestValue = platform
        ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
          highContrast: highContrast,
        );
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _app(
          PrismTheme(
            brightness: prism,
            child: PrismButton(
              label: 'Go',
              onPressed: () {},
              variant: PrismButtonVariant.prominent,
              style: const PrismButtonStyle(tintColor: blue),
            ),
          ),
        ),
      );
      return fill(tester, find.byType(PrismButton));
    }

    testWidgets('a dynamic button tint follows Prism brightness and contrast', (
      tester,
    ) async {
      expect(await buttonTint(tester), blue.color);
      expect(
        await buttonTint(tester, platform: Brightness.dark),
        blue.darkColor,
      );
      expect(
        await buttonTint(
          tester,
          platform: Brightness.dark,
          prism: Brightness.light,
        ),
        blue.color,
      );
      expect(
        await buttonTint(tester, platform: Brightness.dark, highContrast: true),
        blue.darkHighContrastColor,
      );
    });

    testWidgets('a dynamic theme tint colours the prominent button face', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _app(
          PrismTheme(
            tint: CupertinoColors.systemPink,
            child: PrismButton(
              label: 'Go',
              onPressed: () {},
              variant: PrismButtonVariant.prominent,
            ),
          ),
        ),
      );
      expect(
        fill(tester, find.byType(PrismButton)),
        CupertinoColors.systemPink.darkColor,
      );
    });

    testWidgets('a dynamic theme glass tint resolves at the surface', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        _app(
          PrismTheme(
            data: PrismThemeData(glass: PrismGlass.regular.tint(blue)),
            child: const PrismSurface(child: SizedBox(width: 80, height: 40)),
          ),
        ),
      );
      expect(fill(tester, find.byType(PrismSurface)), blue.darkColor);
    });

    testWidgets('flipping the platform brightness re-resolves', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Go',
            onPressed: () {},
            style: const PrismButtonStyle(foregroundColor: blue),
          ),
        ),
      );
      expect(label(tester), blue.color);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pump();
      expect(label(tester), blue.darkColor);
    });
  });
}
