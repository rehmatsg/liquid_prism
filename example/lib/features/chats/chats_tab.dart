import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chat/chat_page.dart';
import 'package:liquid_prism_example/features/chats/chat_list.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/shared/open_page.dart';
import 'package:liquid_prism_example/shared/search.dart';

/// Opens [conversation] in a pushed chat screen.
void openConversation(BuildContext context, Conversation conversation) {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(openPage(context, ChatPage(conversation: conversation)));
}

/// The search bar over a chat list that shows what matches [query].
PrismSearchBar chatSearchBar(TextEditingController query) => PrismSearchBar(
  field: PrismSearchField(
    key: const ValueKey('chats-search'),
    controller: query,
    placeholder: 'Names and messages',
    autocorrect: false,
    style: showcaseSearchStyle,
  ),
);

/// The Chats tab: conversations with search, pins and pull to refresh.
TabPage chatsTab(
  BuildContext context,
  ScrollController controller,
  TextEditingController query,
) {
  final chats = AppScope.of(context).chats;
  return TabPage(
    title: const Text('Chats'),
    onRefresh: chats.refresh,
    toolbar: [
      PrismToolbarGroup(
        items: [
          PrismToolbarItem.menu(
            icon: Icon(
              chats.filter.value == ChatFilter.unread
                  ? CupertinoIcons.line_horizontal_3_decrease_circle_fill
                  : CupertinoIcons.line_horizontal_3_decrease_circle,
            ),
            label: 'Filter conversations',
            menu: PrismMenu(
              title: 'Show',
              children: [
                for (final (filter, title, symbol) in const [
                  (ChatFilter.all, 'All Messages', 'tray'),
                  (ChatFilter.unread, 'Unread', 'circle.badge'),
                ])
                  PrismMenuAction<ChatFilter>(
                    id: 'filter-${filter.name}',
                    title: title,
                    value: filter,
                    icon: PrismMenuSfSymbol(symbol),
                    state: chats.filter.value == filter
                        ? PrismMenuElementState.on
                        : PrismMenuElementState.off,
                    onSelected: () => chats.filter.value = filter,
                  ),
              ],
            ),
          ),
        ],
      ),
      PrismToolbarGroup(
        items: [
          PrismToolbarItem(
            key: const ValueKey('chats-compose'),
            icon: const Icon(CupertinoIcons.square_pencil),
            label: 'New chat with Prism',
            onPressed: () =>
                openConversation(context, chats.newAssistantChat()),
          ),
        ],
      ),
    ],
    search: chatSearchBar(query),
    body: ChatList(controller: controller, query: query),
  );
}

/// The Search tab: the conversation list filtered by [query].
///
/// The scaffold's bottom field edits [query]; with [showsField] the list adds
/// its own field, for the sidebar, where the bar has no bottom field.
TabPage searchTab(
  ScrollController controller,
  TextEditingController query, {
  required bool showsField,
}) => TabPage(
  title: const Text('Search'),
  search: showsField ? chatSearchBar(query) : null,
  body: ChatList(
    key: const ValueKey('search-list'),
    controller: controller,
    query: query,
  ),
);
