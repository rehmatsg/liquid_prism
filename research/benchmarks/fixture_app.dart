import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// Initializes Prism and runs an app that shows only [home].
Future<void> runFixture(Widget home, {Brightness? brightness}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: brightness),
      home: home,
    ),
  );
}
