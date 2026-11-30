import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _dark = bool.fromEnvironment('PRISM_GLOW_DARK', defaultValue: true);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    const CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: _dark ? Brightness.dark : Brightness.light,
      ),
      home: PrismTheme(
        data: PrismThemeData(
          brightness: _dark ? Brightness.dark : Brightness.light,
        ),
        child: _TouchGlowPage(),
      ),
    ),
  );
}

class _TouchGlowPage extends StatefulWidget {
  const new();

  @override
  State<_TouchGlowPage> createState() => _TouchGlowPageState();
}

class _TouchGlowPageState extends State<_TouchGlowPage> {
  final _keys = [GlobalKey(), GlobalKey(), GlobalKey()];
  static const _fractions = [.5, .2, .2];
  var _step = 0;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 1), _next);
  }

  Future<void> _next() async {
    if (!mounted) return;
    final index = _step % _keys.length;
    final box = _keys[index].currentContext!.findRenderObject()! as RenderBox;
    final point = box.localToGlobal(
      Offset(box.size.width * _fractions[index], box.size.height / 2),
    );
    final binding = GestureBinding.instance
      ..handlePointerEvent(PointerDownEvent(pointer: 9, position: point));
    await Future<void>.delayed(const Duration(milliseconds: 2400));
    binding.handlePointerEvent(PointerUpEvent(pointer: 9, position: point));
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    setState(() => _step++);
    unawaited(_next());
  }

  Widget _glass(int index, Size size, PrismShape shape, Widget child) =>
      PrismSurface(
        key: _keys[index],
        glass: PrismGlass.regular.interactive(),
        shape: shape,
        child: SizedBox.fromSize(
          size: size,
          child: Center(child: child),
        ),
      );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _dark ? const Color(0xFF000000) : const Color(0xFFF2F2F2),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 44,
        children: [
          Text('step ${_step % 3}'),
          _glass(
            0,
            const Size.square(44),
            PrismShape.circle,
            const Icon(CupertinoIcons.star),
          ),
          _glass(
            1,
            const Size(140, 48),
            PrismShape.capsule,
            const Text('Capsule'),
          ),
          _glass(
            2,
            const Size(300, 60),
            PrismShape.capsule,
            const Text('Wide capsule'),
          ),
        ],
      ),
    ),
  );
}
