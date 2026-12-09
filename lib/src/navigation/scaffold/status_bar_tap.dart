import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/physical_scroll_metrics.dart';

@internal
final class ScaffoldStatusBarTap with WidgetsBindingObserver {
  new(this._scrollController, this._viewId, {this.onScrollToTop});

  final ScrollController? Function() _scrollController;
  final int Function() _viewId;
  final VoidCallback? onScrollToTop;
  final GlobalKey<State<StatefulWidget>> key = GlobalKey();
  final _appPointers = <int>{};
  bool _pointerEndedThisFrame = false;

  void startAppPointer(int pointer) => _appPointers.add(pointer);

  void endAppPointer(int pointer) {
    _appPointers.remove(pointer);
    if (_pointerEndedThisFrame) return;
    _pointerEndedThisFrame = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pointerEndedThisFrame = false;
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void handleStatusBarTap() {
    if (_appPointers.isNotEmpty || _pointerEndedThisFrame) return;
    final controller = _scrollController();
    final box = key.currentContext?.findRenderObject();
    if (controller == null || !controller.hasClients || box == null) return;
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, Offset.zero, _viewId());
    if (!result.path.any((entry) => entry.target == box)) return;
    onScrollToTop?.call();
    for (final position in controller.positions) {
      position.animateTo(
        position.topPixels,
        duration: const Duration(milliseconds: 1000),
        curve: Curves.easeOutCirc,
      );
    }
  }
}
