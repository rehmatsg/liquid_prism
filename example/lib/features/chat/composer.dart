import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismPressable;

import 'package:liquid_prism_example/features/chat/chat_controller.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// A floating composer that grows above its anchored controls.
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

  /// The key of the dictation button.
  static const ValueKey<String> voiceKey = ValueKey('composer-voice');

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

  static const double _control = Space.tap;
  static const double _gap = Space.xs + 2;
  static const double _face = 34;

  Widget _action({
    required String label,
    required Widget icon,
    required VoidCallback? onPressed,
    required Color ink,
    required Color fill,
    required Duration motion,
    Key? key,
  }) => PrismPressable(
    key: key,
    label: label,
    onPressed: onPressed,
    child: SizedBox.square(
      dimension: _control,
      child: Center(
        child: AnimatedContainer(
          duration: motion,
          width: _face,
          height: _face,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
          child: IconTheme(
            data: IconThemeData(size: 18, color: ink),
            child: Center(child: icon),
          ),
        ),
      ),
    ),
  );

  bool _needsMoreRoom(BuildContext context, double width) {
    final draft = widget.text.text;
    if (draft.isEmpty) return false;
    final painter = TextPainter(
      text: TextSpan(text: draft, style: AppText.body),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width.clamp(0, double.infinity));
    final wraps = painter.didExceedMaxLines;
    painter.dispose();
    return wraps;
  }

  PrismMenu _options(bool assistant) => PrismMenu(
    children: [
      if (assistant)
        PrismMenuSection(
          title: 'Response Mode',
          children: [
            for (final mode in ChatMode.values)
              PrismMenuAction<ChatMode>(
                id: 'mode-${mode.name}',
                title: mode.label,
                value: mode,
                icon: PrismMenuSfSymbol(mode.symbol),
                state: _chat.mode == mode
                    ? PrismMenuElementState.on
                    : PrismMenuElementState.off,
                onSelected: () => _chat.setMode(mode),
              ),
          ],
        ),
      const PrismMenuSection(
        title: 'Attachments · Demo',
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
    ],
  );

  @override
  Widget build(BuildContext context) {
    final contact = _chat.conversation.contact;
    final colors = PrismColors.of(context);
    final tint = PrismTheme.tintOf(context);
    final neutral = colors.label.withValues(alpha: .09);
    return ListenableBuilder(
      listenable: Listenable.merge([_chat, widget.text]),
      builder: (context, _) => LayoutBuilder(
        builder: (context, constraints) {
          final stopping = _chat.busy && contact.assistant;
          final enabled =
              stopping || (!_chat.busy && widget.text.text.trim().isNotEmpty);
          final multiline = _needsMoreRoom(
            context,
            constraints.maxWidth - _control * 3 - _gap * 6,
          );
          final motion = MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 140);
          return PrismSurface(
            shape: const PrismShape.rect(cornerRadius: 25),
            child: Padding(
              padding: const EdgeInsets.all(_gap),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _control),
                child: Stack(
                  alignment: AlignmentDirectional.bottomStart,
                  children: [
                    AnimatedSize(
                      alignment: Alignment.bottomCenter,
                      duration: motion,
                      curve: Curves.easeOutCubic,
                      child: Padding(
                        padding: multiline
                            ? const EdgeInsets.fromLTRB(
                                Space.s,
                                0,
                                Space.s,
                                _control + Space.xs,
                              )
                            : const EdgeInsetsDirectional.only(
                                start: _control + _gap,
                                end: _control * 2 + _gap * 2,
                              ),
                        child: PrismTextField(
                          key: Composer.fieldKey,
                          controller: widget.text,
                          focusNode: widget.focus,
                          placeholder: contact.assistant
                              ? 'Ask Prism'
                              : 'Message ${contact.firstName}',
                          minLines: 1,
                          maxLines: MediaQuery.sizeOf(context).height < 460
                              ? 3
                              : 6,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.newline,
                          keyboardType: TextInputType.multiline,
                          style: PrismTextFieldStyle(
                            plain: true,
                            textStyle: AppText.body,
                            placeholderStyle: TextStyle(
                              color: colors.secondaryLabel,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: 0,
                      bottom: 0,
                      child: PrismMenuRegion.builder(
                        menu: _options(contact.assistant),
                        anchor: PrismMenuAnchorMode.triggerRect,
                        builder: (context, show) => _action(
                          label: contact.assistant
                              ? 'Attachments and response mode'
                              : 'Attachments',
                          icon: const Icon(CupertinoIcons.plus),
                          ink: colors.label,
                          fill: neutral,
                          motion: motion,
                          onPressed: show,
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PrismTooltip(
                            key: _voice,
                            message: 'Dictation is unavailable in this demo',
                            child: _action(
                              key: Composer.voiceKey,
                              label: 'Dictate',
                              icon: const Icon(CupertinoIcons.mic),
                              ink: colors.label,
                              fill: neutral,
                              motion: motion,
                              onPressed: () => _voice.currentState?.show(),
                            ),
                          ),
                          const SizedBox(width: _gap),
                          _action(
                            key: Composer.sendKey,
                            label: stopping ? 'Stop' : 'Send',
                            icon: AnimatedSwitcher(
                              duration: motion,
                              child: Icon(
                                stopping
                                    ? CupertinoIcons.stop_fill
                                    : CupertinoIcons.arrow_up,
                                key: ValueKey(stopping),
                              ),
                            ),
                            ink: enabled
                                ? (tint.computeLuminance() > .179
                                      ? const Color(0xFF000000)
                                      : const Color(0xFFFFFFFF))
                                : colors.secondaryLabel,
                            fill: enabled ? tint : neutral,
                            motion: motion,
                            onPressed: enabled ? _send : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
