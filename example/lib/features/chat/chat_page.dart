import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chat/chat_controller.dart';
import 'package:liquid_prism_example/features/chat/chat_thread.dart';
import 'package:liquid_prism_example/features/chat/composer.dart';
import 'package:liquid_prism_example/features/chat/conversation_info.dart';
import 'package:liquid_prism_example/features/chats/conversation_menu.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// The two views of a conversation.
enum ChatPane {
  /// The messages and the composer.
  chat,

  /// Details and settings.
  info,
}

/// A conversation: floating glass controls over a thread that scrolls under
/// them, and a composer card pinned above the keyboard.
class ChatPage extends StatefulWidget {
  /// Creates the screen for [conversation].
  const new({super.key, required this.conversation});

  /// The conversation shown.
  final Conversation conversation;

  /// The key of the pane switcher.
  static const ValueKey<String> paneKey = ValueKey('chat-pane');

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatController _chat;
  late final _text = TextEditingController(text: widget.conversation.draft);
  final _focus = FocusNode();
  ChatPane _pane = ChatPane.chat;

  @override
  void initState() {
    super.initState();
    final chats = AppScope.read(context).chats;
    _chat = ChatController(store: chats, conversation: widget.conversation);
    scheduleMicrotask(() => chats.markRead(widget.conversation));
  }

  @override
  void dispose() {
    widget.conversation.draft = _text.text;
    _chat.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _newChat() {
    final chats = AppScope.of(context).chats;
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute<void>(
        builder: (_) => ChatPage(conversation: chats.newAssistantChat()),
      ),
    );
  }

  PrismMenu _moreMenu() {
    final chats = AppScope.of(context).chats;
    final conversation = widget.conversation;
    final saved = chats.byId(conversation.id) != null;
    return PrismMenu(
      children: [
        PrismMenuAction<String>(
          id: 'chat-pin',
          title: conversation.pinned ? 'Unpin' : 'Pin',
          icon: PrismMenuSfSymbol(conversation.pinned ? 'pin.slash' : 'pin'),
          enabled: saved,
          onSelected: () => setState(() => chats.togglePinned(conversation)),
        ),
        PrismMenuAction<String>(
          id: 'chat-mute',
          title: conversation.muted ? 'Unmute' : 'Mute',
          icon: PrismMenuSfSymbol(conversation.muted ? 'bell' : 'bell.slash'),
          enabled: saved,
          onSelected: () => setState(() => chats.toggleMuted(conversation)),
        ),
        const PrismMenuDivider(),
        PrismMenuAction<String>(
          id: 'chat-delete',
          title: 'Delete Conversation',
          icon: const PrismMenuSfSymbol('trash'),
          destructive: true,
          enabled: saved,
          onSelected: () => unawaited(_delete()),
        ),
      ],
    );
  }

  Future<void> _delete() async {
    final navigator = Navigator.of(context);
    if (await confirmDelete(context, widget.conversation)) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final assistant = widget.conversation.contact.assistant;
    return PrismScaffold(
      backgroundColor: colors.background,
      navigationBarStyle: const PrismNavigationBarStyle(
        titleAlignment: PrismTitleAlignment.center,
      ),
      toolbar: [
        PrismToolbarItem.custom(
          placement: PrismToolbarPlacement.principal,
          child: PrismSegmentedControl<ChatPane>(
            key: ChatPage.paneKey,
            label: 'View',
            selectedValue: _pane,
            onValueChanged: (pane) {
              _focus.unfocus();
              setState(() => _pane = pane);
            },
            style: const PrismSegmentedStyle(
              variant: PrismSegmentedVariant.glass,
              sizing: PrismSegmentedSizing.fitLabels,
            ),
            children: const {
              ChatPane.chat: Text('Chat'),
              ChatPane.info: Text('Info'),
            },
          ),
        ),
        if (assistant)
          PrismToolbarGroup(
            items: [
              PrismToolbarItem(
                key: const ValueKey('chat-new'),
                icon: const Icon(CupertinoIcons.square_pencil),
                label: 'New chat',
                onPressed: _newChat,
              ),
            ],
          ),
        PrismToolbarGroup(
          items: [
            PrismToolbarItem.menu(
              key: const ValueKey('chat-more'),
              icon: const Icon(CupertinoIcons.ellipsis),
              label: 'More',
              menu: _moreMenu(),
            ),
          ],
        ),
      ],
      bottomBar: _pane == ChatPane.chat
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.readable),
                  child: Composer(chat: _chat, text: _text, focus: _focus),
                ),
              ),
            )
          : null,
      body: switch (_pane) {
        ChatPane.chat => ChatThread(
          chat: _chat,
          onSuggestion: (prompt) => _chat.send(prompt),
        ),
        ChatPane.info => ConversationInfo(conversation: widget.conversation),
      },
    );
  }
}
