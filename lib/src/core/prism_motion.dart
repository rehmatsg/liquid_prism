import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';

/// Reusable spring expressed as response duration and bounce.
///
/// {@category Motion & Haptics}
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

  /// Linearly interpolates between [a] and [b].
  static PrismSpring? lerp(PrismSpring? a, PrismSpring? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    if (a == null || b == null) return t < 0.5 ? a : b;
    final pa = a.physics;
    final pb = b.physics;
    if (pa == null && pb == null) {
      return PrismSpring(
        response: prismLerpDuration(a.response, b.response, t)!,
        bounce: prismLerpDouble(a.bounce, b.bounce, t, min: 0, max: 1 - 1e-9)!,
      );
    }
    if (pa != null && pb != null) {
      return PrismSpring.physical(
        SpringDescription(
          mass: prismLerpDouble(pa.mass, pb.mass, t, min: double.minPositive)!,
          stiffness: prismLerpDouble(
            pa.stiffness,
            pb.stiffness,
            t,
            min: double.minPositive,
          )!,
          damping: prismLerpDouble(pa.damping, pb.damping, t, min: 0)!,
        ),
      );
    }
    return t < 0.5 ? a : b;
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

/// Partial motion overrides for switches, sliders, and segmented controls.
///
/// {@category Motion & Haptics}
@immutable
class PrismControlMotion with Diagnosticable {
  /// Creates a partial control motion configuration.
  const new({
    this.travel,
    this.tracking,
    this.lift,
    this.release,
    this.flex,
    this.minimumLiftDuration,
    this.flexStrength,
    this.maxStretch,
    this.velocityDecay,
  }) : assert(
         flexStrength == null || flexStrength >= 0,
         'flexStrength must be non-negative.',
       ),
       assert(
         maxStretch == null || (maxStretch >= 0 && maxStretch < 1),
         'maxStretch must be in [0, 1).',
       );

  /// Spring driving committed value travel.
  final PrismSpring? travel;

  /// Spring driving live drag tracking.
  final PrismSpring? tracking;

  /// Spring driving lens lift on contact.
  final PrismSpring? lift;

  /// Spring driving lens settle on release.
  final PrismSpring? release;

  /// Spring filtering velocity-driven deformation.
  final PrismSpring? flex;

  /// Minimum duration a tapped control remains lifted.
  final Duration? minimumLiftDuration;

  /// Decay duration for drag velocity sampling.
  final Duration? velocityDecay;

  /// Velocity-to-stretch factor in logical pixels per second.
  final double? flexStrength;

  /// Maximum fractional axis deformation.
  final double? maxStretch;

  /// Returns a copy with specified fields replaced.
  PrismControlMotion copyWith({
    PrismSpring? travel,
    PrismSpring? tracking,
    PrismSpring? lift,
    PrismSpring? release,
    PrismSpring? flex,
    Duration? minimumLiftDuration,
    double? flexStrength,
    double? maxStretch,
    Duration? velocityDecay,
  }) => PrismControlMotion(
    travel: travel ?? this.travel,
    tracking: tracking ?? this.tracking,
    lift: lift ?? this.lift,
    release: release ?? this.release,
    flex: flex ?? this.flex,
    minimumLiftDuration: minimumLiftDuration ?? this.minimumLiftDuration,
    flexStrength: flexStrength ?? this.flexStrength,
    maxStretch: maxStretch ?? this.maxStretch,
    velocityDecay: velocityDecay ?? this.velocityDecay,
  );

  /// Merges non-null fields from [other] over this motion.
  PrismControlMotion merge(PrismControlMotion? other) => other == null
      ? this
      : copyWith(
          travel: other.travel,
          tracking: other.tracking,
          lift: other.lift,
          release: other.release,
          flex: other.flex,
          minimumLiftDuration: other.minimumLiftDuration,
          flexStrength: other.flexStrength,
          maxStretch: other.maxStretch,
          velocityDecay: other.velocityDecay,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismControlMotion? lerp(
    PrismControlMotion? a,
    PrismControlMotion? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismControlMotion(
      travel: PrismSpring.lerp(a?.travel, b?.travel, t),
      tracking: PrismSpring.lerp(a?.tracking, b?.tracking, t),
      lift: PrismSpring.lerp(a?.lift, b?.lift, t),
      release: PrismSpring.lerp(a?.release, b?.release, t),
      flex: PrismSpring.lerp(a?.flex, b?.flex, t),
      minimumLiftDuration: prismLerpDuration(
        a?.minimumLiftDuration,
        b?.minimumLiftDuration,
        t,
      ),
      flexStrength: prismLerpDouble(
        a?.flexStrength,
        b?.flexStrength,
        t,
        min: 0,
      ),
      maxStretch: prismLerpDouble(
        a?.maxStretch,
        b?.maxStretch,
        t,
        min: 0,
        max: 1 - 1e-9,
      ),
      velocityDecay: prismLerpDuration(a?.velocityDecay, b?.velocityDecay, t),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismSpring>('travel', travel, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'tracking',
          tracking,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismSpring>('lift', lift, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'release',
          release,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismSpring>('flex', flex, defaultValue: null))
      ..add(
        DiagnosticsProperty<Duration>(
          'minimumLiftDuration',
          minimumLiftDuration,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Duration>(
          'velocityDecay',
          velocityDecay,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'flexStrength',
          flexStrength,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'maxStretch',
          maxStretch,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismControlMotion &&
          other.travel == travel &&
          other.tracking == tracking &&
          other.lift == lift &&
          other.release == release &&
          other.flex == flex &&
          other.minimumLiftDuration == minimumLiftDuration &&
          other.flexStrength == flexStrength &&
          other.maxStretch == maxStretch &&
          other.velocityDecay == velocityDecay;

  @override
  int get hashCode => Object.hash(
    travel,
    tracking,
    lift,
    release,
    flex,
    minimumLiftDuration,
    flexStrength,
    maxStretch,
    velocityDecay,
  );
}

/// Spatial spring motion shared by glass buttons and navigation controls.
///
/// {@category Motion & Haptics}
@immutable
class PrismMotion with Diagnosticable {
  /// Creates a partial motion configuration; null fields use native motion.
  const new({
    this.travel,
    this.press,
    this.release,
    this.pressScale,
    this.dragProjection,
    this.stretch,
  }) : assert(
         pressScale == null || (pressScale >= 1 && pressScale <= 1.2),
         'pressScale must be between 1 and 1.2.',
       ),
       assert(
         dragProjection == null ||
             (dragProjection >= 0 && dragProjection <= 0.3),
         'dragProjection must be between 0 and 0.3.',
       );

  /// Spring driving selection travel.
  final PrismSpring? travel;

  /// Spring driving press expansion.
  final PrismSpring? press;

  /// Spring driving release settle.
  final PrismSpring? release;

  /// Scale factor applied while a control is pressed.
  final double? pressScale;

  /// Velocity projection horizon in seconds for drag release.
  final double? dragProjection;

  /// Interactive rubber-band stretch physics override.
  final PrismStretchPhysics? stretch;

  /// Returns a copy with specified fields replaced.
  PrismMotion copyWith({
    PrismSpring? travel,
    PrismSpring? press,
    PrismSpring? release,
    double? pressScale,
    double? dragProjection,
    PrismStretchPhysics? stretch,
  }) => PrismMotion(
    travel: travel ?? this.travel,
    press: press ?? this.press,
    release: release ?? this.release,
    pressScale: pressScale ?? this.pressScale,
    dragProjection: dragProjection ?? this.dragProjection,
    stretch: stretch ?? this.stretch,
  );

  /// Merges non-null fields from [other] over this motion.
  PrismMotion merge(PrismMotion? other) => other == null
      ? this
      : copyWith(
          travel: other.travel,
          press: other.press,
          release: other.release,
          pressScale: other.pressScale,
          dragProjection: other.dragProjection,
          stretch: other.stretch,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismMotion? lerp(PrismMotion? a, PrismMotion? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismMotion(
      travel: PrismSpring.lerp(a?.travel, b?.travel, t),
      press: PrismSpring.lerp(a?.press, b?.press, t),
      release: PrismSpring.lerp(a?.release, b?.release, t),
      pressScale: prismLerpDouble(
        a?.pressScale,
        b?.pressScale,
        t,
        min: 1,
        max: 1.2,
      ),
      dragProjection: prismLerpDouble(
        a?.dragProjection,
        b?.dragProjection,
        t,
        min: 0,
        max: 0.3,
      ),
      stretch: t < 0.5 ? a?.stretch : b?.stretch,
    );
  }

  /// Resolves the active [PrismStretchPhysics] for interactive glass surfaces.
  PrismStretchPhysics resolveStretch() =>
      stretch ??
      PrismStretchPhysics.native.copyWith(
        pressScale: pressScale,
        maxStretch: pressScale == 1 ? 0 : null,
        trackingSpring: press,
        releaseSpring: release,
      );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismSpring>('travel', travel, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>('press', press, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'release',
          release,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'pressScale',
          pressScale,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'dragProjection',
          dragProjection,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismStretchPhysics>(
          'stretch',
          stretch,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismMotion &&
          other.travel == travel &&
          other.press == press &&
          other.release == release &&
          other.pressScale == pressScale &&
          other.dragProjection == dragProjection &&
          other.stretch == stretch;

  @override
  int get hashCode =>
      Object.hash(travel, press, release, pressScale, dragProjection, stretch);
}

@internal
abstract final class NativeMotion {
  static const double lensInset = 8;
  static const double heldSelectedScale = 1.16;
  static const selectionTravel = PrismSpring();
  static const pressGrowth = PrismSpring(
    response: Duration(milliseconds: 290),
    bounce: .35,
  );
  static const pressSettle = PrismSpring(
    response: Duration(milliseconds: 390),
    bounce: .48,
  );
  static const double pressScale = 1.1126;
  static const double dragProjection = .12;
  static final SpringDescription liftIn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 250),
        bounce: 0,
      );
  static final SpringDescription liftOut =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 250),
        bounce: 0,
      );
  static const double barExpansion = 14.1379310344828;
  static const double pillOvershootRate = 0.22;
  static const double barPullInsideRate = 3.0e-5;
  static const double barPullOutsideRate = 1.13e-4;
  static const double railPullOutsideRate = 9.5e-5;
  static final SpringDescription barScaleIn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 320),
        bounce: 0.38,
      );
  static final SpringDescription barScaleOut =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 350),
        bounce: 0.39,
      );
  static const double glowOpacity = 0.845;
  static final SpringDescription glowIn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 150),
        bounce: 0,
      );
  static final SpringDescription glowOut =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 520),
        bounce: 0,
      );
  static const double haloDiameter = 93;
  static const double haloBlurRadius = 46.5;
  static const double haloOpacity = 0.284;
  static const double haloReleaseScale = 4;
  static const Duration haloRelease = Duration(milliseconds: 500);
  static final SpringDescription tracking =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 450),
        bounce: 0.4,
      );
  static const double stretchPerSpeed = 0.018;
  static const double stretchLimit = 24;
  static final SpringDescription stretchFilter =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 330),
        bounce: 0.72,
      );
  static const Duration lensDwell = Duration(milliseconds: 220);

  /// Pill fade as the prominent tab takes or gives up the selection.
  static const Duration prominentPill = Duration(milliseconds: 250);

  /// Easing of [prominentPill].
  static const Curve prominentPillCurve = Curves.easeInOut;

  /// Opacity of a circle tab's glyph while a finger is down on it.
  static const double pressedGlyphOpacity = 0.2;

  /// Tab bar to minimized circle morph: size, items, trailing circle, press.
  static final SpringDescription tabMorph =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 300),
        bounce: 0.2,
      );

  /// Initial progress velocity, per second, of every [tabMorph] start.
  static const double tabMorphVelocity = 7.05;

  /// Centre of the tab bar shape while it minimizes.
  static final SpringDescription tabMinimizeCentre = _responseRatio(
    0.306,
    0.845,
  );

  /// Initial progress velocity, per second, of [tabMinimizeCentre].
  static const double tabMinimizeCentreVelocity = 7.35;

  /// Blur sigma of the outgoing items at the end of a [tabMorph].
  static const double tabMorphBlur = 4;

  /// Bottom accessory side that moves first: its width while the bar
  /// minimizes, its row while the bar restores.
  static final SpringDescription tabAccessoryLead = _responseRatio(0.3, 0.72);

  /// Bottom accessory dropping into the bar row while the bar minimizes.
  static final SpringDescription tabAccessoryDrop = _responseRatio(
    0.475,
    0.745,
  );

  /// Bottom accessory widening back over the bar while the bar restores.
  static final SpringDescription tabAccessoryWiden = _responseRatio(0.36, 0.72);

  /// Wait before [tabAccessoryDrop] starts.
  static const Duration tabAccessoryDropDelay = Duration(milliseconds: 30);

  /// Wait before [tabAccessoryWiden] starts.
  static const Duration tabAccessoryWidenDelay = Duration(milliseconds: 50);

  /// Keyboard curve; drives the search field morph when no inset moves.
  static final SpringDescription keyboard = _responseRatio(0.318, 0.977);

  /// Capsule frame moving between two pages' bar items in a route flight.
  static const barItemFrame = NativeTimedSpring(.375, .78, delay: .044);

  /// Height bulge of a persisting bar capsule whose content changes.
  static const barItemBulgeHeight = NativeBulge(
    NativeTimedSpring(.362, .561, delay: .02),
    hold: .091,
    amplitude: 1.407,
  );

  /// Width bulge of a persisting bar capsule whose content changes.
  static const barItemBulgeWidth = NativeBulge(
    NativeTimedSpring(.383, .513, delay: .013),
    hold: .116,
    amplitude: 1.298,
  );

  /// Extra height and width, as a fraction of the capsule, at a full bulge.
  static const double barItemBulge = .2;

  /// Most extra width, in points, of a full bulge or materialization.
  static const double barItemBulgeMaxWidth = 16;

  /// Scale a bar glyph grows from or shrinks to when it swaps.
  static const double barGlyphSwapScale = .2;

  /// Size of a glyph growing into a bar capsule during a route flight.
  static const barGlyphInSize = NativeTimedSpring(.28, .69, delay: .034);

  /// Opacity of a glyph fading into a bar capsule during a route flight.
  static const barGlyphInOpacity = NativeTimedSpring(.34, .84, delay: .029);

  /// Size of a glyph shrinking out of a bar capsule during a route flight.
  static const barGlyphOutSize = NativeTimedSpring(.42, .74, delay: .034);

  /// Opacity of a glyph fading out of a bar capsule during a route flight.
  static const barGlyphOutOpacity = NativeTimedSpring(.375, .78, delay: .025);

  /// Scale an unchanged bottom bar glyph cross-fades through.
  static const double barSameGlyphScale = .7;

  /// Size of an unchanged bottom bar glyph shrinking out to 0.7 scale.
  static const barSameOutSize = NativeTimedSpring(.354, .798);

  /// Opacity of an unchanged bottom bar glyph fading out.
  static const barSameOutOpacity = NativeTimedSpring(.348, .811);

  /// Size of an unchanged bottom bar glyph growing in from 0.7 scale.
  static const barSameInSize = NativeTimedSpring(.348, .819);

  /// Opacity of an unchanged bottom bar glyph fading in.
  static const barSameInOpacity = NativeTimedSpring(.318, .877);

  /// Size of a bar capsule materializing in place during a route flight.
  static const barCapsuleInSize = NativeTimedSpring(.375, .78, delay: .006);

  /// Opacity of a bar capsule materializing in place during a route flight.
  static const barCapsuleInOpacity = NativeTimedSpring(.34, .84, delay: .011);

  /// Size and opacity of a bar capsule dematerializing during a route flight.
  static const barCapsuleOut = NativeTimedSpring(.375, .78);

  /// Share of a back swipe's progress a persisting bar capsule follows.
  static const double barSwipeTracking = .48;

  /// Seconds from a back swipe's release that the bar item morph is delayed.
  static const double barSwipeRelease = .07;

  /// Capsule frame moving between two pages' bar items under Reduce Motion.
  static const barReducedFrame = NativeTimedSpring(.375, .78, delay: .025);

  /// Opacity of bar items fading in at fixed size under Reduce Motion.
  static const barReducedIn = NativeTimedSpring(.34, .84, delay: .023);

  /// Opacity of bar items fading out at fixed size under Reduce Motion.
  static const barReducedOut = NativeTimedSpring(.375, .78, delay: .012);

  static SpringDescription _responseRatio(double response, double ratio) =>
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: math.pow(2 * math.pi / response, 2).toDouble(),
        ratio: ratio,
      );
  static const double buttonGlowOpacity = 0.945;
  static final SpringDescription buttonGlowIn =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 120),
        bounce: 0,
      );
  static final SpringDescription buttonGlowOut =
      SpringDescription.withDurationAndBounce(
        duration: const Duration(milliseconds: 320),
        bounce: 0,
      );
}

