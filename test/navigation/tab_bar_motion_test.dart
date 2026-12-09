import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_selection.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
const _labels = ['Home', 'Library', 'Browse', 'Settings'];
const _minimizedKey = ValueKey<String>('tab-minimized');
const _prominentKey = ValueKey<String>('tab-prominent');
const _searchKey = ValueKey<String>('tab-search');
const _fieldKey = ValueKey<String>('tab-search-field');
const _closeKey = ValueKey<String>('tab-search-close');
const _report = bool.fromEnvironment('PRISM_MOTION_REPORT');

const _minimizeSize = <(double, double)>[
  (0.0316, 0.2789),
  (0.0484, 0.4359),
  (0.0649, 0.5778),
  (0.0816, 0.6980),
  (0.0983, 0.7947),
  (0.1150, 0.8690),
  (0.1317, 0.9236),
  (0.1483, 0.9619),
  (0.1649, 0.9873),
  (0.1816, 1.0030),
  (0.1983, 1.0117),
  (0.2149, 1.0156),
  (0.2318, 1.0164),
  (0.2483, 1.0154),
  (0.2650, 1.0133),
  (0.2816, 1.0109),
  (0.2983, 1.0086),
  (0.3149, 1.0064),
  (0.3315, 1.0046),
  (0.3483, 1.0031),
  (0.3649, 1.0020),
  (0.3816, 1.0012),
  (0.3983, 1.0006),
  (0.4151, 1.0002),
  (0.4319, 1.0000),
  (0.4489, 0.9998),
  (0.4652, 0.9998),
  (0.4820, 0.9998),
];

const _minimizeCentre = <(double, double)>[
  (0.0310, 0.2713),
  (0.0478, 0.4212),
  (0.0643, 0.5562),
  (0.0810, 0.6708),
  (0.0977, 0.7640),
  (0.1144, 0.8368),
  (0.1311, 0.8919),
  (0.1477, 0.9322),
  (0.1643, 0.9608),
  (0.1810, 0.9802),
  (0.1977, 0.9929),
  (0.2143, 1.0007),
  (0.2312, 1.0050),
  (0.2477, 1.0071),
  (0.2644, 1.0076),
  (0.2810, 1.0072),
  (0.2977, 1.0063),
  (0.3143, 1.0052),
  (0.3309, 1.0041),
  (0.3477, 1.0031),
  (0.3643, 1.0022),
  (0.3810, 1.0015),
  (0.3977, 1.0010),
  (0.4145, 1.0006),
  (0.4313, 1.0003),
  (0.4483, 1.0001),
  (0.4646, 1.0000),
  (0.4814, 0.9999),
];

const _minimizeItems = <(double, double)>[
  (0.0316, 0.7211),
  (0.0484, 0.5641),
  (0.0649, 0.4222),
  (0.0816, 0.3020),
  (0.0983, 0.2053),
  (0.1150, 0.1310),
  (0.1317, 0.0764),
  (0.1483, 0.0381),
  (0.1649, 0.0127),
  (0.1816, -0.0030),
  (0.1983, -0.0117),
  (0.2149, -0.0156),
  (0.2318, -0.0164),
  (0.2483, -0.0154),
  (0.2650, -0.0133),
  (0.2816, -0.0109),
  (0.2983, -0.0086),
  (0.3149, -0.0064),
  (0.3315, -0.0046),
];

const _restoreSize = <(double, double)>[
  (0.0293, 0.2604),
  (0.0460, 0.4184),
  (0.0626, 0.5625),
  (0.0793, 0.6854),
  (0.0960, 0.7847),
  (0.1126, 0.8615),
  (0.1293, 0.9182),
  (0.1460, 0.9582),
  (0.1626, 0.9849),
  (0.1793, 1.0016),
  (0.1960, 1.0110),
  (0.2127, 1.0154),
  (0.2293, 1.0165),
  (0.2460, 1.0155),
  (0.2627, 1.0136),
  (0.2794, 1.0112),
  (0.2960, 1.0088),
  (0.3126, 1.0066),
  (0.3293, 1.0048),
  (0.3460, 1.0033),
  (0.3627, 1.0021),
  (0.3793, 1.0012),
  (0.3960, 1.0006),
  (0.4127, 1.0002),
  (0.4293, 1.0000),
  (0.4460, 0.9998),
  (0.4627, 0.9998),
  (0.4793, 0.9998),
  (0.4960, 0.9998),
];

