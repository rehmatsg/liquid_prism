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
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/fold_layout.dart';
import 'package:liquid_prism_example/shared/showcase_route.dart';

/// A conversation: floating glass controls over a thread that scrolls under
/// them, and a composer card pinned above the keyboard.
class ChatPage extends StatefulWidget {
  /// Creates the screen for [conversation].
  const new({super.key, required this.conversation});

  /// The conversation shown.
  final Conversation conversation;

  /// The key of the conversation title button.
  static const ValueKey<String> titleKey = ValueKey('chat-title');

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatController _chat;
  late final _text = TextEditingController(text: widget.conversation.draft);
  final _focus = FocusNode();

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
      showcaseRoute<void>(
        context,
        builder: (_) => ChatPage(conversation: chats.newAssistantChat()),
      ),
    );
  }

  Future<void> _openInfo() async {
    _focus.unfocus();
    final navigator = Navigator.of(context);
    final deleted = await navigator.push<bool>(
      showcaseRoute(
        context,
        builder: (context) => PrismScaffold(
          backgroundColor: PrismColors.of(context).groupedBackground,
          title: const Text('Conversation Info'),
          navigationBarStyle: const PrismNavigationBarStyle(
            titleDisplayMode: PrismTitleDisplayMode.inline,
            titleAlignment: PrismTitleAlignment.center,
            minimizationBehavior: PrismMinimizationBehavior.never,
          ),
          body: ConversationInfo(conversation: widget.conversation),
        ),
      ),
    );
    if (deleted == true &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      navigator.pop();
    }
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
    if (await confirmDelete(context, widget.conversation) &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final contact = widget.conversation.contact;
    final media = MediaQuery.of(context);
    final pane = showcasePane(context, media.size, media.viewPadding);
    final split = showcaseFold(context, Axis.vertical) != null;
    final inline = media.size.height < 460;
    final horizontalFold = showcaseFold(context, Axis.horizontal);
    final keyboard = media.viewInsets.bottom;
    final floor = media.size.height - (keyboard > 0 ? keyboard : 21);
    final liftOverFold =
        horizontalFold != null &&
        floor > horizontalFold.top &&
        floor - horizontalFold.bottom < 72;
    final bottomMargin = liftOverFold
        ? floor - horizontalFold.top + Space.s + (keyboard > 0 ? 0 : 21)
        : keyboard > 0
        ? Space.s
        : null;
    final avatar = ContactAvatar(contact: contact, size: inline ? 22 : 36);
    return PrismScaffold(
      backgroundColor: colors.background,
      style: PrismScaffoldStyle(
        bottomBarAlignment: split
            ? (pane.left > media.viewPadding.left
                  ? Alignment.centerRight
                  : Alignment.centerLeft)
            : null,
        bottomBarMaxWidth: split && pane.width > 0 ? pane.width : null,
        bottomBarMargin: bottomMargin == null
            ? null
            : EdgeInsets.only(bottom: bottomMargin),
      ),
      navigationBarStyle: PrismNavigationBarStyle(
        minimizationBehavior: PrismMinimizationBehavior.never,
        titleAlignment: split
            ? PrismTitleAlignment.leading
            : PrismTitleAlignment.center,
        titleStyle: const TextStyle(fontSize: 14, letterSpacing: -.15),
      ),
      title: PrismTitle(
        key: ChatPage.titleKey,
        avatar: inline ? null : avatar,
        leading: inline ? avatar : null,
        style: const PrismTitleStyle(
          avatarSize: 36,
          avatarOverlap: 7,
          leadingSize: 22,
          minHeight: 34,
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        semanticLabel: '${contact.name}, Conversation Info',
        onPressed: _openInfo,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                contact.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: Space.xs),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 10,
              color: colors.secondaryLabel,
            ),
          ],
        ),
      ),
      toolbar: [
        PrismToolbarGroup(
          items: [
            if (contact.assistant)
              PrismToolbarItem(
                key: const ValueKey('chat-new'),
                icon: const Icon(CupertinoIcons.square_pencil),
                label: 'New chat',
                onPressed: _newChat,
              ),
            PrismToolbarItem.menu(
              key: const ValueKey('chat-more'),
              icon: const Icon(CupertinoIcons.ellipsis),
              label: 'More',
              menu: _moreMenu(),
            ),
          ],
        ),
      ],
      bottomBar: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.readable),
            child: Composer(chat: _chat, text: _text, focus: _focus),
          ),
        ),
      ),
      body: ChatThread(
        chat: _chat,
        onSuggestion: (prompt) => _chat.send(prompt),
      ),
    );
  }
}
