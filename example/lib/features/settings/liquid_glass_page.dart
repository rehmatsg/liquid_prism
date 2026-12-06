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
                        CustomPaint(
                          size: const Size(26, 19),
                          painter: _GlassGlyph(
                            colors.secondaryLabel,
                            filled: false,
                          ),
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
                        CustomPaint(
                          size: const Size(26, 19),
                          painter: _GlassGlyph(
                            colors.secondaryLabel,
                            filled: true,
                          ),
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

/// The Liquid Glass setting glyph: a pane refracted by a capsule in front of
/// it when clear, and two filled shapes when tinted.
class _GlassGlyph extends CustomPainter {
  const new(this.ink, {required this.filled});

  final Color ink;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final weight = size.height * .1;
    final back = RRect.fromRectAndRadius(
      Rect.fromLTWH(weight / 2, weight / 2, size.width * .7, size.height * .64),
      Radius.circular(size.height * .17),
    );
    final frontRect = Rect.fromLTWH(
      size.width * .23,
      size.height * .31,
      size.width * .77 - weight / 2,
      size.height * .69 - weight / 2,
    );
    final front = RRect.fromRectAndRadius(
      frontRect,
      Radius.circular(frontRect.height / 2),
    );
    final behind = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(filled ? front.inflate(weight) : front),
    );
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight;
    canvas
      ..save()
      ..clipPath(behind)
      ..drawRRect(
        back,
        filled ? (Paint()..color = ink.withValues(alpha: .6)) : stroke,
      )
      ..restore();
    if (filled) {
      canvas.drawRRect(front, Paint()..color = ink);
      return;
    }
    final centre = frontRect.center;
    canvas
      ..save()
      ..clipRRect(front)
      ..translate(centre.dx, centre.dy)
      ..scale(.72)
      ..translate(-centre.dx, -centre.dy)
      ..drawRRect(back, stroke..strokeWidth = weight / .72)
      ..restore()
      ..drawRRect(front, stroke..strokeWidth = weight);
  }

  @override
  bool shouldRepaint(_GlassGlyph oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.filled != filled;
}
