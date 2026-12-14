import 'dart:async';
import 'dart:ui' show Color, Rect;

import 'package:flutter/foundation.dart' show BindingBase, kDebugMode;
import 'package:flutter/painting.dart' show BorderRadius;
import 'package:liquid_prism/src/controls/color_picker_bridge.dart';
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_event.dart';
import 'package:liquid_prism/src/menu/menu_method_channel.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/prism_display.dart';

/// Resets and drives Liquid Prism's global state from tests.
///
/// {@category Testing}
abstract final class PrismTesting {
  /// Creates Prism's app-lifetime notifiers, so leak tracking ignores them.
  ///
  /// Call it in `flutter_test_config.dart` before `LeakTesting.enable()`.
  static void ensureInitialized() {
    PrismDisplay.headroom.value;
    PrismPlatform.iosVersion.value;
  }

  /// Restores the plugin bridges and closes every menu and color picker.
  ///
  /// Under a widget-test binding, installs a Flutter-fallback fake menu
  /// platform so menus stay usable on iOS targets without extra setup; on a
  /// real or integration binding, restores the native menu channel. Also clears
  /// system chrome and the iOS version reported through [setSystemChrome] and
  /// [setIOSVersion]. Call it in `setUp` or `tearDown`.
  static void reset() {
    ensureInitialized();
    PrismMenuEngine.instance.reset();
    if (_inWidgetTest()) {
      PrismMenuPlatform.instance = PrismFakeMenuPlatform(nativeMenus: false)
          ._bridge;
    } else if (PrismMenuPlatform.instance is! MethodChannelPrismMenu) {
      PrismMenuPlatform.instance = MethodChannelPrismMenu();
    }
    ColorPickerEngine.instance.reset();
    if (ColorPickerPlatform.instance is! MethodChannelColorPicker) {
      ColorPickerPlatform.instance = MethodChannelColorPicker();
    }
    if (PrismSystemChromePlatform.instance is! MethodChannelSystemChrome) {
      PrismSystemChromePlatform.instance = MethodChannelSystemChrome();
    }
    if (PrismDisplayPlatform.instance is! MethodChannelPrismDisplay) {
      PrismDisplayPlatform.instance = MethodChannelPrismDisplay();
    }
    unawaited(SystemChromeListener.instance.reset());
    unawaited(PrismDisplay.reset());
  }

  static bool _inWidgetTest() {
    if (!kDebugMode) return false;
    final binding = BindingBase.debugBindingType();
    return binding == null ||
        '$binding' == 'AutomatedTestWidgetsFlutterBinding';
  }

  /// Opens menus through [menus] until the next [reset], on any host platform.
  static void setMenuPlatform(PrismFakeMenuPlatform menus) {
    PrismMenuEngine.instance.reset();
    PrismMenuPlatform.instance = menus._bridge;
  }

  /// Opens color pickers through [picker] until the next [reset].
  static void setColorPicker(PrismFakeColorPicker picker) {
    ColorPickerEngine.instance.reset();
    ColorPickerPlatform.instance = picker._bridge;
  }

  /// Reports system chrome and device settings until the next [reset].
  ///
  /// Each call replaces the whole report, as the plugin's reports do, and
  /// works on any host platform. [data] reaches `PrismSystemChrome` and
  /// `PrismPlatform.systemChrome`; the named values reach the matching
  /// `PrismSystemChrome` and `PrismPlatform` listenables.
  static void setSystemChrome(
    PrismSystemChromeData? data, {
    bool reduceTransparency = false,
    double? glassTintAmount,
    Rect? dynamicIsland,
    double? hingeAngle,
    BorderRadius? displayCornerRadius,
  }) => SystemChromeListener.instance.report(
    data,
    reduceTransparency: reduceTransparency,
    glassTintAmount: glassTintAmount,
    island: dynamicIsland,
    hingeAngle: hingeAngle,
    displayCornerRadius: displayCornerRadius,
  );

  /// Reports [version] as `PrismPlatform.iosVersion` until the next [reset].
  static void setIOSVersion(PrismOSVersion? version) => SystemChromeListener
      .instance
      .reportPlatformVersion(version == null ? null : 'iOS $version');

  /// Selects the action with `PrismMenuAction.id` [id] in the open menu.
  ///
  /// For integration tests on an iOS device or simulator, where the real
  /// native menu is open; in widget tests use [PrismFakeMenuPlatform.select].
  static Future<void> selectMenuAction(String id) =>
      PrismMenuPlatform.instance.debugSelect(id);
}

/// A native menu bridge for widget tests that records menus and selects in
/// them as a person would.
///
/// Install it with [PrismTesting.setMenuPlatform].
///
/// {@category Testing}
final class PrismFakeMenuPlatform {
  /// Creates a fake whose menus open natively unless [nativeMenus] is false.
  new({this.nativeMenus = true});

  /// Whether menus open natively; otherwise they open in the Flutter fallback,
  /// which a test finds and taps like any other widget.
  final bool nativeMenus;

  late final _FakeMenuBridge _bridge = _FakeMenuBridge(this);
  final List<({PrismMenu menu, PrismMenuAnchor anchor})> _presented = [];

  /// Every menu presented natively, oldest first, with its anchor.
  List<({PrismMenu menu, PrismMenuAnchor anchor})> get presented =>
      List.unmodifiable(_presented);

  /// The native menu that is open, or null.
  PrismMenu? get current => _bridge.open?.menu;

  /// Selects the first enabled, visible action titled [title] in the open menu.
  ///
  /// Searches sections, submenus and deferred elements, loading the latter as
  /// the native menu would, then closes the menu unless the action keeps it
  /// presented. Throws a [StateError] when no menu is open or no action
  /// matches.
  Future<void> select(String title) => _bridge.select(title);

