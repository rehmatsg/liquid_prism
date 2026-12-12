import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

@internal
abstract interface class PrismSurfaceBatch {
  BackdropKey get key;
  ui.ImageFilter get filter;
}

@internal
abstract interface class PrismSurfaceMergeCluster<T> {
  bool get rendered;
  set rendered(bool value);
  void paint(ui.SceneBuilder builder, T host, Offset offset);
}

@internal
abstract interface class PrismSurfaceGroup<T> {
  Set<T> get members;
  Map<T, PrismSurfaceBatch> get prepared;
  Map<T, PrismSurfaceMergeCluster<T>> get merged;
  Set<T> get shared;
  BackdropKey get sharedKey;
  T? get hoistHost;
  set hoistHost(T? value);
  void hoist(ui.SceneBuilder builder, T host, Offset offset);
}

@internal
abstract class PrismGroupLayerBase extends ContainerLayer {
  @override
  bool get alwaysNeedsAddToScene => true;
}
