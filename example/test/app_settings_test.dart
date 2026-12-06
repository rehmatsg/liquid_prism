import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reset restores every preference', () {
    final settings = AppSettings()
      ..appearance = Appearance.dark
      ..accent = 'teal'
      ..material = PrismGlassVariant.clear
      ..glassTint = .4
      ..tabLabels = TabLabels.hidden
      ..reduceMotion = true
      ..sidebar = true
      ..verticalBars = false;
    addTearDown(settings.dispose);
    settings.reset();
    expect(settings.preferences, const Preferences());
  });

  test('reset hands vertical bars back to the system', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final requests = <Object?>[];
    const channel = MethodChannel('liquid_prism/system');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(channel, (call) async {
            requests.add((call.arguments as Map)['behavior']);
            return true;
          });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final settings = AppSettings()..verticalBars = false;
    addTearDown(settings.dispose);
    settings.reset();
    expect(settings.verticalBars, isTrue);
    expect(requests, ['disabled', 'automatic']);
  });
}
