import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/contacts.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chat/message_views.dart';
import 'package:liquid_prism_example/shared/avatar.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';

/// A conversation whose glass title cycles through its three compositions:
/// avatar above, inline avatar and title only.
class ConversationTitlePage extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ConversationTitlePage> createState() => _ConversationTitlePageState();
}

class _ConversationTitlePageState extends State<ConversationTitlePage> {
  var _layout = 0;

  static final List<Message> _lines = [
    for (final (index, (mine, text)) in const [
      (false, 'Are we still on for the market on Saturday?'),
      (true, 'Yes! Nine at the north gate?'),
      (false, 'Perfect. I’ll bring the tote bags.'),
      (true, 'And I’ll bring the coffee ☕️'),
      (false, 'See you then.'),
    ].indexed)
      Message(
        id: 'title-$index',
        sender: mine ? Sender.me : Sender.them,
        text: text,
        time: DateTime(2026),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final contact = contacts[1];
    Widget avatar() => ContactAvatar(contact: contact, size: 64);
    return PrismScaffold(
      backgroundColor: colors.systemBackground,
      title: PrismTitle(
        key: const ValueKey('conversation-title'),
        avatar: _layout == 0 ? avatar() : null,
        leading: _layout == 1 ? avatar() : null,
        onPressed: () => setState(() => _layout = (_layout + 1) % 3),
        child: Text(contact.firstName),
      ),
      trailing: PrismButton(label: 'Invite', onPressed: () {}),
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.phone),
          label: 'Call',
          onPressed: () {},
        ),
      ],
      body: PageScrollView(
        column: PageColumn.readable,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: Space.m),
              child: Text(
                'Tap the name: avatar above, inline avatar, title only.',
                textAlign: TextAlign.center,
                style: AppText.footnote.copyWith(color: colors.secondaryLabel),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              0,
              Space.page,
              Space.xxl,
            ),
            sliver: SliverList.separated(
              itemCount: _lines.length * 3,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: Space.s),
              itemBuilder: (context, index) =>
                  MessageBubble(message: _lines[index % _lines.length]),
            ),
          ),
        ],
      ),
    );
  }
}
