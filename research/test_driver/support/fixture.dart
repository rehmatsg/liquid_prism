import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Turns a host script's `pointer` requests into events of one finger.
class DriverPointer {
  final _clock = Stopwatch()..start();
  var _last = Offset.zero;

  void handle(Map<String, dynamic> request) {
    final position = Offset(
      (request['x'] as num).toDouble(),
      (request['y'] as num).toDouble(),
    );
    GestureBinding.instance.handlePointerEvent(switch (request['type']) {
      'down' => PointerDownEvent(
        position: position,
        pointer: 7,
        buttons: kPrimaryButton,
        timeStamp: _clock.elapsed,
      ),
      'move' => PointerMoveEvent(
        position: position,
        delta: position - _last,
        pointer: 7,
        buttons: kPrimaryButton,
        timeStamp: _clock.elapsed,
      ),
      _ => PointerUpEvent(
        position: position,
        pointer: 7,
        timeStamp: _clock.elapsed,
      ),
    });
    _last = position;
  }
}

/// The left, top, width and height of [box] on screen.
List<double> screenFrame(RenderBox box) {
  final rect = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  return [rect.left, rect.top, rect.width, rect.height];
}

/// Collects every Flutter error reported from now on.
List<String> recordFlutterErrors() {
  final errors = <String>[];
  final report = FlutterError.onError;
  FlutterError.onError = (details) {
    errors.add(details.exceptionAsString());
    report?.call(details);
  };
  return errors;
}
