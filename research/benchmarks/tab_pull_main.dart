import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _poses = [
  Offset.zero,
  Offset(-60, 0),
  Offset(-100, 20),
  Offset(0, -180),
  Offset(-90, -90),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const _TabPullApp());
}

class _TabPullApp extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const CupertinoApp(
    debugShowCheckedModeBanner: false,
    theme: CupertinoThemeData(brightness: Brightness.dark),
    home: PrismTheme(
      data: PrismThemeData(brightness: Brightness.dark),
      child: _TabPullPage(),
    ),
  );
}

class _TabPullPage extends StatefulWidget {
  const new();

  @override
  State<_TabPullPage> createState() => _TabPullPageState();
}

class _TabPullPageState extends State<_TabPullPage> {
  final _bar = GlobalKey();
  final _toolbar = GlobalKey();
  var _pose = -1;
  var _tab = 0;
  Timer? _timer;
  static const _pointer = 77;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _next());
    Timer(const Duration(seconds: 1), _next);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Offset get _start {
    final box = _bar.currentContext!.findRenderObject()! as RenderBox;
    return box.localToGlobal(Offset(8 + 43, box.size.height / 2));
  }

  Future<void> _next() async {
    final binding = GestureBinding.instance;
    final start = _start;
    if (_pose >= 0) {
      binding.handlePointerEvent(
        PointerUpEvent(pointer: _pointer, position: start + _poses[_pose]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
    if (!mounted) return;
    setState(() {
      _pose = (_pose + 1) % _poses.length;
      _tab = 0;
    });
    final target = _poses[_pose];
    final toolbar = _toolbar.currentContext!.findRenderObject()! as RenderBox;
    final press = toolbar.localToGlobal(toolbar.size.center(Offset.zero));
    binding.handlePointerEvent(
      PointerUpEvent(pointer: _pointer + 1, position: press),
    );
    if (_pose.isOdd) {
      binding.handlePointerEvent(
        PointerDownEvent(pointer: _pointer + 1, position: press),
      );
    }
    binding.handlePointerEvent(
      PointerDownEvent(pointer: _pointer, position: start),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    for (var i = 1; i <= 20; i++) {
      binding.handlePointerEvent(
        PointerMoveEvent(
          pointer: _pointer,
          position: start + target * (i / 20),
          delta: target / 20,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: const Color(0xFF000000),
    title: const Text('Probe'),
    leading: PrismBackButton(key: _toolbar, onPressed: () {}),
    toolbar: [
      PrismToolbarItem(
        icon: const Icon(CupertinoIcons.sun_max),
        label: 'Light',
        onPressed: () {},
      ),
      PrismToolbarItem(
        icon: const Icon(CupertinoIcons.photo),
        label: 'Photo',
        onPressed: () {},
      ),
    ],
    body: Stack(
      children: [
        Positioned(
          left: 24,
          top: 80,
          child: Text(
            _pose < 0 ? 'idle' : 'pose $_pose ${_poses[_pose]}',
            style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 17),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 60,
          child: Center(
            child: PrismTabBar(
              key: _bar,
              selectedIndex: _tab,
              onSelected: (index) => setState(() => _tab = index),
              tabs: const [
                PrismTab(label: 'Explore', icon: Icon(CupertinoIcons.sparkles)),
                PrismTab(
                  label: 'Studio',
                  icon: Icon(CupertinoIcons.slider_horizontal_3),
                ),
                PrismTab(
                  label: 'Library',
                  icon: Icon(CupertinoIcons.square_grid_2x2_fill),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
