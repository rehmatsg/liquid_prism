import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/data/models.dart';

/// A round contact picture, falling back to initials on a tinted disc.
class ContactAvatar extends StatelessWidget {
  /// Creates an avatar [size] points across.
  const new({super.key, required this.contact, this.size = 52});

  /// Whose picture to show.
  final Contact contact;

  /// The diameter in points.
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget face;
    if (contact.assistant) {
      face = _PrismMark(size: size);
    } else if (contact.avatar case final asset?) {
      face = Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
        errorBuilder: (context, error, stack) =>
            _Initials(contact: contact, size: size),
      );
    } else {
      face = _Initials(contact: contact, size: size);
    }
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(dimension: size, child: face),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const new({required this.contact, required this.size});

  final Contact contact;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    final top = HSLColor.fromAHSL(1, contact.hue, .55, dark ? .52 : .68);
    final bottom = HSLColor.fromAHSL(1, contact.hue, .6, dark ? .38 : .52);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top.toColor(), bottom.toColor()],
        ),
      ),
      child: Center(
        child: Text(
          contact.initials,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size * .4,
            fontWeight: FontWeight.w600,
            letterSpacing: .2,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}

class _PrismMark extends StatelessWidget {
  const new({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: SweepGradient(
        colors: [
          Color(0xFF5E5CE6),
          Color(0xFF0A84FF),
          Color(0xFF30D5C8),
          Color(0xFFFF9F0A),
          Color(0xFFFF375F),
          Color(0xFF5E5CE6),
        ],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [Color(0x66FFFFFF), Color(0x00FFFFFF)],
        ),
      ),
      child: Icon(
        CupertinoIcons.sparkles,
        size: size * .5,
        color: const Color(0xFFFFFFFF),
      ),
    ),
  );
}
