import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism_example/showcase/conversation_page.dart';

void main() {
  testWidgets('conversation title cycles through all three compositions', (
    tester,
  ) async {
    await tester.pumpWidget(const CupertinoApp(home: ConversationPage()));
    await tester.pumpAndSettle();
    PrismTitle title() => tester.widget(find.byType(PrismTitle));
    expect(title().avatar, isNotNull);
    for (final mode in [1, 2, 0]) {
      await tester.tap(find.text('Maya'));
      await tester.pumpAndSettle();
      expect(title().avatar != null, mode == 0);
      expect(title().leading != null, mode == 1);
      expect(
        find.text('Are we still on for coffee on Saturday?'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('first and last messages clear the bars', (tester) async {
    await pumpConversation(tester, const Size(402, 874));
    final composer = tester.getRect(find.byKey(composerKey));
    final photos = tester.getRect(find.byKey(photosKey));
    expect(photos.bottom, lessThanOrEqualTo(composer.top - 8));
    expect(photos.left, 16);
    expect(photos.right, 402 - 16);

    scrollable(tester).jumpTo(scrollable(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    final oldest = tester.getRect(find.text(hint));
    expect(oldest.top, greaterThanOrEqualTo(topChrome(tester) + 12));
  });

  testWidgets('the composer grows with text and rides the keyboard', (
    tester,
  ) async {
    await pumpConversation(tester, const Size(402, 874));
    final single = tester.getRect(find.byKey(composerKey));
    await tester.enterText(
      find.descendant(
        of: find.byKey(composerKey),
        matching: find.byType(EditableText),
      ),
      'One\nTwo\nThree',
    );
    await tester.pumpAndSettle();
    final grown = tester.getRect(find.byKey(composerKey));
    expect(grown.height, greaterThan(single.height));
    expect(grown.bottom, single.bottom);
    expect(
      tester.getRect(find.byKey(photosKey)).bottom,
      lessThanOrEqualTo(grown.top - 8),
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final raised = tester.getRect(find.byKey(composerKey));
    expect(raised.bottom, 874 - 336 - 8);
    expect(
      tester.getRect(find.byKey(photosKey)).bottom,
      lessThanOrEqualTo(raised.top - 8),
    );

    await tester.tap(action('Send'));
    await tester.pumpAndSettle();
    final cleared = tester.getRect(find.byKey(composerKey));
    expect(cleared.height, single.height);
    expect(
      tester.getRect(find.text('One\nTwo\nThree')).bottom,
      lessThanOrEqualTo(cleared.top - 8),
    );
  });

  testWidgets('the side rail keeps messages and composer beside it', (
    tester,
  ) async {
    tester.view
      ..padding = const FakeViewPadding(right: 84, bottom: 34)
      ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    await pumpConversation(tester, const Size(951, 669));
    final rail = tester.getRect(action('Call'));
    expect(rail.left, greaterThan(951 - 84));
    final mine = tester.getRect(
      find.text('Great, I would love to hear what you thought of it.').first,
    );
    expect(mine.right, lessThanOrEqualTo(951 - 84 - 16));
    expect(tester.getRect(action('Send')).right, lessThanOrEqualTo(951 - 84));
    expect(tester.getRect(find.byKey(photosKey)).right, 951 - 84 - 16);
    expect(tester.takeException(), isNull);
  });
}

const Key composerKey = ValueKey('conversation-composer');
const Key photosKey = ValueKey('conversation-photos');
const hint = 'Tap the name: avatar above → inline avatar → title only';

Future<void> pumpConversation(WidgetTester tester, Size size) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(const CupertinoApp(home: ConversationPage()));
  await tester.pumpAndSettle();
}

ScrollPosition scrollable(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('conversation-messages')),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

double topChrome(WidgetTester tester) => math.max(
  tester.getRect(find.byKey(const ValueKey('conversation-title'))).bottom,
  tester.getRect(action('Call')).bottom,
);

Finder action(String label) =>
    find.byWidgetPredicate((w) => w is PrismPressable && w.label == label);
