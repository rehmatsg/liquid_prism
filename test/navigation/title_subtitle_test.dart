import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import '../support/navigation.dart';
import '../support/view.dart';

const _avatar = Key('avatar');

Rect _painted(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  return Rect.fromPoints(
    box.localToGlobal(Offset.zero),
    box.localToGlobal(box.size.bottomRight(Offset.zero)),
  );
}

void _expectRect(Rect actual, Rect expected, String when) {
  for (final (a, b) in [
    (actual.left, expected.left),
    (actual.top, expected.top),
    (actual.right, expected.right),
    (actual.bottom, expected.bottom),
  ]) {
    expect(a, closeTo(b, .05), reason: when);
  }
}

Finder get _glass => find.descendant(
  of: find.byType(PrismTitle),
  matching: find.byType(RawPrismSurface),
);

Future<StateSetter> _pumpTitle(
  WidgetTester tester, {
  required ValueNotifier<bool> subtitled,
  bool avatar = true,
  bool sliver = false,
}) async {
  phone(tester);
  late StateSetter update;
  await tester.pumpWidget(
    CupertinoApp(
      home: StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          final title = PrismTitle(
            avatar: avatar
                ? const SizedBox(key: _avatar, width: 64, height: 64)
                : null,
            onPressed: () {},
            child: const Text('Pavi'),
          );
          final subtitle = subtitled.value ? const Text('San Francisco') : null;
          const style = PrismNavigationBarStyle(
            titleStyle: TextStyle(height: 1.2),
            subtitleStyle: TextStyle(height: 1.2),
          );
          final toolbar = [
            PrismToolbarItem(
              icon: const Icon(CupertinoIcons.phone),
              label: 'Call',
              onPressed: () {},
            ),
          ];
          final leading = PrismBackButton(onPressed: () {});
          return sliver
              ? CustomScrollView(
                  slivers: [
                    PrismSliverAppBar(
                      automaticallyImplyLeading: false,
                      leading: leading,
                      title: title,
                      subtitle: subtitle,
                      navigationBarStyle: style,
                      toolbar: toolbar,
                    ),
                    ...rows(),
                  ],
                )
              : PrismScaffold(
                  automaticallyImplyLeading: false,
                  leading: leading,
                  title: title,
                  subtitle: subtitle,
                  navigationBarStyle: style,
                  toolbar: toolbar,
                  body: const SizedBox.expand(),
                );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return update;
}

void main() {
  for (final sliver in [false, true]) {
    testWidgets(
      'toggling the subtitle never moves the title avatar, sliver $sliver',
      (tester) async {
        final subtitled = ValueNotifier(false);
        addTearDown(subtitled.dispose);
        final update = await _pumpTitle(
          tester,
          subtitled: subtitled,
          sliver: sliver,
        );
        final resting = _painted(tester, find.byKey(_avatar));
        for (final next in [true, false, true]) {
          update(() => subtitled.value = next);
          await tester.pump();
          _expectRect(
            _painted(tester, find.byKey(_avatar)),
            resting,
            'toggled',
          );
          for (var frame = 0; frame < 40; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            _expectRect(
              _painted(tester, find.byKey(_avatar)),
              resting,
              'subtitle $next, frame $frame',
            );
          }
          await tester.pumpAndSettle();
          _expectRect(
            _painted(tester, find.byKey(_avatar)),
            resting,
            'settled',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a subtitle grows the glass downward on the title spring', (
    tester,
  ) async {
    final subtitled = ValueNotifier(false);
    addTearDown(subtitled.dispose);
    final update = await _pumpTitle(tester, subtitled: subtitled);
    final single = tester.getRect(_glass);
    final title = tester.getRect(find.text('Pavi'));
    update(() => subtitled.value = true);
    await tester.pump();
    expect(tester.getRect(_glass).height, closeTo(single.height, .01));
    await tester.pump(const Duration(milliseconds: 50));
    final growing = tester.getRect(_glass);
    expect(growing.height, greaterThan(single.height + 1));
    expect(growing.height, lessThan(single.height + 16));
    await tester.pumpAndSettle();
    final double = tester.getRect(_glass);
    expect(double.top, closeTo(single.top, .01));
    expect(double.height, closeTo(single.height + 12 * 1.2 + 2, .01));
    final line = tester.getRect(find.text('Pavi'));
    expect(line.center.dx, closeTo(title.center.dx, .01));
    expect(line.top, closeTo(title.top, .25), reason: 'whole-pixel text lines');
    expect(
      tester.getRect(find.text('San Francisco')).top,
      greaterThan(title.bottom),
    );
    expect(
      double.contains(tester.getBottomRight(find.text('San Francisco'))),
      isTrue,
    );
  });

  testWidgets('a subtitle keeps the single-line corner radius', (tester) async {
    final subtitled = ValueNotifier(false);
    addTearDown(subtitled.dispose);
    final update = await _pumpTitle(tester, subtitled: subtitled);
    RawPrismSurface surface() => tester.widget<RawPrismSurface>(_glass);
    final single = tester.getSize(_glass).height;
    expect(surface().shape, PrismShape.capsule);
    update(() => subtitled.value = true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    expect(surface().shape, PrismShape.rect(cornerRadius: single / 2));
    await tester.pumpAndSettle();
    expect(surface().shape, PrismShape.rect(cornerRadius: single / 2));
    expect(tester.getSize(_glass).height, greaterThan(single + 10));
    update(() => subtitled.value = false);
    await tester.pumpAndSettle();
    expect(surface().shape, PrismShape.capsule);
    expect(tester.getSize(_glass).height, closeTo(single, .01));
  });

  testWidgets('a glass title keeps its title size beside a subtitle', (
    tester,
  ) async {
    final subtitled = ValueNotifier(true);
    addTearDown(subtitled.dispose);
    await _pumpTitle(tester, subtitled: subtitled);
    double size(String text) =>
        DefaultTextStyle.of(tester.element(find.text(text))).style.fontSize!;
    expect(size('Pavi'), 17);
    expect(size('San Francisco'), 12);
  });

  testWidgets('a capsule without an avatar keeps its control height', (
    tester,
  ) async {
    final subtitled = ValueNotifier(false);
    addTearDown(subtitled.dispose);
    final update = await _pumpTitle(
      tester,
      subtitled: subtitled,
      avatar: false,
    );
    final single = tester.getRect(_glass);
    update(() => subtitled.value = true);
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final glass = tester.getRect(_glass);
      expect(glass.top, closeTo(single.top, .05), reason: 'frame $frame');
      expect(glass.height, closeTo(single.height, .05), reason: 'frame $frame');
    }
    expect(
      tester.widget<RawPrismSurface>(_glass).shape,
      PrismShape.rect(cornerRadius: single.height / 2),
    );
    expect(tester.takeException(), isNull);
  });
}
