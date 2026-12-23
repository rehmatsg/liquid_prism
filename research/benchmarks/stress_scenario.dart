import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'busy_tile.dart';
import 'stress_report.dart';

/// The page a phase runs on; route and sheet phases push over [feed].
enum StressScene { feed, groups, filters, controls, composer, platformView }

/// The iOS runner's web view with a looping CSS animation.
const stressWebViewType = 'liquid_prism/stress_web';

/// One measured step of the scenario.
class StressPhase {
  const StressPhase({
    required this.name,
    required this.description,
    required this.scene,
    required this.script,
    this.unsupportedReason = _supported,
  });

  final String name;
  final String description;
  final StressScene scene;
  final Future<void> Function(StressDriver driver) script;

  /// Why the phase cannot run on this platform, or null when it can.
  final String? Function() unsupportedReason;

  static String? _supported() => null;
}

/// The phases, in the order they run. Names are the report's keys: rename
/// one only together with [stressSchema].
const stressPhases = [
  StressPhase(
    name: 'scroll-fling',
    description:
        'Fast flings of a long list of glass rows under the scroll edge, '
        'toolbar and tab bar.',
    scene: StressScene.feed,
    script: _scrollFling,
  ),
  StressPhase(
    name: 'group-merge',
    description:
        'Nested PrismGroups whose members slide together until they merge, '
        'and apart, over moving content.',
    scene: StressScene.groups,
    script: _groupMerge,
  ),
  StressPhase(
    name: 'route-swipe',
    description:
        'Push a page with the same toolbar and tab bar, cancel a back swipe '
        'halfway, complete one, then push and tap back (#127).',
    scene: StressScene.feed,
    script: _routeSwipe,
  ),
  StressPhase(
    name: 'filtered-ancestors',
    description:
        'Moving glass inside Opacity, FadeTransition, ImageFiltered, '
        'ColorFiltered, ShaderMask and an offset BackdropFilter (#124).',
    scene: StressScene.filters,
    script: _filteredAncestors,
  ),
  StressPhase(
    name: 'cupertino-sheet',
    description:
        'showCupertinoSheet over the feed: the scaled, filtered page beneath '
        'and a toolbar page in the sheet, dragged and scrolled (#125).',
    scene: StressScene.feed,
    script: _cupertinoSheet,
  ),
  StressPhase(
    name: 'controls',
    description:
        'Tab bar pull and drag across tabs, slider drags and switch taps '
        'from synthetic pointers.',
    scene: StressScene.controls,
    script: _controls,
  ),
  StressPhase(
    name: 'composer',
    description:
        'Focus a multi-line composer above the keyboard and type until it '
        'grows to six lines.',
    scene: StressScene.composer,
    script: _composer,
  ),
  StressPhase(
    name: 'platform-view',
    description:
        'Toolbar and tab bar over an animating native web view, with tab '
        'switches and a held toolbar item.',
    scene: StressScene.platformView,
    script: _platformView,
    unsupportedReason: _platformViewUnsupported,
  ),
];

String? _platformViewUnsupported() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
    ? null
    : 'needs the iOS runner\'s $stressWebViewType view';

/// Drives the scenario's pages with synthetic pointer events and holds the
/// state the scripts change.
class StressDriver {
  final navigator = GlobalKey<NavigatorState>();
  final scene = ValueNotifier(StressScene.feed);

  /// Scripted animation progress of the groups and filters pages, 0 to 1.
  final progress = ValueNotifier(0.0);
  final tab = ValueNotifier(0);
  final slider = ValueNotifier(.5);
  final switches = [ValueNotifier(true), ValueNotifier(false)];
  final composerText = TextEditingController();
  final composerFocus = FocusNode();

  final openDetail = GlobalKey(debugLabel: 'open detail');
  final openSheet = GlobalKey(debugLabel: 'open sheet');
  final back = GlobalKey(debugLabel: 'back');
  final closeSheet = GlobalKey(debugLabel: 'close sheet');
  final tabBar = GlobalKey(debugLabel: 'tab bar');
  final sliderKey = GlobalKey(debugLabel: 'slider');
  final switchKeys = [
    GlobalKey(debugLabel: 'switch 0'),
    GlobalKey(debugLabel: 'switch 1'),
  ];
  final composer = GlobalKey(debugLabel: 'composer');
  final webAction = GlobalKey(debugLabel: 'web action');

  var _pointer = 4000;

