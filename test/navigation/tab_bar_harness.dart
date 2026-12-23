import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

Widget tabBarHost(
  Widget child, {
  TextDirection direction = TextDirection.ltr,
  bool reduceMotion = false,
  Brightness? brightness,
}) => Directionality(
  textDirection: direction,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: PrismTheme(
      brightness: brightness,
      child: Center(
        child: SizedBox(width: 500, height: 500, child: Center(child: child)),
      ),
    ),
  ),
);

/// Owns the selection of a tab bar that minimizes and restores.
class MinimizableBar extends StatefulWidget {
  const new({
    super.key,
    required this.tabs,
    this.selected = 0,
    this.minimized = false,
    this.style,
    this.axis,
    this.restores = true,
  });

  final List<PrismTab> tabs;
  final int selected;
  final bool minimized;
  final PrismTabBarStyle? style;
  final Axis? axis;
  final bool restores;

  @override
  State<MinimizableBar> createState() => MinimizableBarState();
}

class MinimizableBarState extends State<MinimizableBar> {
  late int selected = widget.selected;
  late bool minimized = widget.minimized;
  final selections = <int>[];
  int expands = 0;

  void select(int index) => setState(() => selected = index);

  void minimize(bool value) => setState(() => minimized = value);

  @override
  Widget build(BuildContext context) => PrismTabBar(
    tabs: widget.tabs,
    selectedIndex: selected,
    axis: widget.axis,
    style: widget.style,
    minimized: minimized,
    onExpand: () {
      expands++;
      if (widget.restores) setState(() => minimized = false);
    },
    onSelected: (index) {
      selections.add(index);
      setState(() => selected = index);
    },
  );
}

MinimizableBarState barState(WidgetTester tester) =>
    tester.state<MinimizableBarState>(find.byType(MinimizableBar));
