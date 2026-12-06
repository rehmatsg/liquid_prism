import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:liquid_prism_example/data/contacts.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/data/seed.dart';

/// Which conversations the chat list shows.
enum ChatFilter {
  /// Every conversation.
  all,

  /// Only conversations with unread messages.
  unread,
}

/// The user's conversations and everything that changes them.
class ChatsStore extends ChangeNotifier {
  /// Creates a store seeded with sample conversations, timed by [clock].
  new({DateTime Function()? clock}) : clock = clock ?? DateTime.now {
    _conversations.addAll(seedConversations(this.clock()));
    filter.addListener(notifyListeners);
  }

  /// The source of the current time.
  final DateTime Function() clock;

  final List<Conversation> _conversations = [];
  var _serial = 0;

  /// Which conversations the list shows.
  final ValueNotifier<ChatFilter> filter = ValueNotifier(ChatFilter.all);

  /// Pinned conversations, in the order they were pinned.
  List<Conversation> get pinned => [
    for (final conversation in _conversations)
      if (conversation.pinned) conversation,
  ];

  /// Unpinned conversations matching [filter], newest first.
  List<Conversation> get recent {
    final list = [
      for (final conversation in _conversations)
        if (!conversation.pinned &&
            conversation.messages.isNotEmpty &&
            (filter.value == ChatFilter.all || conversation.unread))
          conversation,
    ]..sort((a, b) => b.updated!.compareTo(a.updated!));
    return list;
  }

  /// Conversations whose contact or messages mention [query], newest first.
  List<Conversation> search(String query) {
    final needle = query.trim().toLowerCase();
    final list = [
      for (final conversation in _conversations)
        if (conversation.messages.isNotEmpty &&
            (conversation.contact.name.toLowerCase().contains(needle) ||
                conversation.messages.any(
                  (message) => message.text.toLowerCase().contains(needle),
                )))
          conversation,
    ]..sort((a, b) => b.updated!.compareTo(a.updated!));
    return list;
  }

  /// How many conversations have unread messages, for the tab badge.
  late final ValueNotifier<int> unread = ValueNotifier(_unreadCount);

  int get _unreadCount => _conversations.where((c) => c.unread).length;

  @override
  void notifyListeners() {
    unread.value = _unreadCount;
    super.notifyListeners();
  }

  @override
  void dispose() {
    unread.dispose();
    filter.dispose();
    super.dispose();
  }

  /// The conversation with [id], or null once it has been deleted.
  Conversation? byId(String id) =>
      _conversations.where((c) => c.id == id).firstOrNull;

  /// The existing conversation with [contact], or a new, unsaved one.
  ///
  /// An assistant chat always starts fresh. A new conversation joins the
  /// list when its first message is sent.
  Conversation open(Contact contact) {
    if (!contact.assistant) {
      final existing = _conversations
          .where((c) => c.contact.id == contact.id)
          .firstOrNull;
      if (existing != null) return existing;
    }
    return Conversation(
      id: '${contact.id}-${_serial++}',
      contact: contact,
      messages: [],
    );
  }

  /// A new assistant chat.
  Conversation newAssistantChat() => open(prism);

  /// Creates a message stamped with the current time.
  Message message(Sender sender, String text) => Message(
    id: 'message-${_serial++}',
    sender: sender,
    text: text,
    time: clock(),
  );

  /// Adds [message] to [conversation], saving the conversation if it is new.
  void post(Conversation conversation, Message message) {
    conversation.messages.add(message);
    if (!_conversations.contains(conversation)) {
      _conversations.add(conversation);
    }
    notifyListeners();
  }

  /// Tells listeners that a message in a conversation changed.
  void changed() => notifyListeners();

  /// Pins or unpins the conversation.
  void togglePinned(Conversation conversation) {
    conversation.pinned = !conversation.pinned;
    notifyListeners();
  }

  /// Mutes or unmutes the conversation.
  void toggleMuted(Conversation conversation) {
    conversation.muted = !conversation.muted;
    notifyListeners();
  }

  /// Marks the conversation read or unread.
  void toggleUnread(Conversation conversation) {
    conversation.unread = !conversation.unread;
    notifyListeners();
  }

  /// Marks the conversation read.
  void markRead(Conversation conversation) {
    if (!conversation.unread) return;
    conversation.unread = false;
    notifyListeners();
  }

  /// Deletes the conversation.
  void delete(Conversation conversation) {
    _conversations.remove(conversation);
    notifyListeners();
  }

  /// Checks for new messages; one arrives after a short wait.
  Future<void> refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final candidates = [
      for (final conversation in _conversations)
        if (!conversation.contact.assistant && !conversation.pinned)
          conversation,
    ];
    if (candidates.isEmpty) return;
    final arrival = message(Sender.them, _arrivals[_serial % 3]);
    candidates[_serial % candidates.length]
      ..messages.add(arrival)
      ..unread = true;
    notifyListeners();
  }

  static const _arrivals = [
    'Just saw this, sounds good to me!',
    'Are you free for a quick call later?',
    'Sending the photos now 📸',
  ];
}