  void dispose() {
    for (final notifier in [progress, tab, slider, scene, ...switches]) {
      notifier.dispose();
    }
    composerText.dispose();
    composerFocus.dispose();
  }

  Duration get _now => SchedulerBinding.instance.currentSystemFrameTimeStamp;

  Size get screen => MediaQuery.sizeOf(navigator.currentContext!);

  Future<void> frame() => SchedulerBinding.instance.endOfFrame;

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  /// Pops to the first route and shows [next] at rest.
  Future<void> show(StressScene next) async {
    navigator.currentState!.popUntil((route) => route.isFirst);
    composerFocus.unfocus();
    progress.value = 0;
    tab.value = 0;
    scene.value = next;
    await wait(800);
  }

  Rect rectOf(GlobalKey key) {
    final box = key.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Calls [apply] once per frame with the time fraction of [ms] elapsed.
  Future<void> animate(int ms, void Function(double t) apply) async {
    await frame();
    final start = _now;
    var t = 0.0;
    while (t < 1) {
      await frame();
      t = math.min(1, (_now - start).inMicroseconds / (ms * 1000));
      apply(t);
    }
  }

  /// A finger that goes down at [from] and moves through [legs], each a
  /// target reached linearly in its milliseconds, sampled once per frame so
  /// velocity tracking sees real timestamps; a fast last leg flings.
  /// Without [release] the finger stays down.
  Future<void> drag(
    Offset from,
    List<(Offset, int)> legs, {
    bool release = true,
  }) async {
    final pointer = _pointer++;
    void send(PointerEvent event) =>
        GestureBinding.instance.handlePointerEvent(event);
    await frame();
    send(PointerDownEvent(pointer: pointer, position: from, timeStamp: _now));
    var last = from;
    var origin = from;
    for (final (target, ms) in legs) {
      final legStart = origin;
      await animate(ms, (t) {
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

  Future<void> tapAt(Offset position, {int hold = 90}) =>
      drag(position, [(position, hold)]);

  Future<void> tap(GlobalKey key, {int hold = 90}) =>
      tapAt(rectOf(key).center, hold: hold);

  /// A vertical fling through the middle of the screen, as fractions of its
  /// height.
  Future<void> fling(double from, double to) {
    final size = screen;
    return drag(Offset(size.width / 2, size.height * from), [
      (Offset(size.width / 2, size.height * to), 110),
    ]);
  }
}

Future<void> _scrollFling(StressDriver d) async {
  for (final (from, to) in [
    (.78, .28),
    (.78, .28),
    (.78, .28),
    (.3, .8),
    (.78, .28),
    (.3, .8),
  ]) {
    await d.fling(from, to);
    await d.wait(1100);
  }
}

Future<void> _groupMerge(StressDriver d) async {
  for (var cycle = 0; cycle < 3; cycle++) {
    await d.animate(1200, (t) => d.progress.value = t);
    await d.wait(250);
    await d.animate(1200, (t) => d.progress.value = 1 - t);
    await d.wait(250);
  }
}

Future<void> _routeSwipe(StressDriver d) async {
  final size = d.screen;
  final y = size.height * .5;
  await d.tap(d.openDetail);
  await d.wait(900);
  await d.fling(.78, .3);
  await d.wait(900);
  await d.drag(Offset(4, y), [
    (Offset(size.width * .45, y), 500),
    (Offset(size.width * .3, y), 400),
  ]);
  await d.wait(900);
  await d.drag(Offset(4, y), [(Offset(size.width * .8, y), 220)]);
  await d.wait(900);
  await d.tap(d.openDetail);
  await d.wait(900);
  await d.tap(d.back);
  await d.wait(900);
}

Future<void> _filteredAncestors(StressDriver d) async {
  for (var cycle = 0; cycle < 2; cycle++) {
    await d.animate(1500, (t) => d.progress.value = t);
    await d.animate(1500, (t) => d.progress.value = 1 - t);
  }
  await d.wait(300);
}

Future<void> _cupertinoSheet(StressDriver d) async {
  final size = d.screen;
  final x = size.width / 2;
  final y = size.height * .45;
  await d.tap(d.openSheet);
  await d.wait(1000);
  await d.drag(Offset(x, y), [
    (Offset(x, y + size.height * .25), 500),
    (Offset(x, y + size.height * .18), 400),
  ]);
  await d.wait(900);
  await d.fling(.8, .4);
  await d.wait(1200);
  await d.tap(d.closeSheet);
  await d.wait(1000);
}

Future<void> _controls(StressDriver d) async {
  final bar = d.rectOf(d.tabBar);
  final first = Offset(bar.left + bar.width / 8, bar.center.dy);
  final last = Offset(bar.right - bar.width / 8, bar.center.dy);
  await d.drag(first, [
    (first, 300),
    (first + const Offset(-60, -120), 600),
    (first, 500),
  ]);
  await d.wait(700);
  await d.drag(first, [(first, 250), (last, 700)]);
  await d.wait(700);
  await d.drag(last, [(last, 250), (first, 700)]);
  await d.wait(700);
  final track = d.rectOf(d.sliderKey);
  Offset along(double f) =>
      Offset(track.left + track.width * f, track.center.dy);
  await d.drag(along(d.slider.value), [
    (along(d.slider.value), 150),
    (along(.92), 700),
    (along(.08), 900),
    (along(.5), 500),
  ]);
  await d.wait(600);
  for (var i = 0; i < 4; i++) {
    await d.tap(d.switchKeys[i % 2]);
    await d.wait(450);
  }
}

/// Six lines of text, typed one character at a time.
const stressComposerMessage =
    'Glass rides above the keyboard\n'
    'while this composer grows\n'
    'one line at a time,\n'
    'pushing the thread upward\n'
    'and resizing its own capsule\n'
    'until it holds six lines.';

Future<void> _composer(StressDriver d) async {
  await d.tap(d.composer);
  await d.wait(800);
  for (var i = 1; i <= stressComposerMessage.length; i++) {
    d.composerText.value = TextEditingValue(
      text: stressComposerMessage.substring(0, i),
      selection: TextSelection.collapsed(offset: i),
    );
    await d.wait(28);
  }
  await d.wait(500);
  d.composerFocus.unfocus();
  await d.wait(800);
  d.composerText.clear();
  await d.wait(300);
}

Future<void> _platformView(StressDriver d) async {
  await d.wait(1500);
  final bar = d.rectOf(d.tabBar);
  for (final index in [1, 2, 3, 0]) {
    await d.tapAt(
      Offset(bar.left + bar.width * (index * 2 + 1) / 8, bar.center.dy),
    );
    await d.wait(700);
  }
  await d.tap(d.webAction, hold: 600);
  await d.wait(600);
  final first = Offset(bar.left + bar.width / 8, bar.center.dy);
  await d.drag(first, [
    (first, 300),
    (first + const Offset(-60, -120), 600),
    (first, 500),
  ]);
  await d.wait(800);
}

/// Collects frame timings and samples memory and thermal state per phase.
class StressRecorder {
  StressRecorder({
    Future<String?> Function()? thermalState,
    int Function()? frameNumber,
  }) : _thermalState = thermalState ?? _deviceThermalState,
       _frameNumber = frameNumber ?? _engineFrameNumber;

  final Future<String?> Function() _thermalState;
  final int Function() _frameNumber;
  final _frames = <StressFrame>[];
  final _phases = <StressPhaseRecord>[];

  static const _bench = MethodChannel('liquid_prism/bench');
  static const _thermalNames = ['nominal', 'fair', 'serious', 'critical'];

  static int _engineFrameNumber() =>
      ui.PlatformDispatcher.instance.frameData.frameNumber;

  /// The iOS runner's thermal state; null where the channel is missing.
  static Future<String?> _deviceThermalState() async {
    try {
      final stats = await _bench.invokeMapMethod<String, Object?>('stats');
      final state = stats?['thermal'];
      return state is int && state < _thermalNames.length
          ? _thermalNames[state]
          : null;
    } on MissingPluginException {
      return null;
    }
  }

  List<StressPhaseRecord> get phases => List.unmodifiable(_phases);

  void start() => SchedulerBinding.instance.addTimingsCallback(_collect);

  void stop() => SchedulerBinding.instance.removeTimingsCallback(_collect);

  void _collect(List<ui.FrameTiming> timings) =>
      _frames.addAll(timings.map(StressFrame.fromTiming));

  void skip(StressPhase phase, String reason) => _phases.add(
    StressPhaseRecord.skipped(
      name: phase.name,
      description: phase.description,
      skipReason: reason,
    ),
  );

  /// Runs [body] as [phase], tracking resident memory every 100 ms.
  Future<void> measure(StressPhase phase, Future<void> Function() body) async {
    final afterFrame = _frameNumber();
    final clock = Stopwatch()..start();
    var peak = ProcessInfo.currentRss;
    final sampler = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => peak = math.max(peak, ProcessInfo.currentRss),
    );
    try {
      await body();
    } finally {
      sampler.cancel();
    }
    final end = ProcessInfo.currentRss;
    _phases.add(
      StressPhaseRecord.ran(
        name: phase.name,
        description: phase.description,
        afterFrame: afterFrame,
        throughFrame: _frameNumber(),
        duration: clock.elapsed,
        peakRssBytes: math.max(peak, end),
        endRssBytes: end,
        thermalState: await _thermalState(),
      ),
    );
  }

  StressReport report({required String label, required DateTime startedAt}) =>
      StressReport(
        label: label,
        startedAt: startedAt,
        device: _currentDevice(),
        phases: phases,
        frames: List.unmodifiable(_frames),
      );

  static StressDevice _currentDevice() {
    final view = ui.PlatformDispatcher.instance.implicitView!;
    final logical = view.physicalSize / view.devicePixelRatio;
    final displays = ui.PlatformDispatcher.instance.displays;
    return StressDevice(
      platform: defaultTargetPlatform.name,
      os: Platform.operatingSystemVersion,
      buildMode: kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug',
      logicalSize: (logical.width, logical.height),
      devicePixelRatio: view.devicePixelRatio,
      refreshRate: displays.isEmpty ? 0 : displays.first.refreshRate,
    );
  }
}

/// Runs [phases] in order on [driver]'s app and reports them.
class StressScenario {
  StressScenario({
    required this.driver,
    required this.recorder,
    this.phases = stressPhases,
  });

  final StressDriver driver;
  final StressRecorder recorder;
  final List<StressPhase> phases;

  Future<StressReport> run({required String label}) async {
    final startedAt = DateTime.now();
    recorder.start();
    for (final phase in phases) {
      final reason = phase.unsupportedReason();
      if (reason != null) {
        recorder.skip(phase, reason);
        continue;
      }
      await driver.show(phase.scene);
      await recorder.measure(phase, () => phase.script(driver));
    }
    await driver.show(StressScene.feed);
    recorder.stop();
    return recorder.report(label: label, startedAt: startedAt);
  }
}

/// The scenario's app: one scene at a time under a dark Prism theme.
class StressApp extends StatelessWidget {
  const StressApp({
    super.key,
    required this.driver,
    this.navigatorObservers = const [],
    this.brightness = Brightness.dark,
  });

  final StressDriver driver;
  final Brightness brightness;
  final List<NavigatorObserver> navigatorObservers;

  @override
  Widget build(BuildContext context) => CupertinoApp(
    navigatorKey: driver.navigator,
    navigatorObservers: navigatorObservers,
    debugShowCheckedModeBanner: false,
    theme: CupertinoThemeData(brightness: brightness),
    builder: (context, child) => PrismTheme(
      data: PrismThemeData(brightness: brightness, glass: PrismGlass.regular),
      child: DefaultTextStyle(
        style: TextStyle(
          color: brightness == Brightness.dark
              ? const Color(0xFFFFFFFF)
              : const Color(0xFF000000),
          fontSize: 16,
        ),
        child: child!,
      ),
    ),
    home: ValueListenableBuilder(
      valueListenable: driver.scene,
      builder: (context, scene, _) => switch (scene) {
        StressScene.feed => _FeedPage(driver),
        StressScene.groups => _GroupsPage(driver),
        StressScene.filters => _FiltersPage(driver),
        StressScene.controls => _ControlsPage(driver),
        StressScene.composer => _ComposerPage(driver),
        StressScene.platformView => _PlatformViewPage(driver),
      },
    ),
  );
}

const _black = Color(0xFF000000);

Widget _tabBar(StressDriver d, {Key? key}) => ValueListenableBuilder(
  valueListenable: d.tab,
  builder: (context, tab, _) => PrismTabBar(
    key: key,
    selectedIndex: tab,
    onSelected: (index) => d.tab.value = index,
    tabs: const [
      PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house_fill)),
      PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
      PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
      PrismTab(label: 'Profile', icon: Icon(CupertinoIcons.person)),
    ],
  ),
);

/// A busy tile with a glass label and a glass button on it.
class _GlassRow extends StatelessWidget {
  const _GlassRow(this.index);

  final int index;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 120,
    child: Stack(
      fit: StackFit.expand,
      children: [
        BusyTile(index),
        Positioned(
          left: 28,
          bottom: 18,
          child: PrismSurface(
            shape: PrismShape.capsule,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text('Glass $index'),
            ),
          ),
        ),
        Positioned(
          right: 28,
          top: 18,
          child: PrismButton.icon(
            label: 'Like',
            icon: const Icon(CupertinoIcons.heart),
            onPressed: () {},
          ),
        ),
      ],
    ),
  );
}

