import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chats/conversation_row.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// A sliver list of conversations that animates rows in, out and to the top.
class AnimatedConversations extends StatefulWidget {
  /// Creates the list.
  const new({super.key, required this.conversations});

  /// The rows, in display order.
  final List<Conversation> conversations;

  @override
  State<AnimatedConversations> createState() => _AnimatedConversationsState();
}

class _AnimatedConversationsState extends State<AnimatedConversations> {
  final _list = GlobalKey<SliverAnimatedListState>();
  late List<Conversation> _shown = [...widget.conversations];

  Duration get _duration =>
      motionDuration(context, const Duration(milliseconds: 240));

  @override
  void didUpdateWidget(AnimatedConversations oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.conversations;
    final list = _list.currentState;
    if (list == null) {
      _shown = [...next];
      return;
    }
    for (var index = _shown.length - 1; index >= 0; index--) {
      if (!next.contains(_shown[index])) {
        final gone = _shown.removeAt(index);
        list.removeItem(
          index,
          (context, animation) => ExcludeSemantics(
            child: IgnorePointer(child: _row(gone, animation)),
          ),
          duration: _duration,
        );
      }
    }
    for (var index = 0; index < next.length; index++) {
      final conversation = next[index];
      if (index < _shown.length && _shown[index] == conversation) continue;
      final previous = _shown.indexOf(conversation);
      if (previous >= 0) {
        _shown.removeAt(previous);
        list.removeItem(
          previous,
          (context, animation) => const SizedBox.shrink(),
          duration: Duration.zero,
        );
      }
      _shown.insert(index, conversation);
      list.insertItem(index, duration: _duration);
    }
  }

  Widget _row(Conversation conversation, Animation<double> animation) {
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return SizeTransition(
      sizeFactor: curved,
      child: FadeTransition(
        opacity: curved,
        child: ConversationRow(
          key: ValueKey(conversation.id),
          conversation: conversation,
          divider: conversation != _shown.lastOrNull,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SliverAnimatedList(
    key: _list,
    initialItemCount: _shown.length,
    itemBuilder: (context, index, animation) => _row(_shown[index], animation),
  );
}
