import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'scaffold_slivers_test.dart' show phone, rectOf, rows;

PrismToolbarItem _item(String label) => PrismToolbarItem(
  icon: const Icon(CupertinoIcons.star),
  label: label,
  onPressed: () {},
);

Widget _bar({
  required bool sliver,
  required bool rtl,
  Widget? leading,
  Widget? title,
  Widget? trailing,
  List<PrismToolbarContent> toolbar = const [],
  PrismNavigationBarStyle? style,
}) => CupertinoApp(
  home: Directionality(
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    child: sliver
        ? CustomScrollView(
            slivers: [
              PrismSliverAppBar(
                leading: leading,
                title: title,
                trailing: trailing,
                toolbar: toolbar,
                navigationBarStyle: style,
              ),
              ...rows(),
            ],
          )
        : PrismScaffold(
            leading: leading,
            title: title,
            trailing: trailing,
            toolbar: toolbar,
            navigationBarStyle: style,
            slivers: rows(),
          ),
  ),
);

void main() {
  for (final sliver in [false, true]) {
    for (final rtl in [false, true]) {
      final name = '${sliver ? 'sliver bar' : 'scaffold'}, rtl: $rtl';
      testWidgets('a wide leading widget stops before the toolbar ($name)', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,

            leading: const SizedBox(
              key: ValueKey('switcher'),
              width: double.infinity,
              height: 36,
            ),
            trailing: const SizedBox(
              key: ValueKey('pill'),
              width: 60,
              height: 30,
            ),
            toolbar: [_item('Preferences')],
          ),
        );
        await tester.pumpAndSettle();
        final leading = rectOf(tester, 'switcher');
        final pill = rectOf(tester, 'pill');
        if (rtl) {
          expect(leading.right, 402 - 16);
          expect(leading.left, pill.right + 12);
        } else {
          expect(leading.left, 16);
          expect(leading.right, pill.left - 12);
        }
      });

      testWidgets('content padding bounds a wide leading widget ($name)', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            style: const PrismNavigationBarStyle(
              contentPadding: EdgeInsets.symmetric(horizontal: 30),
            ),
            leading: const SizedBox(
              key: ValueKey('switcher'),
              width: double.infinity,
              height: 36,
            ),
            trailing: const SizedBox(
              key: ValueKey('pill'),
              width: 60,
              height: 30,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final leading = rectOf(tester, 'switcher');
        final pill = rectOf(tester, 'pill');
        if (rtl) {
          expect(leading.right, 402 - 30 - 16);
          expect(pill.left, 30 + 16);
          expect(leading.left, pill.right + 12);
        } else {
          expect(leading.left, 30 + 16);
          expect(pill.right, 402 - 30 - 16);
          expect(leading.right, pill.left - 12);
        }
      });

      testWidgets('a title without a gutter starts at the padding ($name)', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            style: const PrismNavigationBarStyle(
              gutter: 0,
              titleAlignment: PrismTitleAlignment.leading,
              contentPadding: EdgeInsets.symmetric(horizontal: 10),
            ),
            title: const Text('Inbox', key: ValueKey('title')),
          ),
        );
        await tester.pumpAndSettle();
        final title = rectOf(tester, 'title');
        if (rtl) {
          expect(title.right, 402 - 10);
        } else {
          expect(title.left, 10);
        }
      });

      testWidgets(
        'a squeezed centred title takes the room beside the leading ($name)',
        (tester) async {
          phone(tester);
          await tester.pumpWidget(
            _bar(
              sliver: sliver,
              rtl: rtl,
              style: const PrismNavigationBarStyle(
                titleAlignment: PrismTitleAlignment.center,
              ),
              leading: const SizedBox(
                key: ValueKey('switcher'),
                width: 160,
                height: 36,
              ),
              title: const Text(
                'A title far too long to centre',
                key: ValueKey('title'),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final leading = rectOf(tester, 'switcher');
          final title = rectOf(tester, 'title');
          if (rtl) {
            expect(title.right, leading.left - 12);
            expect(title.left, 16);
          } else {
            expect(title.left, leading.right + 12);
            expect(title.right, 402 - 16);
          }
        },
      );

      testWidgets('an empty trailing widget reserves no room ($name)', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            style: const PrismNavigationBarStyle(
              titleAlignment: PrismTitleAlignment.leading,
            ),
            title: const Text(
              'A title long enough to fill the whole row',
              key: ValueKey('title'),
            ),
            trailing: const SizedBox.shrink(),
          ),
        );
        await tester.pumpAndSettle();
        final title = rectOf(tester, 'title');
        expect(title.left, 16);
        expect(title.right, 402 - 16);
      });

      testWidgets('a control taller than the row hangs from its top ($name)', (
        tester,
      ) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            trailing: const SizedBox(
              key: ValueKey('pill'),
              width: 60,
              height: 60,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(rectOf(tester, 'pill').top, 62);
      });

      testWidgets('controls centre in the control row ($name)', (tester) async {
        phone(tester);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            style: const PrismNavigationBarStyle(
              contentPadding: EdgeInsets.only(bottom: 20),
            ),
            title: const Text('Inbox'),
            toolbar: [_item('Save')],
          ),
        );
        await tester.pumpAndSettle();
        final toolbar = tester.getRect(find.byType(PrismToolbar));
        expect(toolbar.center.dy, 62 + 44 / 2);
      });

      testWidgets('a two-line title fits the row at large text ($name)', (
        tester,
      ) async {
        phone(tester);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: rtl,
            title: const Column(
              key: ValueKey('title'),
              mainAxisSize: MainAxisSize.min,
              children: [Text('Product Engineer'), Text('Acme')],
            ),
            toolbar: [_item('Save')],
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final title = rectOf(tester, 'title');
        final toolbar = tester.getRect(find.byType(PrismToolbar));

        const row = 17 * 2 * 1.2 + 8;
        expect(title.height, lessThanOrEqualTo(row + .01));
        expect(title.center.dy, closeTo(62 + row / 2, .01));
        expect(toolbar.center.dy, closeTo(62 + row / 2, .01));
      });
    }
  }

  for (final sliver in [false, true]) {
    testWidgets(
      'a text item stops at the rail (${sliver ? 'sliver bar' : 'scaffold'})',
      (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(466, 678)
          ..padding = const FakeViewPadding(right: 84, bottom: 34)
          ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _bar(
            sliver: sliver,
            rtl: false,
            title: const Text('Inbox'),
            toolbar: [PrismToolbarItem(label: 'Edit', onPressed: () {})],
          ),
        );
        await tester.pumpAndSettle();
        final toolbar = find.ancestor(
          of: find.text('Edit'),
          matching: find.byType(PrismToolbar),
        );
        expect(tester.getRect(toolbar).right, 466 - 84);
      },
    );
  }

  testWidgets('a title that fits keeps its size', (tester) async {
    phone(tester);
    await tester.pumpWidget(
      _bar(
        sliver: false,
        rtl: false,
        title: const Text('Inbox', key: ValueKey('title')),
      ),
    );
    await tester.pumpAndSettle();
    final text = tester.getSize(find.text('Inbox'));
    expect(rectOf(tester, 'title').size, text);
  });
}
