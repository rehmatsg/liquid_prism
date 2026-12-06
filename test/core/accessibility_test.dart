import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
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
            const PrismTextField(label: 'Name'),
            const PrismSearchField(),
            const PrismMenuRegion(
              menu: _menu,
              child: SizedBox.square(
                dimension: 44,
                child: Icon(CupertinoIcons.ellipsis, semanticLabel: 'More'),
              ),
            ),
            const PrismMenuRegion(
              menu: _menu,
              trigger: PrismMenuTrigger.longPress,
              child: PrismSurface(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('Hold for options'),
                ),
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

  testWidgets('a text field is one full-height node that focuses on tap', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 360,
            child: Column(
              key: ValueKey('fields'),
              mainAxisSize: MainAxisSize.min,
              children: [
                PrismTextField(label: 'Name'),
                PrismTextField(placeholder: 'Email'),
                PrismSearchField(),
              ],
            ),
          ),
        ),
      ),
    );
    Matcher field(String label, {String value = ''}) => isSemantics(
      label: label,
      value: value,
      isTextField: true,
      hasTapAction: true,
      size: const Size(360, 48),
      children: const <Matcher>[],
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey('fields'))),
      isSemantics(children: [field('Name'), field('Email'), field('Search')]),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Name'));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pump();
    final editors = find.byType(EditableText);
    expect(tester.widget<EditableText>(editors.first).focusNode.hasFocus, true);
    await tester.enterText(editors.at(1), 'maya@example.com');
    await tester.pump();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Email')),
      field('Email', value: 'maya@example.com'),
    );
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
            row(
              const Expanded(child: PrismTextField(label: 'Name')),
              'Required',
            ),
            row(const Expanded(child: PrismSearchField()), 'Recent'),
          ],
        ),
      ),
    );
    for (final label in [
      'Send',
      'Draft saved',
      'Wi-Fi',
      'Connected',
      'Name',
      'Required',
      'Search',
      'Recent',
    ]) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    semantics.dispose();
  });
}