  /// Closes the open menu without a selection, as a tap outside it would.
  void dismiss() => _bridge.close();
}

final class _FakeMenuBridge extends PrismMenuPlatform {
  new(this._fake);

  final PrismFakeMenuPlatform _fake;
  final StreamController<PrismMenuEvent> _events =
      StreamController<PrismMenuEvent>.broadcast(sync: true);
  ({String id, PrismMenu menu, List<Object?> items})? open;

  @override
  Future<List<Object?>?> Function(String menuId, String deferredId)?
  deferredResolver;

  @override
  Stream<PrismMenuEvent> get events => _events.stream;

  @override
  Future<Map<String, Object?>> handshake(String session) async => {
    'capabilities': {'nativeMenu': _fake.nativeMenus},
  };

  @override
  Future<bool> show(
    String menuId,
    Map<String, Object?> menu,
    Map<String, Object?> anchor,
  ) async {
    final presented = PrismMenuEngine.instance.nativeMenu;
    if (presented == null) return false;
    close();
    _fake._presented.add(presented);
    open = (
      id: menuId,
      menu: presented.menu,
      items: menu['items']! as List<Object?>,
    );
    _events.add(PrismMenuPresented(menuId: menuId));
    return true;
  }

  @override
  Future<bool> dismiss() async {
    final wasOpen = open != null;
    close();
    return wasOpen;
  }

  @override
  Future<void> debugSelect(String actionId) async {
    final menu = open;
    if (menu == null) return;
    _events.add(PrismMenuActionEvent(menuId: menu.id, actionId: actionId));
    close();
  }

  void close() {
    final menu = open;
    if (menu == null) return;
    open = null;
    _events.add(PrismMenuDismissed(menuId: menu.id));
  }

  Future<void> select(String title) async {
    final menu = open;
    if (menu == null) throw StateError('No native menu is open.');
    final action = await _find(menu.id, menu.items, title);
    if (action == null) {
      throw StateError('The open menu has no enabled action titled "$title".');
    }
    if (!identical(open, menu)) return;
    _events.add(
      PrismMenuActionEvent(menuId: menu.id, actionId: action['id']! as String),
    );
    if (action['keepsMenuPresented'] != true) close();
  }

  Future<Map<Object?, Object?>?> _find(
    String menuId,
    List<Object?> items,
    String title,
  ) async {
    for (final item in items.whereType<Map<Object?, Object?>>()) {
      final found = switch (item['type']) {
        'action' =>
          item['title'] == title &&
                  item['disabled'] != true &&
                  item['hidden'] != true
              ? item
              : null,
        'section' || 'submenu' => await _find(
          menuId,
          (item['menu']! as Map<Object?, Object?>)['items']! as List<Object?>,
          title,
        ),
        'deferred' => await _find(
          menuId,
          await deferredResolver?.call(menuId, item['id']! as String) ??
              const [],
          title,
        ),
        _ => null,
      };
      if (found != null) return found;
    }
    return null;
  }
}

/// A native color picker for widget tests that records presentations and
/// picks colors as a person would.
///
/// Install it with [PrismTesting.setColorPicker].
///
/// {@category Testing}
final class PrismFakeColorPicker {
  /// Creates a fake picker; when [available] is false, color wells run their
  /// fallback instead.
  new({this.available = true});

  /// Whether the picker opens; color wells run their fallback when it does not.
  final bool available;

  late final _FakeColorPickerBridge _bridge = _FakeColorPickerBridge(this);
  final List<({Color color, String? title, bool supportsAlpha})> _presented =
      [];

  /// Every picker presented, oldest first, with the color it opened on.
  List<({Color color, String? title, bool supportsAlpha})> get presented =>
      List.unmodifiable(_presented);

  /// Whether a picker is open.
  bool get isPresented => _bridge.open != null;

  /// Reports [color] as the new selection in the open picker.
  ///
  /// Throws a [StateError] when no picker is open.
  void change(Color color) => _bridge.change(color);

  /// Closes the open picker with [color], or with its last selection.
  ///
  /// Throws a [StateError] when no picker is open.
  void dismiss([Color? color]) => _bridge.close(color);
}

final class _FakeColorPickerBridge extends ColorPickerPlatform {
  new(this._fake);

  final PrismFakeColorPicker _fake;
  final StreamController<ColorPickerEvent> _events =
      StreamController<ColorPickerEvent>.broadcast(sync: true);
  ({String id, Color color})? open;

  @override
  bool get isAvailable => _fake.available;

  @override
  Stream<ColorPickerEvent> get events => _events.stream;

  @override
  Future<bool> present(String pickerId, Map<String, Object?> request) async {
    final color = colorFromWire(request['color']);
    if (color == null) return false;
    if (open != null) close(null);
    _fake._presented.add((
      color: color,
      title: request['title'] as String?,
      supportsAlpha: request['supportsAlpha'] == true,
    ));
    open = (id: pickerId, color: color);
    return true;
  }

  @override
  Future<bool> dismiss(String pickerId) async {
    if (open?.id != pickerId) return false;
    close(null);
    return true;
  }

  void change(Color color) {
    final picker = open;
    if (picker == null) throw StateError('No color picker is open.');
    open = (id: picker.id, color: color);
    _events.add(
      ColorPickerEvent(
        kind: ColorPickerEventKind.changed,
        pickerId: picker.id,
        color: color,
      ),
    );
  }

  void close(Color? color) {
    final picker = open;
    if (picker == null) throw StateError('No color picker is open.');
    open = null;
    _events.add(
      ColorPickerEvent(
        kind: ColorPickerEventKind.dismissed,
        pickerId: picker.id,
        color: color ?? picker.color,
      ),
    );
  }
}