@internal
final class NativeTimedSpring {
  const new(this.response, this.damping, {this.delay = 0});

  final double response;
  final double damping;
  final double delay;

  SpringDescription get description => SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: math.pow(2 * math.pi / response, 2).toDouble(),
    ratio: damping,
  );

  double progress(double seconds) => seconds <= delay
      ? 0
      : SpringSimulation(description, 0, 1, 0).x(seconds - delay);
}

@internal
final class NativeBulge {
  const new(this.spring, {required this.hold, required this.amplitude});

  final NativeTimedSpring spring;
  final double hold;
  final double amplitude;

  double at(double seconds) =>
      amplitude * (spring.progress(seconds) - spring.progress(seconds - hold));
}

@internal
abstract final class PrismSettle {
  static const double pixel = 0.25;
  static const double channel = 0.5 / 255;

  static double? precision({
    double pixelsPerUnit = 0,
    double alphaPerUnit = 0,
  }) {
    double? result;
    if (pixelsPerUnit > 0 && pixelsPerUnit.isFinite) {
      result = pixel / pixelsPerUnit;
    }
    if (alphaPerUnit > 0 && alphaPerUnit.isFinite) {
      final alpha = channel / alphaPerUnit;
      result = result == null ? alpha : math.min(result, alpha);
    }
    return result;
  }

