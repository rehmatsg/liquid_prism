import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/chats/conversation_menu.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_scroll_view.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// Details of a conversation: who it is with, its settings and shared photos.
class ConversationInfo extends StatelessWidget {
  /// Creates the info pane for [conversation].
  const new({super.key, required this.conversation});

  /// The conversation described.
  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final chats = AppScope.of(context).chats;
    final contact = conversation.contact;
    return ListenableBuilder(
      listenable: chats,
      builder: (context, _) => PageScrollView(
        maxWidth: Space.readable,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: Space.l),
              child: Column(
                children: [
                  ContactAvatar(contact: contact, size: 96),
                  const SizedBox(height: Space.m),
                  Text(
                    contact.name,
                    textAlign: TextAlign.center,
                    style: AppText.title2.copyWith(color: colors.label),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    contact.assistant
                        ? 'Assistant'
                        : '${conversation.messages.length} messages',
                    style: AppText.subheadline.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: PrismFormSection(
              children: [
                PrismFormRow(
                  leading: SymbolTile(
                    CupertinoIcons.pin_fill,
                    color: colors.orange,
                  ),
                  label: const Text('Pin'),
                  trailing: PrismSwitch(
                    label: 'Pin',
                    value: conversation.pinned,
                    onChanged: (_) => chats.togglePinned(conversation),
                  ),
                ),
                PrismFormRow(
                  leading: SymbolTile(
                    CupertinoIcons.bell_slash_fill,
                    color: colors.indigo,
                  ),
                  label: const Text('Mute'),
                  trailing: PrismSwitch(
                    label: 'Mute',
                    value: conversation.muted,
                    onChanged: (_) => chats.toggleMuted(conversation),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: PrismFormSection(
              header: const Text('Shared'),
              children: [
                Padding(
                  padding: const EdgeInsets.all(Space.m),
                  child: Row(
                    children: [
                      for (final (index, wallpaper)
                          in wallpapers
                              .skip(contact.hue.round() % 4)
                              .take(3)
                              .indexed) ...[
                        if (index > 0) const SizedBox(width: Space.s),
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: ClipRSuperellipse(
                              borderRadius: BorderRadius.circular(14),
                              child: Image(
                                image: wallpaper.image,
                                fit: BoxFit.cover,
                                semanticLabel: wallpaper.name,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (chats.byId(conversation.id) != null)
            SliverToBoxAdapter(
              child: PrismFormSection(
                children: [
                  PrismFormRow(
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      if (await confirmDelete(context, conversation) &&
                          context.mounted) {
                        navigator.pop(true);
                      }
                    },
                    label: Text(
                      'Delete Conversation',
                      style: TextStyle(color: colors.red),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
