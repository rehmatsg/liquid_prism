import 'package:liquid_prism/src/menu/menu_event.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Defines the native menu bridge and deferred resolution contract.
abstract class PrismMenuPlatform extends PlatformInterface {
  /// Creates a PrismMenuPlatform.
  new() : super(token: _token);

  static final Object _token = Object();

  static PrismMenuPlatform _instance = MethodChannelPrismMenu();

  /// The active native menu bridge.
  static PrismMenuPlatform get instance => _instance;

  /// Sets the verified native menu bridge.
  static set instance(PrismMenuPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    if (!identical(_instance, instance)) {
      _instance.dispose();
    }
    _instance = instance;
  }

  /// Starts a Dart session and returns native capabilities.
  Future<Map<String, Object?>> handshake(String session) {
    throw UnimplementedError('handshake() has not been implemented.');
  }

  /// Requests native presentation and reports whether it was accepted.
  Future<bool> show(
    String menuId,
    Map<String, Object?> menu,
    Map<String, Object?> anchor,
  ) {
    throw UnimplementedError('show() has not been implemented.');
  }

  /// Dismisses the current menu, if any.
  Future<bool> dismiss() {
    throw UnimplementedError('dismiss() has not been implemented.');
  }

  /// Selects the native action [actionId] as a person would, for tests.
  Future<void> debugSelect(String actionId) {
    throw UnimplementedError('debugSelect() has not been implemented.');
  }

  /// The broadcast stream of native menu events.
  Stream<PrismMenuEvent> get events {
    throw UnimplementedError('events has not been implemented.');
  }

  /// Resolves deferred children into wire elements at display time.
  Future<List<Object?>?> Function(String menuId, String deferredId)?
  get deferredResolver;

  /// Sets the display-time deferred element resolver.
  set deferredResolver(
    Future<List<Object?>?> Function(String menuId, String deferredId)? resolver,
  );

  /// Releases any channel handlers bound by this bridge.
  void dispose() {}
}
