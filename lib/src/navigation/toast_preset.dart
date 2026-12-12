part of 'prism_toast.dart';

/// Reusable content and style defaults for a standard [PrismToast].
@immutable
final class PrismToastPreset {
  /// Creates a preset without storing a controller or an action callback.
  const new({this.kind = PrismToastKind.plain, this.leading, this.style});

  /// An item was copied to the clipboard.
  static const copied = PrismToastPreset(
    leading: _PresetIcon(CupertinoIcons.doc_on_clipboard_fill),
  );

  /// An item was added to favorites.
  static const favorited = PrismToastPreset(
    leading: _PresetIcon(CupertinoIcons.heart_fill),
    style: PrismToastStyle(accentColor: CupertinoColors.systemRed),
  );

  /// An item was archived, optionally with a caller-provided Undo action.
  static const archived = PrismToastPreset(
    leading: _PresetIcon(CupertinoIcons.archivebox_fill),
  );

  /// An item was deleted, optionally with a caller-provided Undo action.
  static const deleted = PrismToastPreset(
    leading: _PresetIcon(CupertinoIcons.trash_fill),
  );

  /// A download finished successfully.
  static const downloaded = PrismToastPreset(
    kind: PrismToastKind.success,
    leading: _DownloadComplete(),
  );

  /// Connectivity was restored after an offline message.
  static const reconnected = PrismToastPreset(
    kind: PrismToastKind.success,
    leading: _PresetIcon(CupertinoIcons.wifi),
  );

  /// Supplies the default status, accent and dismissal behavior.
  final PrismToastKind kind;

  /// Optional decoration in place of the status symbol.
  final Widget? leading;

  /// Local defaults merged with each message's style.
  final PrismToastStyle? style;

  /// Builds a fresh message using the caller's localized labels and callbacks.
  PrismToast call(
    String message, {
    String? title,
    Widget? richMessage,
    Widget? leading,
    double? progress,
    String? actionLabel,
    FutureOr<void> Function()? onAction,
    Duration? duration = const Duration(seconds: 3),
    bool? dismissible,
    bool tapToDismiss = false,
    VoidCallback? onTap,
    PrismToastStyle? style,
  }) => PrismToast(
    message,
    title: title,
    richMessage: richMessage,
    kind: kind,
    leading: leading ?? this.leading,
    progress: progress,
    actionLabel: actionLabel,
    onAction: onAction,
    duration: duration,
    dismissible: dismissible,
    tapToDismiss: tapToDismiss,
    onTap: onTap,
    style: this.style?.merge(style) ?? style,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToastPreset &&
          other.kind == kind &&
          other.leading == leading &&
          other.style == style;

  @override
  int get hashCode => Object.hash(kind, leading, style);
}

class _PresetIcon extends StatelessWidget {
  const new(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      _symbolEntrance(Icon(icon), animate: !prismReducedMotionOf(context));
}

class _DownloadComplete extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    const check = _StatusSymbol(kind: PrismToastKind.success, animate: false);
    if (prismReducedMotionOf(context)) return check;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: const Interval(.4, 1, curve: Curves.easeInOut),
      builder: (context, progress, child) => Stack(
        alignment: Alignment.center,
        children: [
          if (progress < 1)
            Opacity(
              opacity: 1 - progress,
              child: const Icon(CupertinoIcons.arrow_down_circle_fill),
            ),
          if (progress > 0) Opacity(opacity: progress, child: child),
        ],
      ),
      child: check,
    );
  }
}
