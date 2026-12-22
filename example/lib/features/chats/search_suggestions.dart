import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/search.dart';

const _latency = Duration(milliseconds: 350);
const _pageSize = 8;
const _snippetLead = 12;
const _recentLimit = 5;

/// A row the chat search suggests.
sealed class ChatSuggestion {
  const new();
}

/// Something searched for before.
class RecentSearch extends ChatSuggestion {
  /// Creates a recent search for [text].
  const new(this.text);

  /// The searched text.
  final String text;
}

/// A person to look for.
class PersonSuggestion extends ChatSuggestion {
  /// Suggests [contact].
  const new(this.contact);

  /// Who.
  final Contact contact;
}

/// A message that holds the searched text.
class MessageSuggestion extends ChatSuggestion {
  /// Suggests a message of [contact].
  const new(this.contact, this.snippet);

  /// Whose conversation it is in.
  final Contact contact;

  /// The message around the match.
  final String snippet;
}

/// Searches made in this session, most recent first.
class RecentSearches extends ValueNotifier<List<String>> {
  /// Starts with a few examples.
  new() : super(const ['Trail', 'Dinner', 'Photos']);

  /// Moves [text] to the front.
  void add(String text) {
    final query = text.trim();
    if (query.isEmpty) return;
    value = [
      query,
      ...value.where((recent) => searchKey(recent) != searchKey(query)),
    ].take(_recentLimit).toList();
  }

  /// Forgets [text].
  void remove(String text) =>
      value = [...value.where((recent) => recent != text)];
}

/// Recent searches while the field is empty, then people and messages, loaded
/// in pages as from a server.
PrismSearchSuggestions<ChatSuggestion> chatSuggestions(
  ChatsStore chats,
  RecentSearches recents,
) => PrismSearchSuggestions<ChatSuggestion>.load(
  refresh: recents,
  header: const _Header(),
  load: (request) async {
    if (request.query.isEmpty) {
      return PrismSearchSuggestionsPage([
        for (final text in recents.value) RecentSearch(text),
      ]);
    }
    await Future<void>.delayed(_latency);
    final matches = _matches(chats.all, searchKey(request.query));
    final start = request.cursor as int? ?? 0;
    final end = start + _pageSize;
    return PrismSearchSuggestionsPage(
      matches.skip(start).take(_pageSize).toList(),
      next: end < matches.length ? end : null,
    );
  },
  itemBuilder: (context, item) => switch (item) {
    RecentSearch(:final text) => PrismSearchSuggestion(
      title: text,
      leading: const Icon(CupertinoIcons.clock),
      trailing: PrismSearchSuggestionAction(
        icon: const Icon(CupertinoIcons.xmark),
        label: 'Remove $text',
        onPressed: () => recents.remove(text),
      ),
    ),
    PersonSuggestion(:final contact) => PrismSearchSuggestion(
      title: contact.name,
      leading: ContactAvatar(contact: contact, size: 28),
      trailing: const PrismSearchSuggestionAction.fill(),
    ),
    MessageSuggestion(:final contact, :final snippet) => PrismSearchSuggestion(
      title: snippet,
      subtitle: contact.name,
      completion: contact.name,
      leading: const Icon(CupertinoIcons.chat_bubble),
    ),
  },
  style: const PrismSearchSuggestionsStyle(leadingSize: 28),
);

List<ChatSuggestion> _matches(List<Conversation> conversations, String key) => [
  for (final conversation in conversations)
    if (searchKey(conversation.contact.name).contains(key))
      PersonSuggestion(conversation.contact),
  for (final conversation in conversations)
    for (final message in conversation.messages.reversed)
      if (searchKey(message.text).indexOf(key) case final at when at >= 0)
        MessageSuggestion(
          conversation.contact,
          _snippet(message.text.replaceAll('\n', ' '), at),
        ),
];

String _snippet(String text, int at) {
  if (at <= _snippetLead || at >= text.length) return text;
  final word = text.lastIndexOf(' ', at - _snippetLead ~/ 2);
  return word <= 0 ? text : '…${text.substring(word + 1)}';
}

class _Header extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final searching = PrismSearchState.of(context).query.trim().isNotEmpty;
    if (searching) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 2),
      child: Text(
        'Recent',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: PrismColors.of(context).secondaryLabel,
        ),
      ),
    );
  }
}
