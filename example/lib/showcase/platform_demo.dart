import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// Live platform, size class and fold readings from the host device.
class PlatformDemo extends StatelessWidget {
  /// Creates a [PlatformDemo].
  const new({super.key});

  static String _posture(PrismFoldPosture? posture) => switch (posture) {
    PrismFoldPosture.closed => 'Closed',
    PrismFoldPosture.partiallyOpen => 'Partially open',
    PrismFoldPosture.fullyOpen => 'Fully open',
    null => 'Unknown',
  };

  static String _bars(PrismSystemChromeData? chrome) {
    if (!(chrome?.hasVerticalBar ?? false)) return 'Off';
    return chrome!.verticalBarEdge == AxisDirection.left
        ? 'On the left'
        : 'On the right';
  }

  static String _sizeClass(PrismSizeClass? value) => switch (value) {
    PrismSizeClass.compact => 'Compact',
    PrismSizeClass.regular => 'Regular',
    null => 'Unknown',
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
      return PrismFormSection(
        style: const PrismFormStyle(margin: EdgeInsets.zero),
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
            label: const Text('Width class'),
            child: Text(_sizeClass(chrome?.horizontalSizeClass)),
          ),
          PrismFormRow(
            label: const Text('Vertical bars'),
            child: Text(_bars(chrome)),
          ),
          PrismFormRow(
            label: const Text('Hinge'),
            child: Text(PrismPlatform.hasHinge ? 'Present' : 'None'),
          ),
          PrismFormRow(
            key: const ValueKey('demo-platform-posture'),
            label: const Text('Posture'),
            child: Text(_posture(PrismPlatform.foldPosture)),
          ),
          PrismFormRow(
            label: const Text('Angle'),
            child: ValueListenableBuilder<double?>(
              valueListenable: PrismPlatform.hingeAngle,
              builder: (context, angle, _) =>
                  Text(angle == null ? 'None' : '${angle.toStringAsFixed(1)}°'),
            ),
          ),
        ],
      );
    },
  );
}