  static Tolerance tolerance(SpringDescription spring, double precision) {
    final omega = math.sqrt(spring.stiffness / spring.mass);
    final distance = precision / math.sqrt2;
    return Tolerance(distance: distance, velocity: distance * omega);
  }
}

SpringSimulation _prismSimulation(
  SpringDescription spring,
  double start,
  double end,
  double velocity,
  double? precision,
) => SpringSimulation(
  spring,
  start,
  end,
  velocity,
  snapToEnd: true,
  tolerance: precision == null
      ? Tolerance.defaultTolerance
      : PrismSettle.tolerance(spring, precision),
);

@internal
bool prismReducedMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

@internal
void springPrism(
  AnimationController controller,
  double target,
  SpringDescription spring, {
  double? velocity,
  bool immediate = false,
  double? precision,
  Duration delay = Duration.zero,
}) {
  if (immediate) {
    controller.value = target;
  } else if (controller is RetargetablePrismSpring) {
    controller.retarget(
      target,
      spring,
      velocity: velocity,
      precision: precision,
      delay: delay,
    );
  } else {
    controller.animateWith(
      _delaySpring(
        _prismSimulation(
          spring,
          controller.value,
          target,
          velocity ?? controller.velocity,
          precision,
        ),
        controller.isAnimating ? Duration.zero : delay,
      ),
    );
  }
}

