import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/system_chrome_data.dart';

export 'package:liquid_prism/src/navigation/system_chrome_data.dart'
    show
        PrismFoldPosture,
        PrismReservedRegion,
        PrismSizeClass,
        PrismSystemChromeData,
        PrismVerticalBarBehavior,
        SystemChromeListener,
        SystemChromeScope,
        isSystemChromeIsolated,
        systemChromeFromWire,
        systemChromeScopeOf;

/// Publishes system chrome metrics and active fold display features.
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

  /// Returns the nearest scoped [PrismSystemChromeData], or the latest report.
  static PrismSystemChromeData? of(BuildContext context) =>
      switch (systemChromeScopeOf(context)) {
        final scope? => scope.chrome,
        null => listenable.value,
      };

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
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await const MethodChannel('liquid_prism/system')
              .invokeMethod<bool>('setVerticalBarBehavior', {
                'behavior': behavior.name,
              }) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<PrismSystemChromeData?>(
        valueListenable: listenable,
        builder: (context, chrome, _) =>
            SystemChromeScope.publish(context, chrome: chrome, child: child),
      );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<PrismSystemChromeData>(
        'chrome',
        listenable.value,
        defaultValue: null,
      ),
    );
  }
}

/// Starts a fresh system chrome scope, so a subtree lays out as its own window.
class PrismSystemChromeScope extends StatelessWidget {
  /// Creates a scope that reports [data] to [child] instead of the device's.
  const new({super.key, required this.child, this.data});

  /// System chrome inside the scope; null leaves layout to [MediaQuery].
  final PrismSystemChromeData? data;

  /// Subtree that lays out as its own window.
  final Widget child;

  @override
  Widget build(BuildContext context) => SystemChromeScope.publish(
    context,
    chrome: data,
    isolated: true,
    child: PrismChrome.window(child: child),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<PrismSystemChromeData>(
        'data',
        data,
        defaultValue: null,
      ),
    );
  }
}
