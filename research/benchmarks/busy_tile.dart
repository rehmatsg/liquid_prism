import 'package:cupertino_ui/cupertino_ui.dart';

/// Busy, high-contrast content for glass to refract: photo-like gradients,
/// stripes, a bright disc and text, varied by [index].
class BusyTile extends StatelessWidget {
  const BusyTile(this.index, {super.key, this.compact = false});

  final int index;

  /// Paints only the index, for grid cells.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final hue = ((index * 37) % 360).toDouble();
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSVColor.fromAHSV(1, hue, .8, .95).toColor(),
            HSVColor.fromAHSV(1, (hue + 90) % 360, .7, .35).toColor(),
          ],
        ),
      ),
      child: CustomPaint(
        painter: _Stripes(index),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: compact
              ? Text(
                  '#$index',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Item $index',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Text('The quick brown fox jumps over the lazy dog.'),
                  ],
                ),
        ),
      ),
    );
    if (compact) return tile;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: SizedBox(height: 108, child: tile),
    );
  }
}

class _Stripes extends CustomPainter {
  _Stripes(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x66000000);
    for (var x = (index % 3) * 6.0; x < size.width * .4; x += 14) {
      canvas.drawRect(
        Rect.fromLTWH(size.width * .6 + x, 0, 3, size.height),
        paint,
      );
    }
    canvas.drawCircle(
      Offset(size.width * .85, size.height * .5),
      size.height * .28,
      Paint()..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(_Stripes old) => old.index != index;
}
