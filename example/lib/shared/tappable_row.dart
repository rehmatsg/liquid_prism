import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// A full-width row that highlights while pressed, like a native list cell.
class TappableRow extends StatefulWidget {
  /// Creates a row that calls [onTap].
  const new({
    super.key,
    required this.child,
    required this.onTap,
    required this.semanticLabel,
    this.color,
    this.borderRadius = BorderRadius.zero,
  });

  /// The row's content.
  final Widget child;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// What assistive technology announces for the row.
  final String semanticLabel;

  /// The resting fill; transparent when null.
  final Color? color;

  /// The corners of the highlight.
  final BorderRadius borderRadius;

  @override
  State<TappableRow> createState() => _TappableRowState();
}

class _TappableRowState extends State<TappableRow> {
  var _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: _pressed ? 0 : 280),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: _pressed
                ? colors.cellPressed
                : (widget.color ?? colors.cellPressed.withValues(alpha: 0)),
            borderRadius: widget.borderRadius,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
