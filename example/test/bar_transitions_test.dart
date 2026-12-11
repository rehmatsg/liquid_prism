import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'support.dart';

Finder _flying(IconData symbol) =>
    find.descendant(of: find.byType(PrismGroup), matching: find.byIcon(symbol));

void main() {
  testWidgets('bar transitions keep the leading, trailing and bottom '
      'capsules across a push', (tester) async {
    await pumpApp(tester);
    await openTab(tester, 'Components');
    await tapVisible(tester, find.byKey(const ValueKey('catalogue-pages')));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('open-bar-transitions')),
    );
    expect(find.byKey(const ValueKey('bar-transitions-close')), findsOneWidget);
    final close = tester.getCenter(find.byIcon(CupertinoIcons.xmark));

    await tester.tap(find.byKey(const ValueKey('bar-transitions-push')));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(_flying(CupertinoIcons.xmark), findsOneWidget);
    expect(_flying(CupertinoIcons.chevron_back), findsOneWidget);
    expect(_flying(CupertinoIcons.folder), findsOneWidget);
    expect(_flying(CupertinoIcons.trash), findsOneWidget);
    expect(_flying(CupertinoIcons.square_pencil), findsNWidgets(2));
    await settle(tester);
    expect(find.text('Page 2'), findsWidgets);
    expect(find.bySemanticsLabel('Bell'), findsOneWidget);
    expect(find.bySemanticsLabel('Trash'), findsOneWidget);
    expect(
      (tester.getCenter(find.byIcon(CupertinoIcons.chevron_back).last) - close)
          .dx
          .abs(),
      lessThan(2),
    );

    await tester.tap(find.byType(PrismBackButton).last);
    await settle(tester);
    expect(find.bySemanticsLabel('Heart'), findsOneWidget);
    expect(tester.getCenter(find.byIcon(CupertinoIcons.xmark)), close);
    expect(tester.takeException(), isNull);
  });
}
