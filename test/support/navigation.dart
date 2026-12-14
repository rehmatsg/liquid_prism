import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

const tabLabels = ['Home', 'Library', 'Browse', 'Settings'];
const minimizedTabKey = ValueKey<String>('tab-minimized');
const prominentTabKey = ValueKey<String>('tab-prominent');
const searchTabKey = ValueKey<String>('tab-search');
const tabSearchFieldKey = ValueKey<String>('tab-search-field');
const tabSearchCloseKey = ValueKey<String>('tab-search-close');

PrismTab sizedTab(
  String label, {
  PrismTabRole? role,
  bool selectedIcon = false,
}) => PrismTab(
  label: label,
  icon: SizedBox(key: ValueKey('icon-$label'), width: 25, height: 25),
  selectedIcon: selectedIcon
      ? SizedBox(key: ValueKey('selected-$label'), width: 25, height: 25)
      : null,
  role: role,
);

List<PrismTab> sizedTabs({
  bool prominent = false,
  bool search = false,
  bool selectedIcons = false,
}) => [
  for (final label in tabLabels) sizedTab(label, selectedIcon: selectedIcons),
  if (search)
    sizedTab('Search', role: PrismTabRole.search, selectedIcon: selectedIcons),
  if (prominent)
    sizedTab('Add', role: PrismTabRole.prominent, selectedIcon: selectedIcons),
];

Finder tabBarHousing() => find.byWidgetPredicate(
  (w) =>
      w is RawPrismSurface &&
      w.role == PrismRole.tabBar &&
      w.shape != PrismShape.circle,
);

Finder flyingHero(Object tag) => find.byElementPredicate((element) {
  final widget = element.widget;
  if (widget is! Hero || widget.tag != tag) return false;
  var enabled = true;
  element.visitAncestorElements((ancestor) {
    final mode = ancestor.widget;
    if (mode is HeroMode && !mode.enabled) enabled = false;
    return enabled;
  });
  return enabled;
});

List<String> semanticsTraversal(WidgetTester tester) {
  final labels = <String>[];
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    node
        .debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)
        .forEach(visit);
  }

  visit(
    tester
        .renderObject(find.byType(PrismTabBar))
        .owner!
        .semanticsOwner!
        .rootSemanticsNode!,
  );
  return labels;
}

List<Widget> rows([int count = 60]) => [
  SliverList.builder(
    itemCount: count,
    itemBuilder: (context, i) =>
        SizedBox(height: 50, child: Text('Row $i', key: ValueKey('row$i'))),
  ),
];

Rect rectOf(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(ValueKey(key)));

Future<void> finishRefresh(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

double contentPresence(WidgetTester tester, Finder icon) => tester
    .widget<PrismContentPresence>(
      find
          .ancestor(of: icon, matching: find.byType(PrismContentPresence))
          .first,
    )
    .presence
    .clamp(0.0, 1.0);

Widget navigationBarPage({
  required bool sliver,
  required ScrollController scroll,
  required PrismNavigationBarStyle style,
  bool large = false,
  bool rtl = false,
  bool reduceMotion = false,
  bool scrollEdge = true,
  FocusNode? focus,
  PreferredSizeWidget? accessory,
  Widget? title,
  Widget? header,
}) => CupertinoApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        child: sliver
            ? CustomScrollView(
                controller: scroll,
                slivers: [
                  PrismSliverAppBar(
                    navigationBarStyle: style,
                    scrollEdge: scrollEdge,
                    accessory: accessory,
                    title: title ?? const Text('Inline'),
                    largeTitle: large ? const Text('Large') : null,
                    leading: PrismButton(
                      label: 'Back',
                      focusNode: focus,
                      onPressed: () {},
                    ),
                  ),
                  ...rows(),
                ],
              )
            : PrismScaffold(
                navigationBarStyle: style,
                scrollEdge: scrollEdge,
                accessory: accessory,
                title: title ?? const Text('Inline'),
                header: header,
                largeTitle: large ? const Text('Large') : null,
                leading: PrismButton(
                  label: 'Back',
                  focusNode: focus,
                  onPressed: () {},
                ),
                scrollController: scroll,
                slivers: rows(),
              ),
      ),
    ),
  ),
);
