import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_event.dart';

/// The shared facade for presenting menus.
///
/// {@category Menus}
const PrismMenus prismMenus = PrismMenus.instance;

/// Presents native iOS menus with a Flutter fallback.
///
/// {@category Menus}
final class PrismMenus {
  const new _();

  /// The shared menu instance.
  static const PrismMenus instance = PrismMenus._();

  /// Presents a menu and completes with the first selected value on dismissal.
  ///
  /// Menus mix value types by design, so the value is cast to [T] at run time,
  /// and a [T] it does not match throws a [TypeError].
  Future<T?> show<T>({
    required BuildContext context,
    required PrismMenu menu,
    PrismMenuAnchor? anchor,
  }) async {
    final resolved = anchor ?? _rectOf(context);
    final result = await PrismMenuEngine.instance.show(
      context: context,
      menu: menu,
      anchor: resolved,
    );
    return result as T?;
  }

  /// Presents a menu at a global point, as [show] does.
  Future<T?> showAt<T>(
    Offset position, {
    required BuildContext context,
    required PrismMenu menu,
  }) => show<T>(context: context, menu: menu, anchor: .point(position));

  /// Dismisses the open native or fallback menu, if any.
  Future<void> dismiss() => PrismMenuEngine.instance.dismiss();

  /// The broadcast stream of native menu events.
  Stream<PrismMenuEvent> get events => PrismMenuEngine.instance.events;

  /// Whether a native or fallback menu is open or opening.
  bool get isPresented => PrismMenuEngine.instance.isPresented;

  /// Whether native menus are supported after a lazy handshake.
  Future<bool> get supportsNativeMenu async {
    await PrismMenuEngine.instance.ensureHandshaken();
    return PrismMenuEngine.instance.nativeSupported;
  }

  static PrismMenuAnchor _rectOf(BuildContext context) {
    final bounds = globalBoundsOf(context);
    if (bounds != null) return .rect(bounds);
    final size = MediaQuery.maybeSizeOf(context) ?? .zero;
    return .point(size.center(.zero));
  }
}
