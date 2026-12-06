import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// A conversation scrolling under glass, with a growing composer.
class ConversationPage extends StatefulWidget {
  /// Creates a [ConversationPage].
  const new({super.key});

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  var _layout = 0;
  final _draft = TextEditingController();
  final _sent = <String>[];

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _send() => setState(() {
    _sent.add(_draft.text.trim());
    _draft.clear();
  });

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final dark = colors.brightness == Brightness.dark;
    return PrismScaffold(
      backgroundColor: dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      title: PrismTitle(
        key: const ValueKey('conversation-title'),
        avatar: _layout == 0 ? _Avatar(color: colors.teal, initial: 'M') : null,
        leading: _layout == 1
            ? _Avatar(color: colors.teal, initial: 'M')
            : null,
        onPressed: () => setState(() => _layout = (_layout + 1) % 3),
        child: const Text('Maya'),
      ),
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.phone),
          label: 'Call',
          onPressed: () {},
        ),
      ],
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: PrismTextField(
                key: const ValueKey('conversation-composer'),
                controller: _draft,
                placeholder: 'Message',
                maxLines: 5,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            PrismButton.icon(
              label: 'Send',
              icon: const Icon(CupertinoIcons.arrow_up),
              variant: PrismButtonVariant.prominent,
              onPressed: _draft.text.trim().isEmpty ? null : _send,
            ),
          ],
        ),
      ),
      body: _Messages(sent: _sent),
    );
  }
}

class _Messages extends StatelessWidget {
  const new({required this.sent});
  final List<String> sent;

  static const _history = [
    (false, 'See you then.'),
    (true, 'Great, I would love to hear what you thought of it.'),
    (false, 'Perfect. I will bring the book I mentioned.'),
    (true, 'Yes! The café by the park at ten?'),
    (false, 'Are we still on for coffee on Saturday?'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final items = [
      for (final text in sent.reversed) _Bubble(mine: true, text: text),
      SizedBox(
        key: const ValueKey('conversation-photos'),
        height: 140,
        child: Row(
          spacing: 6,
          children: [
            for (final (a, b) in [
              (colors.pink, colors.orange),
              (colors.indigo, colors.teal),
              (colors.green, colors.yellow),
            ])
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [a, b],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
          ],
        ),
      ),
      for (var i = 0; i < 3; i++)
        for (final (mine, text) in _history) _Bubble(mine: mine, text: text),
      Text(
        'Tap the name: avatar above → inline avatar → title only',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: colors.secondaryLabel),
      ),
    ];
    return ListView.separated(
      key: const ValueKey('conversation-messages'),
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12) +
          MediaQuery.paddingOf(context),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) => items[index],
    );
  }
}

class _Bubble extends StatelessWidget {
  const new({required this.mine, required this.text});
  final bool mine;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: mine ? colors.blue : colors.tertiarySystemFill,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 17,
                color: mine ? const Color(0xFFFFFFFF) : colors.label,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const new({required this.color, required this.initial});
  final Color color;
  final String initial;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest.shortestSide;
      const white = Color(0xFFFFFFFF);
      return DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: Text(
              initial,
              style: TextStyle(
                fontSize: size * .45,
                fontWeight: FontWeight.w600,
                color: white,
              ),
            ),
          ),
        ),
      );
    },
  );
}