/// Moving content behind the static pages, scrolled by [offset] points.
class _Backdrop extends StatelessWidget {
  const _Backdrop({this.offset = 0});

  final double offset;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: OverflowBox(
      alignment: Alignment.topCenter,
      maxHeight: double.infinity,
      child: Transform.translate(
        offset: Offset(0, -offset),
        child: Column(children: [for (var i = 0; i < 16; i++) BusyTile(i)]),
      ),
    ),
  );
}

class _FeedPage extends StatelessWidget {
  const _FeedPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: _black,
    title: const Text('Glass stress'),
    toolbar: [
      PrismToolbarItem(
        key: d.openDetail,
        label: 'Details',
        icon: const Icon(CupertinoIcons.square_stack),
        onPressed: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => _DetailPage(d)),
        ),
      ),
      PrismToolbarItem(
        key: d.openSheet,
        label: 'Sheet',
        icon: const Icon(CupertinoIcons.rectangle_stack),
        onPressed: () => showCupertinoSheet<void>(
          context: context,
          scrollableBuilder: (_, controller) => _SheetPage(d, controller),
        ),
      ),
    ],
    tabBar: _tabBar(d),
    slivers: [
      SliverList.builder(
        itemCount: 400,
        itemBuilder: (context, i) => _GlassRow(i),
      ),
    ],
  );
}

