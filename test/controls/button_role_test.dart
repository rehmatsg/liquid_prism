import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

const _white = Color(0xFFFFFFFF);

Widget _app(Widget child, {PrismThemeData theme = const PrismThemeData()}) =>
    CupertinoApp(
      home: PrismTheme(
        data: theme,
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );

RawPrismSurface _surface(WidgetTester tester, [PrismRole? role]) =>
    tester.widget<RawPrismSurface>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RawPrismSurface && (role == null || widget.role == role),
      ),
    );

Color? _textColor(WidgetTester tester, String text) =>
    DefaultTextStyle.of(tester.element(find.text(text))).style.color;

Color? _iconColor(WidgetTester tester, IconData symbol) =>
    IconTheme.of(tester.element(find.byIcon(symbol))).color;

void main() {
  group('PrismButton roles', () {
    testWidgets('confirm takes the prominent look unless a variant says '
        'otherwise', (tester) async {
      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Done',
            role: PrismButtonRole.confirm,
            onPressed: () {},
          ),
        ),
      );
      expect(_surface(tester).glass?.tintColor, PrismColors.light.blue);
      expect(_textColor(tester, 'Done'), _white);

      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Done',
            role: PrismButtonRole.confirm,
            variant: PrismButtonVariant.regular,
            onPressed: () {},
          ),
        ),
      );
      expect(_surface(tester).glass?.tintColor, isNull);
    });

    testWidgets('cancel keeps the regular look', (tester) async {
      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Cancel',
            role: PrismButtonRole.cancel,
            onPressed: () {},
          ),
        ),
      );
      final cancel = (_surface(tester).glass, _textColor(tester, 'Cancel'));
      await tester.pumpWidget(
        _app(PrismButton(label: 'Cancel', onPressed: () {})),
      );
      expect(cancel, (_surface(tester).glass, _textColor(tester, 'Cancel')));
    });

    testWidgets(
      'the deprecated destructive flag maps to the destructive role',
      (tester) async {
        final flagged = PrismButton(
          label: 'Delete',
          destructive: true,
          onPressed: () {},
        );
        expect(flagged.role, PrismButtonRole.destructive);
        expect(flagged.destructive, isTrue);
        expect(
          PrismButton(
            label: 'Done',
            role: PrismButtonRole.confirm,
            onPressed: () {},
          ).destructive,
          isFalse,
        );
        await tester.pumpWidget(_app(flagged));
        expect(_textColor(tester, 'Delete'), PrismColors.light.red);
        await tester.pumpWidget(
          _app(
            PrismButton(
              label: 'Delete',
              role: PrismButtonRole.destructive,
              variant: PrismButtonVariant.prominent,
              onPressed: () {},
            ),
          ),
        );
        expect(_surface(tester).glass?.tintColor, PrismColors.light.red);
      },
    );

    testWidgets('close supplies the system close glyph when no icon is given', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          PrismButton.icon(
            label: 'Close',
            role: PrismButtonRole.close,
            onPressed: () {},
          ),
        ),
      );
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);

      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Close',
            role: PrismButtonRole.close,
            onPressed: () {},
          ),
        ),
      );
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);

      await tester.pumpWidget(
        _app(
          PrismButton.icon(
            label: 'Close',
            role: PrismButtonRole.close,
            onPressed: () {},
          ),
          theme: const PrismThemeData(
            toolbar: PrismToolbarStyle(
              closeIcon: Icon(CupertinoIcons.clear_circled),
            ),
          ),
        ),
      );
      expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
      expect(find.byIcon(CupertinoIcons.clear_circled), findsOneWidget);

      await tester.pumpWidget(
        _app(
          PrismButton.icon(
            label: 'Close',
            role: PrismButtonRole.close,
            icon: const Icon(CupertinoIcons.chevron_down),
            onPressed: () {},
          ),
        ),
      );
      expect(find.byIcon(CupertinoIcons.chevron_down), findsOneWidget);
      expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
    });

    testWidgets('a role keeps the button semantics and label', (tester) async {
      final handle = tester.ensureSemantics();
      Future<Object> semantics(PrismButtonRole? role) async {
        await tester.pumpWidget(
          _app(PrismButton(label: 'Action', role: role, onPressed: () {})),
        );
        final data = tester
            .getSemantics(find.bySemanticsLabel('Action'))
            .getSemanticsData();
        return (data.label, data.actions, data.flagsCollection);
      }

      final plain = await semantics(null);
      for (final role in PrismButtonRole.values) {
        expect(await semantics(role), plain, reason: '$role');
      }
      handle.dispose();
    });
  });

  group('PrismToolbarItem roles', () {
    Widget bar(List<PrismToolbarItem> items) =>
        _app(PrismToolbar(size: PrismToolbarSize.bottom, content: items));

    testWidgets('confirm stands alone in a prominent capsule', (tester) async {
      await tester.pumpWidget(
        bar([
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.share),
            label: 'Share',
            onPressed: () {},
          ),
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.checkmark),
            label: 'Done',
            role: PrismButtonRole.confirm,
            onPressed: () {},
          ),
        ]),
      );
      final capsules = tester
          .widgetList<RawPrismSurface>(find.byType(RawPrismSurface))
          .toList();
      expect(
        [for (final c in capsules) c.glass?.tintColor],
        [null, PrismColors.light.blue],
      );
      expect(_iconColor(tester, CupertinoIcons.checkmark), _white);
    });

    testWidgets('close shows the close glyph in a lone circle', (tester) async {
      await tester.pumpWidget(
        bar([
          PrismToolbarItem(
            label: 'Close',
            role: PrismButtonRole.close,
            onPressed: () {},
          ),
        ]),
      );
      expect(find.byIcon(CupertinoIcons.xmark), findsOneWidget);
      expect(find.text('Close'), findsNothing);
      expect(tester.getSize(find.byType(RawPrismSurface)), const Size(48, 48));
      expect(_surface(tester, PrismRole.toolbar).glass?.tintColor, isNull);
    });

    testWidgets('destructive draws the system red, on a red capsule when '
        'prominent', (tester) async {
      await tester.pumpWidget(
        bar([
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.trash),
            label: 'Delete',
            role: PrismButtonRole.destructive,
            onPressed: () {},
          ),
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.share),
            label: 'Share',
            onPressed: () {},
          ),
        ]),
      );
      expect(_iconColor(tester, CupertinoIcons.trash), PrismColors.light.red);
      expect(_iconColor(tester, CupertinoIcons.share), PrismColors.light.label);

      await tester.pumpWidget(
        bar([
          PrismToolbarItem(
            icon: const Icon(CupertinoIcons.trash),
            label: 'Delete',
            role: PrismButtonRole.destructive,
            prominent: true,
            onPressed: () {},
          ),
        ]),
      );
      expect(_surface(tester).glass?.tintColor, PrismColors.light.red);
      expect(_iconColor(tester, CupertinoIcons.trash), _white);
    });

    test('role takes part in item equality', () {
      void done() {}
      PrismToolbarItem item(PrismButtonRole? role) =>
          PrismToolbarItem(label: 'Done', role: role, onPressed: done);
      expect(item(PrismButtonRole.confirm), item(PrismButtonRole.confirm));
      expect(
        item(PrismButtonRole.confirm).hashCode,
        item(PrismButtonRole.confirm).hashCode,
      );
      expect(item(PrismButtonRole.confirm), isNot(item(null)));
      expect(item(PrismButtonRole.confirm).standsAlone, isTrue);
      expect(item(PrismButtonRole.cancel).standsAlone, isFalse);
      expect(item(PrismButtonRole.close).standsAlone, isFalse);
    });
  });
}
