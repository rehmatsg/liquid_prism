import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'chrome_layout_test.dart' show duo, phone, window;

const _avatar = Key('avatar');

PrismToolbarItem _item(String label, IconData symbol) =>
    PrismToolbarItem(icon: Icon(symbol), label: label, onPressed: () {});

PrismToolbarItem _bare({VoidCallback? onPressed, PrismBadge? badge}) =>
    PrismToolbarItem(
      icon: const SizedBox.square(key: _avatar, dimension: 30),
      label: 'Account',
      sharedBackground: false,
      badge: badge,
      onPressed: onPressed ?? () {},
    );

final Finder _glass = find.byType(RawPrismSurface);
final Finder _trailingFlight = find.byWidgetPredicate(
  (widget) => widget is Hero && widget.tag == PrismToolbarFlightSlot.trailing,
);

void main() {
  testWidgets('an item off the shared background draws no glass and splits '
      'the capsules around it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: PrismToolbar(
            size: PrismToolbarSize.bottom,
            content: [
              _item('Share', CupertinoIcons.share),
              _bare(onPressed: () => taps++),
              _item('More', CupertinoIcons.ellipsis),
            ],
          ),
        ),
      ),
    );
    expect(_glass, findsNWidgets(2));
    expect(
      find.ancestor(of: find.byKey(_avatar), matching: _glass),
      findsNothing,
    );
    final share = tester.getRect(_glass.first);
    final more = tester.getRect(_glass.last);
    expect(share.size, const Size(48, 48));
    expect(more.size, const Size(48, 48));
    expect(more.left - share.right, 48 + 2 * 12, reason: 'a lone slot, gapped');
    expect(
      tester.getCenter(find.byKey(_avatar)).dx,
      share.right + 12 + 24,
      reason: 'the content sits in the centre of its slot',
    );
    await tester.tap(find.byKey(_avatar));
    expect(taps, 1);
  });

  testWidgets('badge and semantics stay those of a standalone item', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    Future<(Object, Offset)> standalone({required bool shared}) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: PrismToolbar(
              size: PrismToolbarSize.bottom,
              content: [
                PrismToolbarItem(
                  icon: const SizedBox.square(key: _avatar, dimension: 30),
                  label: 'Account',
                  sharedBackground: shared,
                  badge: const PrismBadge.count(3),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );
      final data = tester
          .getSemantics(find.bySemanticsLabel(RegExp('^Account')))
          .getSemanticsData();
      return (
        (data.label, data.actions, data.flagsCollection),
        tester.getCenter(find.text('3')),
      );
    }

    final bare = await standalone(shared: false);
    expect(_glass, findsNothing);
    expect(bare, await standalone(shared: true));
    expect(_glass, findsOneWidget);
    handle.dispose();
  });

  testWidgets('placements split around the bare item; it never joins a '
      'route flight', (tester) async {
    Widget app(PrismToolbarPlacement placement, {bool shared = false}) =>
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Inbox'),
            toolbar: [
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.share),
                label: 'Share',
                placement: placement,
                onPressed: () {},
              ),
              PrismToolbarItem(
                icon: const Icon(
                  CupertinoIcons.person_crop_circle,
                  key: _avatar,
                ),
                label: 'Account',
                sharedBackground: shared,
                placement: placement,
                onPressed: () {},
              ),
              PrismToolbarItem(
                icon: const Icon(CupertinoIcons.trash),
                label: 'Trash',
                placement: placement,
                onPressed: () {},
              ),
            ],
            body: const SizedBox.expand(),
          ),
        );

    for (final (device, placement) in [
      (phone, PrismToolbarPlacement.topTrailing),
      (phone, PrismToolbarPlacement.bottomTrailing),
      (duo, PrismToolbarPlacement.topTrailing),
    ]) {
      window(tester, device);
      await tester.pumpWidget(app(placement));
      await tester.pumpAndSettle();
      expect(_glass, findsNWidgets(2), reason: '$placement $device');
      expect(
        find.ancestor(of: find.byKey(_avatar), matching: _glass),
        findsNothing,
      );
    }

    window(tester, phone);
    await tester.pumpWidget(app(PrismToolbarPlacement.topTrailing));
    expect(_trailingFlight, findsNothing);
    await tester.pumpWidget(
      app(PrismToolbarPlacement.topTrailing, shared: true),
    );
    expect(_trailingFlight, findsOneWidget);
  });

  test('sharedBackground takes part in item equality', () {
    void tap() {}
    PrismToolbarItem item({required bool shared}) =>
        PrismToolbarItem(label: 'A', sharedBackground: shared, onPressed: tap);
    expect(item(shared: false), item(shared: false));
    expect(item(shared: false).hashCode, item(shared: false).hashCode);
    expect(item(shared: false), isNot(item(shared: true)));
    expect(item(shared: false).surface, PrismToolbarSurface.none);
    expect(item(shared: false).standsAlone, isTrue);
    expect(item(shared: true).standsAlone, isFalse);
  });
}
