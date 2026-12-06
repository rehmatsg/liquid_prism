import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/animated_conversations.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/features/chats/conversation_row.dart';
import 'package:liquid_prism_example/features/chats/pinned_row.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/page_scroll_view.dart';
import 'package:liquid_prism_example/shared/search.dart';

/// The Chats tab body: search, pinned conversations and the rest, newest first.
class ChatList extends StatefulWidget {
  /// Creates the list.
  const new({super.key, this.controller});

  /// The tab's scroll controller.
  final ScrollController? controller;

  @override
  State<ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<ChatList> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chats = AppScope.of(context).chats;
    return ListenableBuilder(
      listenable: Listenable.merge([chats, _query]),
      builder: (context, _) {
        final query = _query.text.trim();
        final searching = query.isNotEmpty;
        final matches = searching ? chats.search(query) : null;
        final rows = searching ? const <Conversation>[] : chats.recent;
        final pinned = searching ? const <Conversation>[] : chats.pinned;
        final empty = switch (matches) {
          [] => const EmptyState(
            icon: CupertinoIcons.search,
            title: 'No Results',
            message: 'Try a different name or a word from a message.',
          ),
          null when rows.isEmpty && chats.filter.value == ChatFilter.unread =>
            const EmptyState(
              icon: CupertinoIcons.checkmark_circle,
              title: 'All Caught Up',
              message: 'You have read every conversation.',
            ),
          _ => null,
        };
        return PageScrollView(
          controller: widget.controller,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.xs,
                Space.page,
                Space.s,
              ),
              sliver: SliverToBoxAdapter(
                child: PrismSearchField(
                  key: const ValueKey('chats-search'),
                  controller: _query,
                  placeholder: 'Names and messages',
                  autocorrect: false,
                  style: showcaseSearchStyle,
                ),
              ),
            ),
            if (pinned.isNotEmpty)
              SliverToBoxAdapter(child: PinnedRow(conversations: pinned)),
            if (matches == null)
              AnimatedConversations(conversations: rows)
            else
              SliverList.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final result = matches[index];
                  return ConversationRow(
                    key: ValueKey(result.conversation.id),
                    conversation: result.conversation,
                    match: result.message,
                    divider: index < matches.length - 1,
                  );
                },
              ),
            if (empty != null)
              SliverPadding(
                padding: const EdgeInsets.only(top: Space.xxl * 2),
                sliver: SliverToBoxAdapter(child: empty),
              ),
          ],
        );
      },
    );
  }
}
