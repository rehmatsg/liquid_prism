import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'toolbar_flight_harness.dart';

const IconData _close = CupertinoIcons.xmark;
const IconData _back = CupertinoIcons.chevron_back;

Widget _page({
  bool leading = false,
  List<PrismToolbarContent> trailing = const [],
}) => PrismScaffold(
  title: const Text('Page'),
  toolbar: [
    if (leading)
      toolbarAction(
        'Close',
        _close,
        placement: PrismToolbarPlacement.topLeading,
      ),
    ...trailing,
  ],
  body: const SizedBox.expand(),
);

Finder _flying(IconData symbol) =>
    find.descendant(of: find.byType(PrismGroup), matching: find.byIcon(symbol));

Finder _flyingGlass() => find.descendant(
  of: find.byType(PrismGroup),
  matching: find.byType(RawPrismSurface),
);

Finder _hidden(Finder target) => find.ancestor(
  of: target,
  matching: find.byWidgetPredicate((w) => w is Visibility && !w.visible),
);

void main() {
  testWidgets('a leading item and the back button share one capsule', (
    tester,
  ) async {
    final navigator = await openApp(tester, _page(leading: true));
    final resting = tester.getRect(find.byType(RawPrismSurface).first);

    Future<void> verify(IconData leaving, IconData arriving) async {
      await startFlight(tester);
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final glass = _flyingGlass();
        if (glass.evaluate().isEmpty) break;
        expect(glass, findsOneWidget, reason: 'one capsule at frame $frame');
        expect(
          tester.getCenter(glass).dx,
          closeTo(resting.center.dx, .5),
          reason: 'the capsule stays at the leading edge',
        );
        for (final symbol in [leaving, arriving]) {
          final icon = _flying(symbol);
          if (icon.evaluate().isEmpty) continue;
          expect(
            tester.getRect(glass).contains(tester.getCenter(icon)),
            isTrue,
            reason: 'glyphs cross inside the shared capsule',
          );
        }
      }
      await tester.pumpAndSettle();
    }

    pushPage(navigator, _page());
    await startFlight(tester);
    await tester.pump(const Duration(milliseconds: 150));
    expect(_flying(_close), findsOneWidget);
    expect(_flying(_back), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(PrismBackButton), findsOneWidget);

    navigator.currentState!.pop();
    await verify(_back, _close);
    expect(find.byIcon(_back), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no leading item the back button materializes and '
      'dematerializes in place', (tester) async {
    final navigator = await openApp(tester, _page());
    pushPage(navigator, _page());
    await tester.pumpAndSettle();
    final resting = tester.getCenter(find.byIcon(_back));
    navigator.currentState!.pop();
    await tester.pumpAndSettle();

    Future<void> verify({required bool appearing}) async {
      await startFlight(tester);
      double? last;
      for (var frame = 0; frame < 24; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final glyph = _flying(_back);
        if (glyph.evaluate().isEmpty) break;
        expect(
          (tester.getCenter(glyph) - resting).distance,
          lessThan(.5),
          reason: 'the back button does not slide with its page',
        );
        final presence = PrismPresence.of(tester.element(_flyingGlass()));
        if (last != null) {
          expect(
            appearing ? presence >= last - 1e-9 : presence <= last + 1e-9,
            isTrue,
          );
        }
        last = presence;
      }
      expect(last, isNotNull);
      await tester.pumpAndSettle();
    }

    pushPage(navigator, _page());
    await verify(appearing: true);
    expect(tester.getCenter(find.byIcon(_back)), resting);
    navigator.currentState!.pop();
    await verify(appearing: false);
    expect(find.byIcon(_back), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dialogs, covers and sheets are never a flight end', (
    tester,
  ) async {
    final star = toolbarGroup([('Star', CupertinoIcons.star)]);
    final navigator = await openApp(
      tester,
      _page(leading: true, trailing: [star]),
    );
    final close = tester.getCenter(find.byIcon(_close));
    final starCenter = tester.getCenter(find.byIcon(CupertinoIcons.star));
    final context = navigator.currentContext!;

    Future<void> verify(
      void Function() present, {
      bool scalesPage = false,
    }) async {
      void check() {
        expect(_flyingGlass(), findsNothing);
        expect(_hidden(find.byIcon(_close).first), findsNothing);
        expect(_hidden(find.byIcon(CupertinoIcons.star).first), findsNothing);
        if (scalesPage) return;
        expect(tester.getCenter(find.byIcon(_close).first), close);
        expect(
          tester.getCenter(find.byIcon(CupertinoIcons.star).first),
          starCenter,
        );
      }

      present();
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        check();
      }
      await tester.pumpAndSettle();
      navigator.currentState!.pop();
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        check();
      }
      await tester.pumpAndSettle();
    }

    await verify(
      () =>
          showCupertinoDialog<void>(context: context, builder: (_) => _page()),
    );
    await verify(
      () => navigator.currentState!.push<void>(
        CupertinoPageRoute(fullscreenDialog: true, builder: (_) => _page()),
      ),
    );
    await verify(
      () => showCupertinoSheet<void>(
        context: context,
        scrollableBuilder: (_, _) => _page(leading: true, trailing: [star]),
      ),
      scalesPage: true,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a zero-duration route skips the flight', (tester) async {
    final navigator = await openApp(tester, _page(leading: true));
    navigator.currentState!.push<void>(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => _page(),
      ),
    );
    await startFlight(tester);
    expect(_flyingGlass(), findsNothing);
    expect(find.byIcon(_back), findsOneWidget);
    expect(_hidden(find.byIcon(_back)), findsNothing);
    navigator.currentState!.pop();
    await startFlight(tester);
    expect(_flyingGlass(), findsNothing);
    expect(find.byIcon(_back), findsNothing);
    expect(_hidden(find.byIcon(_close)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sibling scaffolds in one route give one leading flight', (
    tester,
  ) async {
    final navigator = await openApp(tester, _page(leading: true));
    pushPage(navigator, Stack(children: [_page(), _page()]));
    await startFlight(tester);
    await tester.pump(const Duration(milliseconds: 120));
    expect(_flying(_close), findsOneWidget);
    expect(_flying(_back), findsOneWidget);
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
