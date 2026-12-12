import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';

/// Reusable spring expressed as response duration and bounce.
@immutable
class PrismSpring with Diagnosticable {
  /// Creates a spring with [response] duration and [bounce] factor.
  const new({
    this.response = const Duration(milliseconds: 400),
    this.bounce = .15,
  }) : physics = null,
       assert(bounce >= 0 && bounce < 1, 'bounce must be in [0, 1).');

  /// Creates a spring from explicit physical [physics] parameters.
  const new physical(SpringDescription this.physics)
    : response = const Duration(milliseconds: 400),
      bounce = .15;

  /// Physical spring parameters supplied through [PrismSpring.physical].
  final SpringDescription? physics;

  /// Nominal response duration.
  final Duration response;

  /// Bounce factor in `[0, 1)`.
  final double bounce;

  /// Resolved Flutter [SpringDescription].
  SpringDescription get description =>
      physics ??
      SpringDescription.withDurationAndBounce(
        duration: response,
        bounce: bounce,
      );

  /// Returns a copy: physical with [physics], else from [response], [bounce].
  PrismSpring copyWith({
    Duration? response,
    double? bounce,
    SpringDescription? physics,
  }) {
    assert(
      physics == null || (response == null && bounce == null),
      'Pass physics or response and bounce, not both.',
    );
    if (physics != null) return PrismSpring.physical(physics);
    return response == null && bounce == null
        ? this
        : PrismSpring(
            response: response ?? this.response,
            bounce: bounce ?? this.bounce,
          );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<SpringDescription>(
          'physics',
          physics,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<Duration>('response', response))
      ..add(DiagnosticsProperty<double>('bounce', bounce));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSpring &&
          other.response == response &&
          other.bounce == bounce &&
          other.physics?.mass == physics?.mass &&
          other.physics?.stiffness == physics?.stiffness &&
          other.physics?.damping == physics?.damping;

  @override
  int get hashCode => Object.hash(
    response,
    bounce,
    physics?.mass,
    physics?.stiffness,
    physics?.damping,
  );
}
