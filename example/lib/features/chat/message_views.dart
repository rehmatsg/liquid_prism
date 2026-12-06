import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/models.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// A message in a bubble: the user's on the trailing side in the accent,
/// other people's on the leading side in grey.
class MessageBubble extends StatelessWidget {
  /// Creates a bubble for [message].
  const new({super.key, required this.message});

  /// The message shown.
  final Message message;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final mine = message.sender == Sender.me;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: .8,
        alignment: mine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: Align(
          alignment: mine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: mine ? PrismTheme.tintOf(context) : colors.incomingBubble,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Space.m + 2,
                vertical: Space.s + 1,
              ),
              child: Text(
                message.text,
                style: AppText.body.copyWith(
                  color: mine ? const Color(0xFFFFFFFF) : colors.label,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three dots that pulse while a reply is being written.
class TypingIndicator extends StatefulWidget {
  /// Creates the indicator; [bubble] draws it inside a grey bubble.
  const new({super.key, this.bubble = false});

  /// Whether to sit in an incoming bubble, for people, or bare, for Prism.
  final bool bubble;

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = .5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final dots = AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Opacity(
              opacity: _opacity(i),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: colors.secondaryLabel,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
    return Semantics(
      label: 'Typing',
      liveRegion: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: widget.bubble
            ? DecoratedBox(
                decoration: ShapeDecoration(
                  color: colors.incomingBubble,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.l,
                    vertical: Space.m + 2,
                  ),
                  child: dots,
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.s),
                child: dots,
              ),
      ),
    );
  }

  double _opacity(int index) {
    final phase = (_pulse.value - index * .18) % 1;
    final wave = phase < .5 ? phase * 2 : (1 - phase) * 2;
    return .3 + .7 * Curves.easeInOut.transform(wave);
  }
}

/// Slides and fades a message in the first time it is built.
class MessageEntrance extends StatelessWidget {
  /// Creates the entrance; [animate] false shows [child] at rest.
  const new({super.key, required this.child, required this.animate});

  /// The message.
  final Widget child;

  /// Whether to play the entrance.
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}
