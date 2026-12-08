// GPU cost of glass, measured without a display: each scenario's layer tree
// is rendered offscreen as fast as the GPU accepts it, then read back so the
// clock stops only when the GPU has finished. No vsync, no thermal drift.
//
//   research/probes/gpu_bench/run.py (builds, runs and tabulates)
//
// GPU_BENCH_SCENES: comma list of scenario names (default: all).
// GPU_BENCH_FRAMES: frames per timed round (default 300).
// GPU_BENCH_SHOTS: write gpu_bench_<scene>_<PRISM_EXP>.png to the temp
// folder instead of timing.
// GPU_BENCH_ALLOC: print the Dart heap one composition of each unchanged
// scenario allocates (median heap growth over a few back-to-back
// compositions after a GC) instead of timing. Subtract `none`.
//
// The ax-<setting>-<appearance>-<backdrop> scenarios (base, rt for Reduce
// Transparency, ic for Increase Contrast) lay out bars and
// controls over the backdrops of the native accessibility captures
// (research/specs/native_accessibility_display.md) and print each element's
// rectangle as AX_RECT lines; they are for GPU_BENCH_SHOTS, not timing.
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:isolate' as isolates;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:vm_service/vm_service.dart' show VmService;
import 'package:vm_service/vm_service_io.dart';

final _scene = ValueNotifier<_Scenario>(_scenarios.first);

class _Scenario {
  const _Scenario(
    this.name,
    this.dark,
    this.build, {
    this.reduceTransparency,
    this.highContrast = false,
  });
  final String name;
  final bool dark;
  final Widget Function() build;
  final bool? reduceTransparency;
  final bool highContrast;
}

final _scenarios = <_Scenario>[
  for (final dark in [true, false]) ...[
    _Scenario('none${dark ? '' : '-light'}', dark, () => const SizedBox()),
    _Scenario('free7${dark ? '' : '-light'}', dark, _free),
    _Scenario('chrome${dark ? '' : '-light'}', dark, () => const SizedBox()),
    for (final enabled in [true, false])
      _Scenario(
        '${enabled ? 'controls' : 'disabled'}${dark ? '' : '-light'}',
        dark,
        () => _controls(enabled: enabled),
      ),
  ],
  for (final dark in [true, false])
    _Scenario('shapes${dark ? '' : '-light'}', dark, _shapes),
  for (final dark in [true, false])
    _Scenario('shapes-new${dark ? '' : '-light'}', dark, _newShapes),
  for (final dark in [true, false])
    _Scenario('concentric${dark ? '' : '-light'}', dark, _concentric),
  for (final dark in [true, false])
    _Scenario('union${dark ? '' : '-light'}', dark, _unions),
  _Scenario('buttons8', true, () => _grid(8, 104, 48)),
  // Content painted between surfaces: each needs its own fill capture.
  _Scenario('split8', true, () => _grid(8, 104, 48, split: true)),
  _Scenario('cards3', true, () => _grid(3, 354, 120, radius: 28)),
  _Scenario('bars4', true, () => _grid(4, 370, 64)),
  for (final setting in ['base', 'rt', 'ic'])
    for (final dark in [false, true])
      for (final backdrop in ['stripes', 'white', 'black'])
        _Scenario(
          'ax-$setting-${dark ? 'dark' : 'light'}-$backdrop',
          dark,
          () => _AxPanel(backdrop),
          reduceTransparency: setting == 'rt' ? true : null,
          highContrast: setting == 'ic',
        ),
  for (final variant in PrismScrollEdgeVariant.values)
    _Scenario('edge-rail-${variant.name}', false, () => _RailPage(variant)),
];

final _axKeys = <String, GlobalKey>{};

Widget _ax(String name, Widget child) =>
    KeyedSubtree(key: _axKeys.putIfAbsent(name, GlobalKey.new), child: child);

