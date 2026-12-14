import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// On-screen keyboard height and whether the keyboard has stopped moving.
///
/// Read it from `PrismPlatform.keyboard` or `PrismSystemChrome.keyboard`.
///
/// {@category Navigation & Chrome}
@immutable
class PrismKeyboardInset with Diagnosticable {
  /// Creates a keyboard report of [height] logical pixels.
  const new({this.height = 0, this.settled = true});

  /// How long the keyboard height must stay unchanged to count as [settled].
  ///
  /// iOS reports the height on every frame of the keyboard animation, so a
  /// pause this long marks the end of a move.
  static const settleDelay = Duration(milliseconds: 90);

  /// Keyboard height in logical pixels, 0 while the keyboard is hidden.
  ///
  /// Read from the window, so it is the real height even below a
  /// `PrismScaffold` that folds the keyboard into its body's padding and
  /// zeroes `MediaQuery.viewInsets`.
  final double height;

  /// Whether [height] has stayed unchanged for [settleDelay].
  ///
  /// False from the first frame of a keyboard move until it ends. The signal
  /// is time-based, so a person who pauses an interactive keyboard dismissal
  /// for longer than [settleDelay] reports it settled mid-drag.
  final bool settled;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('height', height, defaultValue: 0))
      ..add(FlagProperty('settled', value: settled, ifFalse: 'moving'));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismKeyboardInset &&
          other.height == height &&
          other.settled == settled;

  @override
  int get hashCode => Object.hash(height, settled);
}

@internal
final class KeyboardInsetListener
    with WidgetsBindingObserver
    implements ValueListenable<PrismKeyboardInset> {
  new _();

  static final KeyboardInsetListener instance = KeyboardInsetListener._();

  final List<VoidCallback> _listeners = [];
  PrismKeyboardInset? _observed;
  Timer? _settle;

  @override
  PrismKeyboardInset get value =>
      _observed ?? PrismKeyboardInset(height: _measure());

  @override
  void addListener(VoidCallback listener) {
    if (_listeners.isEmpty) {
      _observed = PrismKeyboardInset(height: _measure());
      WidgetsBinding.instance.addObserver(this);
    }
    _listeners.add(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    if (!_listeners.remove(listener) || _listeners.isNotEmpty) return;
    WidgetsBinding.instance.removeObserver(this);
    _settle?.cancel();
    _settle = null;
    _observed = null;
  }

  @override
  void didChangeMetrics() {
    final height = _measure();
    if (height == _observed?.height) return;
    _settle?.cancel();
    _settle = Timer(PrismKeyboardInset.settleDelay, () {
      _settle = null;
      _publish(PrismKeyboardInset(height: height));
    });
    _publish(PrismKeyboardInset(height: height, settled: false));
  }

  void _publish(PrismKeyboardInset value) {
    _observed = value;
    for (final listener in List.of(_listeners)) {
      if (!_listeners.contains(listener)) continue;
      try {
        listener();
      } on Object catch (exception, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: exception,
            stack: stack,
            library: 'liquid_prism',
            context: ErrorDescription('while notifying keyboard listeners'),
          ),
        );
      }
    }
  }

  static double _measure() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = dispatcher.implicitView ?? dispatcher.views.firstOrNull;
    if (view == null) return 0;
    return view.viewInsets.bottom / view.devicePixelRatio;
  }
}
