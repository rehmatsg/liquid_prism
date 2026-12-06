import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';
import 'package:liquid_prism_example/features/chats/conversation_menu.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// Pinned conversations as large avatars above the list.
class PinnedRow extends StatelessWidget {
  /// Creates the pinned row.
  const new({super.key, required this.conversations});

  /// The pinned conversations, in order.
  final List<Conversation> conversations;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.s, Space.s, Space.s, Space.l),
    child: Wrap(
      alignment: WrapAlignment.center,
      runSpacing: Space.l,
      children: [
        for (final conversation in conversations)
          _PinnedTile(
            key: ValueKey('pinned-${conversation.id}'),
            conversation: conversation,
          ),
      ],
    ),
  );
}

class _PinnedTile extends StatelessWidget {
  const new({super.key, required this.conversation});

  final Conversation conversation;

  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final contact = conversation.contact;
    return PrismMenuRegion(
      trigger: PrismMenuTrigger.longPress,
      anchor: PrismMenuAnchorMode.tapPoint,
      menu: conversationMenu(context, conversation),
      child: PrismPressable(
        label: [
          'Pinned: ${contact.name}',
          if (conversation.unread) 'unread',
        ].join(', '),
        onPressed: () => openConversation(context, conversation),
        child: SizedBox(
          width: 112,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  ContactAvatar(contact: contact, size: _size),
                  if (conversation.unread)
                    Positioned(
                      left: -2,
                      top: _size / 2 - 7,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: PrismTheme.tintOf(context),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.systemBackground,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.s),
              Text(
                contact.firstName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.footnote.copyWith(color: colors.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
