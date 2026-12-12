import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'stress_scenario.dart';

/// Holds one suspect glass situation still on screen so a device screenshot
/// can show whether the glass is where its content is and samples what is
/// behind it (see `research/probes/device_checks/README.md`).
///
/// The check comes from the launch argument `--check <name>`, read through
/// the research runner's parity channel, or from
/// `--dart-define=DEVICE_CHECK=<name>`. `--light` uses light appearance.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  var arguments = const <String>[];
  try {
    final info = await const MethodChannel('liquid_prism/parity')
        .invokeMapMethod<String, Object?>('info');
    arguments = [...?(info?['arguments'] as List<Object?>?)?.cast<String>()];
    await const MethodChannel('liquid_prism/bench')
        .invokeMethod<void>('setup', {'brightness': .5});
  } on MissingPluginException {
    arguments = const [];
  }
  final at = arguments.indexOf('--check');
  final name = at >= 0 && at + 1 < arguments.length
      ? arguments[at + 1]
      : const String.fromEnvironment('DEVICE_CHECK', defaultValue: 'ancestors');
  final check = DeviceCheck.values.asNameMap()[name] ?? DeviceCheck.ancestors;
  final brightness =
      arguments.contains('--light') || const bool.fromEnvironment('LIGHT')
      ? Brightness.light
      : Brightness.dark;
  final wrapperAt = arguments.indexOf('--wrapper');
  final wrapper = wrapperAt >= 0 && wrapperAt + 1 < arguments.length
      ? arguments[wrapperAt + 1]
      : const String.fromEnvironment('DEVICE_WRAPPER', defaultValue: 'none');
  final driver = StressDriver();
  runApp(
    DeviceCheckApp(
      check: check,
      brightness: brightness,
      driver: driver,
      wrapper: wrapper,
    ),
  );
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  await check.script?.call(DeviceCheckDriver(driver));
}

/// One held situation; the name is the `--check` value.
enum DeviceCheck {
  /// Glass inside saveLayer ancestors over a position-coded backdrop.
  ancestors(),

  /// The same ancestors, each also holding its own backdrop under the glass.
  ancestorsBacked(),

  /// A whole page, backdrop and glass, inside the `--wrapper` ancestor.
  ancestorsPage(),

  /// A back swipe held with the pushed page 30% of the way out.
  routeSwipe30(_holdSwipe30),

  /// A back swipe held with the pushed page 70% of the way out.
  routeSwipe70(_holdSwipe70),

  /// A slow back swipe out and back in, for stale captures under motion.
  routeSlow(_slowSwipe),

  /// The pushed page at rest after a cancelled back swipe.
  routeCancelled(_cancelledSwipe),

  /// The first page at rest after a completed back swipe.
  routePopped(_completedSwipe),

  /// `showCupertinoSheet` open and at rest over the scaled feed.
  sheetRest(_openSheet),

  /// The sheet held a quarter of the screen down.
  sheetDrag(_holdSheet),

  /// The sheet dragged slowly down and back up.
  sheetSlow(_slowSheet);

  const DeviceCheck([this.script]);

  final Future<void> Function(DeviceCheckDriver d)? script;
}

/// Pointer scripts that can stop with the finger still down.
class DeviceCheckDriver {
  DeviceCheckDriver(this.stress);

  final StressDriver stress;

  var _pointer = 9000;

  Duration get _now => SchedulerBinding.instance.currentSystemFrameTimeStamp;

  /// Puts a finger down at [from], moves it through [legs] and leaves it
  /// down unless [release].
  Future<void> drag(
    Offset from,
    List<(Offset, int)> legs, {
    bool release = false,
  }) async {
    final pointer = _pointer++;
    void send(PointerEvent event) =>
        GestureBinding.instance.handlePointerEvent(event);
    await stress.frame();
    send(PointerDownEvent(pointer: pointer, position: from, timeStamp: _now));
    var last = from;
    var origin = from;
    for (final (target, ms) in legs) {
      final legStart = origin;
      await stress.animate(ms, (t) {
        final position = Offset.lerp(legStart, target, t)!;
        send(
          PointerMoveEvent(
            pointer: pointer,
            position: position,
            delta: position - last,
            timeStamp: _now,
          ),
        );
        last = position;
      });
      origin = target;
    }
    if (release) {
      send(PointerUpEvent(pointer: pointer, position: last, timeStamp: _now));
    }
  }

  Future<void> pushDetail() async {
    await stress.tap(stress.openDetail);
    await stress.wait(1200);
  }

  Future<void> swipeBack(List<(double, int)> legs, {bool release = false}) {
    final size = stress.screen;
    final y = size.height * .5;
    return drag(Offset(4, y), [
      for (final (fraction, ms) in legs) (Offset(size.width * fraction, y), ms),
    ], release: release);
  }

