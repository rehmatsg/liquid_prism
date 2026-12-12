import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/menu/fallback_menu.dart';
import 'package:liquid_prism/src/menu/ids.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_event.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/src/menu/menu_wire.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Owns menu sessions, native events, and fallback presentation.
final class PrismMenuEngine {
  new _();

  /// The shared menu instance.
  static final PrismMenuEngine instance = PrismMenuEngine._();

  /// Whether the last handshake reported native menu support.
  bool get nativeSupported => _nativeSupported;
  bool _nativeSupported = false;

  Future<bool>? _handshake;
  _MenuSession? _current;
  StreamSubscription<PrismMenuEvent>? _eventSub;
  final StreamController<PrismMenuEvent> _publicEvents =
      StreamController<PrismMenuEvent>.broadcast();

  /// The broadcast stream of native menu events.
  Stream<PrismMenuEvent> get events => _publicEvents.stream;

  /// Whether a native or fallback menu is open or opening.
  bool get isPresented => _current != null || FallbackMenu.isOpen;

  /// The menu and anchor of the open native menu, if any.
  ({PrismMenu menu, PrismMenuAnchor anchor})? get nativeMenu =>
      switch (_current) {
        final session? => (menu: session.menu, anchor: session.anchor),
        null => null,
      };

  /// Closes every menu and forgets the handshake, for the next test.
  void reset() {
    _finishCurrent(null);
    FallbackMenu.dismiss();
    _handshake = null;
    _nativeSupported = false;
    unawaited(_eventSub?.cancel());
    _eventSub = null;
    PrismMenuPlatform.instance.dispose();
  }

  /// Initializes native capabilities and event routing once.
  ///
  /// A failed handshake falls back to the Flutter menu and is retried by the
  /// next call.
  Future<void> ensureHandshaken() async {
    final pending = _handshake ??= _handshakeOnce();
    if (!await pending && identical(_handshake, pending)) _handshake = null;
  }

  Future<bool> _handshakeOnce() async {
    final platform = PrismMenuPlatform.instance
      ..deferredResolver = _resolveDeferred;
    try {
      final caps = await platform.handshake(MenuIds.session);
      final capsMap = caps['capabilities'];
      _nativeSupported =
          capsMap is Map<Object?, Object?> && capsMap['nativeMenu'] == true;
    } on Object catch (error, stack) {
      _nativeSupported = false;
      reportBridgeError(error, stack, 'while starting native menus');
      return false;
    }
    if (_nativeSupported) {
      _eventSub ??= platform.events.listen(_onEvent, onError: (Object _) {});
    }
    return true;
  }

  /// Presents a menu and completes with the first selected value on dismissal.
  Future<Object?> show({
    required BuildContext context,
    required PrismMenu menu,
    required PrismMenuAnchor anchor,
  }) async {
    final appearance = PrismTheme.brightnessOf(context).name;
    await ensureHandshaken();
    if (!context.mounted) return null;
    _finishCurrent(null);

    if (_nativeSupported) {
      final session = _prepare(menu, anchor, context);
      session.wireMenu['appearance'] = appearance;
      _current = session;
      var accepted = false;
      try {
        accepted = await PrismMenuPlatform.instance.show(
          session.menuId,
          session.wireMenu,
          menuAnchorToWire(anchor),
        );
      } on Object catch (error, stack) {
        reportBridgeError(error, stack, 'while showing a native menu');
      }
      if (accepted) {
        return await session.result.future;
      }
      _finishCurrent(null);
    }
    if (!context.mounted) return null;
    return await FallbackMenu.show(context, menu, anchor);
  }

  /// Dismisses the open native or fallback menu, if any.
  Future<void> dismiss() async {
    FallbackMenu.dismiss();
    if (!_nativeSupported && _current == null) return;
    await _dismissNative();
  }

  /// Dismisses the menu opened for [owner], leaving other owners' menus open.
  void dismissFor(BuildContext owner) {
    if (_current?.owner == owner) unawaited(_dismissNative());
    FallbackMenu.dismissFor(owner);
  }

  Future<void> _dismissNative() async {
    _finishCurrent(null);
    try {
      await PrismMenuPlatform.instance.dismiss();
    } on Object catch (error, stack) {
      reportBridgeError(error, stack, 'while dismissing a native menu');
    }
  }

  void _finishCurrent(Object? value) {
    final session = _current;
    if (session == null) return;
    _current = null;
    if (!session.result.isCompleted) session.result.complete(value);
  }

  void _onEvent(PrismMenuEvent event) {
    _publicEvents.add(event);
    final session = _current;
    if (session == null || event.menuId != session.menuId) return;
    switch (event) {
      case PrismMenuActionEvent(:final actionId):
        final action = session.actions[actionId];
        if (action == null) return;
        action.onSelected?.call();
        if (!session.gotSelection) {
          session
            ..gotSelection = true
            ..selectedValue = action.value;
        }
      case PrismMenuDismissed():
        _finishCurrent(session.selectedValue);
      case PrismMenuPresented():
        break;
    }
  }

  _MenuSession _prepare(
    PrismMenu menu,
    PrismMenuAnchor anchor,
    BuildContext owner,
  ) {
    final session = _MenuSession(
      menuId: MenuIds.mint(),
      menu: menu,
      anchor: anchor,
      owner: owner,
    );
    session.wireMenu = menuToWire(menu, (e) => _serialize(e, session));
    return session;
  }

  Map<String, Object?> _serialize(
    PrismMenuElement element,
    _MenuSession session,
  ) {
    final wire = menuElementToWire(element, (e) => _serialize(e, session));
    switch (element) {
      case final PrismMenuAction<Object?> action:
        final wireId = action.id ?? MenuIds.mint();
        session.actions[wireId] = action;
        wire['id'] = wireId;
      case final PrismMenuDeferred deferred:
        final wireId = deferred.id ?? MenuIds.mint();
        session.deferred[wireId] = deferred.loader;
        wire['id'] = wireId;
      case PrismMenuDivider() || PrismMenuSection() || PrismSubmenu():
        break;
    }
    return wire;
  }

  Future<List<Object?>?> _resolveDeferred(
    String menuId,
    String deferredId,
  ) async {
    final session = _current;
    if (session == null || session.menuId != menuId) return const [];
    final loader = session.deferred[deferredId];
    if (loader == null) return const [];
    try {
      final children = await loader();
      return [for (final e in children) _serialize(e, session)];
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'liquid_prism',
          context: ErrorDescription('while loading deferred menu items'),
        ),
      );
      return const [];
    }
  }
}

final class _MenuSession {
  new({
    required this.menuId,
    required this.menu,
    required this.anchor,
    required this.owner,
  });

  final String menuId;
  final PrismMenu menu;
  final PrismMenuAnchor anchor;
  final BuildContext owner;
  final Completer<Object?> result = Completer<Object?>();
  final Map<String, PrismMenuAction<Object?>> actions = {};
  final Map<String, FutureOr<List<PrismMenuElement>> Function()> deferred = {};
  late Map<String, Object?> wireMenu;

  Object? selectedValue;
  bool gotSelection = false;
}