const _restoreCentre = <(double, double)>[
  (0.0293, 0.2604),
  (0.0460, 0.4184),
  (0.0626, 0.5625),
  (0.0793, 0.6854),
  (0.0960, 0.7847),
  (0.1126, 0.8615),
  (0.1293, 0.9182),
  (0.1460, 0.9582),
  (0.1626, 0.9849),
  (0.1793, 1.0016),
  (0.1960, 1.0110),
  (0.2127, 1.0154),
  (0.2293, 1.0165),
  (0.2460, 1.0155),
  (0.2627, 1.0136),
  (0.2794, 1.0112),
  (0.2960, 1.0088),
  (0.3126, 1.0066),
  (0.3293, 1.0048),
  (0.3460, 1.0033),
  (0.3627, 1.0021),
  (0.3793, 1.0012),
  (0.3960, 1.0006),
  (0.4127, 1.0002),
  (0.4293, 1.0000),
  (0.4460, 0.9998),
  (0.4627, 0.9998),
  (0.4793, 0.9998),
  (0.4960, 0.9998),
];

const _press = <(double, double)>[
  (0.0300, 1.0629),
  (0.0467, 1.1256),
  (0.0633, 1.1894),
  (0.0799, 1.2459),
  (0.0966, 1.2911),
  (0.1133, 1.3237),
  (0.1299, 1.3447),
  (0.1467, 1.3561),
  (0.1633, 1.3601),
  (0.1800, 1.3593),
  (0.1967, 1.3555),
  (0.2134, 1.3505),
  (0.2300, 1.3453),
  (0.2466, 1.3407),
  (0.2634, 1.3370),
  (0.2800, 1.3343),
  (0.2967, 1.3325),
  (0.3133, 1.3315),
  (0.3300, 1.3312),
  (0.3467, 1.3312),
  (0.3633, 1.3315),
  (0.3801, 1.3319),
  (0.3968, 1.3323),
  (0.4135, 1.3327),
  (0.4302, 1.3333),
  (0.4469, 1.3333),
  (0.4635, 1.3333),
  (0.4802, 1.3333),
  (0.4968, 1.3333),
];

const _pressCarry = <(double, double)>[
  (0.0286, 1.2492),
  (0.0453, 1.1964),
  (0.0619, 1.1481),
  (0.0786, 1.1067),
  (0.0953, 1.0732),
  (0.1119, 1.0473),
  (0.1286, 1.0281),
  (0.1453, 1.0145),
  (0.1619, 1.0054),
  (0.1786, 0.9997),
  (0.1953, 0.9964),
  (0.2119, 0.9949),
  (0.2286, 0.9945),
  (0.2453, 0.9948),
  (0.2620, 0.9954),
  (0.2786, 0.9962),
  (0.2953, 0.9970),
  (0.3120, 0.9978),
  (0.3286, 0.9984),
  (0.3453, 0.9989),
  (0.3620, 0.9993),
  (0.3786, 0.9996),
  (0.3953, 1.0000),
  (0.4119, 1.0000),
  (0.4286, 1.0000),
  (0.4453, 1.0000),
  (0.4619, 1.0000),
  (0.4786, 1.0000),
  (0.4953, 1.0000),
];

const _prominentScale = <(double, double)>[
  (0.0085, 1.0000),
  (0.0252, 1.0266),
  (0.0672, 1.1680),
  (0.0918, 1.2079),
  (0.1251, 1.2391),
  (0.1418, 1.2294),
  (0.1584, 1.2073),
  (0.1751, 1.1762),
  (0.1918, 1.1398),
  (0.2084, 1.1012),
  (0.2251, 1.0633),
  (0.2418, 1.0282),
  (0.2584, 0.9976),
  (0.2751, 0.9726),
  (0.2918, 0.9537),
  (0.3084, 0.9411),
  (0.3251, 0.9344),
  (0.3418, 0.9329),
  (0.3584, 0.9359),
  (0.3751, 0.9423),
  (0.3918, 0.9511),
  (0.4084, 0.9614),
  (0.4251, 0.9722),
  (0.4418, 0.9828),
  (0.4584, 0.9926),
  (0.4751, 1.0011),
  (0.4918, 1.0080),
  (0.5084, 1.0132),
  (0.5251, 1.0167),
  (0.5418, 1.0185),
  (0.5584, 1.0188),
  (0.5751, 1.0179),
  (0.5918, 1.0161),
  (0.6084, 1.0136),
  (0.6251, 1.0107),
  (0.6418, 1.0076),
  (0.6584, 1.0047),
  (0.6751, 1.0019),
  (0.6918, 1.0000),
  (0.7084, 0.9977),
  (0.7251, 0.9962),
  (0.7418, 0.9953),
  (0.7584, 0.9948),
  (0.7751, 0.9947),
  (0.7918, 0.9950),
];

