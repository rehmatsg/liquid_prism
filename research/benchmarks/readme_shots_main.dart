import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/app/showcase_app.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/pages/header_page.dart';
import 'package:liquid_prism_example/features/components/pages/refresh_pages.dart';

/// A device the showcase is rendered as: its window and the system report.
class _Device {
  const _Device(this.size, this.insets, this.report, this.ratio);

  final Size size;
  final EdgeInsets insets;
  final Map<String, Object> report;
  final double ratio;
}

const _island = Rect.fromLTWH(138.5, 14, 125, 36.5);

const _pro = _Device(
  Size(402, 874),
  EdgeInsets.only(top: 62, bottom: 34),
  {
    'supported': true,
    'island': [138.5, 14.0, 125.0, 36.5],
  },
  4.5,
);

const _duo = _Device(
  Size(466, 678),
  EdgeInsets.only(right: 84, bottom: 34),
  {
    'supported': true,
    'verticalBarEdge': 'right',
    'horizontalSizeClass': 'regular',
    'layoutMargins': [20.0, 0.0],
    'occlusions': [
      [382.0, 0.0, 84.0, 120.0, 0.0, 0.0, 0.0, 0.0, 1.0],
    ],
  },
  4.5,
);

const _heroSize = Size(1280, 720);
var _heroRatio = 3.0;

final _device = ValueNotifier<_Device>(_pro);
final _stage = ValueNotifier<Widget?>(null);
final _statusBar = ValueNotifier<bool>(true);
final _boundary = GlobalKey();
late final Directory _out;

const _codec = StandardMethodCodec();
const _chrome = 'liquid_prism/system_chrome';
const _display = 'liquid_prism/display';
final _hdr = Platform.environment['README_SHOTS_HDR'] == '1';

class _Binding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      _Messenger(super.createBinaryMessenger());
}

/// Answers the Liquid Prism plugin channels as an iPhone would.
class _Messenger implements BinaryMessenger {
  _Messenger(this._platform);

  final BinaryMessenger _platform;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    if (channel == 'liquid_prism/menus') {
      final call = _codec.decodeMethodCall(message);
      return Future.value(
        call.method == 'getPlatformVersion'
            ? _codec.encodeSuccessEnvelope('iOS 27.1')
            : null,
      );
    }
    if (channel == _chrome) {
      scheduleMicrotask(_report);
      return Future.value(_codec.encodeSuccessEnvelope(null));
    }
    if (channel == _display) {
      if (_hdr) {
        scheduleMicrotask(
          () => ServicesBinding.instance.channelBuffers.push(
            _display,
            _codec.encodeSuccessEnvelope(1.3),
            (_) {},
          ),
        );
      }
      return Future.value(_codec.encodeSuccessEnvelope(null));
    }
    if (channel.startsWith('liquid_prism')) return Future.value();
    return _platform.send(channel, message);
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _platform.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) =>
      // ignore: deprecated_member_use
      _platform.handlePlatformMessage(channel, data, callback);
}

void _report() => ServicesBinding.instance.channelBuffers.push(
  _chrome,
  _codec.encodeSuccessEnvelope({
    ..._device.value.report,
    'glassTintAmount': ?_glassTint,
  }),
  (_) {},
);

Future<void> main() async {
  _Binding();
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  await Prism.initialize();
  _out = Directory(
    Platform.environment['README_SHOTS_OUT'] ??
        '${Directory.systemTemp.parent.path}/Documents/readme_shots',
  )..createSync(recursive: true);
  stdout.writeln('SHOTS_OUT ${_out.path}');
  stdout.writeln('SHOTS_SHADERS ${Prism.isShaderSupported}');
  runApp(const _Host());
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  ui.PlatformDispatcher.instance
    ..onBeginFrame = (_) {}
    ..onDrawFrame = () {};
  _clock =
      SchedulerBinding.instance.currentSystemFrameTimeStamp +
      const Duration(seconds: 1);
  await _wait(800);
  final only = Platform.environment['README_SHOTS_ONLY']?.split(',');
  for (final MapEntry(key: name, value: scene) in _scenes.entries) {
    if (only != null && !only.contains(name)) continue;
    try {
      await scene();
    } on Object catch (error, stack) {
      stdout.writeln('SHOTS_ERROR $name $error\n$stack');
    }
  }
  stdout.writeln('SHOTS_DONE');
  await stdout.flush();
  exit(0);
}

