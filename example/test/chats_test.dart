import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/features/chats/conversation_row.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/confirm_dialog.dart';

import 'support.dart';

Finder _row(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(ConversationRow));

Future<void> _choose(WidgetTester tester, String name, String title) async {
  final region = tester.widget<PrismMenuRegion>(
    find
        .descendant(of: _row(name), matching: find.byType(PrismMenuRegion))
        .first,
  );
  final action = region.menu.children
      .whereType<PrismMenuAction<String>>()
      .firstWhere((action) => action.title == title);
  action.onSelected!();
  await settle(tester);
}

void main() {
  testWidgets('conversation rows end where the search field ends', (
    tester,
  ) async {
    await pumpApp(tester);
    final field = tester.getRect(find.byKey(const ValueKey('chats-search')));
    final chevron = find.descendant(
      of: _row('Weekend Hikes'),
      matching: find.byIcon(CupertinoIcons.chevron_forward),
    );
    expect(tester.getRect(chevron).right, field.right);
    final avatar = find.descendant(
      of: _row('Weekend Hikes'),
      matching: find.byType(ContactAvatar),
    );
    expect(tester.getRect(avatar).left, field.left);
  });

  testWidgets('pinned conversations sit above the rest, newest first', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    expect(find.byKey(const ValueKey('pinned-prism')), findsOneWidget);
    expect(find.byKey(const ValueKey('pinned-maya')), findsOneWidget);
    final recent = app.chats.recent;
    expect(recent.first.contact.name, 'Weekend Hikes');
    expect(
      tester.getTopLeft(_row('Weekend Hikes')).dy,
      lessThan(tester.getTopLeft(_row('Inês Duarte')).dy),
    );
    expect(find.text('9:41 AM'), findsNothing);
    expect(find.text('Yesterday'), findsWidgets);
  });

  testWidgets('search finds names and messages, then shows an empty state', (
    tester,
  ) async {
    await pumpApp(tester);
    final field = find.descendant(
      of: find.byKey(const ValueKey('chats-search')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, 'dumplings');
    await settle(tester);
    expect(find.byType(ConversationRow), findsOneWidget);
    expect(find.text('Noor Haddad'), findsOneWidget);
    expect(find.textContaining('dumplings'), findsWidgets);
    await tester.enterText(field, '  ines  duarte ');
    await settle(tester);
    expect(find.byType(ConversationRow), findsOneWidget);
    expect(find.text('Inês Duarte'), findsOneWidget);
    await tester.enterText(field, 'zzz');
    await settle(tester);
    expect(find.text('No Results'), findsOneWidget);
    await tester.enterText(field, '');
    await settle(tester);
    expect(find.byKey(const ValueKey('pinned-prism')), findsOneWidget);
  });

  testWidgets('the unread filter narrows the list', (tester) async {
    final app = await pumpApp(tester);
    app.chats.filter.value = ChatFilter.unread;
    await settle(tester);
    for (final conversation in app.chats.recent) {
      expect(conversation.unread, isTrue);
    }
    app.chats.recent.toList().forEach(app.chats.markRead);
    await settle(tester);
    expect(find.text('All Caught Up'), findsOneWidget);
  });

  testWidgets('pull to refresh brings in a new message', (tester) async {
    final app = await pumpApp(tester);
    final unread = app.chats.unread.value;
    await tester.fling(
      find.byType(ConversationRow).first,
      const Offset(0, 500),
      2000,
    );
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(app.chats.unread.value, unread + 1);
    expect(find.text('Just saw this, sounds good to me!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a conversation is deleted only after confirming', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    final row = _row('Sam Whitaker');
    await _choose(tester, 'Sam Whitaker', 'Delete');
    expect(find.byType(ConfirmCard), findsOneWidget);
    await tester.tap(buttonLabelled('Cancel').first);
    await settle(tester);
    expect(app.chats.byId('sam'), isNotNull);

    await _choose(tester, 'Sam Whitaker', 'Delete');
    await tester.tap(
      find.descendant(
        of: find.byType(ConfirmCard),
        matching: find.byWidgetPredicate(
          (widget) => widget is PrismButton && widget.label == 'Delete',
        ),
      ),
    );
    await settle(tester);
    expect(app.chats.byId('sam'), isNull);
    expect(row, findsNothing);
  });

  testWidgets('the context menu pins and mutes', (tester) async {
    final app = await pumpApp(tester);
    expect(
      tester
          .widget<PrismMenuRegion>(
            find
                .descendant(
                  of: _row('Inês Duarte'),
                  matching: find.byType(PrismMenuRegion),
                )
                .first,
          )
          .trigger,
      PrismMenuTrigger.longPress,
    );
    await _choose(tester, 'Inês Duarte', 'Mute');
    expect(app.chats.byId('ines')!.muted, isTrue);
    await _choose(tester, 'Inês Duarte', 'Pin');
    expect(find.byKey(const ValueKey('pinned-ines')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
