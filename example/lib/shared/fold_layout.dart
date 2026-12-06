import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

/// The active hinge running along [axis], in the window's coordinates.
Rect? showcaseFold(BuildContext context, Axis axis) {
  for (final feature in MediaQuery.displayFeaturesOf(context)) {
    final bounds = feature.bounds;
    final vertical = bounds.height > bounds.width;
    if ((feature.type == DisplayFeatureType.hinge ||
            feature.state == DisplayFeatureState.postureHalfOpened) &&
        vertical == (axis == Axis.vertical)) {
      return bounds;
    }
  }
  return null;
}

/// A readable pane beside the vertical hinge, after accounting for chrome.
Rect showcasePane(
  BuildContext context,
  Size size,
  EdgeInsets insets, {
  bool trailingOnTie = false,
}) {
  final bounds = Rect.fromLTRB(
    insets.left,
    insets.top,
    (size.width - insets.right).clamp(insets.left, double.infinity),
    (size.height - insets.bottom).clamp(insets.top, double.infinity),
  );
  final fold = showcaseFold(context, Axis.vertical);
  if (fold == null || fold.right <= bounds.left || fold.left >= bounds.right) {
    return bounds;
  }
  final left = bounds.intersect(
    Rect.fromLTRB(0, bounds.top, fold.left, bounds.bottom),
  );
  final right = bounds.intersect(
    Rect.fromLTRB(fold.right, bounds.top, size.width, bounds.bottom),
  );
  final preferRight =
      trailingOnTie == (Directionality.of(context) == TextDirection.ltr);
  return (left.width - right.width).abs() < 1
      ? (preferRight ? right : left)
      : (left.width > right.width ? left : right);
}
