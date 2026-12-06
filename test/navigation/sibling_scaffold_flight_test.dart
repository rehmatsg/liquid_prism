import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

Future<void> pushAndPop(WidgetTester tester, Widget page) async {
  final nav = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CupertinoApp(
      navigatorKey: nav,
      home: const PrismScaffold(body: Text('base')),
    ),
  );
  nav.currentState!.push(CupertinoPageRoute<void>(builder: (_) => page));
  await tester.pumpAndSettle();
  nav.currentState!.pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('one scaffold in a route', (tester) async {
    await pushAndPop(tester, const PrismScaffold(body: Text('one')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('two sibling scaffolds, empty toolbars', (tester) async {
    await pushAndPop(
      tester,
      const Stack(
        children: [
          PrismScaffold(body: Text('a')),
          PrismScaffold(body: Text('b')),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('two sibling scaffolds, one non-flyable toolbar item', (
    tester,
  ) async {
    await pushAndPop(
      tester,
      Stack(
        children: [
          PrismScaffold(
            toolbar: [
              PrismToolbarItem(
                icon: const SizedBox(width: 20, height: 20),
                label: 'x',
                onPressed: () {},
              ),
            ],
            body: const Text('a'),
          ),
          PrismScaffold(
            toolbar: [
              PrismToolbarItem(
                icon: const SizedBox(width: 20, height: 20),
                label: 'y',
                onPressed: () {},
              ),
            ],
            body: const Text('b'),
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('two sibling scaffolds, flyable Icon toolbars', (tester) async {
    await pushAndPop(
      tester,
      Stack(
        children: [
          PrismScaffold(
            toolbar: [
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.add),
                label: 'x',
                onPressed: () {},
              ),
            ],
            body: const Text('a'),
          ),
          PrismScaffold(
            toolbar: [
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.share),
                label: 'y',
                onPressed: () {},
              ),
            ],
            body: const Text('b'),
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
