import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

Widget _app(Brightness brightness, {PrismThemeData? theme}) => CupertinoApp(
  theme: CupertinoThemeData(brightness: brightness),
  home: PrismTheme(
    brightness: brightness,
    data: theme ?? const PrismThemeData(),
    child: PrismScaffold(
      title: const Text('Page'),
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.share),
          label: 'Share',
          onPressed: () {},
        ),
      ],
      body: const SizedBox.expand(),
    ),
  ),
);

Color? _iconColor(WidgetTester tester) =>
    IconTheme.of(tester.element(find.byIcon(CupertinoIcons.share))).color;

void main() {
  testWidgets('toolbar icons default to the label color', (tester) async {
    await tester.pumpWidget(_app(Brightness.light));
    expect(_iconColor(tester), const Color(0xFF000000));
    await tester.pumpWidget(_app(Brightness.dark));
    await tester.pumpAndSettle();
    expect(_iconColor(tester), const Color(0xFFFFFFFF));
  });

  testWidgets('a theme foreground or toolbar style still wins', (tester) async {
    const themed = Color(0xFF00AA00);
    const styled = Color(0xFFAA0000);
    await tester.pumpWidget(
      _app(
        Brightness.light,
        theme: const PrismThemeData(foregroundColor: themed),
      ),
    );
    expect(_iconColor(tester), themed);
    await tester.pumpWidget(
      _app(
        Brightness.light,
        theme: const PrismThemeData(
          foregroundColor: themed,
          toolbar: PrismToolbarStyle(foregroundColor: styled),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_iconColor(tester), styled);
  });
}