class _Host extends StatelessWidget {
  const _Host();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_device, _stage, _statusBar]),
    builder: (context, _) {
      final stage = _stage.value;
      final device = _device.value;
      final size = stage == null ? device.size : _heroSize;
      final insets = stage == null ? device.insets : EdgeInsets.zero;
      final media = MediaQueryData.fromView(View.of(context)).copyWith(
        size: size,
        padding: insets,
        viewPadding: insets,
        viewInsets: EdgeInsets.zero,
        textScaler: TextScaler.noScaling,
        devicePixelRatio: stage == null ? device.ratio : _heroRatio,
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: size.height,
            maxHeight: size.height,
            child: RepaintBoundary(
              key: _boundary,
              child: MediaQuery(
                data: media,
                child: DefaultAssetBundle(
                  bundle: _ExampleAssets(),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Offstage(
                        offstage: stage != null,
                        child: const ShowcaseApp(),
                      ),
                      ?stage,
                      if (stage == null &&
                          _statusBar.value &&
                          identical(device, _pro))
                        const _StatusBar(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// The time and the cellular, Wi-Fi and battery glyphs beside the island.
class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    final brightness =
        _find((widget) => widget is AppScope) == null ||
            _scope.settings.appearance != Appearance.dark
        ? Brightness.light
        : Brightness.dark;
    final ink = brightness == Brightness.dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000);
    final centre = _island.center.dy;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: _island,
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                color: Color(0xFF000000),
                shape: StadiumBorder(),
              ),
            ),
          ),
          Positioned(
            left: 0,
            width: _island.left,
            top: centre - 11,
            height: 22,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Text(
                  '9:41',
                  style: TextStyle(
                    fontSize: 17,
                    height: 22 / 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.4,
                    color: ink,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: _island.right,
            right: 0,
            top: centre - 11,
            height: 22,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: CustomPaint(
                  size: const Size(78, 13),
                  painter: _StatusGlyphs(ink),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusGlyphs extends CustomPainter {
  const _StatusGlyphs(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = ink;
    for (var bar = 0; bar < 4; bar++) {
      final height = 4.0 + bar * 2.6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bar * 4.6, size.height - .6 - height, 3.2, height),
          const Radius.circular(1),
        ),
        fill,
      );
    }
    const wifi = Offset(32.5, 11.6);
    final arc = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.butt;
    for (final radius in [5.2, 9.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: wifi, radius: radius),
        -math.pi * .75,
        math.pi * .5,
        false,
        arc,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(wifi.dx, wifi.dy)
        ..arcTo(
          Rect.fromCircle(center: wifi, radius: 3),
          -math.pi * .75,
          math.pi * .5,
          false,
        )
        ..close(),
      fill,
    );
    const body = Rect.fromLTWH(49, .5, 25, 12);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(body, const Radius.circular(3.8)),
        Paint()
          ..color = ink.withValues(alpha: .4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(body.deflate(2), const Radius.circular(2.2)),
        fill,
      )
      ..drawArc(
        const Rect.fromLTWH(73.6, 4.3, 3, 4.4),
        -math.pi / 2,
        math.pi,
        true,
        Paint()..color = ink.withValues(alpha: .4),
      );
  }

  @override
  bool shouldRepaint(_StatusGlyphs oldDelegate) => oldDelegate.ink != ink;
}

Duration _clock = Duration.zero;

Future<void> _wait(int milliseconds) async {
  const step = Duration(microseconds: 16667);
  for (var spent = 0; spent < milliseconds * 1000; spent += 16667) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
    _clock += step;
    SchedulerBinding.instance
      ..handleBeginFrame(_clock)
      ..handleDrawFrame();
  }
}

class _ExampleAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(_map(key));

  @override
  Future<ui.ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(_map(key));

  static String _map(String key) =>
      key.startsWith('assets/') ? 'packages/liquid_prism_example/$key' : key;
}

Element? _find(bool Function(Widget widget) test, {bool last = false}) {
  Element? found;
  void visit(Element element) {
    if (found != null && !last) return;
    if (test(element.widget)) found = element;
    element.visitChildElements(visit);
  }

  final root = WidgetsBinding.instance.rootElement;
  if (root != null) visit(root);
  return found;
}

AppScope get _scope =>
    _find((widget) => widget is AppScope)!.widget as AppScope;

NavigatorState get _navigator =>
    Navigator.of(_find((widget) => widget is Shell)!);

Future<void> _use(
  _Device device, {
  Appearance appearance = Appearance.light,
}) async {
  _stage.value = null;
  _device.value = device;
  _report();
  _scope.settings.appearance = appearance;
  await _wait(600);
  _navigator.popUntil((route) => route.isFirst);
  await _wait(700);
}

Future<void> _tab(AppTab tab) async {
  final scaffold = _find(
    (widget) =>
        widget is PrismScaffold && widget.tabBar?.key == Shell.tabBarKey,
  )?.widget;
  final bar = (scaffold as PrismScaffold?)?.tabBar;
  if (bar is PrismTabBar) bar.onSelected?.call(tab.index);
  await _wait(900);
}

Future<void> _openChat(String id) async {
  final context = _find((widget) => widget is Shell)!;
  final chats = _scope.chats;
  openConversation(context, chats.byId(id) ?? chats.newAssistantChat());
  await _wait(1400);
}

Future<void> _push(WidgetBuilder builder) async {
  unawaited(_navigator.push<void>(CupertinoPageRoute(builder: builder)));
  await _wait(1400);
}

var _pointer = 1;

Future<void> _pull(Offset from, double distance) async {
  final id = _pointer++;
  GestureBinding.instance.handlePointerEvent(
    PointerDownEvent(pointer: id, position: from, timeStamp: _clock),
  );
  const steps = 30;
  for (var step = 1; step <= steps; step++) {
    await _wait(16);
    GestureBinding.instance.handlePointerEvent(
      PointerMoveEvent(
        pointer: id,
        position: from + Offset(0, distance * step / steps),
        delta: Offset(0, distance / steps),
        timeStamp: _clock,
      ),
    );
  }
  await _wait(250);
}

Future<void> _shot(String name) async {
  await _wait(600);
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ratio = _stage.value == null ? _device.value.ratio : _heroRatio;
  final image = await boundary.toImage(pixelRatio: ratio);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File('${_out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  if (_hdr) {
    final linear = await image.toByteData(
      format: ui.ImageByteFormat.rawExtendedRgba128,
    );
    final floats = linear!.buffer.asFloat32List();
    var peak = 0.0;
    for (final value in floats) {
      if (value > peak) peak = value;
    }
    File(
      '${_out.path}/$name.f32',
    ).writeAsBytesSync(linear.buffer.asUint8List());
    stdout.writeln('SHOTS_HDR $name peak=$peak');
  }
  image.dispose();
  stdout.writeln('SHOTS_SHOT $name ${image.width}x${image.height}');
}

Future<void> _tick() async {
  await Future<void>.delayed(const Duration(milliseconds: 1));
  _clock += const Duration(microseconds: 16667);
  SchedulerBinding.instance
    ..handleBeginFrame(_clock)
    ..handleDrawFrame();
}

/// Renders [frames] frames at 60 per second into one raw RGBA file.
Future<void> _record(
  String name,
  int frames,
  double ratio,
  FutureOr<void> Function(int frame) onFrame,
) async {
  final file = File('${_out.path}/$name.rgba');
  final sink = file.openSync(mode: FileMode.write);
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  var size = Size.zero;
  for (var frame = 0; frame < frames; frame++) {
    await onFrame(frame);
    await _tick();
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData();
    size = Size(image.width.toDouble(), image.height.toDouble());
    image.dispose();
    sink.writeFromSync(bytes!.buffer.asUint8List());
  }
  sink.closeSync();
  stdout.writeln(
    'SHOTS_VIDEO $name $frames ${size.width.round()}x${size.height.round()} '
    '${file.path}',
  );
}

double _bounce(double seconds, double period, double range) {
  final phase = seconds / (period / 2) % 2;
  return range * (phase <= 1 ? phase : 2 - phase);
}

double? _glassTint;
final _time = ValueNotifier<double>(0);
Completer<void> _refreshed = Completer<void>();

const _white = Color(0xFFFFFFFF);

const _mail = [
  ('Maya Chen', 'Coffee on Saturday?', 'The café by the park at ten works.'),
  ('Design Weekly', 'Glass that moves', 'Five details that make it feel real.'),
  ('Jonas Weber', 'Build 412 is ready', 'TestFlight has the new scaffold.'),
  ('Priya Nair', 'Trip photos', 'I put the album where you can find it.'),
  ('Sam Ortiz', 'Re: launch notes', 'Two small edits, then it is good to go.'),
  ('Lena Fischer', 'Thank you!', 'The book arrived, and it is wonderful.'),
  ('Calendar', 'Tomorrow at a glance', 'Three events and one reminder.'),
];

/// The iOS Liquid Glass setting screen, rebuilt with Prism glass.
class _GlassSetting extends StatelessWidget {
  const _GlassSetting(this.amount);

  final double amount;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    Widget glass(PrismShape shape, Widget child) =>
        PrismSurface(shape: shape, child: child);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: const Text('Liquid Glass'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          sliver: SliverList.list(
            children: [
              ClipRSuperellipse(
                borderRadius: BorderRadius.circular(34),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Image(
                          image: AssetImage('assets/wallpapers/atrium.jpg'),
                          height: 200,
                          fit: BoxFit.cover,
                        ),
                        ColoredBox(
                          color: const Color(0xFFE8E5E1),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome to the Atrium',
                                  style: TextStyle(
                                    color: colors.label,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -.4,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'San Francisco, California',
                                  style: TextStyle(
                                    color: colors.secondaryLabel,
                                    fontSize: 24,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Learn about the design and history of the '
                                  'atrium, and discover the light that fills it '
                                  'from morning to dusk.',
                                  style: TextStyle(
                                    color: colors.label,
                                    fontSize: 20,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      left: 22,
                      right: 20,
                      bottom: 22,
                      child: Row(
                        children: [
                          glass(
                            PrismShape.circle,
                            SizedBox.square(
                              dimension: 48,
                              child: Icon(
                                CupertinoIcons.line_horizontal_3_decrease,
                                color: colors.label,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: glass(
                              PrismShape.capsule,
                              SizedBox(
                                height: 48,
                                child: Row(
                                  children: [
                                    const SizedBox(width: 14),
                                    Icon(
                                      CupertinoIcons.search,
                                      color: colors.label,
                                      size: 21,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Search',
                                      style: TextStyle(
                                        color: colors.secondaryLabel,
                                        fontSize: 17,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 36),
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: colors.systemBackground,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      CustomPaint(
                        size: const Size(22, 18),
                        painter: _GlassGlyph(
                          colors.secondaryLabel,
                          filled: false,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrismSlider(
                          label: 'Liquid Glass',
                          value: amount,
                          divisions: 2,
                          onChanged: (_) {},
                          style: const PrismSliderStyle(showTicks: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      CustomPaint(
                        size: const Size(22, 18),
                        painter: _GlassGlyph(
                          colors.secondaryLabel,
                          filled: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Text(
                  'Clear is more transparent and tinted increases opacity, '
                  'adding contrast to content and controls.',
                  style: TextStyle(
                    color: colors.secondaryLabel,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Two stacked panes: outlined for clear glass, filled for tinted.
class _GlassGlyph extends CustomPainter {
  const _GlassGlyph(this.ink, {required this.filled});

  final Color ink;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final back = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width * .68, size.height * .62),
      const Radius.circular(4),
    );
    final front = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * .26,
        size.height * .32,
        size.width * .7,
        size.height * .62,
      ),
      Radius.circular(size.height * .31),
    );
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    if (filled) {
      canvas
        ..drawRRect(back, Paint()..color = ink.withValues(alpha: .55))
        ..drawRRect(front, Paint()..color = ink);
    } else {
      canvas
        ..drawRRect(back, stroke)
        ..drawRRect(front, stroke);
    }
  }

  @override
  bool shouldRepaint(_GlassGlyph oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.filled != filled;
}

/// A mail list whose refresh drop comes out of the Dynamic Island.
class _Inbox extends StatelessWidget {
  const _Inbox();

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final tints = [
      colors.blue,
      colors.purple,
      colors.orange,
      colors.pink,
      colors.green,
      colors.indigo,
      colors.teal,
    ];
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: const Text('Inbox'),
      largeTitle: const Text('Inbox'),
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.square_pencil),
          label: 'Compose',
          onPressed: () {},
        ),
      ],
      onRefresh: () => _refreshed.future,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverList.builder(
            itemCount: _mail.length,
            itemBuilder: (context, index) {
              final (sender, subject, preview) = _mail[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: ShapeDecoration(
                  color: colors.systemBackground,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tints[index % tints.length],
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        sender[0],
                        style: const TextStyle(
                          color: _white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sender,
                            style: TextStyle(
                              color: colors.label,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subject,
                            style: TextStyle(color: colors.label, fontSize: 15),
                          ),
                          Text(
                            preview,
                            style: TextStyle(
                              color: colors.secondaryLabel,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

Widget _wallpaper(ImageProvider image, Widget child, {bool fill = false}) =>
    Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: image,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
        if (fill) child else Center(child: child),
      ],
    );

Widget _droplet() {
  const optics = PrismOptics(
    edgeWidth: 64,
    refraction: 64,
    frost: 0,
    dispersion: .45,
    brightness: .02,
    saturation: 1.15,
    light: 1.1,
    reflection: .6,
    reflectionReach: 60,
  );
  Widget drop(double size) => PrismSurface(
    glass: PrismGlass.clear,
    optics: optics,
    shape: PrismShape.circle,
    child: SizedBox.square(dimension: size),
  );
  return ValueListenableBuilder<double>(
    valueListenable: _time,
    builder: (context, seconds, _) => PrismGroup(
      spacing: 46,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: _bounce(seconds + 2.1, 6, _heroSize.width - 400),
            top: _bounce(seconds + .9, 4, _heroSize.height - 400),
            child: drop(400),
          ),
        ],
      ),
    ),
  );
}

Widget _morph() {
  Widget button(IconData icon, {double size = 150}) => PrismSurface(
    glass: PrismGlass.clear.interactive(),
    shape: PrismShape.circle,
    child: SizedBox.square(
      dimension: size,
      child: Icon(icon, color: _white, size: size * .4),
    ),
  );
  Widget pair(double gap, IconData first, IconData second) => PrismGroup(
    spacing: 60,
    child: SizedBox(
      width: 300 + gap,
      height: 150,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, child: button(first)),
          Positioned(left: 150 + gap, child: button(second)),
        ],
      ),
    ),
  );
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      pair(-50, CupertinoIcons.heart_fill, CupertinoIcons.star_fill),
      const SizedBox(width: 70),
      pair(-8, CupertinoIcons.paperplane_fill, CupertinoIcons.bookmark_fill),
      const SizedBox(width: 70),
      pair(40, CupertinoIcons.mic_fill, CupertinoIcons.camera_fill),
    ],
  );
}

final Map<String, Future<void> Function()> _scenes = {
  'hero-lens': () async {
    _stage.value = _wallpaper(
      FileImage(File(Platform.environment['README_SHOTS_GOLDEN_GATE']!)),
      _droplet(),
      fill: true,
    );
    await _wait(2500);
    await _shot('hero-lens');
  },
  'hero-lens-video': () async {
    _heroRatio = 2;
    _stage.value = _wallpaper(
      FileImage(File(Platform.environment['README_SHOTS_GOLDEN_GATE']!)),
      _droplet(),
      fill: true,
    );
    await _wait(2500);
    await _record(
      'hero-lens-video',
      720,
      _heroRatio,
      (frame) => _time.value = frame / 60,
    );
  },
  'hero-morph': () async {
    _stage.value = _wallpaper(
      const AssetImage('assets/wallpapers/lake.jpg'),
      _morph(),
    );
    await _wait(2500);
    await _shot('hero-morph');
  },
  for (final (name, amount) in [('clear', 0.0), ('tinted', 1.0)])
    'pro-glass-$name': () async {
      _glassTint = amount;
      await _use(_pro);
      await _push((_) => _GlassSetting(amount));
      await _shot('pro-glass-$name');
      _glassTint = null;
    },
  'pro-chat': () async {
    await _use(_pro);
    await _tab(AppTab.chats);
    await _openChat('leo');
    await _shot('pro-chat');
  },
  'pro-chat-edge': () async {
    await _use(_pro);
    await _tab(AppTab.chats);
    await _openChat('maya');
    await _shot('pro-chat-edge');
  },
  'pro-refresh-video': () async {
    await _use(_pro);
    _refreshed = Completer<void>();
    await _push((_) => const _Inbox());
    const from = Offset(200, 420);
    final id = _pointer++;
    await _record('pro-refresh-video', 330, 3, (frame) {
      if (frame == 30) {
        GestureBinding.instance.handlePointerEvent(
          PointerDownEvent(pointer: id, position: from, timeStamp: _clock),
        );
      } else if (frame > 30 && frame <= 100) {
        final t = Curves.easeOutCubic.transform((frame - 30) / 70);
        final before = Curves.easeOutCubic.transform((frame - 31) / 70);
        GestureBinding.instance.handlePointerEvent(
          PointerMoveEvent(
            pointer: id,
            position: from + Offset(0, 170 * t),
            delta: Offset(0, 170 * (t - before)),
            timeStamp: _clock,
          ),
        );
      } else if (frame == 120) {
        GestureBinding.instance.handlePointerEvent(
          PointerUpEvent(
            pointer: id,
            position: from + const Offset(0, 170),
            timeStamp: _clock,
          ),
        );
      } else if (frame == 240) {
        _refreshed.complete();
      }
    });
  },
  'pro-chats': () async {
    await _use(_pro);
    await _tab(AppTab.chats);
    await _pull(const Offset(200, 560), -260);
    await _shot('pro-chats');
  },
  'pro-edge-header': () async {
    await _use(_pro);
    await _push((_) => const HeaderPage());
    await _pull(const Offset(200, 560), -300);
    await _shot('pro-edge-header');
  },
  'pro-edge-gallery': () async {
    await _use(_pro);
    await _push((_) => const RefreshGalleryPage());
    await _pull(const Offset(200, 520), -230);
    await _shot('pro-edge-gallery');
  },
  'pro-edge-demo': () async {
    await _use(_pro);
    final entry = catalogue.firstWhere((entry) => entry.id == 'scroll-edges');
    await _push(entry.builder);
    await _shot('pro-edge-demo');
  },
  for (final distance in [70, 100, 130, 160])
    'pro-refresh-$distance': () async {
      await _use(_pro);
      await _push((_) => const _Inbox());
      await _pull(const Offset(200, 420), distance.toDouble());
      await _shot('pro-refresh-$distance');
    },
  'duo-chat': () async {
    await _use(_duo);
    await _tab(AppTab.chats);
    await _openChat('maya');
    await _shot('duo-chat');
  },
  'duo-chats': () async {
    await _use(_duo);
    await _tab(AppTab.chats);
    await _shot('duo-chats');
  },
};
