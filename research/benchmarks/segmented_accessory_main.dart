import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    const CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: _SegmentedAccessoryPage(),
    ),
  );
}

class _SegmentedAccessoryPage extends StatefulWidget {
  const new();

  @override
  State<_SegmentedAccessoryPage> createState() => _SegmentedAccessoryState();
}

class _SegmentedAccessoryState extends State<_SegmentedAccessoryPage> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 1), _run);
  }

  RenderBox? _find(bool Function(Widget widget) test) {
    RenderBox? found;
    void visit(Element element) {
      if (found != null) return;
      if (test(element.widget)) {
        found = element.findRenderObject() as RenderBox?;
        return;
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement!.visitChildren(visit);
    return found;
  }

  Future<void> _swipe(int pointer, Offset from, Offset by) async {
    final binding = GestureBinding.instance
      ..handlePointerEvent(PointerDownEvent(pointer: pointer, position: from));
    for (var i = 1; i <= 20; i++) {
      binding.handlePointerEvent(
        PointerMoveEvent(
          pointer: pointer,
          position: from + by * (i / 20),
          delta: by / 20,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
    binding.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: from + by),
    );
    await Future<void>.delayed(const Duration(milliseconds: 900));
  }

  Future<void> _run() async {
    final binding = GestureBinding.instance;
    final label = _find(
      (widget) => widget is Text && widget.data == 'Accessory row',
    )!;
    final row = label.localToGlobal(label.size.center(Offset.zero));
    final toggle = Offset(row.dx + 245, row.dy);
    binding
      ..handlePointerEvent(PointerDownEvent(pointer: 4, position: toggle))
      ..handlePointerEvent(PointerUpEvent(pointer: 4, position: toggle));
    await Future<void>.delayed(const Duration(milliseconds: 900));
    await _swipe(5, const Offset(180, 460), const Offset(0, -150));
    final box = _find((widget) => widget is PrismSegmentedControl<int>)!;
    final left = box.localToGlobal(
      Offset(box.size.width / 6, box.size.height / 2),
    );
    final span = box.size.width * 2 / 3;
    binding.handlePointerEvent(PointerDownEvent(pointer: 6, position: left));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    var last = left;
    for (var tick = 0; mounted; tick++) {
      final phase = (1 - math.cos(tick * .035)) / 2;
      final next = left + Offset(span * phase, 2 * math.sin(tick * .2));
      binding.handlePointerEvent(
        PointerMoveEvent(pointer: 6, position: next, delta: next - last),
      );
      last = next;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  @override
  Widget build(BuildContext context) => const ScaffoldLabPage();
}
