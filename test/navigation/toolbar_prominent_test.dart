import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

import 'chrome_layout_test.dart' show duo, phone, window;

PrismToolbarItem _item(
  String label, {
  IconData symbol = CupertinoIcons.star,
  bool prominent = false,
  VoidCallback? onPressed,
  Color? foregroundColor,
  PrismToolbarPlacement placement = PrismToolbarPlacement.automatic,
}) => PrismToolbarItem(
  key: ValueKey(label),
  icon: Icon(symbol),
  label: label,
  prominent: prominent,
  foregroundColor: foregroundColor,
  placement: placement,
  onPressed: onPressed ?? () {},
);

final Finder _capsules = find.byWidgetPredicate(
  (widget) => widget is RawPrismSurface && widget.role == PrismRole.toolbar,
);

Finder _capsuleOf(String label) =>
    find.ancestor(of: find.bySemanticsLabel(label), matching: _capsules);

RawPrismSurface _surfaceOf(WidgetTester tester, String label) =>
    tester.widget<RawPrismSurface>(_capsuleOf(label));

Color? _tintOf(WidgetTester tester, String label) =>
    _surfaceOf(tester, label).glass?.tintColor;

Color? _iconColor(WidgetTester tester, IconData symbol) =>
    IconTheme.of(tester.element(find.byIcon(symbol))).color;

List<List<String>> _labels(List<PrismToolbarContent> segments) => [
  for (final segment in segments)
    switch (segment) {
      PrismToolbarGroup(:final items) => [for (final i in items) i.label],
      PrismToolbarItem(:final label) => ['custom:$label'],
      PrismToolbarSpacer() => ['spacer'],
    },
];

Widget _bar(
  List<PrismToolbarContent> content, {
  PrismThemeData theme = const PrismThemeData(),
  Axis axis = Axis.horizontal,
}) => CupertinoApp(
  home: PrismTheme(
    data: theme,
    child: Align(
      alignment: Alignment.topLeft,
      child: PrismToolbar(
        axis: axis,
        size: PrismToolbarSize.bottom,
        content: content,
      ),
    ),
  ),
);

