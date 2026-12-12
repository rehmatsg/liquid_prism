import 'dart:async';
import 'dart:ui' show Brightness, Color, ColorSpace;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show BuildContext, ValueChanged;
import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/menu/ids.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_wire.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// Encodes [color] as extended sRGB `[red, green, blue, alpha]`.
@internal
List<double> colorToWire(Color color) {
  final srgb = color.withValues(colorSpace: ColorSpace.extendedSRGB);
  return [srgb.r, srgb.g, srgb.b, srgb.a];
}

/// Decodes extended sRGB components, keeping sRGB when they fit its gamut.
@internal
Color? colorFromWire(Object? value) {
  if (value is! List<Object?> || value.length != 4) return null;
  final components = [
    for (final component in value)
      if (component is num) component.toDouble(),
  ];
  if (components.length != 4) return null;
  final [red, green, blue, alpha] = components;
  final inGamut = [red, green, blue].every((c) => c >= 0 && c <= 1);
  return Color.from(
    alpha: alpha.clamp(0, 1),
    red: red,
    green: green,
    blue: blue,
    colorSpace: inGamut ? ColorSpace.sRGB : ColorSpace.extendedSRGB,
  );
}

/// What a native colour picker reported.
@internal
enum ColorPickerEventKind {
  /// The selection changed while the picker is up.
  changed,

  /// The picker closed with its final selection.
  dismissed,
}

/// A native colour picker event.
@internal
@immutable
final class ColorPickerEvent {
  const new({required this.kind, required this.pickerId, required this.color});

  /// Decodes a native event, ignoring unknown or malformed ones.
  static ColorPickerEvent? fromMap(Map<Object?, Object?> map) {
    final pickerId = map['pickerId'];
    final color = colorFromWire(map['color']);
    final kind = switch (map['event']) {
      'changed' => ColorPickerEventKind.changed,
      'dismissed' => ColorPickerEventKind.dismissed,
      _ => null,
    };
    if (pickerId is! String || color == null || kind == null) return null;
    return ColorPickerEvent(kind: kind, pickerId: pickerId, color: color);
  }

  final ColorPickerEventKind kind;
  final String pickerId;
  final Color color;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorPickerEvent &&
          other.kind == kind &&
          other.pickerId == pickerId &&
          other.color == color;

  @override
  int get hashCode => Object.hash(kind, pickerId, color);
}

/// The native colour picker bridge.
@internal
abstract class ColorPickerPlatform extends PlatformInterface {
  new() : super(token: _token);

  static final Object _token = Object();

  static ColorPickerPlatform _instance = MethodChannelColorPicker();

  static ColorPickerPlatform get instance => _instance;

  static set instance(ColorPickerPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Whether a native picker exists on this platform.
  bool get isAvailable;

  /// Presents a picker for [request]; reports whether it was accepted.
  Future<bool> present(String pickerId, Map<String, Object?> request);

  /// Dismisses the picker [pickerId] if it is still up.
  Future<bool> dismiss(String pickerId);

  /// Changes and dismissals of presented pickers.
  Stream<ColorPickerEvent> get events;
}

/// The colour picker bridge over the plugin's method and event channels.
@internal
class MethodChannelColorPicker extends ColorPickerPlatform {
  static const int protocolVersion = 1;

  final MethodChannel _methods = const MethodChannel(
    'liquid_prism/color_picker',
  );
  final EventChannel _eventChannel = const EventChannel(
    'liquid_prism/color_picker/events',
  );
  Stream<ColorPickerEvent>? _events;

  @override
  bool get isAvailable => PrismPlatform.isIOS;

  @override
  Future<bool> present(String pickerId, Map<String, Object?> request) async {
    final reply = await _methods.invokeMapMethod<String, Object?>('present', {
      'protocolVersion': protocolVersion,
      'pickerId': pickerId,
      ...request,
    });
    return reply?['accepted'] == true;
  }

  @override
  Future<bool> dismiss(String pickerId) async {
    final reply = await _methods.invokeMapMethod<String, Object?>('dismiss', {
      'protocolVersion': protocolVersion,
      'pickerId': pickerId,
    });
    return reply?['dismissed'] == true;
  }

  @override
  Stream<ColorPickerEvent> get events => _events ??= _eventChannel
      .receiveBroadcastStream()
      .map(
        (event) => event is Map<Object?, Object?>
            ? ColorPickerEvent.fromMap(event)
            : null,
      )
      .where((event) => event != null)
      .cast<ColorPickerEvent>();
}

/// Owns the one native colour picker session and routes its events.
@internal
final class ColorPickerEngine {
  new _();

  static final ColorPickerEngine instance = ColorPickerEngine._();

  _PickerSession? _current;
  StreamSubscription<ColorPickerEvent>? _events;

  /// Whether a picker session is active.
  bool get isPresented => _current != null;

  /// Presents the native picker for [owner]; false when it is unavailable.
  Future<bool> present({
    required BuildContext owner,
    required Color color,
    required bool supportsAlpha,
    required String? title,
    required PrismMenuAnchor anchor,
    required Brightness appearance,
    required ValueChanged<Color> onChanged,
    required ValueChanged<Color> onDismissed,
  }) async {
    final platform = ColorPickerPlatform.instance;
    if (!platform.isAvailable) return false;
    _end();
    _events ??= platform.events.listen(_route, onError: (Object _) {});
    final session = _PickerSession(
      id: MenuIds.mint(),
      owner: owner,
      color: color,
      onChanged: onChanged,
      onDismissed: onDismissed,
    );
    _current = session;
    var accepted = false;
    try {
      accepted = await platform.present(session.id, {
        'color': colorToWire(color),
        'supportsAlpha': supportsAlpha,
        'title': title,
        'anchor': menuAnchorToWire(anchor),
        'appearance': appearance.name,
      });
    } on PlatformException {
      accepted = false;
    } on MissingPluginException {
      accepted = false;
    }
    if (!accepted && identical(_current, session)) _current = null;
    return accepted;
  }

  /// Closes the picker [owner] opened without reporting to it again.
  void dismissFor(BuildContext owner) {
    final session = _current;
    if (session == null || session.owner != owner) return;
    _current = null;
    unawaited(
      ColorPickerPlatform.instance
          .dismiss(session.id)
          .then<void>(
            (_) {},
            onError: (Object error, StackTrace stack) {
              if (error is! PlatformException &&
                  error is! MissingPluginException) {
                FlutterError.reportError(
                  FlutterErrorDetails(
                    exception: error,
                    stack: stack,
                    library: 'liquid_prism',
                    context: ErrorDescription('while dismissing color picker'),
                  ),
                );
              }
            },
          ),
    );
  }

  /// Clears sessions and subscriptions for the next test.
  void reset() {
    _current = null;
    unawaited(_events?.cancel());
    _events = null;
  }

  void _end() {
    final session = _current;
    if (session == null) return;
    _current = null;
    session.onDismissed(session.color);
  }

  void _route(ColorPickerEvent event) {
    final session = _current;
    if (session == null || event.pickerId != session.id) return;
    session.color = event.color;
    switch (event.kind) {
      case ColorPickerEventKind.changed:
        session.onChanged(event.color);
      case ColorPickerEventKind.dismissed:
        _current = null;
        session.onDismissed(event.color);
    }
  }
}

final class _PickerSession {
  new({
    required this.id,
    required this.owner,
    required this.color,
    required this.onChanged,
    required this.onDismissed,
  });

  final String id;
  final BuildContext owner;
  final ValueChanged<Color> onChanged;
  final ValueChanged<Color> onDismissed;
  Color color;
}
