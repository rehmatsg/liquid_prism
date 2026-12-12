import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/theme/typography.dart';

const double _badgeHeight = 18.33;

/// Badge indicator displayed on a tab or toolbar item.
///
/// {@category Controls}
@immutable
final class PrismBadge with Diagnosticable {
  /// Creates a compact activity dot badge.
  const new dot({this.semanticLabel})
    : count = null,
      overflow = null,
      label = null;

  /// Creates a numeric count badge with optional [overflow] cap.
  const new count(int this.count, {this.overflow, this.semanticLabel})
    : assert(count >= 0, 'count must be non-negative.'),
      assert(overflow == null || overflow > 0, 'overflow must be positive.'),
      label = null;

  /// Creates a badge displaying short custom text.
  const new text(String this.label, {String? semanticLabel})
    : count = null,
      overflow = null,
      semanticLabel = semanticLabel ?? label;

  /// Numeric count, if constructed with [PrismBadge.count].
  final int? count;

  /// Maximum count displayed before appending `+`.
  final int? overflow;

  /// Custom text label, if constructed with [PrismBadge.text].
  final String? label;

  /// Accessible announcement; null on a dot or count uses [PrismLocalizations].
  final String? semanticLabel;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('count', count, defaultValue: null))
      ..add(IntProperty('overflow', overflow, defaultValue: null))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(StringProperty('semanticLabel', semanticLabel, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismBadge &&
          other.count == count &&
          other.overflow == overflow &&
          other.label == label &&
          other.semanticLabel == semanticLabel;

  @override
  int get hashCode => Object.hash(count, overflow, label, semanticLabel);
}

@internal
extension PrismBadgeSemantics on PrismBadge {
  String? textOf(BuildContext context) {
    if (label != null) return label;
    final value = count;
    if (value == null) return null;
    final strings = PrismLocalizations.of(context);
    final cap = overflow;
    if (cap != null && value > cap) return '${strings.formatBadgeCount(cap)}+';
    return strings.formatBadgeCount(value);
  }

  String semanticLabelOf(BuildContext context) {
    if (semanticLabel case final label?) return label;
    final strings = PrismLocalizations.of(context);
    final value = count;
    return value == null
        ? strings.newActivityBadgeLabel
        : strings.formatBadgeCount(value);
  }
}

@internal
class PrismBadgeView extends StatelessWidget {
  const new({
    super.key,
    required this.badge,
    this.height = _badgeHeight,
    this.color,
    this.textStyle,
  });

  final PrismBadge badge;
  final double height;
  final Color? color;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final text = badge.textOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final size = height * (text == null ? 1 : scale.clamp(1.0, 2.0));
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Container(
          constraints: BoxConstraints(minWidth: size, minHeight: size),
          padding: text == null
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 4),
          decoration: ShapeDecoration(
            color: color ?? PrismColors.of(context).red,
            shape: const StadiumBorder(),
          ),
          alignment: Alignment.center,
          child: text == null
              ? null
              : Text(
                  text,
                  maxLines: 1,
                  softWrap: false,
                  style: prismTextStyle(
                    context,
                    const TextStyle(
                      fontSize: 12,
                      height: 14.33 / 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFFFFFFF),
                    ),
                  ).merge(textStyle),
                ),
        ),
      ),
    );
  }
}

@internal
class PrismBadgedIcon extends StatelessWidget {
  const new({
    super.key,
    required this.child,
    this.badge,
    this.color,
    this.textStyle,
  });

  final Widget child;
  final PrismBadge? badge;
  final Color? color;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    if (badge == null) return child;
    final size = IconTheme.of(context).size ?? 24;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        PositionedDirectional(
          top: size / 2 - 24.5 + _badgeHeight / 2,
          start: size - 5 + _badgeHeight / 2,
          child: FractionalTranslation(
            translation: Offset(
              Directionality.of(context) == TextDirection.rtl ? .5 : -.5,
              -.5,
            ),
            child: PrismBadgeView(
              badge: badge,
              color: color,
              textStyle: textStyle,
            ),
          ),
        ),
      ],
    );
  }
}