const _pillOut = <(double, double)>[
  (0.0162, 0.9917),
  (0.0495, 0.9197),
  (0.0662, 0.8548),
  (0.0828, 0.7709),
  (0.0995, 0.6710),
  (0.1162, 0.5597),
  (0.1328, 0.4459),
  (0.1495, 0.3344),
  (0.1662, 0.2344),
  (0.1828, 0.1496),
  (0.1995, 0.0832),
  (0.2162, 0.0361),
  (0.2328, 0.0092),
  (0.2495, 0.0000),
];

const _keyboardLead = <(double, double)>[(0.0089, 4.53), (0.0255, 30.17)];

const _searchRise = <(double, double, double, double)>[
  (0.0422, 750.21, 75.59, 301.25),
  (0.0755, 672.68, 55.45, 326.54),
  (0.0922, 637.62, 46.34, 337.96),
  (0.1089, 607.37, 38.48, 347.82),
  (0.1256, 582.12, 31.93, 356.03),
  (0.1422, 561.57, 26.59, 362.72),
  (0.1589, 545.12, 22.32, 368.07),
  (0.1755, 532.16, 18.95, 372.29),
  (0.1922, 522.05, 16.32, 375.58),
  (0.2089, 514.24, 14.29, 378.12),
  (0.2256, 508.24, 12.74, 380.07),
  (0.2422, 503.68, 11.55, 381.55),
  (0.2589, 500.22, 10.65, 382.68),
  (0.2756, 497.61, 9.98, 383.53),
  (0.2922, 495.65, 9.47, 384.16),
  (0.3089, 494.19, 9.09, 384.64),
  (0.3256, 493.10, 8.80, 384.99),
  (0.3422, 492.28, 8.59, 385.26),
  (0.3589, 491.68, 8.44, 385.45),
  (0.3755, 491.24, 8.32, 385.60),
  (0.4922, 490.00, 8.00, 386.00),
  (0.5255, 490.00, 8.00, 386.00),
  (0.5422, 490.00, 8.00, 386.00),
  (0.5589, 490.00, 8.00, 386.00),
  (0.5755, 490.00, 8.00, 386.00),
  (0.5922, 490.00, 8.00, 386.00),
  (0.6089, 490.00, 8.00, 386.00),
];

PrismTab _tab(String label, {PrismTabRole? role}) => PrismTab(
  label: label,
  icon: SizedBox(key: ValueKey('icon-$label'), width: 25, height: 25),
  role: role,
);

List<PrismTab> _tabs({bool prominent = false, bool search = false}) => [
  for (final label in _labels) _tab(label),
  if (search) _tab('Search', role: PrismTabRole.search),
  if (prominent) _tab('Add', role: PrismTabRole.prominent),
];

Finder _housing() => find.byWidgetPredicate(
  (w) =>
      w is RawPrismSurface &&
      w.role == PrismRole.tabBar &&
      w.shape != PrismShape.circle,
);

class _Bar extends StatefulWidget {
  const new({required this.tabs, super.key});

  final List<PrismTab> tabs;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  int selected = 0;
  bool minimized = false;

  void minimize(bool value) => setState(() => minimized = value);

  @override
  Widget build(BuildContext context) => PrismTabBar(
    tabs: widget.tabs,
    selectedIndex: selected,
    minimized: minimized,
    onExpand: () => setState(() => minimized = false),
    onSelected: (index) => setState(() => selected = index),
  );
}