Simulation _delaySpring(SpringSimulation spring, Duration delay) =>
    delay == Duration.zero ? spring : _DelayedSpring(spring, delay);

class _DelayedSpring extends Simulation {
  new(this.spring, Duration delay)
    : delay = delay.inMicroseconds / 1e6,
      assert(!delay.isNegative, 'delay must be non-negative.');

  final SpringSimulation spring;
  final double delay;

  @override
  double x(double time) => spring.x(math.max(0, time - delay));

  @override
  double dx(double time) => time < delay ? 0 : spring.dx(time - delay);

  @override
  bool isDone(double time) => time >= delay && spring.isDone(time - delay);
}

@internal
class RetargetablePrismSpring extends AnimationController {
  new({required super.vsync}) : super.unbounded();

  _RetargetedSpring? _running;

  void retarget(
    double target,
    SpringDescription spring, {
    double? velocity,
    double? precision,
    Duration delay = Duration.zero,
  }) {
    final next = _delaySpring(
      _prismSimulation(
        spring,
        value,
        target,
        velocity ?? this.velocity,
        precision,
      ),
      isAnimating ? Duration.zero : delay,
    );
    if (isAnimating && _running != null) {
      _running!.retarget(next);
    } else {
      _running = _RetargetedSpring(next);
      super.animateWith(_running!);
    }
  }

