import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';

@internal
extension PhysicalScrollMetrics on ScrollMetrics {
  bool get _reversed => axisDirectionIsReversed(axisDirection);

  double get beyondTop =>
      _reversed ? maxScrollExtent - pixels : pixels - minScrollExtent;

  double get beyondBottom =>
      _reversed ? pixels - minScrollExtent : maxScrollExtent - pixels;

  double get beyondTopInRange => beyondTop.clamp(
    0.0,
    math.max<double>(0, maxScrollExtent - minScrollExtent),
  );

  double get topPixels => _reversed ? maxScrollExtent : minScrollExtent;

  double towardBottom(double pixelsDelta) =>
      _reversed ? -pixelsDelta : pixelsDelta;
}

@internal
mixin ScrollPositionTracking<T extends StatefulWidget> on State<T> {
  ScrollPosition? _position;

  void onScroll(ScrollPosition position);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == _position) return;
    _position?.removeListener(_track);
    _position = position?..addListener(_track);
    _track();
  }

  void _track() {
    if (_position case final position?) onScroll(position);
  }

  @override
  void dispose() {
    _position?.removeListener(_track);
    super.dispose();
  }
}
