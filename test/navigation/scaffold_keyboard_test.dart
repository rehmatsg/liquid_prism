import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart';

import '../support/view.dart';

void main() {
  testWidgets('keyboard inset is consumed once, with opt-out for descendants', (
    tester,
  ) async {
    Future<void> mount(bool resize) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 600),
            viewInsets: EdgeInsets.only(bottom: 200),
          ),
          child: PrismScaffold(
            resizeToAvoidBottomInset: resize,
            body: Builder(
              builder: (context) => Scaffold(
                body: SafeArea(
                  child: Column(
                    children: [
                      const TextField(),
                      Expanded(child: Container(key: const Key('remaining'))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await mount(true);
    final bodyContext = tester.element(find.byType(Scaffold).last);
    expect(MediaQuery.viewInsetsOf(bodyContext).bottom, 0);
    expect(MediaQuery.paddingOf(bodyContext).bottom, 200);
    expect(MediaQuery.viewPaddingOf(bodyContext).bottom, 200);
    final once = tester.getRect(find.byKey(const Key('remaining'))).bottom;
    expect(once, 400);
    await mount(false);
    expect(
      MediaQuery.viewInsetsOf(tester.element(find.byType(Scaffold).last))
          .bottom,
      200,
    );
    expect(tester.getRect(find.byKey(const Key('remaining'))).bottom, once);
  });

  testWidgets(
    'bottomBar never dips below its resting floor while the keyboard animates',
    (tester) async {
      const barKey = ValueKey<String>('bottom-bar');
      Widget page({PrismScaffoldStyle? style}) => MaterialApp(
        home: PrismScaffold(
          style: style,
          bottomBar: const SizedBox(
            key: barKey,
            height: 50,
            width: double.infinity,
          ),
          body: const SizedBox.expand(),
        ),
      );

      phone(tester);
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      final restBottom = tester.getRect(find.byKey(barKey)).bottom;
      expect(restBottom, closeTo(874 - 28, .01));

      for (final kb in [0.5, 4.0, 10.0, 17.5, 18.0]) {
        phone(tester, keyboard: kb);
        await tester.pumpWidget(page());
        await tester.pump();
        expect(
          tester.getRect(find.byKey(barKey)).bottom,
          lessThanOrEqualTo(restBottom + .01),
          reason: 'keyboard=$kb must not dip below resting bottom',
        );
      }

      phone(tester, keyboard: 300);
      await tester.pumpWidget(page());
      await tester.pump();
      expect(
        tester.getRect(find.byKey(barKey)).bottom,
        closeTo(874 - 310, .01),
      );

      phone(tester, keyboard: 5);
      await tester.pumpWidget(
        page(
          style: const PrismScaffoldStyle(
            bottomBarMargin: EdgeInsets.only(bottom: 16),
          ),
        ),
      );
      await tester.pump();
      expect(tester.getRect(find.byKey(barKey)).bottom, closeTo(874 - 21, .01));
    },
    variant: iOS,
  );
}
