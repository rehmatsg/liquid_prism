import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/shell.dart';

/// Finds the example's assets under its package name, where another app
/// bundles them.
class ExampleAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(_map(key));

  @override
  Future<ui.ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(_map(key));

  static String _map(String key) =>
      key.startsWith('assets/') ? 'packages/liquid_prism_example/$key' : key;
}

/// The first element on screen whose widget passes [test].
Element? findElement(bool Function(Widget widget) test) {
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (test(element.widget)) {
      found = element;
      return;
    }
    element.visitChildElements(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildElements(visit);
  return found;
}

/// The running showcase's settings, chats and Studio state.
AppScope get showcaseScope =>
    findElement((widget) => widget is AppScope)!.widget as AppScope;

/// The running showcase's tab shell.
Element get showcaseShell => findElement((widget) => widget is Shell)!;

void selectShowcaseTab(AppTab tab) {
  final scaffold = findElement(
    (widget) =>
        widget is PrismScaffold && widget.tabBar?.key == Shell.tabBarKey,
  )?.widget;
  final bar = (scaffold as PrismScaffold?)?.tabBar;
  if (bar is PrismTabBar) bar.onSelected?.call(tab.index);
}
