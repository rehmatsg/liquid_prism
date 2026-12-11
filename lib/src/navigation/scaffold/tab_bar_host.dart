import 'package:flutter/foundation.dart' show internal, listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';

@internal
final class TabBarRegistry {
  Object? _owner;
  PrismTabBar? _bar;
  int _revision = 0;
  bool _hosting = false;
  VoidCallback? _onLateChange;

  PrismTabBar? get bar => _bar;

  bool get registered => _owner != null;

  void register(Object owner, PrismTabBar bar) {
    final previous = _bar;
    _owner = owner;
    _bar = bar;
    if (previous == null ||
        previous.selectedIndex != bar.selectedIndex ||
        previous.minimized != bar.minimized ||
        previous.style != bar.style ||
        !listEquals(previous.tabs, bar.tabs)) {
      _changed();
    }
  }

  void unregister(Object owner) {
    if (!identical(owner, _owner)) return;
    _owner = null;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_owner != null || _bar == null) return;
      _bar = null;
      _changed();
    });
  }

  void _changed() {
    _revision++;
    if (!_hosting) _onLateChange?.call();
  }
}

@internal
class TabBarHost extends AbstractLayoutBuilder<int> {
  const new({super.key, required this.registry, required this.builder});

  final TabBarRegistry registry;

  @override
  final Widget Function(BuildContext context, int revision) builder;

  @override
  RenderTabBarHost createRenderObject(BuildContext context) =>
      RenderTabBarHost(registry);
}

@internal
class RenderTabBarHost extends RenderProxyBox
    with
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<int, RenderBox> {
  new(this._registry);

  static const _maxBuildPasses = 3;

  final TabBarRegistry _registry;
  bool _lateRebuildScheduled = false;

  @override
  int get layoutInfo => _registry._revision;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry._onLateChange = _scheduleLateRebuild;
  }

  @override
  void detach() {
    if (_registry._onLateChange == _scheduleLateRebuild) {
      _registry._onLateChange = null;
    }
    super.detach();
  }

  void _scheduleLateRebuild() {
    if (_lateRebuildScheduled) return;
    _lateRebuildScheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _lateRebuildScheduled = false;
      if (attached) scheduleLayoutCallback();
    });
  }

  @override
  void performLayout() {
    var passes = 0;
    int revision;
    do {
      revision = _registry._revision;
      _registry._hosting = true;
      try {
        runLayoutCallback();
      } finally {
        _registry._hosting = false;
      }
    } while (_registry._revision != revision && ++passes < _maxBuildPasses);
    if (_registry._revision != revision) _scheduleLateRebuild();
    super.performLayout();
  }
}
