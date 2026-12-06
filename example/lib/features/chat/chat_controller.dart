import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/data/replies.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';

/// How long the assistant thinks before answering.
enum ChatMode {
  /// Answers almost at once.
  quick('Quick', 'bolt', Duration(milliseconds: 400), 18),

  /// The default pace.
  balanced('Balanced', 'lightbulb', Duration(milliseconds: 900), 30),

  /// Thinks longer before answering.
  thorough('Thorough', 'brain', Duration(milliseconds: 1600), 30);

  const ChatMode(this.label, this.symbol, this.thinking, this.wordMillis);

  /// The name on the composer's chip.
  final String label;

  /// The SF Symbol in the mode menu.
  final String symbol;

  /// The pause before the first word.
  final Duration thinking;

  /// The pause between words, in milliseconds.
  final int wordMillis;
}

/// Sends messages in one conversation and streams simulated replies.
class ChatController extends ChangeNotifier {
  /// Creates a controller for [conversation] in [store].
  new({required this.store, required this.conversation});

  /// Where the conversation is saved.
  final ChatsStore store;

  /// The conversation on screen.
  final Conversation conversation;

  /// The assistant's pace.
  ChatMode mode = ChatMode.balanced;

  Timer? _timer;
  Message? _streaming;
  var _typing = false;
  var _replies = 0;
  final _fresh = <String>{};

  /// Whether the other side is typing, before its reply appears.
  bool get typing => _typing;

  /// Whether a reply is on its way, typing or streaming.
  bool get busy => _typing || _streaming != null;

  /// Whether [message] arrived while this screen was open.
  bool isFresh(Message message) => _fresh.contains(message.id);

  /// Changes the assistant's pace.
  void setMode(ChatMode value) {
    mode = value;
    notifyListeners();
  }

  /// Sends [text] and starts the reply.
  void send(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty || busy) return;
    final message = store.message(Sender.me, trimmed);
    _fresh.add(message.id);
    store.post(conversation, message);
    conversation.draft = '';
    _reply(trimmed);
  }

  /// Streams a new version of [message], an assistant reply.
  void regenerate(Message message) {
    if (busy || message.sender != Sender.assistant) return;
    final prompt = _promptBefore(message);
    final options = replyFor(prompt).versions;
    final next = options[message.versions.length % options.length];
    message
      ..versions.add(next)
      ..version = message.versions.length - 1;
    _stream(message);
  }

  /// Shows version [index] of [message].
  void showVersion(Message message, int index) {
    if (busy) return;
    message.version = index.clamp(0, message.versions.length - 1);
    notifyListeners();
    store.changed();
  }

  /// Rates [message]: 1 for helpful, -1 for not, 0 to clear.
  void rate(Message message, int rating) {
    message.rating = message.rating == rating ? 0 : rating;
    notifyListeners();
  }

  /// Ends the reply on its way, keeping what has arrived.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _typing = false;
    final message = _streaming;
    if (message != null) {
      final shown = message.text;
      message
        ..versions[message.version] = shown
        ..revealed = null;
      _streaming = null;
    }
    notifyListeners();
    store.changed();
  }

  void _reply(String prompt) {
    _typing = true;
    notifyListeners();
    final assistant = conversation.contact.assistant;
    _timer = Timer(
      assistant ? mode.thinking : const Duration(milliseconds: 1400),
      () {
        _typing = false;
        if (assistant) {
          final reply = replyFor(prompt);
          final message = store.message(Sender.assistant, reply.versions.first)
            ..revealed = 0;
          _fresh.add(message.id);
          store.post(conversation, message);
          _stream(message);
        } else {
          final message = store.message(
            Sender.them,
            personReplies[_replies++ % personReplies.length],
          );
          _fresh.add(message.id);
          store.post(conversation, message);
          _timer = null;
          notifyListeners();
        }
      },
    );
  }

  void _stream(Message message) {
    _streaming = message;
    message.revealed = 0;
    notifyListeners();
    store.changed();
    _timer = Timer.periodic(Duration(milliseconds: mode.wordMillis), (timer) {
      final full = message.versions[message.version];
      final next = _nextWordEnd(full, message.revealed ?? 0);
      if (next >= full.length) {
        timer.cancel();
        _timer = null;
        _streaming = null;
        message.revealed = null;
      } else {
        message.revealed = next;
      }
      notifyListeners();
      store.changed();
    });
  }

  static int _nextWordEnd(String text, int from) {
    var index = from;
    while (index < text.length && _isSpace(text.codeUnitAt(index))) {
      index++;
    }
    while (index < text.length && !_isSpace(text.codeUnitAt(index))) {
      index++;
    }
    return math.min(index, text.length);
  }

  static bool _isSpace(int unit) => unit == 0x20 || unit == 0x0A;

  String _promptBefore(Message message) {
    final index = conversation.messages.indexOf(message);
    for (var i = index - 1; i >= 0; i--) {
      final candidate = conversation.messages[i];
      if (candidate.sender == Sender.me) return candidate.text;
    }
    return '';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _streaming?.revealed = null;
    if (_streaming != null) store.changed();
    super.dispose();
  }
}
