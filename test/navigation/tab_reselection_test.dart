import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/primitives.dart';

void main() {
  testWidgets('maybeOf returns null when no scope is present', (tester) async {
    PrismTabReselection? found;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          found = PrismTabReselection.maybeOf(context);
          return const SizedBox();
        },
      ),
    );
    expect(found, isNull);
  });

  testWidgets('scope publishes notifier and reselect notifies listeners', (
    tester,
  ) async {
    final reselection = PrismTabReselection();
    addTearDown(reselection.dispose);
    PrismTabReselection? found;
    var count = 0;

    await tester.pumpWidget(
      PrismTabReselection.scope(
        reselection: reselection,
        child: Builder(
          builder: (context) {
            found = PrismTabReselection.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(found, same(reselection));
    found!.addListener(() => count++);

    reselection
      ..reselect()
      ..reselect();
    expect(count, 2);
  });

  testWidgets('scope notifies dependents only when notifier instance changes', (
    tester,
  ) async {
    final first = PrismTabReselection();
    final second = PrismTabReselection();
    addTearDown(() {
      first.dispose();
      second.dispose();
    });

    var builds = 0;
    PrismTabReselection? seen;
    final probe = Builder(
      builder: (context) {
        builds++;
        seen = PrismTabReselection.maybeOf(context);
        return const SizedBox();
      },
    );

    await tester.pumpWidget(
      PrismTabReselection.scope(reselection: first, child: probe),
    );
    expect(builds, 1);
    expect(seen, same(first));

    await tester.pumpWidget(
      PrismTabReselection.scope(reselection: first, child: probe),
    );
    expect(builds, 1);

    await tester.pumpWidget(
      PrismTabReselection.scope(reselection: second, child: probe),
    );
    expect(builds, 2);
    expect(seen, same(second));
  });
}
