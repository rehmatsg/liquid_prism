import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';
import 'package:liquid_prism_example/features/chats/conversation_menu.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/format.dart';
import 'package:liquid_prism_example/shared/tappable_row.dart';

/// A conversation in the list: avatar, name, time and a two-line preview.
///
/// Tap opens it; a long press opens its native context menu.
class ConversationRow extends StatelessWidget {
  /// Creates a row for [conversation].
  const new({
    super.key,
    required this.conversation,
    this.match,
    this.divider = true,
  });

  /// The conversation shown.
  final Conversation conversation;

  /// The matching message to preview when showing a search result.
  final Message? match;

  /// Whether a hairline separates this row from the next.
  final bool divider;

  static const double _avatar = 52;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final contact = conversation.contact;
    final last = match ?? conversation.last;
    final now = AppScope.of(context).chats.clock();
    final preview = switch (last) {
      null => '',
      Message(sender: Sender.me) => 'You: ${last.text}',
      _ => _plain(last.text),
    };
    return PrismMenuRegion(
      trigger: PrismMenuTrigger.longPress,
      anchor: PrismMenuAnchorMode.tapPoint,
      menu: conversationMenu(context, conversation),
      child: TappableRow(
        semanticLabel: [
          contact.name,
          if (conversation.unread) 'unread',
          if (conversation.muted) 'muted',
          preview,
          if (last != null) listTime(last.time, now),
        ].join(', '),
        onTap: () => openConversation(context, conversation),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: Space.page - 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 12,
                height: _avatar + Space.m * 2,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: conversation.unread ? 1 : 0,
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: PrismTheme.tintOf(context),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.m),
                child: ContactAvatar(contact: contact),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: divider
                        ? Border(
                            bottom: BorderSide(
                              color: colors.separator,
                              width: 0,
                            ),
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      0,
                      Space.m - 1,
                      Space.page,
                      Space.m,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: _avatar),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  contact.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.headline.copyWith(
                                    color: colors.label,
                                  ),
                                ),
                              ),
                              if (conversation.muted) ...[
                                Icon(
                                  CupertinoIcons.bell_slash_fill,
                                  size: 13,
                                  color: colors.tertiaryLabel,
                                ),
                                const SizedBox(width: Space.xs),
                              ],
                              if (last != null)
                                Flexible(
                                  child: Text(
                                    listTime(last.time, now),
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: AppText.subheadline.copyWith(
                                      color: colors.secondaryLabel,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: Space.xs),
                              Icon(
                                CupertinoIcons.chevron_forward,
                                size: 14,
                                color: colors.tertiaryLabel,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.subheadline.copyWith(
                              color: colors.secondaryLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _plain(String markup) => markup
      .replaceAll('**', '')
      .replaceAll(RegExp(r'^#+ |^- |^\d+\. ', multiLine: true), '')
      .replaceAll('\n', ' ');
}