  Future<void> dragSheet(List<(double, int)> legs, {bool release = false}) {
    final size = stress.screen;
    final x = size.width / 2;
    final y = size.height * .2;
    return drag(Offset(x, y), [
      for (final (fraction, ms) in legs)
        (Offset(x, y + size.height * fraction), ms),
    ], release: release);
  }
}

Future<void> _holdSwipe30(DeviceCheckDriver d) async {
  await d.pushDetail();
  await d.swipeBack([(.3, 600)]);
}

Future<void> _holdSwipe70(DeviceCheckDriver d) async {
  await d.pushDetail();
  await d.swipeBack([(.7, 800)]);
}

Future<void> _slowSwipe(DeviceCheckDriver d) async {
  await d.pushDetail();
  await d.swipeBack([(.85, 9000), (.1, 9000)], release: true);
}

Future<void> _cancelledSwipe(DeviceCheckDriver d) async {
  await d.pushDetail();
  await d.swipeBack([(.45, 500), (.3, 400)], release: true);
}

Future<void> _completedSwipe(DeviceCheckDriver d) async {
  await d.pushDetail();
  await d.swipeBack([(.8, 220)], release: true);
}

Future<void> _openSheet(DeviceCheckDriver d) async {
  await d.stress.tap(d.stress.openSheet);
  await d.stress.wait(1200);
}

Future<void> _holdSheet(DeviceCheckDriver d) async {
  await _openSheet(d);
  await d.dragSheet([(.25, 700)]);
}

Future<void> _slowSheet(DeviceCheckDriver d) async {
  await _openSheet(d);
  await d.dragSheet([(.3, 8000), (0, 8000)], release: true);
}

class DeviceCheckApp extends StatelessWidget {
  const DeviceCheckApp({
    super.key,
    required this.check,
    required this.brightness,
    required this.driver,
    this.wrapper = 'none',
  });

  final DeviceCheck check;
  final Brightness brightness;
  final StressDriver driver;

  /// Name of the ancestor [DeviceCheck.ancestorsPage] wraps the page in.
  final String wrapper;

  @override
  Widget build(BuildContext context) => switch (check) {
    DeviceCheck.ancestors => CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: brightness),
      builder: (context, child) => PrismTheme(
        data: PrismThemeData(brightness: brightness),
        child: child!,
      ),
      home: const AncestorsCheckPage(),
    ),
    DeviceCheck.ancestorsBacked || DeviceCheck.ancestorsPage => CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: brightness),
      builder: (context, child) => PrismTheme(
        data: PrismThemeData(brightness: brightness),
        child: child!,
      ),
      home: check == DeviceCheck.ancestorsBacked
          ? const AncestorsCheckPage(backed: true)
          : AncestorsPageCheck(wrapper: wrapper),
    ),
    _ => StressApp(driver: driver, brightness: brightness),
  };
}

/// A backdrop whose colour names its position: hue runs across, lightness
/// runs down, with a 20-point grid, so glass that samples the wrong place
/// shows a hue step and broken grid lines at its rim.
class PositionCodedBackdrop extends StatelessWidget {
  const PositionCodedBackdrop({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _PositionCode(), size: Size.infinite);
}

class _PositionCode extends CustomPainter {
  const _PositionCode();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.centerLeft,
            rect.centerRight,
            [
              for (var i = 0; i <= 12; i++)
                HSVColor.fromAHSV(1, i * 25.0, .85, 1).toColor(),
            ],
            [for (var i = 0; i <= 12; i++) i / 12],
          ),
      )
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            const [Color(0x00000000), Color(0xD0000000)],
          ),
      );
    final line = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 1;
    final bold = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 2;
    for (var x = 0.0, i = 0; x < size.width; x += 20, i++) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? bold : line,
      );
    }
    for (var y = 0.0, i = 0; y < size.height; y += 20, i++) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 5 == 0 ? bold : line,
      );
    }
  }

  @override
  bool shouldRepaint(_PositionCode oldDelegate) => false;
}

/// Regular and clear glass inside each isolating ancestor, beside the same
/// glass with no ancestor.
class AncestorsCheckPage extends StatelessWidget {
  const AncestorsCheckPage({super.key, this.backed = false});

  /// Whether each ancestor also holds a position-coded panel under its glass.
  final bool backed;

