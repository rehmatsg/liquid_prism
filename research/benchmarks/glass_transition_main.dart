import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_prism/liquid_prism.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  timeDilation = const int.fromEnvironment(
    'DILATION',
    defaultValue: 1,
  ).toDouble();
  runApp(const _TransitionApp());
}

class _TransitionApp extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const CupertinoApp(
    debugShowCheckedModeBanner: false,
    home: PrismTheme(
      data: PrismThemeData(brightness: Brightness.light),
      child: _TransitionPage(),
    ),
  );
}

class _TransitionPage extends StatefulWidget {
  const new();

  @override
  State<_TransitionPage> createState() => _TransitionPageState();
}

class _TransitionPageState extends State<_TransitionPage> {
  var _shown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      Duration(milliseconds: (1800 * timeDilation).round()),
      (_) => setState(() => _shown = !_shown),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _row(PrismTransition transition) => PrismGroup(
    spacing: 20,
    child: SizedBox(
      width: 150,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            left: _shown ? 10 : 45,
            child: PrismButton.icon(
              icon: const Icon(CupertinoIcons.pencil),
              label: 'Draw',
              onPressed: () {},
            ),
          ),
          Positioned(
            left: 80,
            child: PrismVisibility(
              visible: _shown,
              transition: transition,
              child: PrismButton.icon(
                icon: const Icon(CupertinoIcons.trash),
                label: 'Erase',
                onPressed: () {},
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Column(
          children: [
            for (var index = 0; index < 60; index++)
              Expanded(
                child: ColoredBox(
                  color: index.isEven
                      ? const Color(0xFFF5F5F5)
                      : const Color(0xFF999999),
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row(PrismTransition.matchedGeometry),
            const SizedBox(height: 40),
            _row(PrismTransition.materialize),
          ],
        ),
      ),
    ],
  );
}
