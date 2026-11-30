import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const _StretchMergeVerifyApp());
}

class _StretchMergeVerifyApp extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const CupertinoApp(
    debugShowCheckedModeBanner: false,
    home: _StretchMergeVerifyPage(),
  );
}

class _StretchMergeVerifyPage extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: const Color(0xFFFFFFFF),
    child: Stack(
      children: [
        Column(
          children: [
            for (var row = 0; row < 34; row++)
              Expanded(
                child: ColoredBox(
                  color: row.isEven
                      ? const Color(0xFFF5F5F5)
                      : const Color(0xFFDBDBDB),
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
        SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                PrismGroup(
                  spacing: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrismSurface(
                        glass: PrismGlass.regular.interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(width: 60, height: 60),
                      ),
                      const SizedBox(width: 12),
                      PrismSurface(
                        glass: PrismGlass.regular.interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(width: 60, height: 60),
                      ),
                    ],
                  ),
                ),
                PrismGroup(
                  spacing: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrismSurface(
                        glass: PrismGlass.regular
                            .tint(const Color(0xFF007AFF))
                            .interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(
                          width: 60,
                          height: 60,
                          child: Icon(
                            CupertinoIcons.star_fill,
                            color: Color(0xFFFFFFFF),
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PrismSurface(
                        glass: PrismGlass.regular
                            .tint(const Color(0xFFFF2D55))
                            .interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(
                          width: 60,
                          height: 60,
                          child: Icon(
                            CupertinoIcons.heart_fill,
                            color: Color(0xFFFFFFFF),
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PrismGroup(
                  spacing: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrismSurface(
                        glass: PrismGlass.regular.interactive(),
                        shape: PrismShape.capsule,
                        child: const SizedBox(width: 110, height: 52),
                      ),
                      const SizedBox(width: 10),
                      PrismSurface(
                        glass: PrismGlass.regular.interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(width: 52, height: 52),
                      ),
                    ],
                  ),
                ),
                PrismGroup(
                  spacing: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrismSurface(
                        glass: PrismGlass.regular
                            .tint(const Color(0xFF34C759))
                            .interactive(),
                        shape: const PrismShape.rect(cornerRadius: 20),
                        child: const SizedBox(width: 80, height: 80),
                      ),
                      const SizedBox(width: 10),
                      PrismSurface(
                        glass: PrismGlass.regular
                            .tint(const Color(0xFFFF9500))
                            .interactive(),
                        shape: const PrismShape.rect(cornerRadius: 20),
                        child: const SizedBox(width: 80, height: 80),
                      ),
                    ],
                  ),
                ),
                PrismGroup(
                  spacing: 40,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PrismSurface(
                        glass: PrismGlass.regular.interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(width: 60, height: 60),
                      ),
                      const SizedBox(width: 8),
                      PrismSurface(
                        glass: PrismGlass.regular
                            .tint(const Color(0xFF007AFF))
                            .interactive(),
                        shape: PrismShape.circle,
                        child: const SizedBox(width: 60, height: 60),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
