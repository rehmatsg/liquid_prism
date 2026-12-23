import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// A centred icon, title and subtitle for a screen with nothing to show yet.
class EmptyState extends StatelessWidget {
  /// Creates an empty state.
  const new({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  /// A symbol for what is missing.
  final IconData icon;

  /// A short title.
  final String title;

  /// One or two sentences of explanation.
  final String message;

  /// An optional way forward, below the message.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: colors.secondaryLabel),
          const SizedBox(height: Space.m),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.title3.copyWith(color: colors.label),
          ),
          const SizedBox(height: Space.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.subheadline.copyWith(color: colors.secondaryLabel),
          ),
          if (action case final action?) ...[
            const SizedBox(height: Space.l),
            action,
          ],
        ],
      ),
    );
  }
}

/// An [EmptyState] in place of a page's list.
class SliverEmptyState extends StatelessWidget {
  /// Creates the sliver around [child].
  const new({super.key, required this.child});

  /// What to say instead of the list.
  final EmptyState child;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.only(top: Space.xxl * 2),
    sliver: SliverToBoxAdapter(child: child),
  );
}