/// The native capture elements over one of its backdrops.
class _AxPanel extends StatelessWidget {
  const _AxPanel(this.backdrop);
  final String backdrop;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      switch (backdrop) {
        'white' => const ColoredBox(color: Color(0xFFFFFFFF)),
        'black' => const ColoredBox(color: Color(0xFF000000)),
        _ => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 8; i++)
              Expanded(
                child: ColoredBox(
                  color: HSVColor.fromAHSV(
                    1,
                    i * 45,
                    .9,
                    i.isEven ? .95 : .45,
                  ).toColor(),
                ),
              ),
          ],
        ),
      },
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 82,
        child: _ax('scroll edge', const PrismScrollEdge(progress: 1)),
      ),
      Positioned(
        left: 20,
        top: 100,
        child: _ax(
          'back button',
          PrismButton.icon(
            label: 'Back',
            icon: const Icon(CupertinoIcons.chevron_back),
            onPressed: () {},
          ),
        ),
      ),
      Positioned(
        left: 80,
        top: 100,
        child: _ax(
          'nav capsule',
          PrismToolbar.group(
            size: PrismToolbarSize.navigation,
            items: [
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
          ),
        ),
      ),
      Positioned(
        left: 220,
        top: 100,
        child: _ax(
          'confirm',
          PrismButton.icon(
            label: 'Done',
            variant: PrismButtonVariant.prominent,
            icon: const Icon(CupertinoIcons.checkmark),
            onPressed: () {},
          ),
        ),
      ),
      Positioned(
        left: 20,
        top: 170,
        child: Row(
          spacing: 16,
          children: [
            _ax('glass button', PrismButton(label: 'Glass', onPressed: () {})),
            _ax(
              'glass disabled',
              const PrismButton(label: 'Glass', onPressed: null),
            ),
            _ax(
              'prominent',
              PrismButton(
                label: 'Tint',
                variant: PrismButtonVariant.prominent,
                onPressed: () {},
              ),
            ),
            _ax(
              'prominent disabled',
              const PrismButton(
                label: 'Tint',
                variant: PrismButtonVariant.prominent,
                onPressed: null,
              ),
            ),
          ],
        ),
      ),
      Positioned(
        left: 20,
        top: 240,
        width: 320,
        child: _ax(
          'tab bar',
          PrismTabBar(
            tabs: const [
              PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house_fill)),
              PrismTab(label: 'Search', icon: Icon(CupertinoIcons.search)),
              PrismTab(label: 'Library', icon: Icon(CupertinoIcons.book)),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
      Positioned(
        left: 20,
        top: 340,
        width: 320,
        child: Column(
          spacing: 20,
          children: [
            Row(
              spacing: 24,
              children: [
                _ax('switch on', PrismSwitch(value: true, onChanged: (_) {})),
                _ax('switch off', PrismSwitch(value: false, onChanged: (_) {})),
              ],
            ),
            _ax('slider', PrismSlider(value: .5, onChanged: (_) {})),
            _ax(
              'segmented',
              PrismSegmentedControl<int>(
                children: const {
                  0: Text('One'),
                  1: Text('Two'),
                  2: Text('Three'),
                },
                selectedValue: 1,
                onValueChanged: (_) {},
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

void _printAxRects() {
  for (final MapEntry(:key, :value) in _axKeys.entries) {
    final box = value.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    stdout.writeln(
      'AX_RECT $key ${rect.left} ${rect.top} ${rect.right} ${rect.bottom}',
    );
  }
}

Widget _glass(double w, double h, {double? radius, bool button = false}) {
  final shape = radius == null
      ? PrismShape.capsule
      : PrismShape.rect(cornerRadius: radius);
  final content = SizedBox(
    width: w,
    height: h,
    child: const Center(child: Text('Glass')),
  );
  return button
      ? PrismButton(
          label: 'button',
          style: PrismButtonStyle(padding: EdgeInsets.zero, shape: shape),
          onPressed: () {},
          child: content,
        )
      : PrismSurface(shape: shape, child: content);
}

Widget _grid(
  int count,
  double w,
  double h, {
  double? radius,
  bool split = false,
}) => SafeArea(
  child: Center(
    child: Wrap(
      spacing: 12,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (split) const Text('·'),
          _glass(w, h, radius: radius, button: radius == null),
        ],
      ],
    ),
  ),
);

/// Seven free-standing surfaces: a card, four buttons, a bar and a puck.
Widget _free() => Stack(
  fit: StackFit.expand,
  children: [
    SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 8),
          _glass(354, 120, radius: 28),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
            children: [
              _glass(104, 48, button: true),
              _glass(104, 48, button: true),
              _glass(56, 56, button: true),
            ],
          ),
          const SizedBox(height: 16),
          _glass(180, 48, button: true),
          const SizedBox(height: 16),
          _glass(370, 64),
          const SizedBox(height: 8),
        ],
      ),
    ),
    Positioned(left: 140, top: 330, child: _glass(120, 52)),
  ],
);

Widget _shaped(PrismShape shape, double w, double h) => PrismSurface(
  shape: shape,
  child: SizedBox(width: w, height: h),
);

/// Every shape kind alone, merged in a group and batched in a group.
Widget _shapes() => SafeArea(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _shaped(PrismShape.capsule, 160, 48),
        _shaped(PrismShape.circle, 56, 56),
        _shaped(const PrismShape.rect(cornerRadius: 28), 200, 100),
        _shaped(const PrismShape.roundedRect(cornerRadius: 20), 140, 80),
        _shaped(const PrismShape.rect(cornerRadius: 0), 120, 60),
        _shaped(PrismShape.circle, 72, 120),
        PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              _shaped(PrismShape.capsule, 96, 48),
              _shaped(PrismShape.capsule, 96, 48),
            ],
          ),
        ),
        PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 80,
            children: [
              _shaped(const PrismShape.roundedRect(cornerRadius: 16), 96, 48),
              _shaped(PrismShape.circle, 48, 48),
            ],
          ),
        ),
      ],
    ),
  ),
);

