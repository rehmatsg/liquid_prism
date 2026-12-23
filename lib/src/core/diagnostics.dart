import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show FocusNode, MouseCursor;

/// The property shapes Prism's widgets and styles describe themselves with.
@internal
extension PrismDiagnostics on DiagnosticPropertiesBuilder {
  /// Adds [value], left out of dumps while it is null.
  void addOptional<T>(String name, T? value) =>
      add(DiagnosticsProperty<T>(name, value, defaultValue: null));

  /// Adds whether [callback] is set.
  void addCallback<T>(String name, T? callback) =>
      add(ObjectFlagProperty<T>.has(name, callback));

  /// Adds what a control with one focus stop takes from its caller.
  void addFocusProperties({
    required FocusNode? focusNode,
    required bool autofocus,
    required ValueChanged<bool>? onFocusChange,
    required MouseCursor? mouseCursor,
  }) {
    addOptional('focusNode', focusNode);
    add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'));
    addCallback('onFocusChange', onFocusChange);
    addOptional('mouseCursor', mouseCursor);
  }
}
