import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/features/chat/chat_controller.dart';
import 'package:liquid_prism_example/features/chat/formatted_text.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// A reply from Prism: full-width formatted text, then its actions.
class AssistantReply extends StatelessWidget {
  /// Creates the reply for [message].
  const new({super.key, required this.message, required this.controller});

  /// The reply.
  final Message message;

  /// The conversation's controller, for ratings and regeneration.
  final ChatController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FormattedText(message.text),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        layoutBuilder: (current, previous) =>
            Stack(children: [...previous, ?current]),
        child: message.streaming
            ? const SizedBox(width: double.infinity)
            : ReplyActions(message: message, controller: controller),
      ),
    ],
  );
}

/// Copy, share, rate, regenerate and more, with a pager between versions.
class ReplyActions extends StatefulWidget {
  /// Creates the action row for [message].
  const new({super.key, required this.message, required this.controller});

  /// The reply the actions apply to.
  final Message message;

  /// The conversation's controller.
  final ChatController controller;

  @override
  State<ReplyActions> createState() => _ReplyActionsState();
}

class _ReplyActionsState extends State<ReplyActions> {
  var _copied = false;
  Timer? _reset;

  Message get _message => widget.message;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _plain(_message.text)));
    if (!mounted) return;
    setState(() => _copied = true);
    _reset?.cancel();
    _reset = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  static String _plain(String markup) => markup
      .replaceAll('**', '')
      .replaceAll(RegExp('^#+ ', multiLine: true), '');

  PrismMenu _shareMenu(BuildContext context) {
    final chats = AppScope.of(context).chats;
    final people = [
      for (final conversation in chats.recent.take(4))
        if (!conversation.contact.assistant) conversation,
    ];
    return PrismMenu(
      children: [
        PrismMenuAction<String>(
          id: 'share-copy-${_message.id}',
          title: 'Copy Text',
          value: 'copy',
          icon: const PrismMenuSfSymbol('doc.on.doc'),
          onSelected: () => unawaited(_copy()),
        ),
        PrismSubmenu(
          title: 'Send to',
          icon: const PrismMenuSfSymbol('paperplane'),
          children: [
            for (final conversation in people)
              PrismMenuAction<String>(
                id: 'share-${conversation.id}-${_message.id}',
                title: conversation.contact.name,
                value: conversation.id,
                onSelected: () => chats.post(
                  conversation,
                  chats.message(Sender.me, _plain(_message.text)),
                ),
              ),
          ],
        ),
      ],
    );
  }

  PrismMenu _moreMenu() => PrismMenu(
    children: [
      PrismMenuAction<String>(
        id: 'more-select-${_message.id}',
        title: 'Select Text',
        value: 'select',
        icon: const PrismMenuSfSymbol('selection.pin.in.out'),
        enabled: false,
      ),
      PrismMenuAction<String>(
        id: 'more-read-${_message.id}',
        title: 'Read Aloud',
        value: 'read',
        icon: const PrismMenuSfSymbol('speaker.wave.2'),
        enabled: false,
      ),
      const PrismMenuDivider(),
      PrismMenuAction<String>(
        id: 'more-report-${_message.id}',
        title: 'Report a Problem',
        value: 'report',
        icon: const PrismMenuSfSymbol('exclamationmark.bubble'),
        onSelected: () => widget.controller.rate(_message, -1),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final count = _message.versions.length;
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Action(
                icon: _copied
                    ? CupertinoIcons.checkmark_alt
                    : CupertinoIcons.doc_on_doc,
                label: _copied ? 'Copied' : 'Copy',
                onPressed: _copy,
              ),
              PrismMenuRegion.builder(
                menu: _shareMenu(context),
                anchor: PrismMenuAnchorMode.triggerRect,
                builder: (context, show) => _Action(
                  icon: CupertinoIcons.square_arrow_up,
                  label: 'Share',
                  onPressed: show,
                ),
              ),
              _Action(
                icon: _message.rating == 1
                    ? CupertinoIcons.hand_thumbsup_fill
                    : CupertinoIcons.hand_thumbsup,
                label: 'Good response',
                selected: _message.rating == 1,
                onPressed: () => widget.controller.rate(_message, 1),
              ),
              _Action(
                icon: _message.rating == -1
                    ? CupertinoIcons.hand_thumbsdown_fill
                    : CupertinoIcons.hand_thumbsdown,
                label: 'Bad response',
                selected: _message.rating == -1,
                onPressed: () => widget.controller.rate(_message, -1),
              ),
              _Action(
                icon: CupertinoIcons.arrow_2_circlepath,
                label: 'Regenerate',
                onPressed: widget.controller.busy
                    ? null
                    : () => widget.controller.regenerate(_message),
              ),
              PrismMenuRegion.builder(
                menu: _moreMenu(),
                anchor: PrismMenuAnchorMode.triggerRect,
                builder: (context, show) => _Action(
                  icon: CupertinoIcons.ellipsis,
                  label: 'More',
                  onPressed: show,
                ),
              ),
            ],
          ),
          if (count > 1)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Action(
                  icon: CupertinoIcons.chevron_left,
                  label: 'Previous version',
                  onPressed: _message.version == 0
                      ? null
                      : () => widget.controller.showVersion(
                          _message,
                          _message.version - 1,
                        ),
                ),
                Text(
                  '${_message.version + 1}/$count',
                  semanticsLabel: 'Version ${_message.version + 1} of $count',
                  style: AppText.subheadline.copyWith(
                    color: colors.secondaryLabel,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                _Action(
                  icon: CupertinoIcons.chevron_right,
                  label: 'Next version',
                  onPressed: _message.version == count - 1
                      ? null
                      : () => widget.controller.showVersion(
                          _message,
                          _message.version + 1,
                        ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final color = onPressed == null
        ? colors.quaternaryLabel
        : selected
        ? colors.label
        : colors.secondaryLabel;
    return PrismTooltip(
      message: label,
      child: PrismPressable(
        label: label,
        selected: selected,
        onPressed: onPressed,
        child: SizedBox(
          width: 40,
          height: Space.tap,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(icon, key: ValueKey(icon), size: 18, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
