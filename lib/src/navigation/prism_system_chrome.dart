import 'dart:async';
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_platform.dart';
import 'package:liquid_prism/src/navigation/prism_keyboard_inset.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

/// App preference for whether iOS may place bars in a vertical rail.
///
/// {@category Primitives}
enum PrismVerticalBarBehavior {
  /// Allows automatic vertical bar placement.
  automatic,

  /// Keeps bars horizontal.
  disabled,
}

/// UIKit horizontal or vertical size class.
///
/// {@category Navigation & Chrome}
enum PrismSizeClass {
  /// Uses a compact layout size class.
  compact,

  /// Uses a regular layout size class.
  regular,
}

/// How far a foldable device is open, as reported by its hinge.
///
/// {@category Navigation & Chrome}
enum PrismFoldPosture {
  /// Folded shut; the app is on the cover display.
  closed,

  /// Between closed and flat.
  partiallyOpen,

  /// Open as far as the device allows.
  fullyOpen,
}

/// Region of the Flutter view reserved by system UI in logical coordinates.
///
/// {@category Navigation & Chrome}
@immutable
class PrismReservedRegion with Diagnosticable {
  /// Creates a reserved region with [frame], [margins], and [active] state.
  const new({
    required this.frame,
    this.margins = EdgeInsets.zero,
    this.active = true,
  });

  /// Outer frame including clearance [margins].
  final Rect frame;

  /// Clearance margins surrounding the system UI element.
  final EdgeInsets margins;

  /// Whether this region is currently active.
  final bool active;

  /// Inner area directly occupied by system UI without [margins].
  Rect get reserved => margins.deflateRect(frame);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Rect>('frame', frame))
      ..add(
        DiagnosticsProperty<EdgeInsets>(
          'margins',
          margins,
          defaultValue: EdgeInsets.zero,
        ),
      )
      ..add(DiagnosticsProperty<bool>('active', active, defaultValue: true));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismReservedRegion &&
          other.frame == frame &&
          other.margins == margins &&
          other.active == active;

  @override
  int get hashCode => Object.hash(frame, margins, active);
}

/// Snapshot of system bar placement, size classes, and reserved regions.
///
/// {@category Navigation & Chrome}
@immutable
class PrismSystemChromeData with Diagnosticable {
  /// Creates a system chrome snapshot.
  const new({
    this.verticalBarEdge,
    this.verticalBarBehavior = PrismVerticalBarBehavior.automatic,
    this.horizontalSizeClass,
    this.verticalSizeClass,
    this.occlusions = const [],
    this.divisions = const [],
    this.hasHinge = false,
    this.posture,
    this.layoutMargins = _unreportedMargins,
  });

  static const _unreportedMargins = EdgeInsetsDirectional.symmetric(
    horizontal: 16,
  );

  /// Physical edge preferred for a vertical bar, or null for horizontal bars.
  final AxisDirection? verticalBarEdge;

  /// Active vertical bar opt-out policy.
  final PrismVerticalBarBehavior verticalBarBehavior;

  /// Current horizontal size class.
  final PrismSizeClass? horizontalSizeClass;

  /// Current vertical size class.
  final PrismSizeClass? verticalSizeClass;

  /// Whether bars currently sit in a vertical rail.
  bool get hasVerticalBar =>
      verticalBarEdge != null &&
      verticalBarBehavior != PrismVerticalBarBehavior.disabled;

  /// Regions occluded by system UI such as the status bar or camera.
  final List<PrismReservedRegion> occlusions;

  /// Regions dividing the display such as an active fold.
  final List<PrismReservedRegion> divisions;

  /// Whether the device reports a hinge.
  final bool hasHinge;

  /// Hinge posture, or null when unknown or without a hinge.
  final PrismFoldPosture? posture;

  /// Window's minimum leading and trailing layout margins; 16 when unreported.
  final EdgeInsetsDirectional layoutMargins;

