import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../support/view.dart';

void main() {
  double edge(WidgetTester tester) => tester
      .widget<PrismScrollEdge>(
        find.byWidgetPredicate(
          (widget) => widget is PrismScrollEdge && widget.edge == PrismEdge.top,
        ),
      )
      .progress;

  Widget list(ScrollController controller, String name) => ListView.builder(
    controller: controller,
    physics: const AlwaysScrollableScrollPhysics(),
    itemCount: 60,
    itemBuilder: (context, index) =>
        SizedBox(height: 44, child: Text('$name $index')),
  );

  Future<({List<ScrollController> lists, ValueNotifier<int> active})> pumpPager(
    WidgetTester tester, {
    bool insideAnotherSource = false,
  }) async {
    final lists = [ScrollController(), ScrollController()];
    final active = ValueNotifier(0);
    final pages = PageController();
    for (final disposable in [...lists, active, pages]) {
      addTearDown(disposable.dispose);
    }
    final page = PrismScaffold(
      title: const Text('Library'),
      body: ValueListenableBuilder<int>(
        valueListenable: active,
        builder: (context, selected, _) => PageView(
          controller: pages,
          allowImplicitScrolling: true,
          children: [
            for (final (index, name) in ['Songs', 'Albums'].indexed)
              _KeepAlive(
                child: PrismScrollSource(
                  active: index == selected,
                  child: list(lists[index], name),
                ),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      CupertinoApp(
        home: insideAnotherSource
            ? PrismScaffold(body: PrismScrollSource(active: true, child: page))
            : page,
      ),
    );
    return (lists: lists, active: active);
  }

  testWidgets('an inactive source never moves the scroll edge, and the '
      'active one drives it from inside a page view', (tester) async {
    phone(tester);
    final (:lists, :active) = await pumpPager(tester);

    lists[1].jumpTo(400);
    await tester.pumpAndSettle();
    expect(edge(tester), 0);

    lists[0].jumpTo(400);
    await tester.pumpAndSettle();
    expect(edge(tester), greaterThan(0));
  }, variant: iOS);

  for (final nested in [false, true]) {
    testWidgets('activating a source takes its position without a scroll'
        '${nested ? ', in a scaffold inside another source' : ''}', (
      tester,
    ) async {
      phone(tester);
      final (:lists, :active) = await pumpPager(
        tester,
        insideAnotherSource: nested,
      );

      lists[1].jumpTo(400);
      await tester.pumpAndSettle();
      expect(edge(tester), 0);

      active.value = 1;
      await tester.pumpAndSettle();
      expect(edge(tester), greaterThan(0));

      active.value = 0;
      await tester.pumpAndSettle();
      expect(edge(tester), 0);
    }, variant: iOS);
  }

  testWidgets('only the active source pulls to refresh', (tester) async {
    phone(tester);
    var refreshed = 0;
    final lists = [ScrollController(), ScrollController()];
    for (final controller in lists) {
      addTearDown(controller.dispose);
    }
    await tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          title: const Text('Library'),
          onRefresh: () async => refreshed++,
          body: Row(
            children: [
              for (final (index, name) in ['Songs', 'Albums'].indexed)
                Expanded(
                  child: PrismScrollSource(
                    active: index == 0,
                    child: list(lists[index], name),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    await tester.drag(find.text('Albums 2'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshed, 0);

    await tester.drag(find.text('Songs 2'), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(refreshed, 1);
  }, variant: iOS);
}

class _KeepAlive extends StatefulWidget {
  const new({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
