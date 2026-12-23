import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';

import '../support/view.dart';

final Finder _field = find.byType(PrismSearchField);
final Finder _glass = find.descendant(
  of: _field,
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is ChromeMaterial && widget.role == PrismRole.searchField,
  ),
);

Widget _app(
  ScrollController scroll, {
  Widget? title,
  List<PrismToolbarContent> toolbar = const [],
  ValueChanged<String>? onChanged,
}) => CupertinoApp(
  home: PrismScaffold(
    title: title,
    largeTitle: const Text('Search'),
    toolbar: toolbar,
    scrollController: scroll,
    accessory: PrismSearchBar(field: PrismSearchField(onChanged: onChanged)),
    body: ListView(
      controller: scroll,
      children: const [SizedBox(height: 3000)],
    ),
  ),
);

void main() {
  testWidgets('it scrolls with the title, sticks under the status bar and '
      'turns to glass', (tester) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_app(scroll));
    await tester.pumpAndSettle();
    final rest = tester.getRect(_field);
    expect(rest.height, moreOrLessEquals(44));
    expect((rest.left, rest.right), (16, 386));
    expect(_glass, findsNothing);
    scroll.jumpTo(20);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(rest.top - 20));
    expect(_glass, findsNothing);
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(62));
    expect(_glass, findsOneWidget);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field), rest);
    expect(_glass, findsNothing);
  }, variant: iOS);

  testWidgets('bar buttons share the title’s row and scroll off with it', (
    tester,
  ) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    const add = ValueKey('add');
    await tester.pumpWidget(
      _app(
        scroll,
        title: const Text('Search'),
        toolbar: [
          PrismToolbarItem(
            key: add,
            label: 'Add',
            icon: const Icon(CupertinoIcons.add),
            onPressed: () {},
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.getRect(find.byKey(add));
    expect(tester.getRect(_field).top, moreOrLessEquals(116));
    expect(
      tester.getCenter(find.text('Search').first).dy,
      moreOrLessEquals(button.center.dy, epsilon: 3),
    );
    scroll.jumpTo(20);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(96));
    expect(tester.getRect(find.byKey(add)).top, button.top - 20);
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(62));
    expect(find.semantics.byLabel('Add'), findsNothing);
    expect(_glass, findsOneWidget);
  }, variant: iOS);

  testWidgets('a back button keeps its row, clear of the stuck field', (
    tester,
  ) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(const CupertinoApp(home: SizedBox()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          CupertinoPageRoute<void>(
            builder: (context) => (_app(
              scroll,
              title: const Text('Search'),
            ) as CupertinoApp).home!,
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(168, epsilon: .5));
    scroll.jumpTo(400);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, moreOrLessEquals(116));
    expect(find.byType(PrismBackButton), findsOneWidget);
  }, variant: iOS);

  testWidgets('a tap turns it to glass with a cancel button, which puts the '
      'plain field back', (tester) async {
    window(tester, iPhone);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final typed = <String>[];
    await tester.pumpWidget(_app(scroll, onChanged: typed.add));
    await tester.pumpAndSettle();
    final cancel = find.descendant(
      of: _field,
      matching: find.bySemanticsLabel('Cancel'),
    );
    expect(cancel, findsNothing);
    final editor = tester.state(find.byType(EditableText));
    await tester.tap(_field);
    await tester.pumpAndSettle();
    expect(cancel, findsOneWidget);
    expect(_glass, findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'a');
    expect(typed, ['a']);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(typed, ['a', '']);
    expect(_glass, findsNothing);
    expect(cancel, findsNothing);
    expect(tester.state(find.byType(EditableText)), same(editor));
  }, variant: iOS);

  for (final titled in [false, true]) {
    testWidgets('a search moves up into the bar, and back when it is '
        'cancelled, ${titled ? 'with' : 'without'} bar buttons', (
      tester,
    ) async {
      window(tester, iPhone);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      const content = ValueKey('content');
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: titled ? const Text('Browse') : null,
            largeTitle: const Text('Browse'),
            toolbar: [
              if (titled)
                PrismToolbarItem(
                  key: const ValueKey('add'),
                  label: 'Add',
                  icon: const Icon(CupertinoIcons.add),
                  onPressed: () {},
                ),
            ],
            scrollController: scroll,
            accessory: PrismSearchBar(field: const PrismSearchField()),
            body: ListView(
              controller: scroll,
              children: const [SizedBox(key: content, height: 3000)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final semantics = tester.ensureSemantics();
      final rest = tester.getRect(_field);
      expect(rest.top, moreOrLessEquals(116));
      final gap = tester.getRect(find.byKey(content)).top - rest.bottom;
      await tester.tap(_field);
      await tester.pump();
      var last = rest.top;
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final top = tester.getRect(_field).top;
        expect((top - last).abs(), lessThan(24));
        expect(
          tester.getRect(find.byKey(content)).top - top - rest.height,
          moreOrLessEquals(gap, epsilon: 3),
          reason: 'the page moves with the field',
        );
        if (top < rest.top - 24) {
          final fade = tester.widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text('Browse').last,
                  matching: find.byType(FadeTransition),
                )
                .first,
          );
          expect(fade.opacity.value, lessThan(.6));
        }
        last = top;
      }
      await tester.pumpAndSettle();
      expect(tester.getRect(_field).top, moreOrLessEquals(62));
      expect(find.semantics.byLabel('Browse'), findsNothing);
      if (titled) expect(find.semantics.byLabel('Add'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'menu');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(tester.getRect(_field).top, 62, reason: 'the search goes on');
      await tester.tap(
        find.descendant(of: _field, matching: find.bySemanticsLabel('Cancel')),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_field), rest);
      expect(find.semantics.byLabel('Browse'), findsOne);
      if (titled) expect(find.semantics.byLabel('Add'), findsOne);
      expect(_glass, findsNothing);
      semantics.dispose();
      expect(tester.takeException(), isNull);
    }, variant: iOS);
  }

  testWidgets('Reduce Motion alone moves a search into the bar and back at '
      'once', (tester) async {
    window(tester, iPhone);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_app(scroll));
    await tester.pumpAndSettle();
    final rest = tester.getRect(_field);
    Future<double> nextFrames() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      return tester.getRect(_field).top;
    }

    await tester.tap(_field);
    final lifted = await nextFrames();
    expect(lifted, lessThan(rest.top));
    await tester.pumpAndSettle();
    expect(tester.getRect(_field).top, lifted);
    await tester.tap(
      find.descendant(of: _field, matching: find.bySemanticsLabel('Cancel')),
    );
    expect(await nextFrames(), rest.top);
    await tester.pumpAndSettle();
    expect(tester.getRect(_field), rest);
  }, variant: iOS);

  testWidgets('larger text stays inside its height', (tester) async {
    window(tester, iPhone);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(_app(scroll));
    await tester.pumpAndSettle();
    expect(tester.getSize(_field).height, 44);
    expect(tester.takeException(), isNull);
  }, variant: iOS);

  group('a search that ends without being cancelled', () {
    Future<void> search(WidgetTester tester) async {
      await tester.tap(_field);
      await tester.enterText(find.byType(EditableText), 'menu');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(tester.getRect(_field).top, moreOrLessEquals(62));
    }

    testWidgets('by a switch to another tab leaves that page whole', (
      tester,
    ) async {
      window(tester, iPhone);
      final semantics = tester.ensureSemantics();
      final selected = ValueNotifier(0);
      addTearDown(selected.dispose);
      const body = ValueKey('body');
      PrismScaffold page(String title, {bool search = false}) => PrismScaffold(
        title: Text(title),
        largeTitle: search ? Text(title) : null,
        accessory: search
            ? PrismSearchBar(
                field: PrismSearchField(key: ValueKey('$title-field')),
              )
            : null,
        body: ListView(
          primary: false,
          children: [
            SizedBox(key: search ? null : body, height: 40),
            const SizedBox(height: 3000),
          ],
        ),
      );
      await tester.pumpWidget(
        CupertinoApp(
          home: ValueListenableBuilder(
            valueListenable: selected,
            builder: (context, index, _) => PrismScaffold(
              tabBar: PrismTabBar(
                selectedIndex: index,
                onSelected: (next) => selected.value = next,
                tabs: const [
                  PrismTab(label: 'One', icon: Icon(CupertinoIcons.house)),
                  PrismTab(label: 'Two', icon: Icon(CupertinoIcons.person)),
                  PrismTab(label: 'Three', icon: Icon(CupertinoIcons.gear)),
                ],
              ),
              tabs: [
                page('First', search: true),
                page('Second'),
                page('Third', search: true),
              ],
            ),
          ),
        ),
      );
      selected.value = 1;
      await tester.pumpAndSettle();
      final top = tester.getRect(find.byKey(body)).top;
      selected.value = 0;
      await tester.pumpAndSettle();
      await search(tester);
      selected.value = 1;
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(body)).top, moreOrLessEquals(top));
      expect(find.semantics.byLabel('Second'), findsOne);
      selected.value = 2;
      await tester.pumpAndSettle();
      expect(tester.getRect(_field).top, moreOrLessEquals(116));
      expect(find.semantics.byLabel('Third'), findsOne);
      semantics.dispose();
      expect(tester.takeException(), isNull);
    }, variant: iOS);

    for (final (name, change) in <(String, int)>[
      ('by removing the bar', 1),
      ('by disabling the field', 2),
      ('by another empty controller', 3),
    ]) {
      testWidgets('$name puts the title back', (tester) async {
        window(tester, iPhone);
        final semantics = tester.ensureSemantics();
        final step = ValueNotifier(0);
        final other = TextEditingController();
        addTearDown(step.dispose);
        addTearDown(other.dispose);
        await tester.pumpWidget(
          CupertinoApp(
            home: ValueListenableBuilder(
              valueListenable: step,
              builder: (context, step, _) => PrismScaffold(
                largeTitle: const Text('Browse'),
                accessory: step == 1
                    ? null
                    : PrismSearchBar(
                        field: PrismSearchField(
                          enabled: step != 2,
                          controller: step == 3 ? other : null,
                        ),
                      ),
                body: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await search(tester);
        expect(find.semantics.byLabel('Browse'), findsNothing);
        step.value = change;
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel('Browse'), findsOne);
        if (change != 1) {
          expect(tester.getRect(_field).top, moreOrLessEquals(116));
        }
        semantics.dispose();
        expect(tester.takeException(), isNull);
      }, variant: iOS);
    }
  });
}
