import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/prism_button.dart' show NativeButton;
import 'package:liquid_prism/src/rendering/surface.dart';

const _flat = <PrismButtonVariant>[
  PrismButtonVariant.bordered,
  PrismButtonVariant.borderless,
  PrismButtonVariant.plain,
];

Widget _app(
  Widget child, {
  PrismThemeData theme = const PrismThemeData(),
  Brightness brightness = Brightness.light,
}) => CupertinoApp(
  home: PrismTheme(
    brightness: brightness,
    data: theme,
    child: Align(alignment: Alignment.topLeft, child: child),
  ),
);

Color? _textColor(WidgetTester tester, String text) =>
    DefaultTextStyle.of(tester.element(find.text(text))).style.color;

Color _bordered(Color tint, PrismColors colors) =>
    tint.withValues(alpha: colors.tertiarySystemFill.a);

Finder get _face => find
    .descendant(of: find.byType(PrismButton), matching: find.byType(Opacity))
    .first;

void _expectFill(WidgetTester tester, Color? fill) {
  final button = tester.renderObject(find.byType(PrismButton));
  if (fill == null) {
    expect(button, isNot(paints..path()));
  } else {
    expect(button, paints..path(color: fill));
  }
}

void main() {
  group('flat PrismButton variants', () {
    testWidgets('build no glass surface in any constructor', (tester) async {
      for (final variant in _flat) {
        for (final button in [
          PrismButton(label: 'Save', variant: variant, onPressed: () {}),
          PrismButton.icon(
            label: 'Share',
            icon: const Icon(CupertinoIcons.share),
            variant: variant,
            onPressed: () {},
          ),
          PrismButton.menu(
            label: 'Sort',
            variant: variant,
            menu: const PrismMenu(
              children: [PrismMenuAction<int>(title: 'Name', value: 0)],
            ),
          ),
          PrismButton(
            label: 'Save',
            variant: variant,
            isLoading: true,
            onPressed: () {},
          ),
        ]) {
          await tester.pumpWidget(_app(button));
          expect(
            find.byType(RawPrismSurface),
            findsNothing,
            reason: '$variant',
          );
          expect(find.byType(PrismSurface), findsNothing, reason: '$variant');
        }
      }
      await tester.pumpWidget(
        _app(PrismButton(label: 'Save', onPressed: () {})),
      );
      expect(find.byType(RawPrismSurface), findsOneWidget);
    });

    testWidgets('match the native look in light and dark', (tester) async {
      for (final brightness in Brightness.values) {
        final colors = PrismColors(brightness);
        final looks = {
          PrismButtonVariant.bordered: (colors.blue, colors.tertiarySystemFill),
          PrismButtonVariant.borderless: (colors.blue, null),
          PrismButtonVariant.plain: (colors.label, null),
        };
        for (final MapEntry(key: variant, value: (label, fill))
            in looks.entries) {
          await tester.pumpWidget(
            _app(
              PrismButton(label: 'Save', variant: variant, onPressed: () {}),
              brightness: brightness,
            ),
          );
          expect(_textColor(tester, 'Save'), label, reason: '$variant');
          _expectFill(tester, fill);
          expect(tester.widget<Opacity>(_face).opacity, 1);
        }
      }
    });

    testWidgets('destructive draws the system red', (tester) async {
      const colors = PrismColors.light;
      for (final variant in _flat) {
        await tester.pumpWidget(
          _app(
            PrismButton(
              label: 'Delete',
              variant: variant,
              role: PrismButtonRole.destructive,
              onPressed: () {},
            ),
          ),
        );
        expect(_textColor(tester, 'Delete'), colors.red, reason: '$variant');
        _expectFill(
          tester,
          variant == PrismButtonVariant.bordered
              ? _bordered(colors.red, colors)
              : null,
        );
      }
    });

    testWidgets('disabled dims the label and neutralises the fill', (
      tester,
    ) async {
      const colors = PrismColors.light;
      for (final variant in _flat) {
        await tester.pumpWidget(
          _app(
            PrismButton(
              label: 'Delete',
              variant: variant,
              role: PrismButtonRole.destructive,
              onPressed: null,
            ),
          ),
        );
        expect(
          _textColor(tester, 'Delete'),
          colors.disabledLabel,
          reason: '$variant',
        );
        _expectFill(
          tester,
          variant == PrismButtonVariant.bordered
              ? colors.tertiarySystemFill
              : null,
        );
        await tester.tap(find.byType(PrismButton));
        await tester.pumpAndSettle();
        expect(tester.widget<Opacity>(_face).opacity, 1);
      }
    });

    testWidgets('dim while held and recover on release without scaling', (
      tester,
    ) async {
      for (final variant in _flat) {
        var taps = 0;
        await tester.pumpWidget(
          _app(
            PrismButton(
              label: 'Save',
              variant: variant,
              onPressed: () => taps++,
            ),
          ),
        );
        final size = tester.getSize(find.byType(PrismButton));
        final hold = await tester.startGesture(
          tester.getCenter(find.byType(PrismButton)),
        );
        await tester.pumpAndSettle();
        expect(
          tester.widget<Opacity>(_face).opacity,
          moreOrLessEquals(NativeButton.pressedOpacity),
          reason: '$variant',
        );
        expect(tester.getSize(find.byType(PrismButton)), size);
        expect(
          find.descendant(
            of: find.byType(PrismButton),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
        await hold.up();
        await tester.pumpAndSettle();
        expect(tester.widget<Opacity>(_face).opacity, 1);
        expect(taps, 1);
      }
    });

    testWidgets('keep the glass sizes for every size preset', (tester) async {
      for (final size in PrismControlSize.values) {
        Future<Size> measure(
          PrismButtonVariant variant, {
          bool icon = false,
        }) async {
          await tester.pumpWidget(
            _app(
              icon
                  ? PrismButton.icon(
                      label: 'Share',
                      icon: const Icon(CupertinoIcons.share),
                      variant: variant,
                      size: size,
                      onPressed: () {},
                    )
                  : PrismButton(
                      label: 'Save',
                      variant: variant,
                      size: size,
                      onPressed: () {},
                    ),
            ),
          );
          return tester.getSize(find.byType(PrismButton));
        }

        final glass = await measure(PrismButtonVariant.regular);
        final glassIcon = await measure(PrismButtonVariant.regular, icon: true);
        for (final variant in _flat) {
          expect(await measure(variant), glass, reason: '$variant $size');
          expect(
            await measure(variant, icon: true),
            glassIcon,
            reason: '$variant $size icon',
          );
        }
      }
    });

    testWidgets('keep the glass button semantics', (tester) async {
      final handle = tester.ensureSemantics();
      Future<Object> semantics(
        PrismButtonVariant variant, {
        bool enabled = true,
      }) async {
        await tester.pumpWidget(
          _app(
            PrismButton(
              label: 'Action',
              variant: variant,
              onPressed: enabled ? () {} : null,
            ),
          ),
        );
        final data = tester
            .getSemantics(find.bySemanticsLabel('Action'))
            .getSemanticsData();
        return (data.label, data.actions, data.flagsCollection);
      }

      for (final enabled in [true, false]) {
        final glass = await semantics(
          PrismButtonVariant.regular,
          enabled: enabled,
        );
        for (final variant in _flat) {
          expect(
            await semantics(variant, enabled: enabled),
            glass,
            reason: '$variant enabled: $enabled',
          );
        }
      }
      handle.dispose();
    });

    testWidgets('resolve the variant from widget, role, style, then theme', (
      tester,
    ) async {
      const themed = PrismThemeData(
        button: PrismButtonStyle(variant: PrismButtonVariant.bordered),
      );
      Future<bool> glass(PrismButton button) async {
        await tester.pumpWidget(_app(button, theme: themed));
        return find.byType(RawPrismSurface).evaluate().isNotEmpty;
      }

      expect(await glass(PrismButton(label: 'A', onPressed: () {})), isFalse);
      _expectFill(tester, PrismColors.light.tertiarySystemFill);
      expect(
        await glass(
          PrismButton(
            label: 'A',
            style: const PrismButtonStyle(variant: PrismButtonVariant.regular),
            onPressed: () {},
          ),
        ),
        isTrue,
      );
      expect(
        await glass(
          PrismButton(
            label: 'A',
            role: PrismButtonRole.confirm,
            onPressed: () {},
          ),
        ),
        isTrue,
      );
      expect(
        await glass(
          PrismButton(
            label: 'A',
            role: PrismButtonRole.confirm,
            variant: PrismButtonVariant.plain,
            onPressed: () {},
          ),
        ),
        isFalse,
      );
    });

    testWidgets('tint and foreground resolve local over theme', (tester) async {
      const colors = PrismColors.light;
      const green = Color(0xFF00AA00);
      const purple = Color(0xFF7700AA);
      const orange = Color(0xFFFF8800);
      const themed = PrismThemeData(
        tint: orange,
        button: PrismButtonStyle(tintColor: green),
      );
      Future<void> pump(
        PrismButtonVariant variant, {
        PrismButtonStyle? style,
        PrismThemeData theme = themed,
        PrismButtonRole? role,
      }) => tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Save',
            variant: variant,
            role: role,
            style: style,
            onPressed: () {},
          ),
          theme: theme,
        ),
      );

      await pump(
        PrismButtonVariant.bordered,
        theme: const PrismThemeData(tint: orange),
      );
      expect(_textColor(tester, 'Save'), orange);
      _expectFill(tester, colors.tertiarySystemFill);

      await pump(PrismButtonVariant.bordered);
      expect(_textColor(tester, 'Save'), green);
      _expectFill(tester, _bordered(green, colors));

      await pump(
        PrismButtonVariant.borderless,
        style: const PrismButtonStyle(tintColor: purple),
      );
      expect(_textColor(tester, 'Save'), purple);

      await pump(
        PrismButtonVariant.borderless,
        style: const PrismButtonStyle(foregroundColor: purple),
      );
      expect(_textColor(tester, 'Save'), purple);

      await pump(PrismButtonVariant.plain);
      expect(_textColor(tester, 'Save'), colors.label);

      await pump(
        PrismButtonVariant.borderless,
        role: PrismButtonRole.destructive,
        theme: const PrismThemeData(
          button: PrismButtonStyle(foregroundColor: green, tintColor: green),
        ),
      );
      expect(_textColor(tester, 'Save'), colors.red);

      await pump(
        PrismButtonVariant.bordered,
        role: PrismButtonRole.destructive,
        style: const PrismButtonStyle(foregroundColor: purple),
      );
      expect(_textColor(tester, 'Save'), purple);
      _expectFill(tester, _bordered(colors.red, colors));
    });

    testWidgets('the bordered fill is a capsule unless the style says '
        'otherwise', (tester) async {
      const corner = Offset(1, 1);
      Future<void> pump(PrismShape? shape) => tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Save',
            variant: PrismButtonVariant.bordered,
            style: PrismButtonStyle(shape: shape),
            onPressed: () {},
          ),
        ),
      );

      await pump(null);
      expect(
        tester.renderObject(find.byType(PrismButton)),
        paints..path(excludes: [corner]),
      );
      await pump(const PrismShape.roundedRect(cornerRadius: 0));
      expect(
        tester.renderObject(find.byType(PrismButton)),
        paints..path(includes: [corner]),
      );
    });
  });
}