void main() {
  group('one partition splits every group around a standalone item', () {
    test('loose items break into capsules around a prominent item', () {
      expect(
        _labels(
          prismToolbarSegments([
            _item('A'),
            _item('B'),
            _item('Done', prominent: true),
            _item('C'),
            const PrismToolbarItem.custom(child: SizedBox()),
            _item('D'),
          ]),
        ),
        [
          ['A', 'B'],
          ['Done'],
          ['C'],
          ['custom:'],
          ['D'],
        ],
      );
    });

    test('an explicit group splits and its parts keep its style', () {
      const style = PrismToolbarStyle(spacing: 20);
      const key = ValueKey('group');
      final segments = prismToolbarSegments([
        PrismToolbarGroup(
          key: key,
          style: style,
          items: [
            _item('A'),
            _item('Add', prominent: true),
            _item('B'),
            _item('C'),
          ],
        ),
        _item('D'),
      ]);
      expect(_labels(segments), [
        ['A'],
        ['Add'],
        ['B', 'C'],
        ['D'],
      ]);
      final groups = segments.cast<PrismToolbarGroup>();
      expect([for (final group in groups) group.key], [key, null, null, null]);
      expect(
        [for (final group in groups) group.style],
        [style, style, style, null],
      );
      expect(groups[1].surface, PrismToolbarSurface.prominent);
      expect(groups[2].surface, PrismToolbarSurface.shared);
    });

    test('groups without standalone items pass through unchanged', () {
      final group = PrismToolbarGroup(items: [_item('A'), _item('B')]);
      const empty = PrismToolbarGroup(items: []);
      expect(prismToolbarSegments([group, empty]), [group, empty]);
    });
  });

  testWidgets('a prominent item takes a lone tinted capsule between its '
      'neighbours, separated by the group gap', (tester) async {
    await tester.pumpWidget(
      _bar([
        _item('A'),
        _item('B', symbol: CupertinoIcons.share),
        _item('Done', symbol: CupertinoIcons.checkmark, prominent: true),
        _item('C', symbol: CupertinoIcons.trash),
      ]),
    );
    expect(_capsules, findsNWidgets(3));
    final shared = tester.getRect(_capsuleOf('A'));
    final done = tester.getRect(_capsuleOf('Done'));
    final trailing = tester.getRect(_capsuleOf('C'));
    expect(tester.getRect(_capsuleOf('B')), shared);
    expect(done.size, const Size(48, 48), reason: 'a lone circle');
    expect(done.left - shared.right, 12);
    expect(trailing.left - done.right, 12);
    expect(trailing.size, const Size(48, 48));
    expect(_tintOf(tester, 'A'), isNull);
    expect(_tintOf(tester, 'C'), isNull);
    expect(_tintOf(tester, 'Done'), PrismColors.light.blue);
    expect(
      _iconColor(tester, CupertinoIcons.checkmark),
      const Color(0xFFFFFFFF),
    );
    expect(_iconColor(tester, CupertinoIcons.share), const Color(0xFF000000));
  });

  testWidgets('PrismToolbar.group still splits around a prominent item', (
    tester,
  ) async {
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: PrismToolbar.group(
            items: [
              _item('A'),
              _item('Done', symbol: CupertinoIcons.checkmark, prominent: true),
            ],
          ),
        ),
      ),
    );
    expect(_capsules, findsNWidgets(2));
    expect(_tintOf(tester, 'Done'), isNotNull);
  });

  group('tint and foreground follow the prominent button defaults', () {
    const accent = Color(0xFFFF2D55);
    const buttonTint = Color(0xFF34C759);
    const buttonForeground = Color(0xFF111111);
    const toolbarForeground = Color(0xFF222222);
    const itemForeground = Color(0xFF333333);
    const glassTint = Color(0xFF5856D6);

    Future<(Color?, Color?)> resolve(
      WidgetTester tester,
      PrismThemeData theme, {
      Color? foregroundColor,
    }) async {
      await tester.pumpWidget(
        _bar([
          _item(
            'Done',
            symbol: CupertinoIcons.checkmark,
            prominent: true,
            foregroundColor: foregroundColor,
          ),
        ], theme: theme),
      );
      return (
        _tintOf(tester, 'Done'),
        _iconColor(tester, CupertinoIcons.checkmark),
      );
    }

    testWidgets('the theme accent tints the capsule', (tester) async {
      expect(await resolve(tester, const PrismThemeData(tint: accent)), (
        accent,
        const Color(0xFFFFFFFF),
      ));
    });

    testWidgets('a button theme tint and foreground win over the accent', (
      tester,
    ) async {
      expect(
        await resolve(
          tester,
          const PrismThemeData(
            tint: accent,
            button: PrismButtonStyle(
              tintColor: buttonTint,
              foregroundColor: buttonForeground,
            ),
          ),
        ),
        (buttonTint, buttonForeground),
      );
    });

    testWidgets('a toolbar style glass tint and foreground win next', (
      tester,
    ) async {
      expect(
        await resolve(
          tester,
          PrismThemeData(
            button: const PrismButtonStyle(
              tintColor: buttonTint,
              foregroundColor: buttonForeground,
            ),
            toolbar: PrismToolbarStyle(
              glass: PrismGlass.regular.tint(glassTint),
              foregroundColor: toolbarForeground,
            ),
          ),
        ),
        (glassTint, toolbarForeground),
      );
    });

    testWidgets('an item foreground wins over every default', (tester) async {
      expect(
        await resolve(
          tester,
          const PrismThemeData(
            toolbar: PrismToolbarStyle(foregroundColor: toolbarForeground),
          ),
          foregroundColor: itemForeground,
        ),
        (PrismColors.light.blue, itemForeground),
      );
    });

    testWidgets('a disabled prominent item draws the disabled glass', (
      tester,
    ) async {
      await tester.pumpWidget(
        _bar([
          const PrismToolbarItem(
            icon: Icon(CupertinoIcons.checkmark),
            label: 'Done',
            prominent: true,
            onPressed: null,
          ),
        ]),
      );
      expect(_surfaceOf(tester, 'Done').disabledProminent, isTrue);
      expect(
        _iconColor(tester, CupertinoIcons.checkmark),
        PrismColors.light.disabledLabel,
      );
    });
  });

  testWidgets('a prominent capsule never splits out of a neighbour of '
      'different glass', (tester) async {
    PrismGroupData? groupWhileEntering(String label) =>
        PrismGroupScope.of(tester.element(_capsuleOf(label)));

    for (final prominent in [false, true]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _bar([
          PrismToolbarGroup(items: [_item('A')]),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _bar([
          PrismToolbarGroup(items: [_item('A')]),
          _item('Add', symbol: CupertinoIcons.plus, prominent: prominent),
        ]),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        groupWhileEntering('Add'),
        prominent ? isNull : isNotNull,
        reason: prominent
            ? 'it materializes on its own glass'
            : 'a regular capsule splits from its neighbour',
      );
      await tester.pumpAndSettle();
      expect(groupWhileEntering('Add'), isNotNull);
    }
  });

  group(
    'every scaffold placement gives the prominent item its own capsule',
    () {
      Widget app(PrismToolbarPlacement placement) => CupertinoApp(
        home: PrismScaffold(
          title: const Text('Edit'),
          toolbar: [
            _item('Share', symbol: CupertinoIcons.share, placement: placement),
            _item(
              'Done',
              symbol: CupertinoIcons.checkmark,
              prominent: true,
              placement: placement,
            ),
            _item('Trash', symbol: CupertinoIcons.trash, placement: placement),
          ],
          body: const SizedBox.expand(),
        ),
      );

      void expectSplit(WidgetTester tester, Axis axis) {
        final share = tester.getRect(_capsuleOf('Share'));
        final done = tester.getRect(_capsuleOf('Done'));
        final trash = tester.getRect(_capsuleOf('Trash'));
        expect(_tintOf(tester, 'Done'), isNotNull);
        expect(_tintOf(tester, 'Share'), isNull);
        expect(done.width, done.height, reason: 'a lone circle');
        final gap = axis == Axis.horizontal
            ? (done.left - share.right, trash.left - done.right)
            : (done.top - share.bottom, trash.top - done.bottom);
        expect(gap, (12, 12));
      }

      testWidgets('top trailing', (tester) async {
        window(tester, phone);
        await tester.pumpWidget(app(PrismToolbarPlacement.topTrailing));
        await tester.pumpAndSettle();
        expectSplit(tester, Axis.horizontal);
      });

      testWidgets('bottom', (tester) async {
        window(tester, phone);
        await tester.pumpWidget(app(PrismToolbarPlacement.bottomTrailing));
        await tester.pumpAndSettle();
        expect(tester.getRect(_capsuleOf('Done')).top, greaterThan(874 - 120));
        expectSplit(tester, Axis.horizontal);
      });

      testWidgets('rail', (tester) async {
        window(tester, duo);
        await tester.pumpWidget(app(PrismToolbarPlacement.topTrailing));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(_capsuleOf('Done')).left,
          greaterThanOrEqualTo(394),
        );
        expectSplit(tester, Axis.vertical);
      });
    },
  );

  test('prominent takes part in item equality', () {
    final a = _item('Done', prominent: true);
    final b = PrismToolbarItem(
      key: a.key,
      icon: a.icon,
      label: a.label,
      prominent: true,
      onPressed: a.onPressed,
    );
    final c = PrismToolbarItem(
      key: a.key,
      icon: a.icon,
      label: a.label,
      onPressed: a.onPressed,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(c));
    expect(a.standsAlone, isTrue);
    expect(c.standsAlone, isFalse);
  });
}
