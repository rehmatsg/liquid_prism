import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/theme/foreground.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

@internal
abstract final class NativeSidebarEdit {
  static const editInset = 10.0;
  static const buttonPadding = 16.0;
  static const hintHeight = 56.0;
  static const hintTop = 11.0;
  static const hintStart = 16.0;
  static const hintEnd = 43.5;
  static const checkStart = 17.0;
  static const checkSize = 26.0;
  static const slide = 44.0;
  static const contentShift = 36.0;
  static const handleEnd = 16.5;
  static const handleSize = Size(27, 15);
  static const handleTarget = Size(27, 44);
}

/// The Edit, Done and Reset buttons of a customizable sidebar.
@internal
class SidebarEditButton extends StatelessWidget {
  /// Creates a text capsule such as Edit or Reset.
  const new({
    super.key,
    required this.label,
    required this.onPressed,
    required this.height,
  }) : done = false;

  /// Creates the Done circle with a checkmark on the accent colour.
  const new done({
    super.key,
    required this.label,
    required this.onPressed,
    required this.height,
  }) : done = true;

  /// Text of a capsule, or the accessible name of the Done circle.
  final String label;

  /// Activation callback.
  final VoidCallback onPressed;

  /// Height, and the Done circle's width.
  final double height;

  /// Whether this is the Done circle.
  final bool done;

  @override
  Widget build(BuildContext context) {
    if (done) {
      return SizedBox.square(
        dimension: height,
        child: PrismButton.icon(
          label: label,
          role: PrismButtonRole.confirm,
          icon: const Icon(CupertinoIcons.checkmark),
          style: const PrismButtonStyle(
            shape: PrismShape.circle,
            padding: EdgeInsets.zero,
          ),
          onPressed: onPressed,
        ),
      );
    }
    return SizedBox(
      height: height,
      child: PrismButton(
        label: label,
        style: PrismButtonStyle(
          shape: PrismShape.capsule,
          padding: const EdgeInsets.symmetric(
            horizontal: NativeSidebarEdit.buttonPadding,
          ),
          minimumSize: Size(height, height),
          foregroundColor: prismAccentForeground(context),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        onPressed: onPressed,
      ),
    );
  }
}

/// The hint row shown above the tabs while the sidebar is edited.
@internal
class SidebarEditHint extends StatelessWidget {
  /// Creates the hint, shown to the extent of [progress].
  const new({super.key, required this.progress});

  /// Edit mode progress from 0 to 1, for the row's height and opacity.
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, child) {
      final shown = progress.value.clamp(0.0, 1.0);
      if (shown == 0) return const SizedBox.shrink();
      return ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: shown,
          child: Opacity(opacity: shown, child: child),
        ),
      );
    },
    child: SizedBox(
      height: NativeSidebarEdit.hintHeight,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: NativeSidebarEdit.hintStart,
          end: NativeSidebarEdit.hintEnd,
          top: NativeSidebarEdit.hintTop,
        ),
        child: Text(
          PrismLocalizations.of(context).sidebarEditingHint,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: prismTextStyle(
            context,
            TextStyle(
              fontSize: 13,
              color: PrismTheme.colorsOf(context).secondaryLabel,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The visibility circle of a tab row while editing.
@internal
class SidebarCheckGlyph extends CustomPainter {
  /// Creates a filled checkmark circle, or an empty ring when not [checked].
  const new({required this.color, required this.checked});

  /// Accent colour of the circle.
  final Color color;

  /// Whether the tab is shown.
  final bool checked;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    if (!checked) {
      canvas.drawCircle(
        centre,
        radius - .9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = color,
      );
      return;
    }
    canvas
      ..drawCircle(centre, radius, Paint()..color = color)
      ..drawPath(
        Path()
          ..moveTo(size.width * .29, size.height * .52)
          ..lineTo(size.width * .44, size.height * .67)
          ..lineTo(size.width * .72, size.height * .35),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFFFFFFF),
      );
  }

  @override
  bool shouldRepaint(SidebarCheckGlyph oldDelegate) =>
      color != oldDelegate.color || checked != oldDelegate.checked;
}

/// The three-line reorder handle of a section row while editing.
@internal
class SidebarHandleGlyph extends CustomPainter {
  /// Creates the handle in [color].
  const new(this.color);

  /// Accent colour of the lines.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final y in [.9, size.height / 2, size.height - .9]) {
      canvas.drawLine(Offset(.9, y), Offset(size.width - .9, y), paint);
    }
  }

  @override
  bool shouldRepaint(SidebarHandleGlyph oldDelegate) =>
      color != oldDelegate.color;
}
