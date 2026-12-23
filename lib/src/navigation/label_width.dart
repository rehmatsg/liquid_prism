import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';

/// Width of [label] on one line in [style], at the ambient text scale.
@internal
double prismLabelWidth(BuildContext context, String label, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
