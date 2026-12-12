import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/src/core/host_platform.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

@internal
abstract class PrismDisplayPlatform extends PlatformInterface {
  new() : super(token: _token);

  static final Object _token = Object();

  static PrismDisplayPlatform _instance = MethodChannelPrismDisplay();

  static PrismDisplayPlatform get instance => _instance;

  static set instance(PrismDisplayPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Stream<Object?> headroomEvents({required bool enabled});
}

@internal
class MethodChannelPrismDisplay extends PrismDisplayPlatform {
  static const EventChannel eventChannel = EventChannel('liquid_prism/display');

  @override
  Stream<Object?> headroomEvents({required bool enabled}) =>
      eventChannel.receiveBroadcastStream({'enabled': enabled});
}

@internal
abstract final class PrismDisplay {
  static final ValueNotifier<double> headroom = ValueNotifier<double>(1);
  static StreamSubscription<Object?>? _subscription;
  static bool? _enabled;
  static bool? _listening;
  static Future<void> _configuration = Future<void>.value();

  static Future<void> configure(bool? enabled) {
    if (!isIOSHost) return Future<void>.value();
    final requested = enabled ?? _enabled ?? true;
    _enabled = requested;
    return _configuration = _configuration.then((_) => _listen(requested));
  }

  static Future<void> _listen(bool requested) async {
    if (_listening == requested && _subscription != null) return;
    final old = _subscription;
    _subscription = null;
    await old?.cancel();
    headroom.value = 1;
    _listening = requested;
    _subscription = PrismDisplayPlatform.instance
        .headroomEvents(enabled: requested)
        .listen(
          (value) {
            if (_enabled != requested) return;
            if (value is! num || !value.isFinite) {
              headroom.value = 1;
              return;
            }
            headroom.value = requested ? value.toDouble().clamp(1, 1.3) : 1;
          },
          onError: (Object _) {
            headroom.value = 1;
          },
        );
  }

  static Future<void> reset() async {
    _enabled = null;
    headroom.value = 1;
    await _configuration;
    await _subscription?.cancel();
    _subscription = null;
    _enabled = null;
    _listening = null;
    headroom.value = 1;
  }
}
