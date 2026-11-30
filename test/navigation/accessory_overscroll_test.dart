import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

void main() {
  Widget page({required bool large}) => CupertinoApp(
    home: PrismScaffold(
      title: const Text('Search'),
      largeTitle: large ? const Text('Search') : null,
      accessory: const PreferredSize(
        preferredSize: Size.fromHeight(52),
        child: SizedBox.expand(key: ValueKey('accessory')),
      ),
      slivers: [
        SliverList.builder(
          itemCount: 40,
          itemBuilder: (context, index) =>
              SizedBox(height: 60, child: Text('Row $index')),
        ),
      ],
    ),
  );

  testWidgets('the accessory follows a pull down under a large title', (
    tester,
  ) async {
    await tester.pumpWidget(page(large: true));
    await tester.pumpAndSettle();
    final accessory = find.byKey(const ValueKey('accessory'));
    final row = find.text('Row 0');
    final restAccessory = tester.getTopLeft(accessory).dy;
    final restRow = tester.getTopLeft(row).dy;

    final finger = await tester.startGesture(
      tester.getCenter(find.text('Row 4')),
    );
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 120));
    await tester.pump();
    final pulled = tester.getTopLeft(row).dy - restRow;
    expect(pulled, greaterThan(20));
    expect(
      tester.getTopLeft(accessory).dy - restAccessory,
      closeTo(pulled, .01),
    );

    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(accessory).dy, restAccessory);
  });

  testWidgets('a compact header keeps its accessory pinned on a pull down', (
    tester,
  ) async {
    await tester.pumpWidget(page(large: false));
    await tester.pumpAndSettle();
    final accessory = find.byKey(const ValueKey('accessory'));
    final rest = tester.getTopLeft(accessory).dy;
    final finger = await tester.startGesture(
      tester.getCenter(find.text('Row 4')),
    );
    await finger.moveBy(const Offset(0, 30));
    await finger.moveBy(const Offset(0, 120));
    await tester.pump();
    expect(tester.getTopLeft(accessory).dy, rest);
    await finger.up();
    await tester.pumpAndSettle();
  });
}
