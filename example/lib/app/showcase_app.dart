import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/features/chats/chats_store.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;

/// Prism: a messaging app built from Liquid Prism, and its component guide.
class ShowcaseApp extends StatefulWidget {
  /// Creates the app, optionally with existing [settings] and [chats].
  const new({super.key, this.settings, this.chats});

  /// Preferences to start from; the app creates its own when null.
  final AppSettings? settings;

  /// Conversations to start from; the app seeds its own when null.
  final ChatsStore? chats;

  @override
  State<ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<ShowcaseApp> {
  late final AppSettings _settings = widget.settings ?? AppSettings();
  late final ChatsStore _chats = widget.chats ?? ChatsStore();
  final _studio = StudioModel();

  @override
  void dispose() {
    if (widget.settings == null) _settings.dispose();
    if (widget.chats == null) _chats.dispose();
    _studio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) {
      final brightness = _settings.brightness(
        MediaQuery.platformBrightnessOf(context),
      );
      final colors = PrismColors(brightness);
      final tint = _settings.tint(brightness);
      return CupertinoApp(
        title: 'Prism',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultCupertinoLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        theme: CupertinoThemeData(
          brightness: brightness,
          primaryColor: tint,
          scaffoldBackgroundColor: colors.systemGroupedBackground,
          textTheme: CupertinoTextThemeData(
            primaryColor: tint,
            textStyle: AppText.body.copyWith(color: colors.label),
          ),
        ),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              disableAnimations:
                  media.disableAnimations || _settings.reduceMotion,
              highContrast: media.highContrast || _settings.increaseContrast,
            ),
            child: PrismTheme(
              data: PrismThemeData(
                brightness: brightness,
                tint: tint,
                glass: _settings.glass,
                glassTint: _settings.glassTint,
                reduceTransparency: _settings.reduceTransparency ? true : null,
                tabBar: PrismTabBarStyle(
                  labelBehavior: _settings.labelBehavior,
                ),
              ),
              child: PrismSystemChrome(
                child: AppScope(
                  settings: _settings,
                  chats: _chats,
                  studio: _studio,
                  child: DefaultTextStyle(
                    style: CupertinoTheme.of(context).textTheme.textStyle,
                    child: child!,
                  ),
                ),
              ),
            ),
          );
        },
        home: const Shell(),
      );
    },
  );
}
