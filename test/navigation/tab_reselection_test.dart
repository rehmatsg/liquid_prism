import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';

import '../support/navigation.dart';
import '../support/view.dart';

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

  group('tapping the selected tab in the sidebar', () {
    Future<List<int>> pump(
      WidgetTester tester, {
      List<Widget>? slivers,
      List<Widget>? tabs,
      ScrollController? controller,
      ValueNotifier<int>? selected,
    }) async {
      final index = selected ?? ValueNotifier(0);
      if (selected == null) addTearDown(index.dispose);
      final taps = <int>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: ValueListenableBuilder<int>(
            valueListenable: index,
            builder: (context, value, _) => PrismScaffold(
              tabBarPlacement: PrismTabBarPlacement.sidebar,
              tabBar: PrismTabBar(
                selectedIndex: value,
                onSelected: (next) {
                  taps.add(next);
                  index.value = next;
                },
                tabs: const [
                  PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
                  PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.star)),
                ],
              ),
              scrollController: controller,
              slivers: slivers,
              tabs: tabs,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return taps;
    }

    Finder row(String label) => find.descendant(
      of: find.byType(PrismSidebar),
      matching: find.text(label),
    );

    ScrollController scroll() {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      return controller;
    }

    testWidgets('scrolls the page to the top', (tester) async {
      window(tester, iPad);
      final controller = scroll();
      final taps = await pump(tester, slivers: rows(), controller: controller);
      controller.jumpTo(600);
      await tester.pumpAndSettle();

      await tester.tap(row('Home'));
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      expect(taps, [0]);
    });

    testWidgets('scrolls only the shown tab', (tester) async {
      window(tester, iPad);
      final controllers = [scroll(), scroll()];
      final selected = ValueNotifier(0);
      addTearDown(selected.dispose);
      final taps = await pump(
        tester,
        selected: selected,
        tabs: [
          for (final controller in controllers)
            PrismScaffold(scrollController: controller, slivers: rows()),
        ],
      );
      controllers[0].jumpTo(600);
      await tester.tap(row('Saved'));
      await tester.pumpAndSettle();
      expect(controllers[0].offset, 600);
      controllers[1].jumpTo(600);
      await tester.pumpAndSettle();

      await tester.tap(row('Saved'));
      await tester.pumpAndSettle();
      expect([for (final c in controllers) c.offset], [600, 0]);
      expect(taps, [1, 1]);
    });

    testWidgets('closes a sidebar over the page too', (tester) async {
      window(tester, (size: iPad.size.flipped, padding: iPad.padding));
      final controller = scroll();
      final taps = await pump(tester, slivers: rows(), controller: controller);
      controller.jumpTo(600);
      await tester.tap(find.bySemanticsLabel('Show sidebar'));
      await tester.pumpAndSettle();

      await tester.tap(row('Home'));
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      expect(find.byType(PrismSidebar), findsNothing);
      expect(taps, [0]);
    });
  });
}