/// Per-corner radii, ellipses and custom borders, alone and in a group.
Widget _newShapes() => SafeArea(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        _shaped(
          const PrismShape.uneven(
            topLeading: 28,
            topTrailing: 28,
            bottomLeading: 8,
            bottomTrailing: 8,
          ),
          200,
          100,
        ),
        _shaped(
          const PrismShape.uneven(
            topLeading: 40,
            bottomTrailing: 20,
            smooth: false,
          ),
          160,
          90,
        ),
        _shaped(const PrismShape.uneven(topLeading: 60), 140, 80),
        Directionality(
          textDirection: TextDirection.rtl,
          child: _shaped(const PrismShape.uneven(topLeading: 60), 140, 80),
        ),
        _shaped(PrismShape.ellipse, 180, 100),
        _shaped(PrismShape.ellipse, 60, 120),
        _shaped(
          const PrismShape.custom(StarBorder(points: 5, innerRadiusRatio: .5)),
          120,
          120,
        ),
        _shaped(
          const PrismShape.custom(
            BeveledRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
          ),
          140,
          70,
        ),
        PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              _shaped(
                const PrismShape.uneven(topLeading: 24, bottomLeading: 24),
                96,
                48,
              ),
              _shaped(
                const PrismShape.uneven(topTrailing: 24, bottomTrailing: 24),
                96,
                48,
              ),
            ],
          ),
        ),
      ],
    ),
  ),
);

