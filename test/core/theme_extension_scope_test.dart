import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart'
    show dispatchPrismHaptic;
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a ThemeData extension reaches colours, transparency and haptics '
      'beneath a PrismTheme that leaves them unset', (tester) async {
    final events = <PrismHapticEvent>[];
    late BuildContext inner;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            PrismThemeData(
              brightness: Brightness.dark,
              reduceTransparency: true,
              haptics: PrismHaptics((_, event) => events.add(event)),
            ),
          ],
        ),
        home: PrismTheme(
          data: const PrismThemeData(blur: 4),
          child: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    final resolver = PrismColorResolver.of(inner);
    expect(resolver.dark, isTrue);
    expect(resolver.reduceTransparency, isTrue);
    expect(PrismColors.of(inner).brightness, Brightness.dark);

    const event = PrismHapticEvent(
      PrismHapticComponent.tabBar,
      PrismHapticKind.selectionChange,
    );
    dispatchPrismHaptic(inner, event);
    expect(events, [event]);
  });
}
