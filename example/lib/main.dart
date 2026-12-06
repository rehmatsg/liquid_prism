import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/showcase_app.dart';

export 'app/showcase_app.dart' show ShowcaseApp;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const ShowcaseApp());
}