/// Concentric glass in a card, a capsule and an explicit container.
Widget _concentric() => SafeArea(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        SizedBox(
          width: 320,
          height: 180,
          child: PrismSurface(
            shape: const PrismShape.rect(cornerRadius: 36),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        for (var i = 0; i < 2; i++)
                          const Expanded(
                            child: PrismSurface(
                              shape: PrismShape.concentric(minimum: 8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 64,
                    child: PrismSurface(
                      shape: PrismShape.concentric(minimum: 8),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          width: 260,
          height: 64,
          child: PrismSurface(
            shape: PrismShape.capsule,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  for (var i = 0; i < 3; i++)
                    const Expanded(
                      child: PrismSurface(shape: PrismShape.concentric()),
                    ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          width: 200,
          height: 140,
          child: PrismContainerShape(
            shape: const PrismShape.roundedRect(cornerRadius: 40),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: PrismSurface(
                shape: const PrismShape.concentric(),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox.square(
                      dimension: 56,
                      child: PrismSurface(
                        shape: const PrismShape.concentric(minimum: 6),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);

Widget _unionRow({required bool joined, double spacing = 8}) => PrismGroup(
  spacing: spacing,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 40,
    children: [
      for (var i = 0; i < 2; i++)
        joined
            ? PrismUnion(id: 'pair', child: _shaped(PrismShape.capsule, 96, 48))
            : _shaped(PrismShape.capsule, 96, 48),
    ],
  ),
);

/// Unions in a group: far-apart capsules, icon buttons, a merging neighbour,
/// and a stack beside one surface the size of its box.
Widget _unions() => SafeArea(
  child: Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 20,
      children: [
        _unionRow(joined: false),
        _unionRow(joined: true),
        _unionRow(joined: true, spacing: 0),
        PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 24,
            children: [
              for (final icon in [
                CupertinoIcons.bold,
                CupertinoIcons.italic,
                CupertinoIcons.underline,
              ])
                PrismUnion(
                  id: 'format',
                  child: PrismButton.icon(
                    label: 'Format',
                    icon: Icon(icon),
                    onPressed: () {},
                  ),
                ),
            ],
          ),
        ),
        PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              PrismUnion(id: 'a', child: _shaped(PrismShape.capsule, 72, 48)),
              const SizedBox(width: 36),
              PrismUnion(id: 'a', child: _shaped(PrismShape.capsule, 72, 48)),
              _shaped(PrismShape.circle, 48, 48),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 40,
          children: [
            PrismGroup(
              spacing: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 24,
                children: [
                  for (var i = 0; i < 2; i++)
                    PrismUnion(
                      id: 'stack',
                      child: _shaped(
                        const PrismShape.rect(cornerRadius: 20),
                        200,
                        48,
                      ),
                    ),
                ],
              ),
            ),
            _shaped(const PrismShape.rect(cornerRadius: 20), 200, 120),
          ],
        ),
      ],
    ),
  ),
);

/// Switches, a slider and both segmented variants, enabled or disabled.
Widget _controls({required bool enabled}) => SafeArea(
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    child: Column(
      spacing: 24,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 24,
          children: [
            PrismSwitch(value: true, onChanged: enabled ? (_) {} : null),
            PrismSwitch(value: false, onChanged: enabled ? (_) {} : null),
          ],
        ),
        PrismSlider(value: .4, onChanged: enabled ? (_) {} : null),
        for (final variant in PrismSegmentedVariant.values)
          PrismSegmentedControl<int>(
            selectedValue: 1,
            onValueChanged: enabled ? (_) {} : null,
            style: PrismSegmentedStyle(variant: variant),
            children: const {0: Text('One'), 1: Text('Two'), 2: Text('Three')},
          ),
      ],
    ),
  ),
);

/// A scrolled page with its actions in a right rail, under a scroll edge.
class _RailPage extends StatefulWidget {
  const _RailPage(this.variant);
  final PrismScrollEdgeVariant variant;

  @override
  State<_RailPage> createState() => _RailPageState();
}

class _RailPageState extends State<_RailPage> {
  final _scroll = ScrollController(initialScrollOffset: 120);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrismScaffold(
    placement: PrismChromePlacement.rightRail,
    backgroundColor: const Color(0xFFF2F2F7),
    title: const Text('Library'),
    scrollEdgeStyle: PrismScrollEdgeStyle(variant: widget.variant),
    scrollController: _scroll,
    toolbar: [
      PrismToolbarItem(
        label: 'Share',
        icon: const Icon(CupertinoIcons.share),
        onPressed: () {},
      ),
    ],
    bottomBar: PrismButton(label: 'Continue', onPressed: () {}),
    slivers: [
      SliverList.builder(
        itemCount: 24,
        itemBuilder: (context, i) => Container(
          height: 84,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: HSVColor.fromAHSV(1, (i * 37) % 360, .8, .9).toColor(),
          ),
        ),
      ),
    ],
  );
}

class _Backdrop extends StatelessWidget {
  const _Backdrop();
  @override
  Widget build(BuildContext context) => ListView.builder(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.only(top: 40),
    itemCount: 12,
    itemBuilder: (context, i) {
      final hue = ((i * 37) % 360).toDouble();
      return Container(
        height: 84,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              HSVColor.fromAHSV(1, hue, .8, .95).toColor(),
              HSVColor.fromAHSV(1, (hue + 90) % 360, .7, .35).toColor(),
            ],
          ),
        ),
        child: Text('Item $i\nSecond line of detail text for item $i'),
      );
    },
  );
}

