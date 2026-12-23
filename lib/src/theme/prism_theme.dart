import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTheme, InheritedCupertinoTheme;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_color_well_style.dart';
import 'package:liquid_prism/src/controls/prism_form_style.dart';
import 'package:liquid_prism/src/controls/prism_search_style.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions_style.dart';
import 'package:liquid_prism/src/controls/prism_segmented_style.dart';
import 'package:liquid_prism/src/controls/prism_slider_style.dart';
import 'package:liquid_prism/src/controls/prism_switch_style.dart';
import 'package:liquid_prism/src/controls/prism_text_field_style.dart';
import 'package:liquid_prism/src/controls/prism_tip_style.dart';
import 'package:liquid_prism/src/controls/prism_tooltip_style.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_lens_style.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_page_transition_style.dart';
import 'package:liquid_prism/src/navigation/prism_scaffold_style.dart';
import 'package:liquid_prism/src/navigation/prism_scroll_edge_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_toast_style.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/rendering/prism.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:material_ui/material_ui.dart' show Theme, ThemeExtension;

/// App-wide glass, motion, and component style defaults.
///
/// Every field is nullable; null inherits from an ancestor [PrismTheme] or
/// falls back to measured native iOS defaults.
///
/// ```dart
/// const PrismThemeData(
///   tint: Color(0xFF6155F5),
///   button: PrismButtonStyle(minimumSize: Size(88, 48)),
/// )
/// ```
///
/// {@category Theming & Styles}
@immutable
class PrismThemeData extends ThemeExtension<PrismThemeData>
    with Diagnosticable {
  /// Creates theme defaults; null fields inherit or fall back to native values.
  const new({
    this.haptics,
    this.brightness,
    this.materialBrightness,
    this.tint,
    this.foregroundColor,
    this.textStyle,
    this.glass,
    this.optics,
    this.blur,
    this.refraction,
    this.glassTint,
    this.reduceTransparency,
    this.renderMode,
    this.shadow,
    this.shape,
    this.motion,
    this.navigationBar,
    this.scaffold,
    this.tabBar,
    this.lens,
    this.button,
    this.switchStyle,
    this.slider,
    this.segmentedControl,
    this.toolbar,
    this.search,
    this.searchSuggestions,
    this.textField,
    this.form,
    this.toast,
    this.tooltip,
    this.tip,
    this.colorWell,
    this.controlMotion,
    this.transition,
    this.scrollEdge,
    this.pageTransition,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be between 0 and $prismMaxBlur.',
       ),
       assert(
         refraction == null || refraction >= 0,
         'refraction must be non-negative.',
       ),
       assert(
         glassTint == null || (glassTint >= 0 && glassTint <= 1),
         'glassTint must be between 0 and 1.',
       );

  /// Custom haptic feedback hook.
  final PrismHaptics? haptics;

  /// Appearance brightness for semantic colors and surfaces.
  final Brightness? brightness;

  /// Independent material appearance brightness.
  final Brightness? materialBrightness;

  /// Primary accent tint color.
  final Color? tint;

  /// Literal color for accent icons and labels: selected tabs, sidebar icons.
  final Color? foregroundColor;

  /// Base typography merged under every Prism label and title style.
  final TextStyle? textStyle;

  /// Default glass material recipe.
  final PrismGlass? glass;

  /// Default optical parameter override.
  final PrismOptics? optics;

  /// Default backdrop blur sigma in logical pixels.
  final double? blur;

  /// Default rim refraction displacement in logical pixels.
  final double? refraction;

  /// Glass tint amount in `[0, 1]`; null follows the device setting.
  final double? glassTint;

  /// Whether glass is opaque; null follows the device's Reduce Transparency.
  final bool? reduceTransparency;

  /// How glass renders; null renders [PrismRenderMode.auto].
  final PrismRenderMode? renderMode;

  /// Whether exterior and inset material shadows are painted.
  final bool? shadow;

  /// Default surface contour shape.
  final PrismShape? shape;

  /// Default spatial motion for buttons and navigation controls.
  final PrismMotion? motion;

  /// Default navigation bar styling.
  final PrismNavigationBarStyle? navigationBar;

  /// Default scaffold chrome placement styling.
  final PrismScaffoldStyle? scaffold;

  /// Default tab bar styling.
  final PrismTabBarStyle? tabBar;

  /// Shared lifted-lens styling for interactive controls.
  final PrismLensStyle? lens;

  /// Default button styling.
  final PrismButtonStyle? button;

  /// Default switch styling.
  final PrismSwitchStyle? switchStyle;

  /// Default slider styling.
  final PrismSliderStyle? slider;

  /// Default segmented control styling.
  final PrismSegmentedStyle? segmentedControl;

  /// Default toolbar styling.
  final PrismToolbarStyle? toolbar;

  /// Default search field styling.
  final PrismSearchStyle? search;

  /// Default appearance of search suggestions.
  final PrismSearchSuggestionsStyle? searchSuggestions;

  /// Default text field appearance.
  final PrismTextFieldStyle? textField;

  /// Default grouped form appearance.
  final PrismFormStyle? form;

  /// Default toast appearance, placement and motion.
  final PrismToastStyle? toast;

  /// Default tooltip appearance.
  final PrismTooltipStyle? tooltip;

  /// Default tip appearance.
  final PrismTipStyle? tip;

  /// Default color well geometry.
  final PrismColorWellStyle? colorWell;

  /// Default motion overrides for small controls.
  final PrismControlMotion? controlMotion;

  /// Default enter/exit transition styling for [PrismVisibility].
  final PrismTransitionStyle? transition;

  /// Default scroll edge styling.
  final PrismScrollEdgeStyle? scrollEdge;

  /// Default page transition corner radius, shadow, and gesture styling.
  final PrismPageTransitionStyle? pageTransition;

  /// Returns a copy with specified fields replaced.
  @override
  PrismThemeData copyWith({
    PrismHaptics? haptics,
    Brightness? brightness,
    Brightness? materialBrightness,
    Color? tint,
    Color? foregroundColor,
    TextStyle? textStyle,
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    double? refraction,
    double? glassTint,
    bool? reduceTransparency,
    PrismRenderMode? renderMode,
    bool? shadow,
    PrismShape? shape,
    PrismMotion? motion,
    PrismNavigationBarStyle? navigationBar,
    PrismScaffoldStyle? scaffold,
    PrismTabBarStyle? tabBar,
    PrismLensStyle? lens,
    PrismButtonStyle? button,
    PrismSwitchStyle? switchStyle,
    PrismSliderStyle? slider,
    PrismSegmentedStyle? segmentedControl,
    PrismToolbarStyle? toolbar,
    PrismSearchStyle? search,
    PrismSearchSuggestionsStyle? searchSuggestions,
    PrismTextFieldStyle? textField,
    PrismFormStyle? form,
    PrismToastStyle? toast,
    PrismTooltipStyle? tooltip,
    PrismTipStyle? tip,
    PrismColorWellStyle? colorWell,
    PrismControlMotion? controlMotion,
    PrismTransitionStyle? transition,
    PrismScrollEdgeStyle? scrollEdge,
    PrismPageTransitionStyle? pageTransition,
  }) => PrismThemeData(
    haptics: haptics ?? this.haptics,
    brightness: brightness ?? this.brightness,
    materialBrightness: materialBrightness ?? this.materialBrightness,
    tint: tint ?? this.tint,
    foregroundColor: foregroundColor ?? this.foregroundColor,
    textStyle: textStyle ?? this.textStyle,
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    refraction: refraction ?? this.refraction,
    glassTint: glassTint ?? this.glassTint,
    reduceTransparency: reduceTransparency ?? this.reduceTransparency,
    renderMode: renderMode ?? this.renderMode,
    shadow: shadow ?? this.shadow,
    shape: shape ?? this.shape,
    motion: motion ?? this.motion,
    navigationBar: navigationBar ?? this.navigationBar,
    scaffold: scaffold ?? this.scaffold,
    tabBar: tabBar ?? this.tabBar,
    lens: lens ?? this.lens,
    button: button ?? this.button,
    switchStyle: switchStyle ?? this.switchStyle,
    slider: slider ?? this.slider,
    segmentedControl: segmentedControl ?? this.segmentedControl,
    toolbar: toolbar ?? this.toolbar,
    search: search ?? this.search,
    searchSuggestions: searchSuggestions ?? this.searchSuggestions,
    textField: textField ?? this.textField,
    form: form ?? this.form,
    toast: toast ?? this.toast,
    tooltip: tooltip ?? this.tooltip,
    tip: tip ?? this.tip,
    colorWell: colorWell ?? this.colorWell,
    controlMotion: controlMotion ?? this.controlMotion,
    transition: transition ?? this.transition,
    scrollEdge: scrollEdge ?? this.scrollEdge,
    pageTransition: pageTransition ?? this.pageTransition,
  );

  /// Merges non-null fields from [other] over this theme data.
  PrismThemeData merge(PrismThemeData? other) => other == null
      ? this
      : PrismThemeData(
          haptics: other.haptics ?? haptics,
          brightness: other.brightness ?? brightness,
          materialBrightness: other.materialBrightness ?? materialBrightness,
          tint: other.tint ?? tint,
          foregroundColor: other.foregroundColor ?? foregroundColor,
          textStyle: textStyle?.merge(other.textStyle) ?? other.textStyle,
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          refraction: other.refraction ?? refraction,
          glassTint: other.glassTint ?? glassTint,
          reduceTransparency: other.reduceTransparency ?? reduceTransparency,
          renderMode: other.renderMode ?? renderMode,
          shadow: other.shadow ?? shadow,
          shape: other.shape ?? shape,
          motion: motion?.merge(other.motion) ?? other.motion,
          navigationBar:
              navigationBar?.merge(other.navigationBar) ?? other.navigationBar,
          scaffold: scaffold?.merge(other.scaffold) ?? other.scaffold,
          tabBar: tabBar?.merge(other.tabBar) ?? other.tabBar,
          lens: lens?.merge(other.lens) ?? other.lens,
          button: button?.merge(other.button) ?? other.button,
          switchStyle:
              switchStyle?.merge(other.switchStyle) ?? other.switchStyle,
          slider: slider?.merge(other.slider) ?? other.slider,
          segmentedControl:
              segmentedControl?.merge(other.segmentedControl) ??
              other.segmentedControl,
          toolbar: toolbar?.merge(other.toolbar) ?? other.toolbar,
          search: search?.merge(other.search) ?? other.search,
          searchSuggestions:
              searchSuggestions?.merge(other.searchSuggestions) ??
              other.searchSuggestions,
          textField: textField?.merge(other.textField) ?? other.textField,
          form: form?.merge(other.form) ?? other.form,
          toast: toast?.merge(other.toast) ?? other.toast,
          tooltip: tooltip?.merge(other.tooltip) ?? other.tooltip,
          tip: tip?.merge(other.tip) ?? other.tip,
          colorWell: colorWell?.merge(other.colorWell) ?? other.colorWell,
          controlMotion:
              controlMotion?.merge(other.controlMotion) ?? other.controlMotion,
          transition: transition?.merge(other.transition) ?? other.transition,
          scrollEdge: scrollEdge?.merge(other.scrollEdge) ?? other.scrollEdge,
          pageTransition:
              pageTransition?.merge(other.pageTransition) ??
              other.pageTransition,
        );

  /// Linearly interpolates between this theme data and [other].
  @override
  PrismThemeData lerp(
    covariant ThemeExtension<PrismThemeData>? other,
    double t,
  ) {
    if (this == other) return this;
    if (other is! PrismThemeData) return this;
    if (t == 0) return this;
    if (t == 1) return other;
    return PrismThemeData(
      haptics: t < 0.5 ? haptics : other.haptics,
      brightness: t < 0.5 ? brightness : other.brightness,
      materialBrightness: t < 0.5
          ? materialBrightness
          : other.materialBrightness,
      tint: prismLerpWhenSet(tint, other.tint, t, Color.lerp),
      foregroundColor: prismLerpWhenSet(
        foregroundColor,
        other.foregroundColor,
        t,
        Color.lerp,
      ),
      textStyle: prismLerpWhenSet(
        textStyle,
        other.textStyle,
        t,
        TextStyle.lerp,
      ),
      glass: PrismGlass.lerp(glass, other.glass, t),
      optics: PrismOptics.lerp(optics, other.optics, t),
      blur: prismLerpDouble(blur, other.blur, t, min: 0, max: prismMaxBlur),
      refraction: prismLerpDouble(refraction, other.refraction, t, min: 0),
      glassTint: prismLerpDouble(glassTint, other.glassTint, t, min: 0, max: 1),
      reduceTransparency: t < 0.5
          ? reduceTransparency
          : other.reduceTransparency,
      renderMode: t < 0.5 ? renderMode : other.renderMode,
      shadow: t < 0.5 ? shadow : other.shadow,
      shape: PrismShape.lerp(shape, other.shape, t),
      motion: PrismMotion.lerp(motion, other.motion, t),
      navigationBar: PrismNavigationBarStyle.lerp(
        navigationBar,
        other.navigationBar,
        t,
      ),
      scaffold: PrismScaffoldStyle.lerp(scaffold, other.scaffold, t),
      tabBar: PrismTabBarStyle.lerp(tabBar, other.tabBar, t),
      lens: PrismLensStyle.lerp(lens, other.lens, t),
      button: PrismButtonStyle.lerp(button, other.button, t),
      switchStyle: PrismSwitchStyle.lerp(switchStyle, other.switchStyle, t),
      slider: PrismSliderStyle.lerp(slider, other.slider, t),
      segmentedControl: PrismSegmentedStyle.lerp(
        segmentedControl,
        other.segmentedControl,
        t,
      ),
      toolbar: PrismToolbarStyle.lerp(toolbar, other.toolbar, t),
      search: PrismSearchStyle.lerp(search, other.search, t),
      searchSuggestions: PrismSearchSuggestionsStyle.lerp(
        searchSuggestions,
        other.searchSuggestions,
        t,
      ),
      textField: PrismTextFieldStyle.lerp(textField, other.textField, t),
      form: PrismFormStyle.lerp(form, other.form, t),
      toast: PrismToastStyle.lerp(toast, other.toast, t),
      tooltip: PrismTooltipStyle.lerp(tooltip, other.tooltip, t),
      tip: PrismTipStyle.lerp(tip, other.tip, t),
      colorWell: PrismColorWellStyle.lerp(colorWell, other.colorWell, t),
      controlMotion: PrismControlMotion.lerp(
        controlMotion,
        other.controlMotion,
        t,
      ),
      transition: PrismTransitionStyle.lerp(transition, other.transition, t),
      scrollEdge: PrismScrollEdgeStyle.lerp(scrollEdge, other.scrollEdge, t),
      pageTransition: PrismPageTransitionStyle.lerp(
        pageTransition,
        other.pageTransition,
        t,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismHaptics>(
          'haptics',
          haptics,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<Brightness>('brightness', brightness, defaultValue: null),
      )
      ..add(
        EnumProperty<Brightness>(
          'materialBrightness',
          materialBrightness,
          defaultValue: null,
        ),
      )
      ..add(ColorProperty('tint', tint, defaultValue: null))
      ..add(
        ColorProperty('foregroundColor', foregroundColor, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<TextStyle>(
          'textStyle',
          textStyle,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'refraction',
          refraction,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('glassTint', glassTint, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'reduceTransparency',
          reduceTransparency,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismRenderMode>(
          'renderMode',
          renderMode,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<bool>('shadow', shadow, defaultValue: null))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismMotion>('motion', motion, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismNavigationBarStyle>(
          'navigationBar',
          navigationBar,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismScaffoldStyle>(
          'scaffold',
          scaffold,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTabBarStyle>(
          'tabBar',
          tabBar,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismLensStyle>('lens', lens, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismButtonStyle>(
          'button',
          button,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSwitchStyle>(
          'switchStyle',
          switchStyle,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSliderStyle>(
          'slider',
          slider,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSegmentedStyle>(
          'segmentedControl',
          segmentedControl,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToolbarStyle>(
          'toolbar',
          toolbar,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchStyle>(
          'search',
          search,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchSuggestionsStyle>(
          'searchSuggestions',
          searchSuggestions,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTextFieldStyle>(
          'textField',
          textField,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismFormStyle>('form', form, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<PrismToastStyle>(
          'toast',
          toast,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTooltipStyle>(
          'tooltip',
          tooltip,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismTipStyle>('tip', tip, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismColorWellStyle>(
          'colorWell',
          colorWell,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismControlMotion>(
          'controlMotion',
          controlMotion,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismTransitionStyle>(
          'transition',
          transition,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismScrollEdgeStyle>(
          'scrollEdge',
          scrollEdge,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismPageTransitionStyle>(
          'pageTransition',
          pageTransition,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismThemeData &&
          other.haptics == haptics &&
          other.brightness == brightness &&
          other.materialBrightness == materialBrightness &&
          other.tint == tint &&
          other.foregroundColor == foregroundColor &&
          other.textStyle == textStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.refraction == refraction &&
          other.glassTint == glassTint &&
          other.reduceTransparency == reduceTransparency &&
          other.renderMode == renderMode &&
          other.shadow == shadow &&
          other.shape == shape &&
          other.motion == motion &&
          other.navigationBar == navigationBar &&
          other.scaffold == scaffold &&
          other.tabBar == tabBar &&
          other.lens == lens &&
          other.button == button &&
          other.switchStyle == switchStyle &&
          other.slider == slider &&
          other.segmentedControl == segmentedControl &&
          other.toolbar == toolbar &&
          other.search == search &&
          other.searchSuggestions == searchSuggestions &&
          other.textField == textField &&
          other.form == form &&
          other.toast == toast &&
          other.tooltip == tooltip &&
          other.tip == tip &&
          other.colorWell == colorWell &&
          other.controlMotion == controlMotion &&
          other.transition == transition &&
          other.scrollEdge == scrollEdge &&
          other.pageTransition == pageTransition;

  @override
  int get hashCode => Object.hashAll([
    haptics,
    brightness,
    materialBrightness,
    tint,
    foregroundColor,
    textStyle,
    glass,
    optics,
    blur,
    refraction,
    glassTint,
    reduceTransparency,
    renderMode,
    shadow,
    shape,
    motion,
    navigationBar,
    scaffold,
    tabBar,
    lens,
    button,
    switchStyle,
    slider,
    segmentedControl,
    toolbar,
    search,
    searchSuggestions,
    textField,
    form,
    toast,
    tooltip,
    tip,
    colorWell,
    controlMotion,
    transition,
    scrollEdge,
    pageTransition,
  ]);
}

/// Provides [PrismThemeData] defaults to descendant Prism widgets.
///
/// Merges with enclosing [PrismTheme] scopes by default (`inherit: true`) and
/// preserves theme overrides across routes captured via `InheritedTheme`.
///
/// A [PrismThemeData] in the ambient Material [Theme]'s `extensions` applies
/// underneath every [PrismTheme], wherever the two sit in the tree.
///
/// ```dart
/// PrismTheme(
///   data: const PrismThemeData(tint: Color(0xFF6155F5)),
///   child: myApp,
/// )
/// ```
///
/// {@category Theming & Styles}
class PrismTheme extends StatelessWidget {
  /// Creates a theme scope; set [inherit] to false to ignore ancestor themes.
  const new({
    required this.child,
    super.key,
    this.brightness,
    this.tint,
    this.data = const PrismThemeData(),
    this.inherit = true,
  });

  /// Optional brightness override merged above [data].
  final Brightness? brightness;

  /// Optional accent tint override merged above [data].
  final Color? tint;

  /// Theme defaults applied to this subtree.
  final PrismThemeData data;

  /// Whether unspecified fields inherit from an ancestor [PrismTheme].
  ///
  /// When false, ancestor [PrismTheme]s are ignored, while a [PrismThemeData]
  /// extension on the ambient Material [Theme] still applies underneath.
  final bool inherit;

  /// Subtree that receives the resolved theme.
  final Widget child;

  static final _belowMaterialTheme = Expando<bool>();

  static final _withExtension = Expando<(PrismThemeData, PrismThemeData)>();

  /// Returns the theme data for [context], or null when none is provided.
  ///
  /// Fields resolve in this order, each nullable field on its own: the
  /// nearest [PrismTheme] and those it inherits from, then a [PrismThemeData]
  /// in the ambient Material [Theme]'s `extensions`. A widget's own style
  /// sits above both, and native defaults fill what all of them leave unset.
  /// The order holds wherever the [PrismTheme] and the [Theme] sit in the
  /// tree, and [context] rebuilds when either changes, including while a
  /// Material theme animates between light and dark.
  static PrismThemeData? maybeOf(BuildContext context) {
    final scoped = _scopeOf(context);
    final extension = _extensionOf(context);
    if (extension == null) return scoped;
    if (scoped == null) return extension;
    final cached = _withExtension[scoped];
    if (cached != null && identical(cached.$1, extension)) return cached.$2;
    final merged = extension.merge(scoped);
    _withExtension[scoped] = (extension, merged);
    return merged;
  }

  /// Returns the theme data for [context], empty when none is provided.
  ///
  /// Resolves in the order [maybeOf] describes.
  static PrismThemeData of(BuildContext context) =>
      maybeOf(context) ?? const PrismThemeData();

  static PrismThemeData? _scopeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PrismThemeScope>()?.data;

  static PrismThemeData? _extensionOf(BuildContext context) {
    final cupertino = context
        .getInheritedWidgetOfExactType<InheritedCupertinoTheme>();
    if (cupertino == null) return null;
    final themed = _belowMaterialTheme[cupertino] ??=
        context.findAncestorWidgetOfExactType<Theme>() != null;
    return themed ? Theme.of(context).extension<PrismThemeData>() : null;
  }

  /// Returns the Prism brightness, else the app theme's, else the platform's.
  static Brightness brightnessOf(BuildContext context) =>
      of(context).brightness ?? CupertinoTheme.brightnessOf(context);

  /// Returns the active glass material brightness for [context].
  static Brightness materialBrightnessOf(BuildContext context) =>
      of(context).materialBrightness ?? brightnessOf(context);

  /// Returns the active [PrismColors] palette for [context].
  static PrismColors colorsOf(BuildContext context) => PrismColors(
    brightnessOf(context),
    highContrast: PrismColorResolver.of(context).highContrast,
  );

  /// Returns the active accent tint color for [context].
  static Color tintOf(BuildContext context) =>
      PrismColorResolver.of(context).maybe(of(context).tint) ??
      colorsOf(context).blue;

  @override
  Widget build(BuildContext context) => _PrismThemeScope(
    data: ((inherit ? _scopeOf(context) : null) ?? const PrismThemeData())
        .merge(data)
        .merge(PrismThemeData(brightness: brightness, tint: tint)),
    child: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<Brightness>('brightness', brightness, defaultValue: null),
      )
      ..add(ColorProperty('tint', tint, defaultValue: null))
      ..add(DiagnosticsProperty<PrismThemeData>('data', data))
      ..add(FlagProperty('inherit', value: inherit, ifTrue: 'inherit'));
  }
}

class _PrismThemeScope extends InheritedTheme {
  const new({required this.data, required super.child});

  final PrismThemeData data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      _PrismThemeScope(data: data, child: child);

  @override
  bool updateShouldNotify(_PrismThemeScope oldWidget) => data != oldWidget.data;
}

/// Implicitly animates [PrismTheme] transitions when [data] changes.
///
/// {@category Theming & Styles}
class PrismAnimatedTheme extends ImplicitlyAnimatedWidget {
  /// Creates an animated theme that interpolates [data] over [duration].
  const new({
    super.key,
    required this.data,
    required this.child,
    this.inherit = true,
    super.curve,
    super.duration = const Duration(milliseconds: 200),
    super.onEnd,
  });

  /// Target theme defaults applied to this subtree.
  final PrismThemeData data;

  /// Whether unspecified fields inherit from an ancestor [PrismTheme].
  final bool inherit;

  /// Subtree that receives the interpolated theme.
  final Widget child;

  @override
  AnimatedWidgetBaseState<PrismAnimatedTheme> createState() =>
      _PrismAnimatedThemeState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismThemeData>('data', data))
      ..add(FlagProperty('inherit', value: inherit, ifTrue: 'inherit'));
  }
}

class _PrismThemeDataTween extends Tween<PrismThemeData> {
  new({super.begin});

  @override
  PrismThemeData lerp(double t) => begin!.lerp(end, t);
}

class _PrismAnimatedThemeState
    extends AnimatedWidgetBaseState<PrismAnimatedTheme> {
  _PrismThemeDataTween? _data;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _data = visitor(
      _data,
      widget.data,
      (dynamic value) => _PrismThemeDataTween(begin: value as PrismThemeData),
    ) as _PrismThemeDataTween?;
  }

  @override
  Widget build(BuildContext context) => PrismTheme(
    data: _data!.evaluate(animation),
    inherit: widget.inherit,
    child: widget.child,
  );
}
