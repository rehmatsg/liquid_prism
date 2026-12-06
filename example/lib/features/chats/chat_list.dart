import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/animated_conversations.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/features/chats/pinned_row.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/page_scroll_view.dart';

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
        final List<Conversation> rows;
        final Widget? empty;
        if (query.isNotEmpty) {
          rows = chats.search(query);
          empty = EmptyState(
            icon: CupertinoIcons.search,
            title: 'No Results',
            message:
                'Nothing matches “$query”. Check the spelling or try '
                'a name.',
          );
        } else {
          rows = chats.recent;
          empty = chats.filter.value == ChatFilter.unread
              ? const EmptyState(
                  icon: CupertinoIcons.checkmark_circle,
                  title: 'All Caught Up',
                  message: 'You have read every conversation.',
                )
              : null;
        }
        final pinned = query.isEmpty ? chats.pinned : const <Conversation>[];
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
                  placeholder: 'Search',
                ),
              ),
            ),
            if (pinned.isNotEmpty)
              SliverToBoxAdapter(child: PinnedRow(conversations: pinned)),
            AnimatedConversations(conversations: rows),
            if (rows.isEmpty && empty != null)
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
