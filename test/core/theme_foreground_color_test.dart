import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_sidebar.dart';

const _literal = Color(0xFFCC4400);
const _dynamic = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF00AA66),
  darkColor: Color(0xFF66FFAA),
);

const _tabs = [
  PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
  PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
];

Future<void> _pump(
  WidgetTester tester,
  Brightness brightness,
  Color? foreground,
  Widget child, {
  PrismToolbarStyle? toolbar,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: PrismTheme(
        brightness: brightness,
        data: PrismThemeData(foregroundColor: foreground, toolbar: toolbar),
        child: Center(child: SizedBox(width: 320, height: 480, child: child)),
      ),
    ),
  );
  await tester.pump();
}

Set<Color?> _iconColors(WidgetTester tester, IconData icon) => {
  for (final element in find.byIcon(icon).evaluate())
    IconTheme.of(element).color,
};

Color? _textColor(WidgetTester tester, String text) =>
    DefaultTextStyle.of(tester.element(find.text(text).first)).style.color;

void main() {
  for (final brightness in Brightness.values) {
    final dark = brightness == Brightness.dark;
    final label = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final tint = dark ? const Color(0xFF0091FF) : const Color(0xFF0088FF);
    final selectedTab = dark
        ? const Color(0xFF0697FF)
        : const Color(0xFF0081F5);
    final dynamicLiteral = dark ? _dynamic.darkColor : _dynamic.color;
    final literals = {
      'a literal': (_literal, _literal),
      'a dynamic color': (_dynamic as Color, dynamicLiteral),
    };

    group('$brightness', () {
      testWidgets('tab bar: selected tab uses the calibrated accent', (
        tester,
      ) async {
        final bar = PrismTabBar(
          tabs: _tabs,
          selectedIndex: 0,
          onSelected: (_) {},
          style: const PrismTabBarStyle(haptics: false),
        );
        await _pump(tester, brightness, null, bar);
        expect(_iconColors(tester, CupertinoIcons.house), {selectedTab});
        expect(_iconColors(tester, CupertinoIcons.bookmark), {label});
        for (final MapEntry(key: name, value: (given, resolved))
            in literals.entries) {
          await _pump(tester, brightness, given, bar);
          expect(_iconColors(tester, CupertinoIcons.house), {
            resolved,
          }, reason: '$name replaces the calibrated accent');
          expect(_iconColors(tester, CupertinoIcons.bookmark), {label});
        }
      });

      testWidgets('sidebar: every icon uses the accent', (tester) async {
        final sidebar = PrismSidebar(
          tabBar: PrismTabBar(
            tabs: _tabs,
            selectedIndex: 0,
            onSelected: (_) {},
          ),
          top: 0,
          onHide: () {},
        );
        await _pump(tester, brightness, null, sidebar);
        expect(_iconColors(tester, CupertinoIcons.house), {tint});
        expect(_iconColors(tester, CupertinoIcons.bookmark), {tint});
        for (final MapEntry(key: name, value: (given, resolved))
            in literals.entries) {
          await _pump(tester, brightness, given, sidebar);
          expect(_iconColors(tester, CupertinoIcons.house), {
            resolved,
          }, reason: '$name colors the selected icon');
          expect(_iconColors(tester, CupertinoIcons.bookmark), {
            resolved,
          }, reason: '$name colors unselected icons the same way');
        }
      });

      testWidgets('button: glass labels ignore the theme foreground', (
        tester,
      ) async {
        final red = dark ? const Color(0xFFFF4245) : const Color(0xFFFF383C);
        Widget buttons() => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismButton(
              label: 'Regular',
              onPressed: () {},
              child: const Icon(CupertinoIcons.star),
            ),
            PrismButton(
              label: 'Prominent',
              variant: PrismButtonVariant.prominent,
              onPressed: () {},
              child: const Icon(CupertinoIcons.heart),
            ),
            PrismButton(
              label: 'Delete',
              role: PrismButtonRole.destructive,
              onPressed: () {},
              child: const Icon(CupertinoIcons.trash),
            ),
          ],
        );
        void expectNative(String reason) {
          expect(_iconColors(tester, CupertinoIcons.star), {
            label,
          }, reason: reason);
          expect(_iconColors(tester, CupertinoIcons.heart), {
            const Color(0xFFFFFFFF),
          }, reason: reason);
          expect(_iconColors(tester, CupertinoIcons.trash), {
            red,
          }, reason: reason);
        }

        await _pump(tester, brightness, null, buttons());
        expectNative('native defaults');
        for (final MapEntry(key: name, value: (given, _)) in literals.entries) {
          await _pump(tester, brightness, given, buttons());
          expectNative('$name is not an accent foreground on a glass button');
        }
      });

      testWidgets('toolbar: icons ignore the theme foreground', (tester) async {
        final toolbar = PrismToolbar.group(
          items: [
            PrismToolbarItem(
              icon: const Icon(CupertinoIcons.share),
              label: 'Share',
              onPressed: () {},
            ),
          ],
        );
        await _pump(tester, brightness, null, toolbar);
        expect(_iconColors(tester, CupertinoIcons.share), {label});
        for (final MapEntry(key: name, value: (given, _)) in literals.entries) {
          await _pump(tester, brightness, given, toolbar);
          expect(_iconColors(tester, CupertinoIcons.share), {
            label,
          }, reason: '$name is not an accent foreground on the toolbar');
          await _pump(
            tester,
            brightness,
            given,
            toolbar,
            toolbar: const PrismToolbarStyle(foregroundColor: _dynamic),
          );
          expect(_iconColors(tester, CupertinoIcons.share), {dynamicLiteral});
        }
      });

      testWidgets('segmented control: labels ignore the theme foreground', (
        tester,
      ) async {
        final control = PrismSegmentedControl<int>(
          selectedValue: 0,
          onValueChanged: (_) {},
          children: const {0: Text('One'), 1: Text('Two')},
        );
        await _pump(tester, brightness, null, control);
        final selected = _textColor(tester, 'One');
        expect(_textColor(tester, 'Two'), label);
        for (final MapEntry(key: name, value: (given, _)) in literals.entries) {
          await _pump(tester, brightness, given, control);
          expect(
            _textColor(tester, 'One'),
            selected,
            reason: '$name leaves the selected label alone',
          );
          expect(_textColor(tester, 'Two'), label);
        }
      });
    });
  }
}