Widget _host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(),
    child: PrismTheme(
      child: Center(
        child: SizedBox(width: 500, height: 500, child: Center(child: child)),
      ),
    ),
  ),
);

_BarState _bar(WidgetTester tester) =>
    tester.state<_BarState>(find.byType(_Bar));

Future<List<double>> _sample(
  WidgetTester tester,
  Iterable<double> times,
  double Function() read,
) async {
  var now = 0.0;
  final values = <double>[];
  for (final time in times) {
    if (time > now) {
      await tester.pump(Duration(microseconds: ((time - now) * 1e6).round()));
      now = time;
    }
    values.add(read());
  }
  return values;
}

double _compare(
  String name,
  List<(double, double)> native,
  List<double> prism, {
  required double tolerance,
  double scale = 1,
}) {
  var worst = 0.0;
  var at = 0.0;
  for (var i = 0; i < native.length; i++) {
    final error = (prism[i] - native[i].$2).abs() * scale;
    if (error > worst) {
      worst = error;
      at = native[i].$1;
    }
  }
  if (_report) {
    for (var i = 0; i < native.length && i < 0; i++) {
      stdout.writeln(
        '  ${native[i].$1} native ${native[i].$2} prism ${prism[i]}',
      );
    }
    stdout.writeln(
      '$name: worst ${worst.toStringAsFixed(4)} at '
      '${(at * 1000).toStringAsFixed(0)} ms (tolerance $tolerance)',
    );
  }
  expect(
    worst,
    lessThanOrEqualTo(tolerance),
    reason: '$name differs from native by $worst at ${at * 1000} ms',
  );
  return worst;
}

Future<void> _startMorph(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void _iPhoneWindow(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(402, 874)
    ..padding = const FakeViewPadding(top: 62, bottom: 34)
    ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
  addTearDown(tester.view.reset);
}

typedef _Frame = ({
  double keyboard,
  double presence,
  Rect? field,
  double items,
  Rect? housing,
  double circle,
  Rect? circleRect,
});

_Frame _frame(WidgetTester tester, double keyboard) {
  final field = find.byKey(_fieldKey);
  final close = find.byKey(_closeKey);
  final present = field.evaluate().isNotEmpty;
  final content = find.byKey(const ValueKey('tab-minimizing-content'));
  final collapsed = find.byKey(_minimizedKey).evaluate().isNotEmpty;
  final double items;
  if (content.evaluate().isNotEmpty) {
    items = tester
        .widget<Opacity>(
          find.descendant(of: content, matching: find.byType(Opacity)).first,
        )
        .opacity;
  } else {
    items = collapsed ? 0 : 1;
  }
  final housing = find.byWidgetPredicate(
    (w) =>
        w is RawPrismSurface && w.role == PrismRole.tabBar && w.shape == null,
  );
  final circle = find.byKey(_searchKey);
  return (
    keyboard: keyboard,
    presence: present ? PrismPresence.of(tester.element(field)) : 0,
    field: present
        ? tester.getRect(field).expandToInclude(tester.getRect(close))
        : null,
    items: items,
    housing: housing.evaluate().isEmpty ? null : tester.getRect(housing.first),
    circle: circle.evaluate().isEmpty
        ? 0
        : PrismPresence.of(
            tester.element(
              find
                  .descendant(
                    of: circle,
                    matching: find.byKey(const ValueKey('icon-Search')),
                  )
                  .first,
            ),
          ),
    circleRect: circle.evaluate().isEmpty ? null : tester.getRect(circle),
  );
}

Future<List<_Frame>> _keyboardFrames(
  WidgetTester tester, {
  required double from,
  required double to,
}) async {
  final keyboard = SpringSimulation(
    SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: math.pow(2 * math.pi / .318, 2).toDouble(),
      ratio: .977,
    ),
    from,
    to,
    0,
  );
  final frames = <_Frame>[];
  for (var i = 0; i <= 60; i++) {
    final inset = (keyboard.x(i / 60) - to).abs() < .5
        ? to
        : keyboard.x(i / 60);
    tester.view.viewInsets = FakeViewPadding(bottom: inset);
    await tester.pump(
      i == 0 ? Duration.zero : const Duration(microseconds: 16667),
    );
    frames.add(_frame(tester, inset));
  }
  return frames;
}