class _App extends StatelessWidget {
  const _App();
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _scene,
    builder: (context, scene, _) {
      final brightness = scene.dark ? Brightness.dark : Brightness.light;
      final chrome = scene.name.startsWith('chrome');
      final background = scene.dark
          ? const Color(0xFF000000)
          : const Color(0xFFF2F2F7);
      return CupertinoApp(
        debugShowCheckedModeBanner: false,
        theme: CupertinoThemeData(brightness: brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(highContrast: scene.highContrast),
          child: PrismTheme(
            data: PrismThemeData(
              brightness: brightness,
              glass: PrismGlass.regular,
              reduceTransparency: scene.reduceTransparency,
            ),
            child: child!,
          ),
        ),
        home: scene.name.startsWith('ax-') || scene.name.startsWith('edge-')
            ? scene.build()
            : chrome
            ? PrismScaffold(
                backgroundColor: background,
                tabBar: PrismTabBar(
                  tabs: const [
                    PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
                    PrismTab(
                      label: 'Search',
                      icon: Icon(CupertinoIcons.search),
                    ),
                    PrismTab(
                      label: 'Saved',
                      icon: Icon(CupertinoIcons.bookmark),
                    ),
                  ],
                  selectedIndex: 0,
                  onSelected: (_) {},
                ),
                body: Stack(
                  fit: StackFit.expand,
                  children: [
                    const _Backdrop(),
                    SafeArea(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              PrismButton(
                                label: 'Back',
                                style: const PrismButtonStyle(
                                  padding: EdgeInsets.all(12),
                                ),
                                onPressed: () {},
                                child: const Icon(
                                  CupertinoIcons.chevron_back,
                                  size: 20,
                                ),
                              ),
                              const Spacer(),
                              PrismToolbar.group(
                                size: PrismToolbarSize.navigation,
                                items: [
                                  for (final icon in [
                                    CupertinoIcons.star,
                                    CupertinoIcons.share,
                                    CupertinoIcons.ellipsis,
                                  ])
                                    PrismToolbarItem(
                                      label: 'Item',
                                      icon: Icon(icon),
                                      onPressed: () {},
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : CupertinoPageScaffold(
                backgroundColor: background,
                child: Stack(
                  fit: StackFit.expand,
                  children: [const _Backdrop(), scene.build()],
                ),
              ),
      );
    },
  );
}

Future<void> _frames(int count) async {
  for (var i = 0; i < count; i++) {
    SchedulerBinding.instance.scheduleFrame();
    await SchedulerBinding.instance.endOfFrame;
  }
}

/// The current layer tree composed into a scene, as a frame does.
ui.Scene _compose() =>
    // ignore: invalid_use_of_protected_member
    RendererBinding.instance.renderViews.first.layer!.buildScene(
      ui.SceneBuilder(),
    );

/// The current layer tree rendered offscreen at the view's physical size.
Future<ui.Image> _render() async {
  final size =
      RendererBinding.instance.renderViews.first.flutterView.physicalSize;
  final scene = _compose();
  final image = await scene.toImage(size.width.round(), size.height.round());
  scene.dispose();
  return image;
}

/// Milliseconds per offscreen frame: (until submitted, until the GPU is done).
Future<(double, double)> _measure(int frames) async {
  final clock = Stopwatch()..start();
  ui.Image? last;
  for (var i = 0; i < frames; i++) {
    final image = await _render();
    last?.dispose();
    last = image;
  }
  final submitted = clock.elapsedMicroseconds / 1000 / frames;
  await last!.toByteData();
  last.dispose();
  return (submitted, clock.elapsedMicroseconds / 1000 / frames);
}

/// Dart heap one composition of the unchanged layer tree allocates.
///
/// Each sample collects garbage, then reads the heap before and after a few
/// back-to-back compositions, so new space never fills and scavenges
/// mid-sample; the slope between two counts drops the reads' own cost.
Future<double> _composedBytes(VmService service) async {
  final isolate = developer.Service.getIsolateId(isolates.Isolate.current)!;
  Future<int> grown(int count) async {
    final samples = <int>[];
    for (var sample = 0; sample < 9; sample++) {
      await service.getAllocationProfile(isolate, gc: true);
      final before = (await service.getMemoryUsage(isolate)).heapUsage!;
      for (var i = 0; i < count; i++) {
        _compose().dispose();
      }
      samples.add((await service.getMemoryUsage(isolate)).heapUsage! - before);
    }
    return (samples..sort())[samples.length ~/ 2];
  }

  return (await grown(6) - await grown(3)) / 3;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const _App());
  final only = Platform.environment['GPU_BENCH_SCENES']?.split(',');
  final frames = int.parse(Platform.environment['GPU_BENCH_FRAMES'] ?? '300');
  final shots = Platform.environment['GPU_BENCH_SHOTS'];
  final allocation = Platform.environment['GPU_BENCH_ALLOC'] == null
      ? null
      : await vmServiceConnectUri(
          (await developer.Service.controlWebServer(
            enable: true,
          )).serverWebSocketUri!.toString(),
        );
  await _frames(10);
  for (final scene in _scenarios) {
    if (only != null && !only.contains(scene.name)) continue;
    if (only == null && shots == null && scene.name.startsWith('ax-')) {
      continue;
    }
    _scene.value = scene;
    await _frames(20);
    if (allocation != null) {
      final bytes = await _composedBytes(allocation);
      stdout.writeln(
        'GPU_BENCH_ALLOC ${scene.name} bytes_per_frame=${bytes.round()}',
      );
      continue;
    }
    if (shots != null) {
      if (scene.name.startsWith('ax-')) _printAxRects();
      final image = await _render();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final tag = Platform.environment['PRISM_EXP'] ?? '';
      final file = File(
        '${Directory.systemTemp.path}/gpu_bench_${scene.name}_$tag.png',
      )..writeAsBytesSync(png!.buffer.asUint8List());
      stdout.writeln('GPU_BENCH_SHOT ${file.path}');
      continue;
    }
    await _measure(30);
    final rounds = <(double, double)>[];
    stdout.writeln('GPU_BENCH_BEGIN ${scene.name}');
    for (var i = 0; i < 3; i++) {
      rounds.add(await _measure(frames));
    }
    stdout.writeln('GPU_BENCH_END ${scene.name}');
    rounds.sort((a, b) => a.$2.compareTo(b.$2));
    stdout.writeln(
      'GPU_BENCH ${scene.name} submit_ms=${rounds[1].$1.toStringAsFixed(3)} '
      'frame_ms=${rounds[1].$2.toStringAsFixed(3)} '
      'best_ms=${rounds[0].$2.toStringAsFixed(3)}',
    );
  }
  stdout.writeln('GPU_BENCH_DONE');
  await stdout.flush();
  exit(0);
}
