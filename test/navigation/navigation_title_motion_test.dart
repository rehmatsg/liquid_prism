import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/navigation.dart';
import '../support/view.dart';

double opacityOf(WidgetTester tester, String title) => tester
    .widget<Opacity>(
      find.ancestor(of: find.text(title), matching: find.byType(Opacity)),
    )
    .opacity;

void main() {
  final reference = jsonDecode(
    File('test/fixtures/navigation_title_motion.json').readAsStringSync(),
  ) as Map<String, Object?>;
  for (final sliver in [false, true]) {
    testWidgets('zero reveal distance waits for scroll, '
        'custom fade timing works, sliver $sliver', (tester) async {
      phone(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        navigationBarPage(
          sliver: sliver,
          scroll: scroll,
          large: true,
          style: const PrismNavigationBarStyle(
            revealExtent: 0,
            largeTitleFadeDuration: Duration(milliseconds: 400),
            largeTitleFadeCurve: Curves.linear,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(opacityOf(tester, 'Large'), 1);
      expect(opacityOf(tester, 'Inline'), 0);
      scroll.jumpTo(1);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacityOf(tester, 'Large'), closeTo(.75, .001));
      await tester.pumpAndSettle();
      expect(opacityOf(tester, 'Inline'), 1);
      expect(tester.takeException(), isNull);
    });
    testWidgets('native title opacity trajectories, sliver $sliver', (
      tester,
    ) async {
      phone(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        navigationBarPage(
          sliver: sliver,
          scroll: scroll,
          large: true,
          style: const PrismNavigationBarStyle(),
        ),
      );
      await tester.pumpAndSettle();
      for (final direction in ['enter', 'exit']) {
        scroll.jumpTo(direction == 'enter' ? 100 : 0);
        await tester.pump();
        await tester.pump();
        var elapsed = 0;
        final transitions = reference['transitions']! as Map<String, Object?>;
        for (final point
            in (transitions[direction]! as List<Object?>)
                .cast<Map<String, Object?>>()) {
          final ms = point['ms']! as int;
          await tester.pump(Duration(milliseconds: ms - elapsed));
          elapsed = ms;
          expect(
            opacityOf(tester, 'Inline'),
            closeTo(point['opacity']! as num, .015),
            reason: '$direction at $ms ms vs native presentation trace',
          );
          if (ms == 50) {
            expect(
              opacityOf(tester, 'Large'),
              closeTo(direction == 'enter' ? .8708 : .1292, .003),
            );
          }
          if (ms == 100) {
            for (final title in ['Large', 'Inline']) {
              final filter = tester.widget<ImageFiltered>(
                find.ancestor(
                  of: find.text(title),
                  matching: find.byType(ImageFiltered),
                ),
              );
              expect(
                filter.enabled,
                title == 'Inline',
                reason: '$direction $title blur',
              );
            }
            expect(opacityOf(tester, 'Large'), closeTo(.5, .003));
          }
          if (ms >= 200) {
            expect(opacityOf(tester, 'Large'), direction == 'enter' ? 0 : 1);
          }
        }
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'reversal keeps the displayed title continuous, sliver $sliver',
      (tester) async {
        phone(tester);
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await tester.pumpWidget(
          navigationBarPage(
            sliver: sliver,
            scroll: scroll,
            large: true,
            style: const PrismNavigationBarStyle(),
          ),
        );
        await tester.pumpAndSettle();
        scroll.jumpTo(100);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        final before = opacityOf(tester, 'Inline');
        final y = tester.getTopLeft(find.text('Inline')).dy;
        scroll.jumpTo(0);
        await tester.pump();
        expect(opacityOf(tester, 'Inline'), closeTo(before, .001));
        expect(tester.getTopLeft(find.text('Inline')).dy, closeTo(y, .001));
        await tester.pumpAndSettle();
        expect(opacityOf(tester, 'Inline'), 0);
        expect(opacityOf(tester, 'Large'), 1);
      },
    );

    testWidgets('Reduce Motion swaps titles immediately, sliver $sliver', (
      tester,
    ) async {
      phone(tester);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await tester.pumpWidget(
        navigationBarPage(
          sliver: sliver,
          scroll: scroll,
          large: true,
          reduceMotion: true,
          style: const PrismNavigationBarStyle(),
        ),
      );
      await tester.pumpAndSettle();
      scroll.jumpTo(100);
      await tester.pump();
      await tester.pump();
      expect(opacityOf(tester, 'Inline'), 1);
      expect(opacityOf(tester, 'Large'), 0);
      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(opacityOf(tester, 'Inline'), 0);
      expect(opacityOf(tester, 'Large'), 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an inline title that goes away fades out of the bar and out '
      'of semantics at once', (tester) async {
    phone(tester);
    final semantics = tester.ensureSemantics();
    Widget page({required bool titled, bool reduced = false}) => CupertinoApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: PrismScaffold(
            title: titled ? const Text('Inbox') : null,
            subtitle: titled ? const Text('3 unread') : null,
            toolbar: [
              PrismToolbarItem(
                label: 'Edit',
                icon: const Icon(CupertinoIcons.pencil),
                onPressed: () {},
              ),
            ],
            navigationBarStyle: const PrismNavigationBarStyle(
              minimizationBehavior: PrismMinimizationBehavior.never,
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ),
    );

    await tester.pumpWidget(page(titled: true));
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'Inbox'), 1);

    await tester.pumpWidget(page(titled: false));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('3 unread'), findsOneWidget);
    expect(opacityOf(tester, 'Inbox'), lessThan(1));
    expect(find.bySemanticsLabel('Inbox'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('Inbox'), findsNothing);
    expect(find.text('3 unread'), findsNothing);

    await tester.pumpWidget(page(titled: true));
    await tester.pump(const Duration(milliseconds: 16));
    expect(opacityOf(tester, 'Inbox'), lessThan(1));
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'Inbox'), 1);

    await tester.pumpWidget(page(titled: false, reduced: true));
    await tester.pump();
    expect(find.text('Inbox'), findsNothing);
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  for (final device in [iPhone, duoUnfolded]) {
    testWidgets('a title that was all the bar had leaves with its row, '
        '${device.size}', (tester) async {
      window(tester, device);
      const field = ValueKey('field');
      Widget page({required bool searching}) => CupertinoApp(
        home: PrismScaffold(
          title: searching ? null : const Text('Inbox'),
          toolbar: [
            if (!searching)
              PrismToolbarItem(
                label: 'Search',
                icon: const Icon(CupertinoIcons.search),
                onPressed: () {},
              ),
          ],
          accessory: const PreferredSize(
            preferredSize: Size.fromHeight(56),
            child: SizedBox.expand(key: field),
          ),
          body: const SizedBox.expand(),
        ),
      );
      await tester.pumpWidget(page(searching: false));
      await tester.pumpAndSettle();
      final under = tester.getRect(find.byKey(field)).top;
      await tester.pumpWidget(page(searching: true));
      await tester.pump(const Duration(milliseconds: 16));
      final first = tester.getRect(find.byKey(field));
      expect(first.top, lessThan(under));
      expect(find.text('Inbox'), findsNothing);
      if (device == iPhone) {
        expect(
          find.byIcon(CupertinoIcons.search),
          findsNothing,
          reason: 'its button would be over what moved up',
        );
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(field)), first);
      await tester.pumpWidget(page(searching: false));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(find.byKey(field)).top, under);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }, variant: iOS);
  }

  testWidgets('a fading title goes when the last button goes', (tester) async {
    window(tester, iPhone);
    const field = ValueKey('field');
    Widget page({required bool titled, required bool button}) => CupertinoApp(
      home: PrismScaffold(
        title: titled ? const Text('Inbox') : null,
        toolbar: [
          if (button)
            PrismToolbarItem(
              label: 'Search',
              icon: const Icon(CupertinoIcons.search),
              onPressed: () {},
            ),
        ],
        accessory: const PreferredSize(
          preferredSize: Size.fromHeight(56),
          child: SizedBox.expand(key: field),
        ),
        body: const SizedBox.expand(),
      ),
    );
    await tester.pumpWidget(page(titled: true, button: true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(titled: false, button: true));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Inbox'), findsOneWidget);
    await tester.pumpWidget(page(titled: false, button: false));
    await tester.pump(const Duration(milliseconds: 16));
    final top = tester.getRect(find.byKey(field)).top;
    expect(find.text('Inbox'), findsNothing);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(field)).top, top);
  }, variant: iOS);
}
