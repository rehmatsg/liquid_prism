import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/material_theme.dart';

/// Component that emitted a haptic event.
///
/// {@category Motion & Haptics}
enum PrismHapticComponent {
  /// A tab bar selection control.
  tabBar,

  /// A toggle switch.
  switchControl,

  /// A continuous slider control.
  slider,

  /// A pull-to-refresh control.
  refresh,

  /// An action button.
  button,
}

/// Semantic kind of haptic feedback event.
///
/// {@category Motion & Haptics}
enum PrismHapticKind {
  /// A selection changed.
  selectionChange,

  /// A switch toggled.
  toggle,

  /// A control reached its limit.
  limitReached,

  /// A long press was recognized.
  longPress,

  /// A refresh pull began.
  refreshPulled,

  /// A refresh pull crossed the activation threshold.
  refreshArmed,

  /// A refresh completed successfully.
  refreshSucceeded,

  /// A refresh failed.
  refreshFailed,

  /// A refresh pull was released.
  refreshReleased,
}

/// Payload delivered to [PrismHaptics] callbacks.
///
/// {@category Motion & Haptics}
@immutable
final class PrismHapticEvent with Diagnosticable {
  /// Creates a haptic event for [component] and [kind].
  const new(this.component, this.kind);

  /// Originating component.
  final PrismHapticComponent component;

  /// Interaction boundary kind.
  final PrismHapticKind kind;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<PrismHapticComponent>('component', component))
      ..add(EnumProperty<PrismHapticKind>('kind', kind));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismHapticEvent &&
          other.component == component &&
          other.kind == kind;

  @override
  int get hashCode => Object.hash(component, kind);
}

/// Custom app-level haptic feedback policy.
///
/// {@category Motion & Haptics}
@immutable
final class PrismHaptics with Diagnosticable {
  /// Creates a haptic feedback handler.
  const new(this.onFeedback);

  /// Callback invoked when a component crosses a haptic boundary.
  final void Function(BuildContext context, PrismHapticEvent event) onFeedback;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      ObjectFlagProperty<
        void Function(BuildContext context, PrismHapticEvent event)
      >.has('onFeedback', onFeedback),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismHaptics && other.onFeedback == onFeedback;

  @override
  int get hashCode => onFeedback.hashCode;
}

/// Haptics a Material theme extension gives Prism beneath its scopes.
@internal
abstract interface class PrismHapticsSource {
  /// The haptics hook, or null for the platform defaults.
  PrismHaptics? get haptics;
}

@internal
class PrismHapticsScope extends InheritedTheme {
  const new({super.key, required this.haptics, required super.child});

  final PrismHaptics? haptics;

  static PrismHaptics? of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismHapticsScope>()
          ?.haptics ??
      prismMaterialThemeOf(context)?.extensions.values
          .whereType<PrismHapticsSource>()
          .firstOrNull
          ?.haptics;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      PrismHapticsScope(haptics: haptics, child: child);

  @override
  bool updateShouldNotify(PrismHapticsScope oldWidget) =>
      haptics != oldWidget.haptics;
}

@internal
void dispatchPrismHaptic(BuildContext context, PrismHapticEvent event) {
  final hook = PrismHapticsScope.of(context);
  if (hook != null) {
    hook.onFeedback(context, event);
    return;
  }
  switch (event.kind) {
    case PrismHapticKind.selectionChange:
      unawaited(HapticFeedback.selectionClick());
    case PrismHapticKind.refreshArmed:
      unawaited(HapticFeedback.mediumImpact());
    case PrismHapticKind.refreshSucceeded:
      unawaited(HapticFeedback.successNotification());
    case PrismHapticKind.refreshFailed:
      break;
    case PrismHapticKind.toggle ||
        PrismHapticKind.limitReached ||
        PrismHapticKind.longPress ||
        PrismHapticKind.refreshPulled ||
        PrismHapticKind.refreshReleased:
      unawaited(HapticFeedback.lightImpact());
  }
}