  @override
  TickerFuture animateWith(Simulation simulation) {
    _running = null;
    return super.animateWith(simulation);
  }
}

class _RetargetedSpring extends Simulation {
  new(this._spring);

  Simulation _spring;
  double _origin = 0;
  double _time = 0;

  void retarget(Simulation spring) {
    _spring = spring;
    _origin = _time;
  }

  @override
  double x(double time) {
    _time = time;
    return _spring.x(time - _origin);
  }

  @override
  double dx(double time) => _spring.dx(time - _origin);

  @override
  bool isDone(double time) => _spring.isDone(time - _origin);
}

@internal
class NativeLensDeformation extends Simulation {
  new({
    required this.vertical,
    required this.travel,
    required this.timeScale,
    required double value,
    required double velocity,
  }) : _interruption = SpringSimulation(
         SpringDescription.withDurationAndBounce(
           duration: const Duration(milliseconds: 120),
         ),
         value,
         0,
         velocity,
         snapToEnd: true,
       );

  final bool vertical;
  final double travel;
  final double timeScale;
  final SpringSimulation _interruption;

  static const List<(double, double, double)> _samples = [
    (0, 0, 0),
    (.025, 0, 0),
    (.05, -.01049, .00775),
    (.075, -.04336, .03205),
    (.10, -.08700, .06432),
    (.125, -.13176, .09866),
    (.15, -.15794, .11942),
    (.175, -.15036, .10497),
    (.20, -.11967, .06429),
    (.225, -.07719, .01065),
    (.25, -.03424, -.04223),
    (.275, .00120, -.08324),
    (.30, .02489, -.10634),
    (.325, .03530, -.10960),
    (.35, .03553, -.09813),
    (.40, .01722, -.05032),
    (.45, -.00588, -.00129),
    (.50, -.02135, .03043),
    (.55, -.02734, .04351),
    (.60, -.02674, .04397),
    (.70, -.01736, .02915),
    (.80, -.00833, .01406),
    (.90, -.00316, .00535),
    (1.05, 0, 0),
  ];

