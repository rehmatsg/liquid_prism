import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/app/app_scope.dart';

/// The iOS Liquid Glass setting, rebuilt: one slider from clear to tinted.
class LiquidGlassPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final settings = AppScope.of(context).settings;
    Widget glass(PrismShape shape, Widget child) =>
        PrismSurface(shape: shape, child: child);
    return ValueListenableBuilder<double?>(
      valueListenable: PrismSystemChrome.deviceGlassTintAmount,
      builder: (context, device, _) => PrismScaffold(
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
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                26,
                                18,
                                20,
                              ),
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
                                    'Learn about the design and history of '
                                    'the atrium, and discover the light that '
                                    'fills it from morning to dusk.',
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
                        const Image(
                          image: AssetImage('assets/symbols/liquid_glass.png'),
                          width: 28,
                          color: Color(0xFF8A8A8E),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrismSlider(
                            label: 'Liquid Glass',
                            value: settings.glassTint ?? device ?? .5,
                            divisions: 2,
                            onChanged: (value) => settings.glassTint = value,
                            style: const PrismSliderStyle(showTicks: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Image(
                          image: AssetImage(
                            'assets/symbols/liquid_glass_fill.png',
                          ),
                          width: 28,
                          color: Color(0xFF8A8A8E),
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
      ),
    );
  }
}
