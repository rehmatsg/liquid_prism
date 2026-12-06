import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismPressable;

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chat/assistant_reply.dart';
import 'package:liquid_prism_example/features/chat/chat_page.dart';
import 'package:liquid_prism_example/features/chat/chat_thread.dart';
import 'package:liquid_prism_example/features/chat/composer.dart';
import 'package:liquid_prism_example/features/chat/conversation_info.dart';
import 'package:liquid_prism_example/features/chat/message_views.dart';
import 'package:liquid_prism_example/shared/design.dart';

import 'support.dart';

Finder get _field => find.descendant(
  of: find.byKey(Composer.fieldKey),
  matching: find.byType(EditableText),
);

Future<void> _openPinned(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(ValueKey('pinned-$id')));
  await settle(tester);
  expect(find.byType(ChatPage), findsOneWidget);
}

void main() {
  testWidgets('a sent message gets a streamed, formatted reply', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await _openPinned(tester, 'prism');
    final conversation = app.chats.byId('prism')!;
    final before = conversation.messages.length;

    final send = find.byKey(Composer.sendKey);
    final mic = find.byKey(Composer.voiceKey);
    final micPosition = tester.getCenter(mic);
    final sendPosition = tester.getCenter(send);
    expect(tester.widget<PrismPressable>(send).onPressed, isNull);
    await tester.enterText(_field, 'Hi');
    await tester.pump();
    expect(tester.getCenter(mic), micPosition);
    expect(tester.getCenter(send), sendPosition);
    await tester.enterText(_field, 'Plan a weekend in Lisbon');
    await tester.pump();
    await tester.tap(find.byKey(Composer.sendKey));
    await tester.pump();
    expect(conversation.messages.length, before + 1);
    expect(conversation.messages.last.sender, Sender.me);
    expect(find.text('Plan a weekend in Lisbon'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TypingIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 700));
    final reply = conversation.messages.last;
    expect(reply.sender, Sender.assistant);
    expect(reply.streaming, isTrue);
    final partial = reply.text.length;

    await tester.pump(const Duration(milliseconds: 300));
    expect(reply.text.length, greaterThan(partial));

    for (var i = 0; i < 200 && reply.streaming; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(reply.streaming, isFalse);
    expect(reply.text, startsWith('# Two easy days in Lisbon'));
    await settle(tester);
    expect(find.text('Two easy days in Lisbon'), findsOneWidget);
    expect(find.byType(ReplyActions), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('regenerating a reply adds a version and a pager', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await _openPinned(tester, 'prism');
    final reply = app.chats.byId('prism')!.messages.last;
    await tapVisible(tester, find.bySemanticsLabel('Regenerate').last);
    for (var i = 0; i < 200 && reply.streaming; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await settle(tester);
    expect(reply.versions, hasLength(2));
    expect(find.text('2/2'), findsOneWidget);
    await tapVisible(tester, find.bySemanticsLabel('Previous version'));
    expect(reply.version, 0);
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('the composer grows with its text, up to six lines', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openPinned(tester, 'prism');
    final composer = find.byKey(Composer.fieldKey);
    final oneLine = tester.getSize(composer).height;
    await tester.enterText(_field, 'One\nTwo\nThree');
    await settle(tester);
    final threeLines = tester.getSize(composer).height;
    expect(threeLines, greaterThan(oneLine + 30));
    await tester.enterText(_field, List.filled(12, 'Line').join('\n'));
    await settle(tester);
    final capped = tester.getSize(composer).height;
    expect(capped, greaterThan(threeLines));
    expect(capped, lessThan(oneLine * 7));
    expect(tester.takeException(), isNull);
  });

  testWidgets('scrolling up offers a way back to the latest message', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openPinned(tester, 'prism');
    final jump = find.byKey(ChatThread.jumpKey);
    expect(jump, findsNothing);
    await tester.drag(find.byKey(ChatThread.scrollKey), const Offset(0, 600));
    await settle(tester);
    expect(jump, findsOneWidget);
    await tester.tap(jump);
    await settle(tester);
    expect(jump, findsNothing);
  });

  testWidgets('a new chat starts empty and takes a suggestion', (tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('chats-compose')));
    await settle(tester);
    expect(find.text('What’s on your mind?'), findsOneWidget);
    await tester.tap(buttonLabelled('How does glass bend light?').first);
    await tester.pump();
    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await settle(tester);
    expect(find.text('What’s on your mind?'), findsNothing);
    expect(find.text('Why glass bends light'), findsOneWidget);
    expect(app.chats.recent.first.contact.assistant, isTrue);
  });

  testWidgets('people reply in a bubble after typing', (tester) async {
    final app = await pumpApp(tester);
    await _openPinned(tester, 'maya');
    expect(app.chats.byId('maya')!.unread, isFalse);
    await tester.enterText(_field, 'See you at nine!');
    await tester.pump();
    await tester.tap(find.byKey(Composer.sendKey));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(TypingIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.byType(TypingIndicator), findsNothing);
    expect(app.chats.byId('maya')!.messages.last.sender, Sender.them);
  });

  testWidgets('an open composer and its thread avoid the vertical hinge', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(951, 669),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    await _openPinned(tester, 'maya');
    const fold = Rect.fromLTWH(455.5, 0, 40, 669);
    tester.view.displayFeatures = const [
      DisplayFeature(
        bounds: fold,
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    await settle(tester);
    expect(tester.getRect(find.byType(Composer)).overlaps(fold), isFalse);
    await tester.enterText(_field, 'Draft in progress');
    await settle(tester);
    expect(tester.getRect(find.byType(Composer)).overlaps(fold), isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, padding, hinge, column) in [
    (
      'a phone',
      phone,
      const EdgeInsets.only(top: 62, bottom: 34),
      null,
      (0.0, 402.0),
    ),
    (
      'a wide window',
      const Size(1180, 820),
      const EdgeInsets.only(top: 24, bottom: 20),
      null,
      (250.0, 930.0),
    ),
    (
      'a split window whose rail is wider than its safe area',
      const Size(951, 669),
      const EdgeInsets.only(right: 60, bottom: 34),
      const Rect.fromLTWH(420, 0, 40, 669),
      (0.0, 420.0),
    ),
  ]) {
    testWidgets('the composer and the thread share one column on $name', (
      tester,
    ) async {
      if (hinge != null) {
        tester.view.displayFeatures = [
          DisplayFeature(
            bounds: hinge,
            type: DisplayFeatureType.fold,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
      }
      await pumpApp(tester, size: size, padding: padding);
      await _openPinned(tester, 'maya');
      final (left, right) = column;
      final message = tester.getRect(find.byType(MessageBubble).first);
      expect(message.left, left + Space.page);
      expect(message.right, right - Space.page);
      final composer = tester.getRect(find.byType(Composer));
      expect(composer.left, left + Space.floating);
      expect(composer.right, right - Space.floating);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the Duo rail keeps the Prism title reachable after scrolling', (
    tester,
  ) async {
    await pumpApp(
      tester,
      size: const Size(466, 678),
      padding: const EdgeInsets.only(right: 84, bottom: 34),
    );
    await _openPinned(tester, 'prism');
    await tester.drag(find.byKey(ChatThread.scrollKey), const Offset(0, 300));
    await settle(tester);
    await tester.drag(find.byKey(ChatThread.scrollKey), const Offset(0, -300));
    await settle(tester);
    final title = find.bySemanticsLabel('Prism, Conversation Info');
    expect(title.hitTestable(), findsOneWidget);
    await tester.tap(title);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final info = find.byType(ConversationInfo);
    expect(tester.getTopLeft(info).dx, greaterThan(0));
    await settle(tester);
    expect(tester.getTopLeft(info).dx, closeTo(0, .1));
    expect(info, findsOneWidget);
    final scaffold = find.ancestor(
      of: info,
      matching: find.byType(PrismScaffold),
    );
    expect(tester.widget<PrismScaffold>(scaffold).backgroundColor?.a, 1);

    await tester.dragFrom(const Offset(2, 300), const Offset(74, 0));
    await settle(tester);
    expect(info, findsOneWidget);

    await tester.dragFrom(const Offset(2, 300), const Offset(325, 0));
    await settle(tester);
    expect(info, findsNothing);
    expect(title.hitTestable(), findsOneWidget);
  });

  testWidgets('the info pane shows the conversation settings', (tester) async {
    final app = await pumpApp(tester);
    await _openPinned(tester, 'leo');
    expect(
      tester.widget<PrismTitle>(find.byKey(ChatPage.titleKey)).avatar,
      isNotNull,
    );
    await tester.tap(find.bySemanticsLabel('Leo Brandt, Conversation Info'));
    await settle(tester);
    expect(find.byType(ConversationInfo), findsOneWidget);
    expect(find.byType(Composer), findsNothing);
    await tapVisible(
      tester,
      find.byWidgetPredicate(
        (widget) => widget is PrismSwitch && widget.label == 'Mute',
      ),
    );
    expect(app.chats.byId('leo')!.muted, isTrue);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.byType(Composer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
