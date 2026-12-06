import 'package:flutter/widgets.dart';

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';

/// Hands the app's settings and conversations to every screen.
class AppScope extends InheritedWidget {
  /// Creates the scope.
  const new({
    super.key,
    required this.settings,
    required this.chats,
    required this.studio,
    required super.child,
  });

  /// App-wide preferences.
  final AppSettings settings;

  /// The user's conversations.
  final ChatsStore chats;

  /// The Studio's lens and wallpaper.
  final StudioModel studio;

  /// The nearest scope.
  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// The nearest scope, without rebuilding when it changes.
  static AppScope read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      settings != oldWidget.settings ||
      chats != oldWidget.chats ||
      studio != oldWidget.studio;
}
