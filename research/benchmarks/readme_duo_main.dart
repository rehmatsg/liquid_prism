import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/app/showcase_app.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';

import 'showcase_handle.dart';

/// The showcase opened on a conversation, for a simulator screenshot.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    DefaultAssetBundle(bundle: ExampleAssets(), child: const ShowcaseApp()),
  );
  await Future<void>.delayed(const Duration(seconds: 3));
  openConversation(showcaseShell, showcaseScope.chats.byId('maya')!);
}
