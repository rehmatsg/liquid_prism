import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:liquid_prism/testing.dart';

FutureOr<void> testExecutable(FutureOr<void> Function() testMain) {
  PrismTesting.ensureInitialized();
  LeakTesting.enable();
  return testMain();
}
