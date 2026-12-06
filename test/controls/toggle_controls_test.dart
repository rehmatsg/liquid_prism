import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

void main() {
  const tint = Color(0xFF0088FF);

  Widget app(Widget child, {PrismButtonStyle? theme}) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(),
      child: PrismTheme(
        brightness: Brightness.light,
        tint: tint,
        data: PrismThemeData(button: theme),
        child: Center(child: child),
      ),
    ),
  );

  group('PrismButton.toggle', () {
    Future<List<bool>> pumpToggle(
      WidgetTester tester, {
      required bool selected,
      bool enabled = true,
      PrismButtonStyle? theme,
    }) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          PrismButton.toggle(
            label: 'Bold',
            selected: selected,
            onChanged: enabled ? changes.add : null,
          ),
          theme: theme,
        ),
      );
      return changes;
    }

    PrismGlass glass(WidgetTester tester) =>
        tester.widget<RawPrismSurface>(find.byType(RawPrismSurface)).glass!;

    Color label(WidgetTester tester) =>
        DefaultTextStyle.of(tester.element(find.text('Bold'))).style.color!;

    testWidgets('is regular glass when off and prominent when on', (
      tester,
    ) async {
      await pumpToggle(tester, selected: false);
      expect(glass(tester).tintColor, isNull);
      expect(label(tester), isNot(const Color(0xFFFFFFFF)));
      await pumpToggle(tester, selected: true);
      expect(glass(tester).tintColor, tint);
      expect(label(tester), const Color(0xFFFFFFFF));
    });

    testWidgets('a prominent theme does not turn an off toggle on', (
      tester,
    ) async {
      await pumpToggle(
        tester,
        selected: false,
        theme: const PrismButtonStyle(variant: PrismButtonVariant.prominent),
      );
      expect(glass(tester).tintColor, isNull);
    });

    testWidgets('proposes the opposite state on tap', (tester) async {
      var changes = await pumpToggle(tester, selected: false);
      await tester.tap(find.byType(PrismButton));
      expect(changes, [true]);
      changes = await pumpToggle(tester, selected: true);
      await tester.tap(find.byType(PrismButton));
      expect(changes, [false]);
    });

    testWidgets('reports a toggled state, not selection', (tester) async {
      final handle = tester.ensureSemantics();
      for (final selected in [false, true]) {
        await pumpToggle(tester, selected: selected);
        final node = tester.getSemantics(find.bySemanticsLabel('Bold'));
        expect(
          node.flagsCollection.isToggled,
          selected ? ui.Tristate.isTrue : ui.Tristate.isFalse,
        );
        expect(node.flagsCollection.isSelected, ui.Tristate.none);
        expect(node.flagsCollection.isButton, isTrue);
        expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), true);
      }
      await pumpToggle(tester, selected: true, enabled: false);
      final disabled = tester.getSemantics(find.bySemanticsLabel('Bold'));
      expect(disabled.flagsCollection.isToggled, ui.Tristate.isTrue);
      expect(disabled.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(
        disabled.getSemanticsData().hasAction(ui.SemanticsAction.tap),
        false,
      );
      handle.dispose();
    });
  });

  group('PrismFormRow with a trailing switch', () {
    testWidgets('is one element with the label, state and toggle action', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final changes = <bool>[];
      await tester.pumpWidget(
        app(
          PrismFormSection(
            children: [
              PrismFormRow(
                label: const Text('Wi-Fi'),
                trailing: PrismSwitch(value: true, onChanged: changes.add),
              ),
            ],
          ),
        ),
      );
      final node = tester.getSemantics(find.text('Wi-Fi'));
      final data = node.getSemanticsData();
      expect(node.mergeAllDescendantsIntoThisNode, isTrue);
      expect(data.label, 'Wi-Fi');
      expect(data.flagsCollection.isToggled, ui.Tristate.isTrue);
      expect(data.hasAction(ui.SemanticsAction.tap), true);
      tester.semantics.tap(find.semantics.byLabel('Wi-Fi'));
      await tester.pump();
      expect(changes, [false]);

      await tester.tap(find.text('Wi-Fi'));
      await tester.pumpAndSettle();
      expect(changes, [false], reason: 'The label is not a tap target.');
      handle.dispose();
    });

    testWidgets('a row with content keeps its own nodes', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const PrismFormSection(
            children: [
              PrismFormRow(label: Text('Version'), child: Text('1.0')),
            ],
          ),
        ),
      );
      expect(
        tester.getSemantics(find.text('Version')).label,
        isNot(contains('1.0')),
      );
      handle.dispose();
    });
  });
}
