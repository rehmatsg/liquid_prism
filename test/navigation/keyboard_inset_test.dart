import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart';

import '../support/view.dart';

void main() {
  testWidgets(
    'follows the window inset below a scaffold that consumes it, then settles',
    (tester) async {
      phone(tester);
      late BuildContext body;
      await tester.pumpWidget(
        MaterialApp(
          home: PrismScaffold(
            body: Builder(
              builder: (context) {
                body = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
      final seen = <PrismKeyboardInset>[];
      void record() => seen.add(PrismPlatform.keyboard.value);
      PrismPlatform.keyboard.addListener(record);

      for (final height in [120.0, 240.0, 336.0]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(MediaQuery.viewInsetsOf(body).bottom, 0);
      expect(seen, const [
        PrismKeyboardInset(height: 120, settled: false),
        PrismKeyboardInset(height: 240, settled: false),
        PrismKeyboardInset(height: 336, settled: false),
      ]);

      await tester.pump(PrismKeyboardInset.settleDelay);
      expect(seen.last, const PrismKeyboardInset(height: 336));
      await tester.pump(PrismKeyboardInset.settleDelay * 2);
      expect(seen, hasLength(4), reason: 'settling is reported once');

      PrismPlatform.keyboard.removeListener(record);
      expect(
        PrismPlatform.keyboard.value,
        const PrismKeyboardInset(height: 336),
      );
    },
  );
}