  double _valueAt(int i) => vertical ? _samples[i].$3 : _samples[i].$2;

  double _tangent(int i) => i == 0 || i == _samples.length - 1
      ? 0
      : (_valueAt(i + 1) - _valueAt(i - 1)) /
            (_samples[i + 1].$1 - _samples[i - 1].$1);

  double _profile(double time) {
    final t = time / timeScale;
    if (t <= 0 || t >= _samples.last.$1) return 0;
    var i = 0;
    while (_samples[i + 1].$1 < t) {
      i++;
    }
    final span = _samples[i + 1].$1 - _samples[i].$1;
    final u = (t - _samples[i].$1) / span;
    final u2 = u * u;
    final u3 = u2 * u;
    return travel *
        ((2 * u3 - 3 * u2 + 1) * _valueAt(i) +
            (u3 - 2 * u2 + u) * span * _tangent(i) +
            (-2 * u3 + 3 * u2) * _valueAt(i + 1) +
            (u3 - u2) * span * _tangent(i + 1));
  }

  @override
  double x(double time) => _profile(time) + _interruption.x(time);

  @override
  double dx(double time) {
    const h = .0001;
    return (_profile(time + h) - _profile(math.max(0, time - h))) /
            (time < h ? h : 2 * h) +
        _interruption.dx(time);
  }

  @override
  bool isDone(double time) =>
      time >= _samples.last.$1 * timeScale && _interruption.isDone(time);
}
