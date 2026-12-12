import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const ValueKey<String> _card = ValueKey('card');

Future<Rect> _stretched(
  WidgetTester tester,
  TextDirection direction,
  AlignmentGeometry alignment,
) async {
  Widget build(Offset drag) => Directionality(
    textDirection: direction,
    child: Center(
      child: PrismStretch.driven(
        drag: drag,
        physics: PrismStretchPhysics.native,
        alignment: alignment,
        child: const SizedBox(key: _card, width: 200, height: 200),
      ),
    ),
  );
  await tester.pumpWidget(build(Offset.zero));
  await tester.pumpWidget(build(const Offset(100, 0)));
  await tester.pumpAndSettle();
  return tester.getRect(find.byKey(_card));
}

void main() {
  testWidgets('a directional stretch anchor follows the text direction', (
    tester,
  ) async {
    final start = await _stretched(
      tester,
      TextDirection.rtl,
      AlignmentDirectional.bottomStart,
    );
    final right = await _stretched(
      tester,
      TextDirection.rtl,
      Alignment.bottomRight,
    );
    final left = await _stretched(
      tester,
      TextDirection.rtl,
      Alignment.bottomLeft,
    );
    expect(start, right);
    expect(start, isNot(left));
    expect(
      await _stretched(
        tester,
        TextDirection.ltr,
        AlignmentDirectional.bottomStart,
      ),
      left,
    );
  });
}
