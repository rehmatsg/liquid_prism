import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'A')]);

Widget _app(Widget body) => CupertinoApp(
  home: PrismScaffold(
    title: const Text('Settings'),
    toolbar: [
      PrismToolbarItem(
        icon: const Icon(CupertinoIcons.share),
        label: 'Share',
        onPressed: () {},
      ),
    ],
    tabBar: PrismTabBar(
      selectedIndex: 0,
      onSelected: (_) {},
      tabs: const [
        PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
        PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.star)),
      ],
    ),
    body: body,
  ),
);

void main() {
  testWidgets('a representative page meets the tap target guidelines', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 160, 16, 160),
          children: [
            PrismButton(label: 'Continue', onPressed: () {}),
            PrismSwitch(label: 'Wi-Fi', value: true, onChanged: (_) {}),
            PrismSlider(label: 'Volume', value: .5, onChanged: (_) {}),
            PrismSegmentedControl<int>(
              selectedValue: 0,
              onValueChanged: (_) {},
              children: const {0: Text('Day'), 1: Text('Week')},
            ),
            const PrismTextField(placeholder: 'Name'),
            const PrismSearchField(),
            const PrismMenuRegion(
              menu: _menu,
              child: SizedBox.square(
                dimension: 44,
                child: Icon(CupertinoIcons.ellipsis, semanticLabel: 'More'),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a menu region exposes one labelled button node', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PrismMenuRegion(
                menu: _menu,
                child: Icon(CupertinoIcons.ellipsis, semanticLabel: 'More'),
              ),
              PrismMenuRegion(
                menu: _menu,
                trigger: PrismMenuTrigger.longPress,
                child: PrismButton(label: 'Send', onPressed: () {}),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.semantics.byLabel('More'), findsOne);
    expect(
      tester.getSemantics(find.bySemanticsLabel('More')),
      isSemantics(label: 'More', isButton: true, hasTapAction: true),
    );
    expect(find.semantics.byLabel('Send'), findsOne);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('sibling text does not merge into a control label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Widget row(Widget control, String note) =>
        Semantics(container: true, child: Row(children: [control, Text(note)]));
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            row(PrismButton(label: 'Send', onPressed: () {}), 'Draft saved'),
            row(
              PrismSwitch(label: 'Wi-Fi', value: true, onChanged: (_) {}),
              'Connected',
            ),
          ],
        ),
      ),
    );
    for (final label in ['Send', 'Draft saved', 'Wi-Fi', 'Connected']) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    semantics.dispose();
  });
}
