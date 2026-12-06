import 'package:flutter/foundation.dart';

/// Someone the user talks to: a person, a group or the Prism assistant.
@immutable
class Contact {
  /// Creates a contact.
  const new({
    required this.id,
    required this.name,
    required this.hue,
    this.avatar,
    this.assistant = false,
  });

  /// A stable identifier.
  final String id;

  /// The display name.
  final String name;

  /// The hue, 0 to 360, of the disc drawn when there is no avatar image.
  final double hue;

  /// The asset path of the avatar image, if any.
  final String? avatar;

  /// Whether this is the simulated assistant, whose replies stream in.
  final bool assistant;

  /// Up to two initials for the fallback avatar.
  String get initials {
    final words = name.split(' ').where((word) => word.isNotEmpty);
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  /// The first word of [name].
  String get firstName => name.split(' ').first;
}

/// Who wrote a message.
enum Sender {
  /// The user.
  me,

  /// Another person.
  them,

  /// The Prism assistant.
  assistant,
}

/// One message in a conversation. Assistant replies keep every version.
class Message {
  /// Creates a message whose first version is [text].
  new({
    required this.id,
    required this.sender,
    required String text,
    required this.time,
  }) : versions = [text];

  /// A stable identifier, used as the message's key.
  final String id;

  /// Who wrote it.
  final Sender sender;

  /// When it was sent.
  final DateTime time;

  /// Every version of the text; regenerating a reply adds one.
  final List<String> versions;

  /// The index of the version on screen.
  int version = 0;

  /// The user's rating: 1 helpful, -1 not helpful, 0 unrated.
  int rating = 0;

  /// How many characters of the current version have arrived.
  int? revealed;

  /// The current version as far as it has arrived.
  String get text {
    final full = versions[version];
    final shown = revealed;
    return shown == null ? full : full.substring(0, shown);
  }

  /// Whether the current version is still arriving.
  bool get streaming => revealed != null;
}

/// A conversation in the chat list.
class Conversation {
  /// Creates a conversation.
  new({
    required this.id,
    required this.contact,
    required this.messages,
    this.pinned = false,
    this.muted = false,
    this.unread = false,
    this.draft = '',
  });

  /// A stable identifier.
  final String id;

  /// The other side of the conversation.
  final Contact contact;

  /// The messages, oldest first.
  final List<Message> messages;

  /// Whether the conversation sits in the pinned row.
  bool pinned;

  /// Whether notifications are silenced.
  bool muted;

  /// Whether there are messages the user has not opened.
  bool unread;

  /// Text typed but not sent.
  String draft;

  /// The newest message, or null for a new conversation.
  Message? get last => messages.isEmpty ? null : messages.last;

  /// When the conversation last changed.
  DateTime? get updated => last?.time;
}
