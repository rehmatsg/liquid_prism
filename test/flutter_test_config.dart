import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/prism_display.dart';

FutureOr<void> testExecutable(FutureOr<void> Function() testMain) {
  PrismDisplay.headroom.value;
  PrismPlatform.iosVersion.value;
  LeakTesting.enable();
  return testMain();
}
