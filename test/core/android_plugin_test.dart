import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/src/core/prism_android_plugin.dart';

void main() {
  test('PrismAndroidPlugin.registerWith completes without error', () {
    expect(PrismAndroidPlugin.registerWith, returnsNormally);
  });
}
