import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Stretch: rubber-band physics on glass and on ordinary content.
class StretchDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<StretchDemo> createState() => _StretchDemoState();
}

class _StretchDemoState extends State<StretchDemo> {
  var _sheetPhysics = false;
  var _pressGrowth = true;
  var _horizontal = true;
  var _vertical = true;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'stretch',
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrismStretch(
            key: const ValueKey('stretch-preview'),
            physics: _sheetPhysics
                ? PrismStretchPhysics.sheet
                : PrismStretchPhysics.native,
            pressGrowth: _pressGrowth,
            allowLeft: _horizontal,
            allowRight: _horizontal,
            allowUp: _vertical,
            allowDown: _vertical,
            child: const SizedBox(
              width: 180,
              height: 72,
              child: PrismSurface(
                shape: PrismShape.capsule,
                child: Center(
                  child: Text(
                    'Pull me',
                    style: TextStyle(
                      color: onWallpaper,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.l),
          const WallpaperCaption('Drag in any direction, then let go.'),
        ],
      ),
      sections: [
        PrismFormSection(
          header: const Text('Not just glass'),
          footer: const Text(
            'The same physics stretches any widget, here a card that resists '
            'upward pulls the way a sheet does.',
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: PrismStretch(
                physics: PrismStretchPhysics.sheet,
                alignment: Alignment.bottomCenter,
                allowDown: false,
                allowLeft: false,
                allowRight: false,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colors.secondarySystemFill,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(Space.l),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.arrow_up,
                          color: colors.secondaryLabel,
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            'Pull this card up',
                            style: AppText.body.copyWith(color: colors.label),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Options'),
          children: [
            SwitchRow(
              label: 'Sheet Physics',
              value: _sheetPhysics,
              onChanged: (value) => setState(() => _sheetPhysics = value),
            ),
            SwitchRow(
              label: 'Grow on Press',
              value: _pressGrowth,
              onChanged: (value) => setState(() => _pressGrowth = value),
            ),
            SwitchRow(
              label: 'Horizontal',
              value: _horizontal,
              onChanged: (value) => setState(() => _horizontal = value),
            ),
            SwitchRow(
              label: 'Vertical',
              value: _vertical,
              onChanged: (value) => setState(() => _vertical = value),
            ),
          ],
        ),
        const PrismFormSection(
          header: Text('Rubber band'),
          footer: Text(
            'PrismRubberBand is the hyperbolic resistance iOS applies past '
            'an edge: free at first, then ever stiffer.',
          ),
          children: [SizedBox(height: 120, child: _RubberBandCurve())],
        ),
      ],
    );
  }
}

class _RubberBandCurve extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.l),
    child: CustomPaint(
      painter: _CurvePainter(
        PrismColors.of(context).tertiaryLabel,
        PrismTheme.tintOf(context),
      ),
      size: Size.infinite,
    ),
  );
}

class _CurvePainter extends CustomPainter {
  new(this.axis, this.curve);

  final Color axis;
  final Color curve;

  @override
  void paint(Canvas canvas, Size size) {
    const band = PrismRubberBand.sheet;
    const reach = 600.0;
    final peak = band.transform(reach);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = axis,
    );
    final path = Path()..moveTo(0, size.height);
    for (var i = 1; i <= 60; i++) {
      final offset = reach * i / 60;
      path.lineTo(
        size.width * i / 60,
        size.height - size.height * band.transform(offset) / peak,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = curve
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.axis != axis || old.curve != curve;
}
