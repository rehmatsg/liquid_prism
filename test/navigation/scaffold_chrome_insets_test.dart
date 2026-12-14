import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/view.dart';

void main() {
  testWidgets(
    'chromeInsetsOf exposes applied insets to slivers and rebuilds on change',
    (tester) async {
      phone(tester);
      final reads = <EdgeInsets>[];
      final mediaPads = <EdgeInsets>[];
      final sliver = _ChromeInsetSliver(
        onBuild: (insets, media) {
          reads.add(insets);
          mediaPads.add(media);
        },
      );

      Widget page({
        double bottomHeight = 50,
        double? accessoryHeight,
        PrismChromePlacement? placement,
      }) => CupertinoApp(
        home: PrismScaffold(
          title: const Text('Library'),
          placement: placement,
          accessory: accessoryHeight == null
              ? null
              : PreferredSize(
                  preferredSize: Size.fromHeight(accessoryHeight),
                  child: const SizedBox.expand(),
                ),
          bottomBar: SizedBox(height: bottomHeight, width: double.infinity),
          slivers: [sliver],
        ),
      );

      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      expect(mediaPads.last, EdgeInsets.zero);
      final initial = reads.last;
      expect(initial.top, greaterThan(62));
      expect(initial.bottom, greaterThanOrEqualTo(34 + 50));
      expect(initial.left, 0);
      expect(initial.right, 0);
      final initialBuilds = reads.length;

      await tester.pumpWidget(page(bottomHeight: 90, accessoryHeight: 40));
      await tester.pumpAndSettle();
      expect(reads.length, greaterThan(initialBuilds));
      expect(reads.last.top, closeTo(initial.top + 40, .01));
      expect(reads.last.bottom, closeTo(initial.bottom + 40, .01));
      final afterBarBuilds = reads.length;

      window(tester, duo);
      await tester.pumpWidget(page(bottomHeight: 90, accessoryHeight: 40));
      await tester.pumpAndSettle();
      expect(reads.length, greaterThan(afterBarBuilds));
      expect(reads.last.right, 84);
      final afterRailBuilds = reads.length;

      window(tester, iPhone, keyboard: 300);
      await tester.pumpWidget(page(bottomHeight: 90, accessoryHeight: 40));
      await tester.pumpAndSettle();
      expect(reads.length, greaterThan(afterRailBuilds));
      expect(reads.last.right, 0);
      expect(reads.last.bottom, greaterThanOrEqualTo(300 + 90));
    },
  );

  testWidgets(
    'chromeInsetsOf stays readable inside a body ListView that strips padding',
    (tester) async {
      phone(tester);
      EdgeInsets? read;
      EdgeInsets? mediaPad;
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Feed'),
            bottomBar: const SizedBox(height: 50, width: double.infinity),
            body: ListView(
              children: [
                Builder(
                  builder: (context) {
                    read = PrismScaffold.chromeInsetsOf(context);
                    mediaPad = MediaQuery.paddingOf(context);
                    return const SizedBox(height: 40);
                  },
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(mediaPad, EdgeInsets.zero);
      expect(read!.top, greaterThan(62));
      expect(read!.bottom, greaterThanOrEqualTo(34 + 50));
    },
  );

  testWidgets(
    'chromeInsetsOf returns zero outside a scaffold and inside a chrome scope',
    (tester) async {
      phone(tester);
      EdgeInsets? outside;
      EdgeInsets? scoped;
      await tester.pumpWidget(
        CupertinoApp(
          home: Column(
            children: [
              Builder(
                builder: (context) {
                  outside = PrismScaffold.chromeInsetsOf(context);
                  return const SizedBox.shrink();
                },
              ),
              Expanded(
                child: PrismScaffold(
                  title: const Text('Host'),
                  bottomBar: const SizedBox(height: 44, width: double.infinity),
                  body: PrismSystemChromeScope(
                    child: Builder(
                      builder: (context) {
                        scoped = PrismScaffold.chromeInsetsOf(context);
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(outside, EdgeInsets.zero);
      expect(scoped, EdgeInsets.zero);
    },
  );
}

class _ChromeInsetSliver extends StatelessWidget {
  const new({required this.onBuild});

  final void Function(EdgeInsets insets, EdgeInsets media) onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild(
      PrismScaffold.chromeInsetsOf(context),
      MediaQuery.paddingOf(context),
    );
    return const SliverToBoxAdapter(child: SizedBox(height: 40));
  }
}
