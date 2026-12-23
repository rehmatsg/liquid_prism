import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/scheduler.dart';

@internal
final class LayoutDeferral {
  bool _pending = false;

  bool defers(VoidCallback retry) {
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase != SchedulerPhase.persistentCallbacks) {
      return false;
    }
    if (!_pending) {
      _pending = true;
      scheduler.addPostFrameCallback((_) {
        _pending = false;
        retry();
      });
    }
    return true;
  }
}
