import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/rendering/prism_transition_style.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Standard toolbar placement presets.
///
/// {@category Navigation & Chrome}
enum PrismToolbarSize {
  /// Uses navigation toolbar sizing.
  navigation,

  /// Uses bottom toolbar sizing.
  bottom,
}

/// Measured native gap between neighbouring toolbar capsules.
@internal
const double prismToolbarGroupSpacing = 12;

/// Native capsule height of a [PrismToolbarSize.navigation] toolbar.
@internal
const double prismNavigationToolbarHeight = 44;

/// Native capsule height of a [PrismToolbarSize.bottom] toolbar.
@internal
const double prismBottomToolbarHeight = 48;

/// Shared toolbar appearance, spacing, and back-button defaults.
///
/// Null fields inherit from `PrismThemeData.toolbar` and then native iOS
/// defaults: the native capsule height for the toolbar's [PrismToolbarSize],
/// the native gap between capsules for [groupSpacing], and
/// [showsBackHistory] on.
///
/// {@category Theming & Styles}
@immutable
class PrismToolbarStyle with Diagnosticable {
  /// Creates a partial toolbar style override.
  const new({
    this.size,
    this.height,
    this.inset,
    this.spacing,
    this.iconSize,
    this.textStyle,
    this.badgeColor,
    this.badgeTextStyle,
    this.foregroundColor,
    this.pressedColor,
    this.shape,
    this.itemShape,
    this.glass,
    this.optics,
    this.blur,
    this.motion,
    this.itemTransition,
    this.itemTransitionStyle,
    this.groupSpacing,
    this.backIcon,
    this.closeIcon,
    this.overflowIcon,
    this.backIconShift,
    this.backIconMirrors,
    this.showsBackHistory,
  }) : assert(height == null || height >= 44, 'height must be >= 44.'),
       assert(inset == null || inset >= 0, 'inset must be >= 0.'),
       assert(spacing == null || spacing >= 0, 'spacing must be >= 0.'),
       assert(iconSize == null || iconSize > 0, 'iconSize must be > 0.'),
       assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be >= 0 and <= $prismMaxBlur.',
       ),
       assert(
         groupSpacing == null || groupSpacing >= 0,
         'groupSpacing must be >= 0.',
       ),
       assert(
         backIconShift == null || backIconShift >= 0,
         'backIconShift must be >= 0.',
       );

  /// Toolbar sizing preset.
  final PrismToolbarSize? size;

  /// Capsule height in logical pixels.
  final double? height;

  /// Inner padding around items in a capsule.
  final double? inset;

  /// Gap between adjacent items in a capsule.
  final double? spacing;

  /// Default toolbar icon size.
  final double? iconSize;

  /// Default text style for label toolbar items.
  final TextStyle? textStyle;

  /// Default foreground color for toolbar items.
  final Color? foregroundColor;

  /// Badge background color.
  final Color? badgeColor;

  /// Badge text style.
  final TextStyle? badgeTextStyle;

  /// Optional fill painted while a toolbar item is pressed.
  final Color? pressedColor;

  /// Contour shape of the toolbar capsule.
  final PrismShape? shape;

  /// Contour shape of individual toolbar item press regions.
  final PrismShape? itemShape;

  /// Surface glass recipe.
  final PrismGlass? glass;

  /// Complete optical override replacing the calculated recipe.
  final PrismOptics? optics;

  /// Backdrop frost sigma override in logical pixels.
  final double? blur;

  /// Press and release spring motion.
  final PrismMotion? motion;

  /// Transition used when toolbar items enter or leave a group.
  final PrismTransition? itemTransition;

  /// Timing overrides for [itemTransition].
  final PrismTransitionStyle? itemTransitionStyle;

  /// Gap between separate capsules in a toolbar.
  final double? groupSpacing;

  /// Custom glyph for `PrismBackButton` in back mode.
  final Widget? backIcon;

  /// Custom glyph for `PrismBackButton` in close mode.
  final Widget? closeIcon;

  /// Custom glyph for the overflow menu button.
  final Widget? overflowIcon;

  /// Optical horizontal shift applied to the back glyph.
  final double? backIconShift;

  /// Whether [backIconShift] mirrors in RTL layouts.
  final bool? backIconMirrors;

  /// Whether a long press on `PrismBackButton` lists the earlier pages.
  final bool? showsBackHistory;

  /// Returns a copy with specified fields replaced.
  PrismToolbarStyle copyWith({
    PrismToolbarSize? size,
    double? height,
    double? inset,
    double? spacing,
    double? iconSize,
    TextStyle? textStyle,
    Color? badgeColor,
    TextStyle? badgeTextStyle,
    Color? foregroundColor,
    Color? pressedColor,
    PrismShape? shape,
    PrismShape? itemShape,
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    PrismMotion? motion,
    PrismTransition? itemTransition,
    PrismTransitionStyle? itemTransitionStyle,
    double? groupSpacing,
    Widget? backIcon,
    Widget? closeIcon,
    Widget? overflowIcon,
    double? backIconShift,
    bool? backIconMirrors,
    bool? showsBackHistory,
  }) => PrismToolbarStyle(
    size: size ?? this.size,
    height: height ?? this.height,
    inset: inset ?? this.inset,
    spacing: spacing ?? this.spacing,
    iconSize: iconSize ?? this.iconSize,
    textStyle: textStyle ?? this.textStyle,
    badgeColor: badgeColor ?? this.badgeColor,
    badgeTextStyle: badgeTextStyle ?? this.badgeTextStyle,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    pressedColor: pressedColor ?? this.pressedColor,
    shape: shape ?? this.shape,
    itemShape: itemShape ?? this.itemShape,
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    motion: motion ?? this.motion,
    itemTransition: itemTransition ?? this.itemTransition,
    itemTransitionStyle: itemTransitionStyle ?? this.itemTransitionStyle,
    groupSpacing: groupSpacing ?? this.groupSpacing,
    backIcon: backIcon ?? this.backIcon,
    closeIcon: closeIcon ?? this.closeIcon,
    overflowIcon: overflowIcon ?? this.overflowIcon,
    backIconShift: backIconShift ?? this.backIconShift,
    backIconMirrors: backIconMirrors ?? this.backIconMirrors,
    showsBackHistory: showsBackHistory ?? this.showsBackHistory,
  );

  /// Merges non-null fields from [other] over this style.
  PrismToolbarStyle merge(PrismToolbarStyle? other) => other == null
      ? this
      : PrismToolbarStyle(
          size: other.size ?? size,
          height: other.height ?? height,
          inset: other.inset ?? inset,
          spacing: other.spacing ?? spacing,
          iconSize: other.iconSize ?? iconSize,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          badgeColor: other.badgeColor ?? badgeColor,
          badgeTextStyle:
              badgeTextStyle?.merge(other.badgeTextStyle) ??
              other.badgeTextStyle,
          foregroundColor: other.foregroundColor ?? foregroundColor,
          pressedColor: other.pressedColor ?? pressedColor,
          shape: other.shape ?? shape,
          itemShape: other.itemShape ?? itemShape,
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          motion: motion == null && other.motion == null
              ? null
              : (motion ?? const PrismMotion()).merge(other.motion),
          itemTransition: other.itemTransition ?? itemTransition,
          itemTransitionStyle:
              itemTransitionStyle == null && other.itemTransitionStyle == null
              ? null
              : (itemTransitionStyle ?? const PrismTransitionStyle()).merge(
                  other.itemTransitionStyle,
                ),
          groupSpacing: other.groupSpacing ?? groupSpacing,
          backIcon: other.backIcon ?? backIcon,
          closeIcon: other.closeIcon ?? closeIcon,
          overflowIcon: other.overflowIcon ?? overflowIcon,
          backIconShift: other.backIconShift ?? backIconShift,
          backIconMirrors: other.backIconMirrors ?? backIconMirrors,
          showsBackHistory: other.showsBackHistory ?? showsBackHistory,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismToolbarStyle? lerp(
    PrismToolbarStyle? a,
    PrismToolbarStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismToolbarStyle(
      size: t < 0.5 ? a?.size : b?.size,
      height: prismLerpDouble(a?.height, b?.height, t, min: 44),
      inset: prismLerpDouble(a?.inset, b?.inset, t, min: 0),
      spacing: prismLerpDouble(a?.spacing, b?.spacing, t, min: 0),
      iconSize: prismLerpDouble(
        a?.iconSize,
        b?.iconSize,
        t,
        min: double.minPositive,
      ),
      textStyle: prismLerpWhenSet(
        a?.textStyle,
        b?.textStyle,
        t,
        TextStyle.lerp,
      ),
      badgeColor: prismLerpWhenSet(a?.badgeColor, b?.badgeColor, t, Color.lerp),
      badgeTextStyle: prismLerpWhenSet(
        a?.badgeTextStyle,
        b?.badgeTextStyle,
        t,
        TextStyle.lerp,
      ),
      foregroundColor: prismLerpWhenSet(
        a?.foregroundColor,
        b?.foregroundColor,
        t,
        Color.lerp,
      ),
      pressedColor: prismLerpWhenSet(
        a?.pressedColor,
        b?.pressedColor,
        t,
        Color.lerp,
      ),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      itemShape: PrismShape.lerp(a?.itemShape, b?.itemShape, t),
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      motion: PrismMotion.lerp(a?.motion, b?.motion, t),
      itemTransition: t < 0.5 ? a?.itemTransition : b?.itemTransition,
      itemTransitionStyle: PrismTransitionStyle.lerp(
        a?.itemTransitionStyle,
        b?.itemTransitionStyle,
        t,
      ),
      groupSpacing: prismLerpDouble(
        a?.groupSpacing,
        b?.groupSpacing,
        t,
        min: 0,
      ),
      backIcon: t < 0.5 ? a?.backIcon : b?.backIcon,
      closeIcon: t < 0.5 ? a?.closeIcon : b?.closeIcon,
      overflowIcon: t < 0.5 ? a?.overflowIcon : b?.overflowIcon,
      backIconShift: prismLerpDouble(
        a?.backIconShift,
        b?.backIconShift,
        t,
        min: 0,
      ),
      backIconMirrors: t < 0.5 ? a?.backIconMirrors : b?.backIconMirrors,
      showsBackHistory: t < 0.5 ? a?.showsBackHistory : b?.showsBackHistory,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<PrismToolbarSize>('size', size, defaultValue: null))
      ..add(DiagnosticsProperty<double>('height', height, defaultValue: null))
      ..add(DiagnosticsProperty<double>('inset', inset, defaultValue: null))
      ..add(DiagnosticsProperty<double>('spacing', spacing, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('iconSize', iconSize, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'textStyle',
          textStyle,
          defaultValue: null,
        ),
      )
      ..add(
        ColorProperty('foregroundColor', foregroundColor, defaultValue: null),
      )
      ..add(ColorProperty('badgeColor', badgeColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<TextStyle>(
          'badgeTextStyle',
          badgeTextStyle,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('pressedColor', pressedColor, defaultValue: null))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismShape>(
          'itemShape',
          itemShape,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismMotion>('motion', motion, defaultValue: null),
      )
      ..add(
        EnumProperty<PrismTransition>(
          'itemTransition',
          itemTransition,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTransitionStyle>(
          'itemTransitionStyle',
          itemTransitionStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'groupSpacing',
          groupSpacing,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Widget>('backIcon', backIcon, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<Widget>('closeIcon', closeIcon, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<Widget>(
          'overflowIcon',
          overflowIcon,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'backIconShift',
          backIconShift,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'backIconMirrors',
          backIconMirrors,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'showsBackHistory',
          showsBackHistory,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToolbarStyle &&
          other.size == size &&
          other.height == height &&
          other.inset == inset &&
          other.spacing == spacing &&
          other.iconSize == iconSize &&
          other.textStyle == textStyle &&
          other.badgeColor == badgeColor &&
          other.badgeTextStyle == badgeTextStyle &&
          other.foregroundColor == foregroundColor &&
          other.pressedColor == pressedColor &&
          other.shape == shape &&
          other.itemShape == itemShape &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.motion == motion &&
          other.itemTransition == itemTransition &&
          other.itemTransitionStyle == itemTransitionStyle &&
          other.groupSpacing == groupSpacing &&
          other.backIcon == backIcon &&
          other.closeIcon == closeIcon &&
          other.overflowIcon == overflowIcon &&
          other.backIconShift == backIconShift &&
          other.backIconMirrors == backIconMirrors &&
          other.showsBackHistory == showsBackHistory;

  @override
  int get hashCode => Object.hashAll([
    size,
    height,
    inset,
    spacing,
    iconSize,
    textStyle,
    badgeColor,
    badgeTextStyle,
    foregroundColor,
    pressedColor,
    shape,
    itemShape,
    glass,
    optics,
    blur,
    motion,
    itemTransition,
    itemTransitionStyle,
    groupSpacing,
    backIcon,
    closeIcon,
    overflowIcon,
    backIconShift,
    backIconMirrors,
    showsBackHistory,
  ]);
}

@internal
extension PrismToolbarStyleColors on PrismToolbarStyle {
  PrismToolbarStyle resolve(PrismColorResolver colors) => copyWith(
    textStyle: colors.text(textStyle),
    foregroundColor: colors.maybe(foregroundColor),
    badgeColor: colors.maybe(badgeColor),
    badgeTextStyle: colors.text(badgeTextStyle),
    pressedColor: colors.maybe(pressedColor),
  );
}
