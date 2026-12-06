import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// Asks the user to confirm an action on a glass card; completes with the
/// answer, false when dismissed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final confirmed = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss',
    barrierColor: const Color(0x52000000),
    transitionDuration: const Duration(milliseconds: 380),
    transitionBuilder: (context, animation, secondaryAnimation, child) => child,
    pageBuilder: (context, animation, secondaryAnimation) => ConfirmCard(
      animation: animation,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
    ),
  );
  return confirmed ?? false;
}

/// The glass card [showConfirmDialog] presents, materializing with its route.
class ConfirmCard extends StatelessWidget {
  /// Creates a confirmation card.
  const new({
    super.key,
    required this.animation,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.destructive,
  });

  /// The route animation that drives the glass in and out.
  final Animation<double> animation;

  /// The question.
  final String title;

  /// What will happen.
  final String message;

  /// The label of the confirming button.
  final String confirmLabel;

  /// Whether confirming destroys something.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    const fill = PrismButtonStyle(sizing: PrismButtonSizing.fill);
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: PrismVisibility.driven(
              progress: animation,
              child: PrismSurface(
                shape: const PrismShape.rect(cornerRadius: 34),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.page,
                    Space.page + 2,
                    Space.page,
                    Space.page,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppText.headline.copyWith(color: colors.label),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: AppText.footnote.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(height: Space.page),
                      Row(
                        children: [
                          Expanded(
                            child: PrismButton(
                              label: 'Cancel',
                              role: PrismButtonRole.cancel,
                              style: fill,
                              onPressed: () => Navigator.of(context).pop(false),
                            ),
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: PrismButton(
                              label: confirmLabel,
                              role: destructive
                                  ? PrismButtonRole.destructive
                                  : PrismButtonRole.confirm,
                              variant: PrismButtonVariant.prominent,
                              style: fill,
                              onPressed: () => Navigator.of(context).pop(true),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