const _visible = .05;

void _expectNoOverlap(List<_Frame> frames) {
  for (final (i, frame) in frames.indexed) {
    final field = frame.field;
    final housing = frame.housing;
    final both = frame.presence > _visible && frame.items > _visible;
    final overlap = field != null && housing != null && field.overlaps(housing);
    expect(
      both && overlap,
      isFalse,
      reason:
          'frame $i: field presence ${frame.presence} at $field over tabs '
          'at opacity ${frame.items} in $housing',
    );
    final circle = frame.circleRect;
    expect(
      frame.presence > _visible &&
          frame.circle > _visible &&
          field != null &&
          circle != null &&
          field.overlaps(circle),
      isFalse,
      reason: 'frame $i: field over the search circle',
    );
  }
}

void _expectClean(List<_Frame> frames, {required bool horizontal}) {
  if (_report) {
    stdout.writeln(
      frames
          .map(
            (f) =>
                '${f.keyboard.toStringAsFixed(0)}:'
                '${f.presence.toStringAsFixed(2)}',
          )
          .join(' '),
    );
  }
  _expectNoOverlap(frames);
  for (var i = 1; i < frames.length; i++) {
    expect(
      frames[i].presence,
      lessThanOrEqualTo(frames[i - 1].presence + 1e-9),
      reason: 'frame $i: the field leaves without a pop',
    );
  }
  final down = frames.indexWhere((frame) => frame.keyboard == 0);
  expect(down, greaterThan(0));
  final gone = frames.indexWhere((frame) => frame.presence == 0);
  expect(gone, greaterThanOrEqualTo(0));
  expect(
    gone,
    lessThanOrEqualTo(down + 3),
    reason: 'gone by frame $gone, keyboard down at frame $down',
  );
  expect(
    frames[down ~/ 2].presence,
    lessThan(1),
    reason: 'the field is already leaving while the keyboard drops',
  );
  if (horizontal) {
    expect(frames.last.items, 1, reason: 'the bar is restored');
  }
}