class _DetailPage extends StatelessWidget {
  const _DetailPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: const Color(0xFF101014),
    title: const Text('Details'),
    leading: PrismBackButton(key: d.back),
    toolbar: [
      PrismToolbarItem(
        label: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
      PrismToolbarItem(
        label: 'More',
        icon: const Icon(CupertinoIcons.ellipsis),
        onPressed: () {},
      ),
    ],
    tabBar: _tabBar(d),
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(12),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
          ),
          itemCount: 600,
          itemBuilder: (context, i) => BusyTile(i * 7, compact: true),
        ),
      ),
    ],
  );
}

class _SheetPage extends StatelessWidget {
  const _SheetPage(this.d, this.controller);

  final StressDriver d;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    sheet: true,
    scrollController: controller,
    title: const Text('Sheet'),
    toolbar: [
      PrismToolbarItem(
        key: d.closeSheet,
        label: 'Done',
        icon: const Icon(CupertinoIcons.xmark),
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
    slivers: [
      SliverList.builder(
        itemCount: 200,
        itemBuilder: (context, i) => _GlassRow(i + 1000),
      ),
    ],
  );
}

class _GroupsPage extends StatelessWidget {
  const _GroupsPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _black,
    child: ValueListenableBuilder(
      valueListenable: d.progress,
      builder: (context, t, _) {
        final gap = 40 * (1 - t);
        Widget glass(double w, double h, {Color? tint, double? radius}) =>
            PrismSurface(
              glass:
                  (tint == null
                          ? PrismGlass.regular
                          : PrismGlass.regular.tint(tint))
                      .interactive(),
              shape: radius != null
                  ? PrismShape.rect(cornerRadius: radius)
                  : w == h
                  ? PrismShape.circle
                  : PrismShape.capsule,
              child: SizedBox(width: w, height: h),
            );
        return Stack(
          fit: StackFit.expand,
          children: [
            _Backdrop(offset: 240 * t),
            SafeArea(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 40,
                  children: [
                    PrismGroup(
                      spacing: 24,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: gap,
                        children: [
                          for (var i = 0; i < 3; i++) glass(60, 60),
                        ],
                      ),
                    ),
                    PrismGroup(
                      spacing: 20,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: gap,
                        children: [
                          PrismGroup(
                            spacing: 12,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: gap / 2,
                              children: [glass(96, 48), glass(48, 48)],
                            ),
                          ),
                          PrismToolbar.group(
                            items: [
                              PrismToolbarItem(
                                label: 'Star',
                                icon: const Icon(CupertinoIcons.star),
                                onPressed: () {},
                              ),
                              PrismToolbarItem(
                                label: 'Share',
                                icon: const Icon(CupertinoIcons.share),
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    PrismGroup(
                      spacing: 32,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: gap,
                        children: [
                          glass(
                            80,
                            80,
                            tint: const Color(0xFF007AFF),
                            radius: 20,
                          ),
                          glass(
                            80,
                            80,
                            tint: const Color(0xFFFF9500),
                            radius: 20,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _FiltersPage extends StatelessWidget {
  const _FiltersPage(this.d);

  final StressDriver d;

  static const _greyscale = ColorFilter.mode(
    Color(0xFF808080),
    BlendMode.saturation,
  );

  static List<(String, Widget Function(Widget))> _cells(double t) => [
    ('Opacity 0.5', (child) => Opacity(opacity: .5, child: child)),
    (
      'FadeTransition',
      (child) => FadeTransition(
        opacity: AlwaysStoppedAnimation(.3 + .7 * t),
        child: child,
      ),
    ),
    (
      'ImageFiltered',
      (child) => ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: child,
      ),
    ),
    (
      'ColorFiltered',
      (child) => ColorFiltered(colorFilter: _greyscale, child: child),
    ),
    (
      'ShaderMask',
      (child) => ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        ).createShader(bounds),
        child: child,
      ),
    ),
    (
      'BackdropFilter',
      (child) => ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: child,
        ),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _black,
      child: ValueListenableBuilder(
        valueListenable: d.progress,
        builder: (context, t, _) => Stack(
          fit: StackFit.expand,
          children: [
            _Backdrop(offset: 160 * t),
            SafeArea(
              child: GridView.count(
                crossAxisCount: 2,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1,
                children: [
                  for (final (label, wrap) in _cells(t))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(label),
                        const SizedBox(height: 6),
                        Expanded(
                          child: wrap(
                            Stack(
                              children: [
                                Align(
                                  alignment: Alignment(t * 2 - 1, -.4),
                                  child: PrismSurface(
                                    shape: PrismShape.capsule,
                                    child: const SizedBox(
                                      width: 88,
                                      height: 44,
                                      child: Center(child: Text('Glass')),
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: const Alignment(.8, .8),
                                  child: PrismButton.icon(
                                    label: 'Like',
                                    icon: const Icon(CupertinoIcons.heart),
                                    onPressed: () {},
                                  ),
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
        ),
      ),
    );
  }
}

class _ControlsPage extends StatelessWidget {
  const _ControlsPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: _black,
    title: const Text('Controls'),
    tabBar: _tabBar(d, key: d.tabBar),
    body: Stack(
      fit: StackFit.expand,
      children: [
        const _Backdrop(offset: 60),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 80, 24, 0),
            child: Column(
              spacing: 32,
              children: [
                ValueListenableBuilder(
                  valueListenable: d.slider,
                  builder: (context, value, _) => PrismSlider(
                    key: d.sliderKey,
                    value: value,
                    onChanged: (next) => d.slider.value = next,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 32,
                  children: [
                    for (var i = 0; i < 2; i++)
                      ValueListenableBuilder(
                        valueListenable: d.switches[i],
                        builder: (context, on, _) => PrismSwitch(
                          key: d.switchKeys[i],
                          value: on,
                          onChanged: (next) => d.switches[i].value = next,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ComposerPage extends StatelessWidget {
  const _ComposerPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: _black,
    title: const Text('Composer'),
    toolbar: [
      PrismToolbarItem(
        label: 'Info',
        icon: const Icon(CupertinoIcons.info),
        onPressed: () {},
      ),
    ],
    slivers: [
      SliverList.builder(
        itemCount: 40,
        itemBuilder: (context, i) => BusyTile(i + 200),
      ),
    ],
    bottomBar: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 8,
        children: [
          Expanded(
            child: PrismTextField(
              key: d.composer,
              controller: d.composerText,
              focusNode: d.composerFocus,
              placeholder: 'Message',
              minLines: 1,
              maxLines: 6,
            ),
          ),
          PrismButton.icon(
            label: 'Send',
            variant: PrismButtonVariant.prominent,
            icon: const Icon(CupertinoIcons.arrow_up),
            onPressed: () {},
          ),
        ],
      ),
    ),
  );
}

class _PlatformViewPage extends StatelessWidget {
  const _PlatformViewPage(this.d);

  final StressDriver d;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: _black,
    title: const Text('Web view'),
    toolbar: [
      PrismToolbarItem(
        key: d.webAction,
        label: 'Reload',
        icon: const Icon(CupertinoIcons.refresh),
        onPressed: () {},
      ),
      PrismToolbarItem(
        label: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
    ],
    tabBar: _tabBar(d, key: d.tabBar),
    body: const UiKitView(viewType: stressWebViewType),
  );
}
