import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';

/// Keeps a compact control off a foldable display's vertical crease.
///
/// When an active vertical fold or hinge runs through [child], the child paints
/// wholly on one side of the fold strip, separated by [margin] logical pixels;
/// hit-testing, semantics, and paint transforms follow it there. Layout never
/// changes, so surrounding siblings do not shift.
///
/// Place [PrismClearOfFold] inside a parent with room around [child] (such as
/// `Center`, `Align`, `Stack`, or `Row`) rather than a tightly constrained
/// wrapper whose hit-test bounds match [child]'s unshifted size.
///
/// Reads active folds from `MediaQuery.displayFeaturesOf` (Android foldables
/// and iOS folds published by [PrismSystemChrome]) as well as
/// [PrismSystemChrome.listenable], working both with and without
/// [PrismSystemChrome] mounted above it.
///
/// ```dart
/// Center(
///   child: PrismClearOfFold(
///     child: PrismButton(
///       label: 'Continue',
///       onPressed: onContinue,
///     ),
///   ),
/// )
/// ```
///
/// {@category Navigation & Chrome}
class PrismClearOfFold extends StatelessWidget {
  /// Creates a paint-time fold-avoidance wrapper around [child].
  const new({super.key, required this.child, this.margin = 12})
    : assert(
        margin >= 0 && margin < double.infinity,
        'margin must be finite and >= 0.',
      );

  /// Control to keep clear of any vertical fold that crosses it.
  final Widget child;

  /// Logical pixel gap kept between the shifted child and the fold strip.
  final double margin;

  @override
  Widget build(BuildContext context) {
    final viewportWidth = MediaQuery.maybeSizeOf(context)?.width;
    if (PrismSystemChrome.scopeOf(context) != null) {
      return _PrismClearOfFoldRenderWidget(
        folds: PrismSystemChrome.activeFoldsOf(context),
        margin: margin,
        viewportWidth: viewportWidth,
        child: child,
      );
    }
    return ValueListenableBuilder<PrismSystemChromeData?>(
      valueListenable: PrismSystemChrome.listenable,
      child: child,
      builder: (context, _, child) => _PrismClearOfFoldRenderWidget(
        folds: PrismSystemChrome.activeFoldsOf(context),
        margin: margin,
        viewportWidth: viewportWidth,
        child: child,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('margin', margin, defaultValue: 12));
  }
}

class _PrismClearOfFoldRenderWidget extends SingleChildRenderObjectWidget {
  const new({
    required this.folds,
    required this.margin,
    required this.viewportWidth,
    super.child,
  });

  final List<Rect> folds;
  final double margin;
  final double? viewportWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPrismClearOfFold(folds, margin, viewportWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPrismClearOfFold renderObject,
  ) {
    renderObject
      ..folds = folds
      ..margin = margin
      ..viewportWidth = viewportWidth;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<Rect>('folds', folds))
      ..add(DoubleProperty('margin', margin))
      ..add(DoubleProperty('viewportWidth', viewportWidth, defaultValue: null));
  }
}

class _RenderPrismClearOfFold extends RenderProxyBox {
  new(this._folds, this._margin, this._viewportWidth);

  List<Rect> _folds;
  List<Rect> get folds => _folds;
  set folds(List<Rect> value) {
    if (listEquals(value, _folds)) return;
    _folds = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  double _margin;
  double get margin => _margin;
  set margin(double value) {
    if (value == _margin) return;
    _margin = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  double? _viewportWidth;
  double? get viewportWidth => _viewportWidth;
  set viewportWidth(double? value) {
    if (value == _viewportWidth) return;
    _viewportWidth = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  Offset _shift = Offset.zero;

  Offset _clearance() {
    if (_folds.isEmpty || !hasSize || size.width <= 0) return Offset.zero;
    final toGlobal = getTransformTo(null);
    final toLocal = Matrix4.tryInvert(toGlobal);
    if (toLocal == null) return Offset.zero;
    final bounds = MatrixUtils.transformRect(toGlobal, Offset.zero & size);
    if (!bounds.width.isFinite || bounds.width <= 0) return Offset.zero;
    final crossing = PrismSystemChrome.verticalFoldsAcross(_folds, bounds);
    if (crossing.isEmpty) return Offset.zero;
    final fold = crossing.first;
    final toRight = fold.right + _margin - bounds.left;
    final toLeft = fold.left - _margin - bounds.right;
    final double move;
    final maxWidth = _viewportWidth;
    if (maxWidth != null && maxWidth.isFinite && maxWidth > 0) {
      final rightFits = bounds.right + toRight <= maxWidth;
      final leftFits = bounds.left + toLeft >= 0;
      if (rightFits && !leftFits) {
        move = toRight;
      } else if (leftFits && !rightFits) {
        move = toLeft;
      } else {
        move = toRight.abs() <= toLeft.abs() ? toRight : toLeft;
      }
    } else {
      move = toRight.abs() <= toLeft.abs() ? toRight : toLeft;
    }
    final origin = MatrixUtils.transformPoint(toLocal, Offset.zero);
    final shifted = MatrixUtils.transformPoint(toLocal, Offset(move, 0));
    final delta = shifted - origin;
    if (!delta.dx.isFinite || !delta.dy.isFinite) return Offset.zero;
    return delta;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _shift = _clearance();
    super.paint(context, offset + _shift);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!(_shift & size).contains(position)) return false;
    if (hitTestChildren(result, position: position) || hitTestSelf(position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _shift,
        position: position,
        hitTest: (result, transformed) =>
            super.hitTestChildren(result, position: transformed),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);
  }
}
