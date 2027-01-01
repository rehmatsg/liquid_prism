import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Shows several tips one at a time, in order.
///
/// Give every step's anchor the same sequence and its own step. A step that is
/// dismissed closes before the next one opens. A step whose control is not on
/// screen waits for it; call [next] to skip it.
///
/// ```dart
/// final tour = PrismTipSequence(['filter', 'compose']);
///
/// PrismTipAnchor.sequence(
///   sequence: tour,
///   step: 'filter',
///   tip: const PrismTip(title: 'Filter your chats'),
///   child: filterButton,
/// )
///
/// tour.start();
/// ```
///
/// {@category Controls}
class PrismTipSequence<T extends Object> extends ChangeNotifier {
  /// Creates a sequence of [steps], which have to be different.
  new(List<T> steps, {this.onEnd})
    : assert(
        steps.toSet().length == steps.length,
        'The steps of a sequence have to be different.',
      ),
      steps = List.unmodifiable(steps);

  /// The steps in order.
  final List<T> steps;

  /// Called when the last step is dismissed or [end] is called.
  final VoidCallback? onEnd;

  int? _index;
  int? _leaving;
  bool _disposed = false;

  /// Bubbles of this sequence on screen, opening or closing.
  int _open = 0;

  /// The step on screen, or null before, between and after steps.
  T? get current => _index == null ? null : steps[_index!];

  /// Whether the sequence has started and not ended.
  bool get isRunning => _index != null || _leaving != null;

  /// Shows the first step.
  void start() {
    if (steps.isEmpty) return;
    _leaving = null;
    _index = 0;
    notifyListeners();
  }

  /// Leaves the current step for the next one, or ends after the last.
  void next() {
    final index = _index;
    if (index == null) return;
    _leaving = index;
    _index = null;
    notifyListeners();
    if (_open == 0) _arrive(index);
  }

  /// Ends the sequence at once.
  void end() {
    if (!isRunning) return;
    _index = _leaving = null;
    notifyListeners();
    onEnd?.call();
  }

  void _arrive(int from) {
    if (_disposed || _leaving != from) return;
    _leaving = null;
    if (from + 1 < steps.length) {
      _index = from + 1;
      notifyListeners();
    } else {
      notifyListeners();
      onEnd?.call();
    }
  }

  /// Reports that a step's bubble is on screen.
  @internal
  void opened() => _open++;

  /// Reports that a step's bubble has left the screen.
  @internal
  void closed() {
    if (_open > 0) _open--;
    final from = _leaving;
    if (from == null || _open > 0) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _arrive(from));
    } else {
      _arrive(from);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
