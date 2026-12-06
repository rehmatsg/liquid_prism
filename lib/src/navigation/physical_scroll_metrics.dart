import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';

@internal
extension PhysicalScrollMetrics on ScrollMetrics {
  bool get _reversed => axisDirectionIsReversed(axisDirection);

  double get beyondTop =>
      _reversed ? maxScrollExtent - pixels : pixels - minScrollExtent;

  double get beyondBottom =>
      _reversed ? pixels - minScrollExtent : maxScrollExtent - pixels;

  double get topPixels => _reversed ? maxScrollExtent : minScrollExtent;

  double towardBottom(double pixelsDelta) =>
      _reversed ? -pixelsDelta : pixelsDelta;
}
