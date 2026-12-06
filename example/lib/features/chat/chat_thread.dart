import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/data/replies.dart';
import 'package:liquid_prism_example/features/chat/assistant_reply.dart';
import 'package:liquid_prism_example/features/chat/chat_controller.dart';
import 'package:liquid_prism_example/features/chat/message_views.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';

/// The messages of a conversation, oldest at the top.
///
/// A forward list keeps the scaffold's title and scroll edges reading the
/// scroll as they would on any page: the first message sits under the bar
/// and new ones arrive at the bottom. The list follows the newest message
/// while the reader is at the bottom, and offers a button back when not.
class ChatThread extends StatefulWidget {
  /// Creates the thread for [chat].
  const new({super.key, required this.chat, required this.onSuggestion});

  /// The conversation's controller.
  final ChatController chat;

  /// Called with a suggested prompt from the empty state.
  final ValueChanged<String> onSuggestion;

  /// The key of the scroll-to-bottom button.
  static const ValueKey<String> jumpKey = ValueKey('chat-jump');

  /// The key of the scroll view.
  static const ValueKey<String> scrollKey = ValueKey('chat-scroll');

  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  final _scroll = ScrollController();
  final ValueNotifier<bool> _away = ValueNotifier(false);
  var _following = true;
  var _bottomInset = 0.0;
  var _count = 0;

  ChatController get _chat => widget.chat;

  @override
  void initState() {
    super.initState();
    _count = _chat.conversation.messages.length;
    _chat.addListener(_changed);
    _scroll.addListener(_scrolled);
    WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inset = MediaQuery.paddingOf(context).bottom;
    if (inset != _bottomInset) {
      _bottomInset = inset;
      if (_following) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
      }
    }
  }

  @override
  void dispose() {
    _chat.removeListener(_changed);
    _scroll.dispose();
    _away.dispose();
    super.dispose();
  }

  double get _distance => _scroll.hasClients
      ? _scroll.position.maxScrollExtent - _scroll.position.pixels
      : 0;

  void _scrolled() {
    final distance = _distance;
    _following = distance < 64;
    _away.value = distance > 240;
  }

  void _changed() {
    final count = _chat.conversation.messages.length;
    final sent =
        count > _count && _chat.conversation.messages.last.sender == Sender.me;
    _count = count;
    if (sent) _following = true;
    if (!_following) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _toBottom(animate: sent),
    );
  }

  void _toBottom({bool animate = false}) {
    if (!mounted || !_scroll.hasClients) return;
    final target = _scroll.position.maxScrollExtent;
    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) {
        final messages = _chat.conversation.messages;
        if (messages.isEmpty && !_chat.busy) {
          return _Empty(
            contact: _chat.conversation.contact,
            onSuggestion: widget.onSuggestion,
          );
        }
        return Stack(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final side = math.max(
                  Space.page,
                  (constraints.maxWidth - Space.readable) / 2,
                );
                return CustomScrollView(
                  key: ChatThread.scrollKey,
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        insets.left + side,
                        insets.top,
                        insets.right + side,
                        insets.bottom + Space.l,
                      ),
                      sliver: SliverList.list(
                        children: [
                          _Header(contact: _chat.conversation.contact),
                          for (final (index, message) in messages.indexed)
                            Padding(
                              key: ValueKey(message.id),
                              padding: EdgeInsets.only(
                                top: _gap(messages, index),
                              ),
                              child: MessageEntrance(
                                animate: _chat.isFresh(message),
                                child: _message(message),
                              ),
                            ),
                          if (_chat.typing)
                            Padding(
                              padding: const EdgeInsets.only(top: Space.m),
                              child: TypingIndicator(
                                bubble: !_chat.conversation.contact.assistant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            PositionedDirectional(
              end: insets.right + Space.l,
              bottom: insets.bottom + Space.s,
              child: ValueListenableBuilder<bool>(
                valueListenable: _away,
                builder: (context, away, _) => PrismVisibility(
                  visible: away,
                  child: PrismButton.icon(
                    key: ChatThread.jumpKey,
                    label: 'Scroll to latest message',
                    icon: const Icon(CupertinoIcons.chevron_down),
                    onPressed: () {
                      _following = true;
                      _toBottom(animate: true);
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _message(Message message) => switch (message.sender) {
    Sender.assistant => AssistantReply(message: message, controller: _chat),
    Sender.me || Sender.them => MessageBubble(message: message),
  };

  static double _gap(List<Message> messages, int index) {
    if (index == 0) return Space.xl;
    final same = messages[index - 1].sender == messages[index].sender;
    if (messages[index].sender == Sender.assistant ||
        messages[index - 1].sender == Sender.assistant) {
      return Space.xl;
    }
    return same ? Space.xs : Space.m;
  }
}

class _Header extends StatelessWidget {
  const new({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Column(
        children: [
          ContactAvatar(contact: contact, size: 64),
          const SizedBox(height: Space.s),
          Text(
            contact.name,
            style: AppText.headline.copyWith(color: colors.label),
          ),
          Text(
            contact.assistant
                ? 'Replies are simulated on this device'
                : 'Today',
            style: AppText.footnote.copyWith(color: colors.secondaryLabel),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const new({required this.contact, required this.onSuggestion});

  final Contact contact;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding: insets,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.sizeOf(context).height - insets.vertical,
        ),
        child: Center(
          child: EmptyState(
            icon: contact.assistant
                ? CupertinoIcons.sparkles
                : CupertinoIcons.chat_bubble,
            title: contact.assistant
                ? 'What’s on your mind?'
                : 'Say hello to ${contact.firstName}',
            message: contact.assistant
                ? 'Ask Prism anything. Answers stream in right here and '
                      'never leave this device.'
                : 'Messages you send appear here.',
            action: contact.assistant
                ? Wrap(
                    alignment: WrapAlignment.center,
                    spacing: Space.s,
                    runSpacing: Space.s,
                    children: [
                      for (final prompt in suggestions)
                        PrismButton(
                          label: prompt,
                          size: PrismControlSize.small,
                          onPressed: () => onSuggestion(prompt),
                        ),
                    ],
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
