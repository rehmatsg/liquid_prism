import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/app/showcase_app.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';

/// The showcase opened on a conversation, for a simulator screenshot.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    DefaultAssetBundle(bundle: _ExampleAssets(), child: const ShowcaseApp()),
  );
  await Future<void>.delayed(const Duration(seconds: 3));
  Element? shell;
  AppScope? scope;
  void visit(Element element) {
    if (element.widget is Shell) shell ??= element;
    if (element.widget case final AppScope found) scope ??= found;
    element.visitChildElements(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildElements(visit);
  openConversation(shell!, scope!.chats.byId('maya')!);
}

class _ExampleAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(_map(key));

  static String _map(String key) =>
      key.startsWith('assets/') ? 'packages/liquid_prism_example/$key' : key;
}
