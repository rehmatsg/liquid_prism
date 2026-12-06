import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Device and fold: live platform, size class, bar and hinge readings.
class PlatformDemo extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  static String _posture(PrismFoldPosture? posture) => switch (posture) {
    PrismFoldPosture.closed => 'Closed',
    PrismFoldPosture.partiallyOpen => 'Partially open',
    PrismFoldPosture.fullyOpen => 'Fully open',
    null => 'Not reported',
  };

  static String _bars(PrismSystemChromeData? chrome) {
    if (!(chrome?.hasVerticalBar ?? false)) return 'Horizontal';
    return chrome!.verticalBarEdge == AxisDirection.left
        ? 'Rail on the left'
        : 'Rail on the right';
  }

  static String _sizeClass(PrismSizeClass? value) => switch (value) {
    PrismSizeClass.compact => 'Compact',
    PrismSizeClass.regular => 'Regular',
    null => 'Not reported',
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      PrismPlatform.iosVersion,
      PrismPlatform.systemChrome,
    ]),
    builder: (context, _) {
      final chrome = PrismPlatform.systemChrome.value;
      final version = PrismPlatform.iosVersion.value;
      final placement = PrismScaffold.placementOf(context);
      return DemoPage(
        id: 'platform',
        wallpaper: 6,
        previewHeight: 220,
        preview: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              CupertinoIcons.device_phone_portrait,
              size: 48,
              color: onWallpaper,
            ),
            const SizedBox(height: Space.s),
            WallpaperCaption(
              version == null ? 'Not running on iOS' : 'iOS $version',
            ),
          ],
        ),
        sections: [
          PrismFormSection(
            header: const Text('This device'),
            footer: Text(
              PrismPlatform.hasHinge
                  ? 'Fold it and watch the posture and angle change.'
                  : 'No hinge reported here, so the fold readings stay empty.',
            ),
            children: [
              PrismFormRow(
                label: const Text('iOS'),
                child: Text(version == null ? 'Not reported' : '$version'),
              ),
              PrismFormRow(
                label: const Text('Width Class'),
                child: Text(_sizeClass(chrome?.horizontalSizeClass)),
              ),
              PrismFormRow(
                label: const Text('Bars'),
                child: Text(_bars(chrome)),
              ),
              PrismFormRow(
                label: const Text('Chrome Placement'),
                child: Text(placement?.name ?? 'Automatic'),
              ),
              PrismFormRow(
                label: const Text('Hinge'),
                child: Text(PrismPlatform.hasHinge ? 'Present' : 'None'),
              ),
              PrismFormRow(
                key: const ValueKey('platform-posture'),
                label: const Text('Posture'),
                child: Text(_posture(PrismPlatform.foldPosture)),
              ),
              PrismFormRow(
                label: const Text('Angle'),
                child: ValueListenableBuilder<double?>(
                  valueListenable: PrismPlatform.hingeAngle,
                  builder: (context, angle, _) => Text(
                    angle == null ? 'None' : '${angle.toStringAsFixed(1)}°',
                  ),
                ),
              ),
              PrismFormRow(
                label: const Text('Dynamic Island'),
                child: ValueListenableBuilder<Rect?>(
                  valueListenable: PrismSystemChrome.dynamicIsland,
                  builder: (context, island, _) => Text(
                    island == null
                        ? 'None'
                        : '${island.width.round()} × ${island.height.round()}',
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}