  /// Active [divisions] represented as Flutter [DisplayFeature] entries.
  List<DisplayFeature> get displayFeatures => [
    for (final division in divisions)
      if (division.active)
        DisplayFeature(
          bounds: division.frame,
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
  ];

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<AxisDirection>(
          'verticalBarEdge',
          verticalBarEdge,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismVerticalBarBehavior>(
          'verticalBarBehavior',
          verticalBarBehavior,
          defaultValue: PrismVerticalBarBehavior.automatic,
        ),
      )
      ..add(
        EnumProperty<PrismSizeClass>(
          'horizontalSizeClass',
          horizontalSizeClass,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismSizeClass>(
          'verticalSizeClass',
          verticalSizeClass,
          defaultValue: null,
        ),
      )
      ..add(IterableProperty<PrismReservedRegion>('occlusions', occlusions))
      ..add(IterableProperty<PrismReservedRegion>('divisions', divisions))
      ..add(FlagProperty('hasHinge', value: hasHinge, ifTrue: 'hasHinge'))
      ..add(
        EnumProperty<PrismFoldPosture>('posture', posture, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<EdgeInsetsDirectional>(
          'layoutMargins',
          layoutMargins,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSystemChromeData &&
          other.verticalBarEdge == verticalBarEdge &&
          other.verticalBarBehavior == verticalBarBehavior &&
          other.horizontalSizeClass == horizontalSizeClass &&
          other.verticalSizeClass == verticalSizeClass &&
          listEquals(other.occlusions, occlusions) &&
          listEquals(other.divisions, divisions) &&
          other.hasHinge == hasHinge &&
          other.posture == posture &&
          other.layoutMargins == layoutMargins;

  @override
  int get hashCode => Object.hash(
    verticalBarEdge,
    verticalBarBehavior,
    horizontalSizeClass,
    verticalSizeClass,
    Object.hashAll(occlusions),
    Object.hashAll(divisions),
    hasHinge,
    posture,
    layoutMargins,
  );
}

/// Whether [a] and [b] are one fold, reported by two sources.
@internal
bool prismSameFold(Rect a, Rect b) =>
    (a.left - b.left).abs() < 0.5 &&
    (a.top - b.top).abs() < 0.5 &&
    (a.right - b.right).abs() < 0.5 &&
    (a.bottom - b.bottom).abs() < 0.5;

/// Decodes a system chrome event, or returns null when unsupported.
@internal
PrismSystemChromeData? systemChromeFromWire(Map<Object?, Object?> map) {
  if (map['supported'] != true) return null;
  double at(List<Object?> values, int index) =>
      index < values.length ? (values[index]! as num).toDouble() : 0;
  PrismReservedRegion region(List<Object?> values) => PrismReservedRegion(
    frame: Rect.fromLTWH(
      at(values, 0),
      at(values, 1),
      at(values, 2),
      at(values, 3),
    ),
    margins: EdgeInsets.fromLTRB(
      at(values, 4),
      at(values, 5),
      at(values, 6),
      at(values, 7),
    ),
    active: values.length < 9 || at(values, 8) != 0,
  );
  List<PrismReservedRegion> regions(Object? value) => [
    for (final values
        in (value as List<Object?>? ?? const <Object?>[]).cast<List<Object?>>())
      region(values),
  ];
  PrismSizeClass? sizeClass(Object? value) => switch (value) {
    'compact' => PrismSizeClass.compact,
    'regular' => PrismSizeClass.regular,
    _ => null,
  };
  return PrismSystemChromeData(
    verticalBarEdge: switch (map['verticalBarEdge']) {
      'left' => AxisDirection.left,
      'right' => AxisDirection.right,
      _ => null,
    },
    verticalBarBehavior: map['verticalBarBehavior'] == 'disabled'
        ? PrismVerticalBarBehavior.disabled
        : PrismVerticalBarBehavior.automatic,
    horizontalSizeClass: sizeClass(map['horizontalSizeClass']),
    verticalSizeClass: sizeClass(map['verticalSizeClass']),
    occlusions: regions(map['occlusions']),
    divisions: regions(map['divisions']),
    hasHinge: map['hasHinge'] == true,
    posture: switch (map['posture']) {
      'closed' => PrismFoldPosture.closed,
      'partiallyOpen' => PrismFoldPosture.partiallyOpen,
      'fullyOpen' => PrismFoldPosture.fullyOpen,
      _ => null,
    },
    layoutMargins: switch (map['layoutMargins']) {
      [final num start, final num end] => EdgeInsetsDirectional.only(
        start: start.toDouble(),
        end: end.toDouble(),
      ),
      _ => PrismSystemChromeData._unreportedMargins,
    },
  );
}

/// Publishes system chrome metrics and active fold display features.
///
/// {@category Primitives}
class PrismSystemChrome extends StatelessWidget {
  /// Creates a system chrome scope around [child].
  const new({super.key, required this.child});

  /// Subtree receiving system chrome metrics and fold display features.
  final Widget child;

  /// Live listenable of the latest system chrome snapshot.
  static ValueListenable<PrismSystemChromeData?> get listenable =>
      SystemChromeListener.instance.value;

  /// Live listenable of the device's Liquid Glass tint amount setting.
  static ValueListenable<double?> get deviceGlassTintAmount =>
      SystemChromeListener.instance.glassTintAmount;

  /// Live listenable of accessibility Reduce Transparency state.
  static ValueListenable<bool> get reduceTransparency =>
      SystemChromeListener.instance.reduceTransparency;

  /// Live listenable of the window's physical display corner radius.
  static ValueListenable<BorderRadius?> get displayCornerRadius =>
      SystemChromeListener.instance.displayCornerRadius;

  /// Live on-screen keyboard height and whether it has stopped moving.
  ///
  /// Reads the window's bottom view inset, so it reports the keyboard inside
  /// and outside a `PrismScaffold`, including below one whose
  /// `resizeToAvoidBottomInset` zeroes `MediaQuery.viewInsets`. Listeners are
  /// notified on every frame of the keyboard animation with
  /// [PrismKeyboardInset.settled] false, then once more with it true after the
  /// height has held for [PrismKeyboardInset.settleDelay]. Rebuild from it with
  /// a `ValueListenableBuilder`, or listen to act once the keyboard settles:
  ///
  /// ```dart
  /// void _onKeyboard() {
  ///   if (PrismSystemChrome.keyboard.value.settled) reveal();
  /// }
  /// ```
  ///
  /// One window observer serves every listener and is removed with the last
  /// one; reading [ValueListenable.value] with no listener returns the current
  /// height as settled.
  static ValueListenable<PrismKeyboardInset> get keyboard =>
      KeyboardInsetListener.instance;

  /// Returns the nearest scoped [PrismSystemChromeData], or the latest report.
  static PrismSystemChromeData? of(BuildContext context) =>
      switch (scopeOf(context)) {
        final scope? => scope.chrome,
        null => listenable.value,
      };

  /// Returns the nearest scoped or live physical display corner radius.
  ///
  /// Subscribes [context] to the nearest [PrismSystemChrome] or
  /// [PrismSystemChromeScope] when present. When neither scope is mounted
  /// above [context], returns the latest snapshot from [displayCornerRadius]
  /// without registering a rebuild dependency; listen to [displayCornerRadius]
  /// directly or mount [PrismSystemChrome] to rebuild on display changes.
  /// Returns null when the platform reports no display corner radius.
  static BorderRadius? displayCornerRadiusOf(BuildContext context) =>
      switch (scopeOf(context)) {
        final scope? => scope.displayCornerRadius,
        null => displayCornerRadius.value,
      };

  /// Returns active fold and hinge bounds in view coordinates for [context].
  ///
  /// Combines active fold/hinge entries from `MediaQuery.displayFeaturesOf`
  /// (covering Android foldables and iOS folds published by
  /// [PrismSystemChrome]) with active `divisions` from [of], deduplicating
  /// folds whose edges match within half a logical pixel.
  static List<Rect> activeFoldsOf(BuildContext context) {
    final folds = <Rect>[];
    void addUnique(Rect rect) {
      if (!folds.any((fold) => prismSameFold(fold, rect))) folds.add(rect);
    }

    final features = MediaQuery.maybeDisplayFeaturesOf(context);
    if (features != null) {
      for (final feature in features) {
        final active = switch (feature.type) {
          DisplayFeatureType.hinge => true,
          DisplayFeatureType.fold =>
            feature.state == DisplayFeatureState.postureHalfOpened,
          DisplayFeatureType.cutout || DisplayFeatureType.unknown => false,
        };
        if (active) addUnique(feature.bounds);
      }
    }
    final chrome = of(context);
    if (chrome != null) {
      for (final division in chrome.divisions) {
        if (division.active) addUnique(division.frame);
      }
    }
    return folds;
  }

  /// Returns vertical folds in [folds] (taller than wide) that cross [area].
  ///
  /// Both [folds] and [area] must be in the same logical coordinate space.
  static List<Rect> verticalFoldsAcross(List<Rect> folds, Rect area) => [
    for (final fold in folds)
      if (fold.height > fold.width && fold.overlaps(area)) fold,
  ];

  /// Returns the nearest scope containing system chrome metrics.
  @internal
  static SystemChromeScope? scopeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SystemChromeScope>();

  /// Whether [context] is inside a [PrismSystemChromeScope].
  @internal
  static bool isolatedOf(BuildContext context) =>
      scopeOf(context)?.isolated ?? false;

  /// Live hinge angle in degrees, 0 closed and 180 flat; null without a hinge.
  static ValueListenable<double?> get hingeAngle =>
      SystemChromeListener.instance.hingeAngle;

  /// Live centered Dynamic Island frame in logical coordinates.
  static ValueListenable<Rect?> get dynamicIsland =>
      SystemChromeListener.instance.island;

  /// Requests horizontal or automatic vertical bar placement on iOS.
  static Future<bool> setVerticalBarBehavior(
    PrismVerticalBarBehavior behavior,
  ) async {
    if (!PrismPlatform.isIOS) return false;
    try {
      return await PrismSystemChromePlatform.instance.setVerticalBarBehavior(
        behavior,
      );
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([listenable, displayCornerRadius]),
    builder: (context, _) => SystemChromeScope.publish(
      context,
      chrome: listenable.value,
      displayCornerRadius: displayCornerRadius.value,
      child: child,
    ),
  );
}

/// Starts a fresh system chrome scope, so a subtree lays out as its own window.
///
/// {@category Navigation & Chrome}
class PrismSystemChromeScope extends StatelessWidget {
  /// Creates a scope that reports [data] to [child] instead of the device's.
  const new({
    super.key,
    required this.child,
    this.data,
    this.displayCornerRadius,
  });

  /// System chrome inside the scope; null leaves layout to [MediaQuery].
  final PrismSystemChromeData? data;

  /// Display corner radius inside the scope; null reports none.
  final BorderRadius? displayCornerRadius;

  /// Subtree that lays out as its own window.
  final Widget child;

  @override
  Widget build(BuildContext context) => SystemChromeScope.publish(
    context,
    chrome: data,
    displayCornerRadius: displayCornerRadius,
    isolated: true,
    child: PrismChrome.window(
      child: PrismChromeInsetsScope(insets: EdgeInsets.zero, child: child),
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismSystemChromeData>(
          'data',
          data,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'displayCornerRadius',
          displayCornerRadius,
          defaultValue: null,
        ),
      );
  }
}

@internal
class SystemChromeScope extends InheritedWidget {
  const new({
    super.key,
    required this.chrome,
    required super.child,
    this.displayCornerRadius,
    this.isolated = false,
  });

  /// Builds with the chrome of the scope around [context], or with the live
  /// report outside one.
  static Widget watch(
    BuildContext context,
    Widget Function(BuildContext context, PrismSystemChromeData? chrome)
    builder,
  ) => switch (PrismSystemChrome.scopeOf(context)) {
    final scope? => builder(context, scope.chrome),
    null => ValueListenableBuilder(
      valueListenable: PrismSystemChrome.listenable,
      builder: (context, chrome, _) => builder(context, chrome),
    ),
  };

  static Widget publish(
    BuildContext context, {
    required PrismSystemChromeData? chrome,
    required Widget child,
    BorderRadius? displayCornerRadius,
    bool isolated = false,
  }) {
    final features = chrome?.displayFeatures ?? const <DisplayFeature>[];
    final media = MediaQuery.maybeOf(context);
    final shouldOverrideMedia =
        media != null &&
        (features.isNotEmpty || (isolated && media.displayFeatures.isNotEmpty));
    return SystemChromeScope(
      chrome: chrome,
      displayCornerRadius: displayCornerRadius,
      isolated: isolated,
      child: !shouldOverrideMedia
          ? child
          : MediaQuery(
              data: media.copyWith(
                displayFeatures: isolated
                    ? features
                    : [...media.displayFeatures, ...features],
              ),
              child: child,
            ),
    );
  }

  final PrismSystemChromeData? chrome;

  final BorderRadius? displayCornerRadius;

  final bool isolated;

  @override
  bool updateShouldNotify(SystemChromeScope oldWidget) =>
      chrome != oldWidget.chrome ||
      displayCornerRadius != oldWidget.displayCornerRadius ||
      isolated != oldWidget.isolated;
}

@internal
abstract class PrismSystemChromePlatform extends PlatformInterface {
  new() : super(token: _token);

  static final Object _token = Object();

  static PrismSystemChromePlatform _instance = MethodChannelSystemChrome();

  static PrismSystemChromePlatform get instance => _instance;

  static set instance(PrismSystemChromePlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion();

  Future<bool> setVerticalBarBehavior(PrismVerticalBarBehavior behavior);

  Stream<Object?> get chromeEvents;
}

@internal
class MethodChannelSystemChrome extends PrismSystemChromePlatform {
  static const MethodChannel methodChannel = MethodChannel(
    'liquid_prism/system',
  );
  static const EventChannel eventChannel = EventChannel(
    'liquid_prism/system_chrome',
  );

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<Object?>(
      'getPlatformVersion',
    );
    return version is String ? version : null;
  }

  @override
  Future<bool> setVerticalBarBehavior(PrismVerticalBarBehavior behavior) async {
    return await methodChannel.invokeMethod<bool>('setVerticalBarBehavior', {
          'behavior': behavior.name,
        }) ??
        false;
  }

  @override
  Stream<Object?> get chromeEvents => eventChannel.receiveBroadcastStream();
}

@internal
class SystemChromeListener {
  new _();

  static final SystemChromeListener instance = SystemChromeListener._();

  final ValueNotifier<PrismSystemChromeData?> _value =
      ValueNotifier<PrismSystemChromeData?>(null);
  final ValueNotifier<double?> _glassTintAmount = ValueNotifier<double?>(null);
  final ValueNotifier<bool> _reduceTransparency = ValueNotifier<bool>(false);
  final ValueNotifier<Rect?> _island = ValueNotifier<Rect?>(null);
  final ValueNotifier<Rect?> _notch = ValueNotifier<Rect?>(null);
  final ValueNotifier<BorderRadius?> _displayCornerRadius =
      ValueNotifier<BorderRadius?>(null);
  final ValueNotifier<double?> _hingeAngle = ValueNotifier<double?>(null);
  final ValueNotifier<String?> _platformVersion = ValueNotifier<String?>(null);
  StreamSubscription<Object?>? _subscription;
  bool _started = false;
  int _epoch = 0;

  ValueListenable<PrismSystemChromeData?> get value => _live(_value);

  ValueListenable<double?> get glassTintAmount => _live(_glassTintAmount);

  ValueListenable<bool> get reduceTransparency => _live(_reduceTransparency);

  ValueListenable<Rect?> get island => _live(_island);

  ValueListenable<Rect?> get notch => _live(_notch);

  ValueListenable<BorderRadius?> get displayCornerRadius =>
      _live(_displayCornerRadius);

  ValueListenable<double?> get hingeAngle => _live(_hingeAngle);

  ValueListenable<String?> get platformVersion => _live(_platformVersion);

  /// Starts listening to the plugin on iOS; later calls do nothing.
  void start() {
    if (_started || !PrismPlatform.isIOS) {
      return;
    }
    _started = true;
    unawaited(_listen());
  }

  ValueListenable<T> _live<T>(ValueNotifier<T> notifier) {
    start();
    return notifier;
  }

  static Rect? _rect(Object? value) => switch (value) {
    [final num x, final num y, final num w, final num h] => Rect.fromLTWH(
      x.toDouble(),
      y.toDouble(),
      w.toDouble(),
      h.toDouble(),
    ),
    _ => null,
  };

  static BorderRadius? _borderRadius(Object? value) => switch (value) {
    [final num tl, final num tr, final num bl, final num br]
        when tl.isFinite && tr.isFinite && bl.isFinite && br.isFinite =>
      BorderRadius.only(
        topLeft: Radius.circular(tl < 0 ? 0 : tl.toDouble()),
        topRight: Radius.circular(tr < 0 ? 0 : tr.toDouble()),
        bottomLeft: Radius.circular(bl < 0 ? 0 : bl.toDouble()),
        bottomRight: Radius.circular(br < 0 ? 0 : br.toDouble()),
      ),
    _ => null,
  };

  Future<void> _listen() async {
    final epoch = _epoch;
    try {
      final version = await PrismSystemChromePlatform.instance
          .getPlatformVersion();
      if (epoch != _epoch) return;
      if (version != null) _platformVersion.value = version;
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
    if (epoch != _epoch) return;
    _subscription = PrismSystemChromePlatform.instance.chromeEvents.listen((
      event,
    ) {
      if (event is! Map) return;
      if (event.containsKey('hingeAngle')) {
        _hingeAngle.value = (event['hingeAngle'] as num?)?.toDouble();
      }
      if (!event.containsKey('supported')) return;
      _publish(
        systemChromeFromWire(event),
        glassTintAmount: (event['glassTintAmount'] as num?)?.toDouble(),
        reduceTransparency: event['reduceTransparency'] == true,
        island: _rect(event['island']),
        notch: _rect(event['notch']),
        displayCornerRadius: _borderRadius(event['displayCornerRadius']),
      );
    }, onError: (Object _) {});
  }

  void _publish(
    PrismSystemChromeData? data, {
    double? glassTintAmount,
    bool reduceTransparency = false,
    Rect? island,
    Rect? notch,
    BorderRadius? displayCornerRadius,
  }) {
    _value.value = data;
    _glassTintAmount.value = glassTintAmount;
    _reduceTransparency.value = reduceTransparency;
    _island.value = island;
    _notch.value = notch;
    _displayCornerRadius.value = displayCornerRadius;
  }

  /// Reports system chrome and device settings in place of the plugin.
  void report(
    PrismSystemChromeData? data, {
    required bool reduceTransparency,
    required double? glassTintAmount,
    required Rect? island,
    required double? hingeAngle,
    BorderRadius? displayCornerRadius,
  }) {
    _detach();
    _publish(
      data,
      glassTintAmount: glassTintAmount,
      reduceTransparency: reduceTransparency,
      island: island,
      displayCornerRadius: displayCornerRadius,
    );
    _hingeAngle.value = hingeAngle;
  }

  /// Reports [version] as the platform version in place of the plugin.
  void reportPlatformVersion(String? version) {
    _detach();
    _platformVersion.value = version;
  }

  void _detach() {
    _started = true;
    _epoch++;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  /// Stops listening and clears every value, for the next test.
  Future<void> reset() async {
    _started = false;
    _epoch++;
    final cancellation = _subscription?.cancel();
    _subscription = null;
    _publish(null);
    _hingeAngle.value = null;
    _platformVersion.value = null;
    await cancellation;
  }
}
