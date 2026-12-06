import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/chat/chat_controller.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// The floating glass card at the bottom of a chat: a growing text field,
/// attach, mode, voice and send.
class Composer extends StatefulWidget {
  /// Creates the composer for [chat].
  const new({
    super.key,
    required this.chat,
    required this.text,
    required this.focus,
  });

  /// The conversation's controller.
  final ChatController chat;

  /// The text being written.
  final TextEditingController text;

  /// The field's focus.
  final FocusNode focus;

  /// The key of the text field, for tests and drivers.
  static const ValueKey<String> fieldKey = ValueKey('composer-field');

  /// The key of the send button.
  static const ValueKey<String> sendKey = ValueKey('composer-send');

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _voice = GlobalKey<PrismTooltipState>();

  ChatController get _chat => widget.chat;

  void _send() {
    if (_chat.busy) {
      _chat.stop();
      return;
    }
    _chat.send(widget.text.text);
    widget.text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final assistant = _chat.conversation.contact.assistant;
    return ListenableBuilder(
      listenable: Listenable.merge([_chat, widget.text]),
      builder: (context, _) {
        final hasText = widget.text.text.trim().isNotEmpty;
        final busy = _chat.busy && assistant;
        return PrismSurface(
          shape: const PrismShape.rect(cornerRadius: 28),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s,
              Space.xs,
              Space.s,
              Space.s,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PrismTextField(
                  key: Composer.fieldKey,
                  controller: widget.text,
                  focusNode: widget.focus,
                  placeholder: assistant
                      ? 'Ask anything'
                      : 'Message ${_chat.conversation.contact.firstName}',
                  minLines: 1,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  style: const PrismTextFieldStyle(
                    plain: true,
                    padding: EdgeInsets.symmetric(
                      horizontal: Space.s,
                      vertical: Space.s + 2,
                    ),
                  ),
                ),
                PrismGroup(
                  child: Row(
                    children: [
                      const PrismButton.menu(
                        label: 'Attach',
                        style: _round,
                        menu: PrismMenu(
                          title: 'Attachments are not part of this demo',
                          children: [
                            PrismMenuAction<String>(
                              id: 'attach-photos',
                              title: 'Photos',
                              icon: PrismMenuSfSymbol('photo.on.rectangle'),
                              enabled: false,
                            ),
                            PrismMenuAction<String>(
                              id: 'attach-camera',
                              title: 'Camera',
                              icon: PrismMenuSfSymbol('camera'),
                              enabled: false,
                            ),
                            PrismMenuAction<String>(
                              id: 'attach-files',
                              title: 'Files',
                              icon: PrismMenuSfSymbol('folder'),
                              enabled: false,
                            ),
                          ],
                        ),
                        child: Icon(CupertinoIcons.paperclip, size: 18),
                      ),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: assistant
                            ? Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: _ModeChip(chat: _chat),
                              )
                            : const SizedBox.shrink(),
                      ),
                      PrismTooltip(
                        key: _voice,
                        message: 'Voice input is not part of this demo',
                        child: PrismButton.icon(
                          label: 'Dictate',
                          icon: const Icon(CupertinoIcons.mic),
                          style: _round,
                          onPressed: () => _voice.currentState?.show(),
                        ),
                      ),
                      const SizedBox(width: Space.s),
                      PrismVisibility(
                        visible: hasText || busy,
                        transition: PrismTransition.matchedGeometry,
                        child: PrismButton.icon(
                          key: Composer.sendKey,
                          label: busy ? 'Stop' : 'Send',
                          icon: Icon(
                            busy
                                ? CupertinoIcons.stop_fill
                                : CupertinoIcons.arrow_up,
                          ),
                          variant: PrismButtonVariant.prominent,
                          style: _round,
                          onPressed: hasText || busy ? _send : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static const _round = PrismButtonStyle(
    minimumSize: Size.square(36),
    iconSize: 18,
  );
}

class _ModeChip extends StatelessWidget {
  const new({required this.chat});

  final ChatController chat;

  @override
  Widget build(BuildContext context) => PrismButton.menu(
    key: const ValueKey('composer-mode'),
    label: chat.mode.label,
    semanticLabel: 'Response mode: ${chat.mode.label}',
    icon: const Icon(CupertinoIcons.lightbulb),
    trailingIcon: const Icon(CupertinoIcons.chevron_down),
    style: const PrismButtonStyle(
      minimumSize: Size(0, 36),
      iconSize: 15,
      spacing: 6,
      padding: EdgeInsets.symmetric(horizontal: Space.m),
      textStyle: AppText.subheadline,
    ),
    menu: PrismMenu(
      title: 'Response mode',
      children: [
        for (final mode in ChatMode.values)
          PrismMenuAction<ChatMode>(
            id: 'mode-${mode.name}',
            title: mode.label,
            value: mode,
            icon: PrismMenuSfSymbol(mode.symbol),
            state: chat.mode == mode
                ? PrismMenuElementState.on
                : PrismMenuElementState.off,
            onSelected: () => chat.setMode(mode),
          ),
      ],
    ),
  );
}
