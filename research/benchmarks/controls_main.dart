import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'controls_demo.dart';
import 'fixture_app.dart';

Future<void> main() => runFixture(
  const PrismTheme(
    data: PrismThemeData(brightness: Brightness.dark),
    child: ControlsDemo(),
  ),
  brightness: Brightness.dark,
);