  static List<(String, Widget Function(Widget))> get cells => [
    ('No ancestor', (child) => child),
    ('Opacity 1.0', (child) => Opacity(opacity: 1, child: child)),
    ('Opacity 0.5', (child) => Opacity(opacity: .5, child: child)),
    (
      'FadeTransition 0.65',
      (child) => FadeTransition(
        opacity: const AlwaysStoppedAnimation(.65),
        child: child,
      ),
    ),
    (
      'ShaderMask',
      (child) => ShaderMask(
        shaderCallback: (bounds) =>
            const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0x60FFFFFF)])
                .createShader(bounds),
        child: child,
      ),
    ),
    (
      'BackdropFilter',
      (child) => ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 1, sigmaY: 1),
          child: child,
        ),
      ),
    ),
    (
      'ImageFiltered',
      (child) => ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: .5, sigmaY: .5),
        child: child,
      ),
    ),
    (
      'ColorFiltered',
      (child) => ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          .9,
          .1,
          0,
          0,
          0,
          0,
          .9,
          .1,
          0,
          0,
          .1,
          0,
          .9,
          0,
          0,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: child,
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const PositionCodedBackdrop(),
      SafeArea(
        child: GridView.count(
          crossAxisCount: 2,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          mainAxisSpacing: 8,
          crossAxisSpacing: 12,
          childAspectRatio: 1.75,
          children: [
            for (final (label, wrap) in cells)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(color: Color(0xC0000000)),
                    child: Text(
                      ' $label',
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Expanded(
                    child: wrap(
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          if (backed) const PositionCodedBackdrop(),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              PrismSurface(
                                shape: PrismShape.capsule,
                                child: SizedBox(width: 80, height: 48),
                              ),
                              PrismSurface(
                                glass: PrismGlass.clear,
                                shape: PrismShape.capsule,
                                child: SizedBox(width: 80, height: 48),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    ],
  );
}

/// A whole page (its backdrop and glass at four places) inside one ancestor,
/// as a route transition or a sheet wraps a page.
class AncestorsPageCheck extends StatelessWidget {
  const AncestorsPageCheck({super.key, required this.wrapper});

  final String wrapper;

  static final wrappers = <String, Widget Function(Widget)>{
    'none': (child) => child,
    'opacity': (child) => Opacity(opacity: .6, child: child),
    'shaderMask': (child) => ShaderMask(
      shaderCallback: (bounds) =>
          const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0x90FFFFFF)])
              .createShader(bounds),
      child: child,
    ),
    'imageBlur': (child) => ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: .5, sigmaY: .5),
      child: child,
    ),
    'colorFilter': (child) => ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        .9,
        .1,
        0,
        0,
        0,
        0,
        .9,
        .1,
        0,
        0,
        .1,
        0,
        .9,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: child,
    ),
    'backdropFilter': (child) => ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1, sigmaY: 1),
        child: child,
      ),
    ),
    'clipSave': (child) => ClipRRect(
      borderRadius: BorderRadius.circular(40),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      child: child,
    ),
    'matrixIdentity': (child) => Transform.scale(
      scale: 1,
      filterQuality: FilterQuality.medium,
      child: child,
    ),
    'matrixSheet': (child) => Padding(
      padding: const EdgeInsets.only(top: 70),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: ClipRRect(borderRadius: BorderRadius.circular(38), child: child),
      ),
    ),
    'matrixScaled': (child) => Transform.scale(
      scale: .92,
      alignment: Alignment.topCenter,
      filterQuality: FilterQuality.medium,
      child: child,
    ),
    'opacityTop': (child) => Padding(
      padding: const EdgeInsets.only(top: 70),
      child: Opacity(opacity: .6, child: child),
    ),
    'opacityLeft': (child) => Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Opacity(opacity: .6, child: child),
    ),
    'matrixLeft': (child) => Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: child,
      ),
    ),
    'matrixBottom': (child) => Padding(
      padding: const EdgeInsets.only(bottom: 200),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: child,
      ),
    ),
    'opacityRight': (child) => Padding(
      padding: const EdgeInsets.only(right: 40),
      child: Opacity(opacity: .6, child: child),
    ),
    'matrixSides': (child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: child,
      ),
    ),
    'matrixInset': (child) => Padding(
      padding: const EdgeInsets.fromLTRB(40, 120, 40, 200),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: child,
      ),
    ),
    'opacitySides': (child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Opacity(opacity: .6, child: child),
    ),
    'opacityRightBottom': (child) => Padding(
      padding: const EdgeInsets.only(right: 40, bottom: 200),
      child: Opacity(opacity: .6, child: child),
    ),
    'opacityInset': (child) => Padding(
      padding: const EdgeInsets.fromLTRB(40, 120, 40, 200),
      child: Opacity(opacity: .6, child: child),
    ),
  };

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF202020),
    child: (wrappers[wrapper] ?? wrappers['none']!)(
      Stack(
        fit: StackFit.expand,
        children: [
          const PositionCodedBackdrop(),
          for (final alignment in const [
            Alignment(-.8, -.7),
            Alignment(.8, -.3),
            Alignment(0, .1),
            Alignment(-.8, .5),
            Alignment(.8, .8),
          ])
            Align(
              alignment: alignment,
              child: PrismSurface(
                glass: alignment.x == 0 ? PrismGlass.clear : PrismGlass.regular,
                shape: PrismShape.capsule,
                child: const SizedBox(width: 110, height: 52),
              ),
            ),
          Align(
            alignment: const Alignment(0, -.95),
            child: Text(
              wrapper,
              style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 15),
            ),
          ),
        ],
      ),
    ),
  );
}
