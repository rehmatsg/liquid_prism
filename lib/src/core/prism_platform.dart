import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show BorderRadius;
import 'package:liquid_prism/src/navigation/prism_keyboard_inset.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';

/// An operating system version with ordered components.
///
/// {@category Surfaces & Glass}
@immutable
class PrismOSVersion implements Comparable<PrismOSVersion> {
  /// Creates a version from its components.
  const new(this.major, [this.minor = 0, this.patch = 0])
    : assert(major >= 0 && minor >= 0 && patch >= 0, 'Must be non-negative.');

  /// Parses the first dotted number in [text], such as `iOS 27.1.2`.
  static PrismOSVersion? tryParse(String text) {
    final match = RegExp(r'(\d+)(?:\.(\d+))?(?:\.(\d+))?').firstMatch(text);
    if (match == null) return null;
    int part(int index) => int.tryParse(match.group(index) ?? '') ?? 0;
    return PrismOSVersion(part(1), part(2), part(3));
  }

  /// Major component.
  final int major;

  /// Minor component.
  final int minor;

  /// Patch component.
  final int patch;

  /// Whether this version is at least [major].[minor].[patch].
  bool isAtLeast(int major, [int minor = 0, int patch = 0]) =>
      compareTo(PrismOSVersion(major, minor, patch)) >= 0;

  @override
  int compareTo(PrismOSVersion other) => major != other.major
      ? major.compareTo(other.major)
      : minor != other.minor
      ? minor.compareTo(other.minor)
      : patch.compareTo(other.patch);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismOSVersion &&
          other.major == major &&
          other.minor == minor &&
          other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Platform capabilities and fold state reported by the host device.
///
/// {@category Surfaces & Glass}
abstract final class PrismPlatform {
  /// Whether the app runs on iOS.
  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// Live iOS version, or null off iOS and until the platform reports it.
  static ValueListenable<PrismOSVersion?> get iosVersion {
    final source = SystemChromeListener.instance.platformVersion;
    if (!identical(_versionSource, source)) {
      _versionSource?.removeListener(_syncVersion);
      _versionSource = source..addListener(_syncVersion);
      _syncVersion();
    }
    return _version;
  }

  static final _version = ValueNotifier<PrismOSVersion?>(null);
  static ValueListenable<String?>? _versionSource;

  static void _syncVersion() {
    final text = _versionSource?.value;
    _version.value = text == null ? null : PrismOSVersion.tryParse(text);
  }

  /// Whether the reported iOS version is at least [major].[minor].
  static bool isIOSAtLeast(int major, [int minor = 0]) =>
      iosVersion.value?.isAtLeast(major, minor) ?? false;

  /// Whether the system draws native Liquid Glass, from iOS 26.
  static bool get hasNativeLiquidGlass => isIOSAtLeast(26);

  /// Whether system bars can move to a vertical rail, from iOS 27.1.
  static bool get supportsVerticalBars => isIOSAtLeast(27, 1);

  /// Live system chrome snapshot with size classes and reserved regions.
  static ValueListenable<PrismSystemChromeData?> get systemChrome =>
      PrismSystemChrome.listenable;

  /// Whether the device reports a hinge.
  static bool get hasHinge => systemChrome.value?.hasHinge ?? false;

  /// Current hinge posture, or null when unknown or without a hinge.
  static PrismFoldPosture? get foldPosture => systemChrome.value?.posture;

  /// Live hinge angle in degrees, 0 closed and 180 flat; null without a hinge.
  static ValueListenable<double?> get hingeAngle =>
      PrismSystemChrome.hingeAngle;

  /// Live window display corner radius in logical pixels, or null when unknown.
  static ValueListenable<BorderRadius?> get displayCornerRadius =>
      PrismSystemChrome.displayCornerRadius;

  /// Live on-screen keyboard height and whether it has stopped moving.
  ///
  /// The same listenable as `PrismSystemChrome.keyboard`: it reads the window,
  /// so it reports the keyboard even below a `PrismScaffold` that zeroes
  /// `MediaQuery.viewInsets`, and marks [PrismKeyboardInset.settled] once the
  /// keyboard stops moving.
  static ValueListenable<PrismKeyboardInset> get keyboard =>
      PrismSystemChrome.keyboard;
}