void main() {
  group('minimize and restore follow the native morph', () {
    testWidgets('minimize: size, centre and item fade', (tester) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs(prominent: true))));
      final rest = tester.getRect(_housing());
      final group = tester.getRect(find.byType(PrismTabBar));
      final target = Rect.fromLTWH(group.left + 7, group.top + 7, 48, 48);
      final circle = tester.getRect(find.byKey(_prominentKey));
      final circleTarget = Rect.fromLTWH(
        group.right - 55,
        group.top + 7,
        48,
        48,
      );
      _bar(tester).minimize(true);
      await _startMorph(tester);
      final sizes = <double>[];
      final centres = <double>[];
      final circles = <double>[];
      await _sample(tester, _minimizeSize.map((row) => row.$1), () {
        final housing = tester.getRect(find.byKey(_minimizedKey));
        final trailing = tester.getRect(find.byKey(_prominentKey));
        sizes.add((rest.width - housing.width) / (rest.width - 48));
        centres.add(
          (rest.center.dx - housing.center.dx) /
              (rest.center.dx - target.center.dx),
        );
        circles.add(
          (circle.width - trailing.width) / (circle.width - circleTarget.width),
        );
        expect(trailing.center, circleTarget.center);
        return 0;
      });
      _compare(
        'minimize size (pt of the native 312 pt travel)',
        _minimizeSize,
        sizes,
        tolerance: 1.5,
        scale: 312,
      );
      _compare(
        'minimize centre (pt of the native 149 pt travel)',
        _minimizeCentre,
        centres,
        tolerance: 1.5,
        scale: 149,
      );
      _compare(
        'minimize trailing circle (pt of the native 14 pt travel)',
        _minimizeSize,
        circles,
        tolerance: .25,
        scale: 14,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(_minimizedKey)),
        target,
        reason: 'resting geometry unchanged',
      );
    });

    testWidgets('minimize: the items cross-fade on the size spring', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs())));
      _bar(tester).minimize(true);
      await _startMorph(tester);
      final opacity = await _sample(
        tester,
        _minimizeItems.map((row) => row.$1),
        () {
          final content = find.descendant(
            of: find.byKey(const ValueKey('tab-minimizing-content')),
            matching: find.byType(Opacity),
          );
          if (content.evaluate().isEmpty) return 0;
          return tester.widget<Opacity>(content.first).opacity;
        },
      );
      _compare(
        'minimize item opacity',
        _minimizeItems,
        opacity,
        tolerance: .02,
      );
    });

    testWidgets('restore: size and centre share one spring', (tester) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs(prominent: true))));
      final rest = tester.getRect(_housing());
      final group = tester.getRect(find.byType(PrismTabBar));
      final target = Rect.fromLTWH(group.left + 7, group.top + 7, 48, 48);
      _bar(tester).minimize(true);
      await tester.pumpAndSettle();
      _bar(tester).minimize(false);
      await _startMorph(tester);
      final sizes = <double>[];
      final centres = <double>[];
      await _sample(tester, _restoreSize.map((row) => row.$1), () {
        final collapsed = find.byKey(_minimizedKey);
        final housing = collapsed.evaluate().isEmpty
            ? tester.getRect(_housing())
            : tester.getRect(collapsed);
        sizes.add((housing.width - 48) / (rest.width - 48));
        centres.add(
          (housing.center.dx - target.center.dx) /
              (rest.center.dx - target.center.dx),
        );
        return 0;
      });
      _compare(
        'restore size (pt of the native 312 pt travel)',
        _restoreSize,
        sizes,
        tolerance: 1,
        scale: 312,
      );
      _compare(
        'restore centre (pt of the native 149 pt travel)',
        _restoreCentre,
        centres,
        tolerance: 1,
        scale: 149,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_housing()), rest);
    });

    testWidgets('a held press restores without a bounce', (tester) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs())));
      _bar(tester).minimize(true);
      await tester.pumpAndSettle();
      double scale() {
        final collapsed = find.byKey(_minimizedKey);
        if (collapsed.evaluate().isEmpty) return 1;
        return tester
            .widget<PrismPressFeedback>(
              find
                  .descendant(
                    of: collapsed,
                    matching: find.byType(PrismPressFeedback),
                  )
                  .first,
            )
            .effectiveScale;
      }

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_minimizedKey)),
      );
      await tester.pump();
      final press = await _sample(tester, _press.map((row) => row.$1), scale);
      _compare('press scale', _press, press, tolerance: .005);
      await tester.pump(const Duration(milliseconds: 400));
      expect(scale(), closeTo(1 + 16 / 48, .001));
      await gesture.up();
      await _startMorph(tester);
      final carry = await _sample(
        tester,
        _pressCarry.map((row) => row.$1),
        scale,
      );
      _compare(
        'press carried into the restore',
        _pressCarry,
        carry,
        tolerance: .005,
      );
      expect(carry.reduce(math.min), greaterThan(.99), reason: 'no bounce');
      await tester.pumpAndSettle();
      expect(find.byKey(_minimizedKey), findsNothing);
    });
  });

  group('the selection pill stays visible through the morph', () {
    for (final (name, tabs) in [
      ('four tabs', _tabs()),
      ('with a prominent tab', _tabs(prominent: true)),
      ('with a search tab', _tabs(search: true)),
    ]) {
      testWidgets('$name: on every frame of minimize and expand', (
        tester,
      ) async {
        await tester.pumpWidget(_host(_Bar(tabs: tabs)));
        Future<void> frames(bool minimized) async {
          _bar(tester).minimize(minimized);
          for (var i = 0; i < 45; i++) {
            await tester.pump(
              i == 0 ? Duration.zero : const Duration(microseconds: 16667),
            );
            final pill = find.byKey(const ValueKey('tab-selection'));
            expect(pill, findsOneWidget, reason: 'frame $i');
            final selection = find.descendant(
              of: pill,
              matching: find.byType(PrismSelection),
            );
            final opacity = tester
                .widgetList<Opacity>(
                  find.ancestor(of: selection, matching: find.byType(Opacity)),
                )
                .fold<double>(1, (value, layer) => value * layer.opacity);
            expect(opacity, greaterThan(.5), reason: 'frame $i');
            expect(tester.getRect(pill).isEmpty, isFalse, reason: 'frame $i');
          }
          await tester.pumpAndSettle();
        }

        await frames(true);
        expect(
          tester.getRect(find.byKey(const ValueKey('tab-selection'))),
          tester.getRect(find.byKey(_minimizedKey)),
          reason: 'the minimized circle is the selected tab',
        );
        await frames(false);
      });
    }
  });

  group('prominent tab follows native', () {
    testWidgets('the circle presses and releases on the flex springs and the '
        'pill fades over 0.25 s', (tester) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs(prominent: true))));
      double scale() => tester
          .widget<PrismPressFeedback>(
            find
                .descendant(
                  of: find.byKey(_prominentKey),
                  matching: find.byType(PrismPressFeedback),
                )
                .first,
          )
          .effectiveScale;
      final pill = find.byKey(const ValueKey('tab-selection'));
      double pillOpacity() => pill.evaluate().isEmpty
          ? 0
          : tester
                .widget<Opacity>(
                  find.descendant(of: pill, matching: find.byType(Opacity)),
                )
                .opacity;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_prominentKey)),
      );
      await tester.pump();
      const release = 0.0918;
      final pressed = _prominentScale.where((row) => row.$1 <= release);
      final held = await _sample(tester, pressed.map((row) => row.$1), scale);
      await tester.pump(
        Duration(microseconds: ((release - pressed.last.$1) * 1e6).round()),
      );
      await gesture.up();
      await tester.pump();
      final released = _prominentScale.where((row) => row.$1 > release);
      final after = await _sample(
        tester,
        released.map((row) => row.$1 - release),
        scale,
      );
      _compare('prominent circle scale', _prominentScale, [
        ...held,
        ...after,
      ], tolerance: .02);
      await tester.pumpAndSettle();
      expect(pill, findsNothing);

      await tester.pumpWidget(
        _host(_Bar(key: UniqueKey(), tabs: _tabs(prominent: true))),
      );
      await tester.tap(find.byKey(_prominentKey));
      await tester.pump();
      final fade = await _sample(
        tester,
        _pillOut.map((row) => row.$1),
        pillOpacity,
      );
      _compare('pill fade out', _pillOut, fade, tolerance: .02);
    });

    testWidgets('the circle glyph dims while pressed', (tester) async {
      await tester.pumpWidget(_host(_Bar(tabs: _tabs(prominent: true))));
      double glyph() => tester
          .widget<Opacity>(
            find
                .ancestor(
                  of: find.byKey(const ValueKey('icon-Add')),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(glyph(), 1);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_prominentKey)),
      );
      await tester.pump();
      expect(glyph(), .2);
      await gesture.up();
      await tester.pump();
      expect(glyph(), 1);
    });
  });

  group('search field follows the keyboard', () {
    testWidgets('the field rises and widens by its rise fraction', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(402, 874)
        ..padding = const FakeViewPadding(top: 62, bottom: 34)
        ..viewPadding = const FakeViewPadding(top: 62, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      Future<void> keyboard(double height) async {
        tester.view.viewInsets = FakeViewPadding(bottom: height);
        await tester.pumpAndSettle();
      }

      Future<double> rise() async {
        await tester.tap(find.byKey(_searchKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        var now = 0.0;
        var worst = 0.0;
        for (final (time, inset) in _keyboardLead) {
          await tester.pump(
            Duration(microseconds: ((time - now) * 1e6).round()),
          );
          now = time;
          tester.view.viewInsets = FakeViewPadding(bottom: inset);
          await tester.pump();
        }
        for (final (time, top, left, width) in _searchRise) {
          await tester.pump(
            Duration(microseconds: ((time - now) * 1e6).round()),
          );
          now = time;
          tester.view.viewInsets = FakeViewPadding(bottom: 874 - top - 56);
          await tester.pump();
          final field = tester.getRect(find.byKey(_fieldKey));
          final close = tester.getRect(find.byKey(_closeKey));
          worst = [
            worst,
            (field.top - top).abs(),
            (field.left - left).abs(),
            (close.right - field.left - width).abs(),
          ].reduce(math.max);
        }
        await keyboard(328);
        await tester.tap(find.byKey(_closeKey));
        await tester.pump();
        await keyboard(0);
        expect(find.byKey(_fieldKey), findsNothing);
        return worst;
      }

      final first = await rise();
      final worst = await rise();
      if (_report) {
        stdout.writeln(
          'search rise, first open: worst ${first.toStringAsFixed(3)} pt',
        );
      }
      expect(first, lessThanOrEqualTo(12), reason: 'estimated keyboard end');
      if (_report) {
        stdout.writeln('search rise: worst ${worst.toStringAsFixed(3)} pt');
      }
      expect(worst, lessThanOrEqualTo(1));
    }, variant: _iOS);

    testWidgets('closing: the field dematerializes while the keyboard drops '
        'and never overlaps the restoring bar', (tester) async {
      _iPhoneWindow(tester);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 328);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_closeKey));
      final frames = await _keyboardFrames(tester, from: 328, to: 0);
      _expectClean(frames, horizontal: true);
    }, variant: _iOS);

    testWidgets('opening: the field enters once the bar has contracted', (
      tester,
    ) async {
      _iPhoneWindow(tester);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_searchKey));
      final frames = await _keyboardFrames(tester, from: 0, to: 328);
      expect(
        frames.last.presence,
        1,
        reason: 'the field is fully present once the keyboard is up',
      );
      for (var i = 1; i < frames.length; i++) {
        expect(
          frames[i].presence,
          greaterThanOrEqualTo(frames[i - 1].presence - 1e-3),
          reason: 'frame $i: the field enters without a pop',
        );
      }
      _expectNoOverlap(frames);
    }, variant: _iOS);

    testWidgets('closing without a keyboard holds the bar until the field has '
        'left', (tester) async {
      _iPhoneWindow(tester);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_closeKey));
      final frames = await _keyboardFrames(tester, from: 0, to: 0);
      _expectNoOverlap(frames);
      expect(frames.last.presence, 0);
      await tester.pumpAndSettle();
      expect(find.byKey(_fieldKey), findsNothing);
      expect(find.byKey(_minimizedKey), findsNothing, reason: 'restored');
    }, variant: _iOS);

    testWidgets('rail: the field dematerializes while the keyboard drops and '
        'the search circle returns in step', (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(466, 678)
        ..padding = const FakeViewPadding(right: 84, bottom: 34)
        ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 304);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_closeKey));
      final frames = await _keyboardFrames(tester, from: 304, to: 0);
      _expectClean(frames, horizontal: false);
      final circles = frames.map((frame) => frame.circle).toList();
      for (var i = 1; i < circles.length; i++) {
        expect(
          circles[i],
          greaterThanOrEqualTo(circles[i - 1] - 1e-9),
          reason: 'frame $i: the circle materializes without a pop',
        );
      }
      expect(circles.last, 1);
    }, variant: _iOS);

    testWidgets('every open focuses the field once it has entered', (
      tester,
    ) async {
      _iPhoneWindow(tester);
      await tester.pumpWidget(const _SearchApp());
      await tester.pumpAndSettle();
      bool focused() => tester
          .widget<PrismSearchField>(find.byType(PrismSearchField))
          .focusNode!
          .hasFocus;
      for (var round = 0; round < 2; round++) {
        await tester.tap(find.byKey(_searchKey));
        await tester.pumpAndSettle();
        expect(focused(), isTrue, reason: 'round $round');
        await tester.tap(find.byKey(_closeKey));
        await tester.pumpAndSettle();
      }
    }, variant: _iOS);

    testWidgets('Reduce Motion closes at once with no overlap frame', (
      tester,
    ) async {
      _iPhoneWindow(tester);
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: _SearchApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_searchKey));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 328);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_closeKey));
      await tester.pump();
      expect(find.byKey(_fieldKey), findsNothing);
      expect(find.byKey(_minimizedKey), findsNothing);
    }, variant: _iOS);
  });
}

class _SearchApp extends StatefulWidget {
  const new();

  @override
  State<_SearchApp> createState() => _SearchAppState();
}

class _SearchAppState extends State<_SearchApp> {
  int selected = 0;

  @override
  Widget build(BuildContext context) => CupertinoApp(
    home: PrismScaffold(
      tabBarSearch: const PrismTabBarSearch(placeholder: 'Find'),
      tabBar: PrismTabBar(
        tabs: _tabs(search: true),
        selectedIndex: selected,
        onSelected: (index) => setState(() => selected = index),
      ),
      body: const SizedBox.expand(),
    ),
  );
}
