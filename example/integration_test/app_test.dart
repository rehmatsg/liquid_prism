import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'initializes Prism, renders scaffold and controls, and checks bridges',
    (tester) async {
      await Prism.initialize();

      var enabled = false;
      var level = 0.5;
      var segment = 0;
      var tab = 0;
      var taps = 0;
      var color = const Color(0xFF0088FF);
      var colorFallbacks = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => PrismTheme(
              child: PrismScaffold(
                title: const PrismTitle(child: Text('Integration')),
                tabBar: PrismTabBar(
                  selectedIndex: tab,
                  onSelected: (value) => setState(() => tab = value),
                  tabs: const [
                    PrismTab(
                      icon: Icon(CupertinoIcons.sparkles),
                      label: 'Home',
                    ),
                    PrismTab(
                      icon: Icon(CupertinoIcons.slider_horizontal_3),
                      label: 'Controls',
                    ),
                  ],
                ),
                body: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 120, 20, 140),
                  children: [
                    const PrismSurface(
                      shape: PrismShape.rect(cornerRadius: 20),
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Glass Surface'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrismButton(
                      label: 'Action',
                      onPressed: () => setState(() => taps++),
                      child: Text('Action $taps'),
                    ),
                    const SizedBox(height: 16),
                    PrismSwitch(
                      value: enabled,
                      label: 'Toggle',
                      onChanged: (value) => setState(() => enabled = value),
                    ),
                    const SizedBox(height: 16),
                    PrismSlider(
                      value: level,
                      label: 'Level',
                      onChanged: (value) => setState(() => level = value),
                    ),
                    const SizedBox(height: 16),
                    PrismSegmentedControl<int>(
                      selectedValue: segment,
                      onValueChanged: (value) =>
                          setState(() => segment = value),
                      children: const {0: Text('One'), 1: Text('Two')},
                    ),
                    const SizedBox(height: 16),
                    PrismColorWell(
                      color: color,
                      title: 'Accent',
                      onChanged: (value) => setState(() => color = value),
                      onFallback: () => setState(() => colorFallbacks++),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Glass Surface'), findsOneWidget);
      expect(find.byType(PrismScaffold), findsOneWidget);
      expect(find.byType(PrismSurface), findsWidgets);

      await tester.tap(find.text('Action 0'));
      await tester.pumpAndSettle();
      expect(find.text('Action 1'), findsOneWidget);

      await tester.tap(find.byType(PrismSwitch));
      await tester.pumpAndSettle();
      expect(enabled, isTrue);

      await tester.tap(find.text('Two'));
      await tester.pumpAndSettle();
      expect(segment, 1);

      await tester.tap(find.text('Controls'));
      await tester.pumpAndSettle();
      expect(tab, 1);

      final supportsNative = await prismMenus.supportsNativeMenu;
      expect(supportsNative, isA<bool>());
      expect(prismMenus.isPresented, isFalse);

      if (!supportsNative) {
        await tester.tap(find.byType(PrismColorWell));
        await tester.pumpAndSettle();
        expect(colorFallbacks, 1);
      }

      expect(tester.takeException(), isNull);
    },
  );
}
