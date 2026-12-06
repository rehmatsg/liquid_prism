import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, ThemeData, ThemeMode, showDialog;

void main() {
  late BuildContext probe;
  final home = Builder(
    builder: (context) {
      probe = context;
      return const SizedBox();
    },
  );

  Future<Brightness> resolve(
    WidgetTester tester,
    Widget app, {
    Brightness platform = Brightness.dark,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = platform;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    return PrismTheme.brightnessOf(probe);
  }

  testWidgets('CupertinoApp follows its theme, else the platform', (
    tester,
  ) async {
    expect(await resolve(tester, CupertinoApp(home: home)), Brightness.dark);
    expect(
      await resolve(
        tester,
        CupertinoApp(home: home),
        platform: Brightness.light,
      ),
      Brightness.light,
    );
    expect(
      await resolve(
        tester,
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.light),
          home: home,
        ),
      ),
      Brightness.light,
    );
  });

  testWidgets('MaterialApp follows each ThemeMode', (tester) async {
    for (final (mode, platform, expected) in [
      (ThemeMode.system, Brightness.dark, Brightness.dark),
      (ThemeMode.system, Brightness.light, Brightness.light),
      (ThemeMode.light, Brightness.dark, Brightness.light),
      (ThemeMode.dark, Brightness.light, Brightness.dark),
    ]) {
      final app = MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        darkTheme: ThemeData(brightness: Brightness.dark),
        themeMode: mode,
        home: home,
      );
      expect(await resolve(tester, app, platform: platform), expected);
    }
  });

  testWidgets('an explicit PrismTheme brightness overrides the app theme', (
    tester,
  ) async {
    for (final app in [
      CupertinoApp(
        theme: const CupertinoThemeData(brightness: Brightness.dark),
        home: PrismTheme(brightness: Brightness.light, child: home),
      ),
      MaterialApp(
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(brightness: Brightness.dark),
        home: PrismTheme(brightness: Brightness.light, child: home),
      ),
    ]) {
      expect(await resolve(tester, app), Brightness.light);
      expect(PrismTheme.colorsOf(probe).brightness, Brightness.light);
    }
  });

  testWidgets('dialogs and pushed routes keep the PrismTheme', (tester) async {
    const tint = Color(0xFF00FF00);
    await resolve(
      tester,
      MaterialApp(
        home: PrismTheme(brightness: Brightness.dark, tint: tint, child: home),
      ),
      platform: Brightness.light,
    );
    late BuildContext route;
    final routed = Builder(
      builder: (context) {
        route = context;
        return const SizedBox();
      },
    );
    void expectTheme() {
      expect(PrismTheme.brightnessOf(route), Brightness.dark);
      expect(PrismTheme.tintOf(route), tint);
    }

    showDialog<void>(context: probe, builder: (_) => routed);
    await tester.pumpAndSettle();
    expectTheme();
    Navigator.pop(probe);
    await tester.pumpAndSettle();

    final themes = InheritedTheme.capture(
      from: probe,
      to: Navigator.of(probe).context,
    );
    Navigator.of(probe)
        .push(CupertinoPageRoute<void>(builder: (_) => themes.wrap(routed)));
    await tester.pumpAndSettle();
    expectTheme();
  });
}
