import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/shared/confirm_dialog.dart';

/// The native context menu for a conversation: pin, mute, read and delete.
PrismMenu conversationMenu(BuildContext context, Conversation conversation) {
  final chats = AppScope.of(context).chats;
  return PrismMenu(
    children: [
      PrismMenuAction<String>(
        id: 'pin-${conversation.id}',
        title: conversation.pinned ? 'Unpin' : 'Pin',
        value: 'pin',
        icon: PrismMenuSfSymbol(conversation.pinned ? 'pin.slash' : 'pin'),
        onSelected: () => chats.togglePinned(conversation),
      ),
      PrismMenuAction<String>(
        id: 'mute-${conversation.id}',
        title: conversation.muted ? 'Unmute' : 'Mute',
        value: 'mute',
        icon: PrismMenuSfSymbol(conversation.muted ? 'bell' : 'bell.slash'),
        onSelected: () => chats.toggleMuted(conversation),
      ),
      PrismMenuAction<String>(
        id: 'read-${conversation.id}',
        title: conversation.unread ? 'Mark as Read' : 'Mark as Unread',
        value: 'read',
        icon: PrismMenuSfSymbol(
          conversation.unread ? 'message' : 'message.badge',
        ),
        onSelected: () => chats.toggleUnread(conversation),
      ),
      const PrismMenuDivider(),
      PrismMenuAction<String>(
        id: 'delete-${conversation.id}',
        title: 'Delete',
        value: 'delete',
        destructive: true,
        icon: const PrismMenuSfSymbol('trash'),
        onSelected: () => unawaited(confirmDelete(context, conversation)),
      ),
    ],
  );
}

/// Asks before deleting [conversation]; returns whether it was deleted.
Future<bool> confirmDelete(
  BuildContext context,
  Conversation conversation,
) async {
  final chats = AppScope.of(context).chats;
  final confirmed = await showConfirmDialog(
    context,
    title: 'Delete Conversation?',
    message:
        'Your messages with ${conversation.contact.name} will be removed '
        'from this device.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (confirmed) chats.delete(conversation);
  return confirmed;
}
