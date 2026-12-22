import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism.dart';
import 'package:liquid_prism/src/rendering/prism_display.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

const _opticsShape = PrismShape.rect(cornerRadius: 32);

/// Live backdrop glass with sharp foreground content.
///
/// Defaults to [PrismGlass.regular] and a continuous rounded rectangle when
/// neither local overrides nor [PrismThemeData] specify them.
///
/// ```dart
/// const PrismSurface(
///   glass: PrismGlass.clear,
///   shape: PrismShape.rect(cornerRadius: 24),
///   child: Padding(
///     padding: EdgeInsets.all(16),
///     child: Text('Hello'),
///   ),
/// )
/// ```
///
/// {@category Surfaces & Glass}
class PrismSurface extends StatelessWidget {
  /// Creates a surface using local, themed, and native material defaults.
  const new({
    super.key,
    this.glass,
    this.blur,
    this.optics,
    this.shape,
    this.shadow,
    this.renderMode,
    this.child,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be null or in [0, $prismMaxBlur]',
       );

  /// Material override, otherwise inherited from the theme.
  final PrismGlass? glass;

  /// Backdrop blur sigma in logical pixels.
  final double? blur;

  /// Complete optical override for the material recipe.
  final PrismOptics? optics;

  /// Surface contour; null uses a rounded rectangle with [optics], else the
  /// theme's shape.
  final PrismShape? shape;

  /// Whether exterior and inset material shadows are painted.
  final bool? shadow;

  /// How this surface renders, otherwise inherited from the theme.
  final PrismRenderMode? renderMode;

  /// Foreground content painted above the glass.
  final Widget? child;

  @override
  Widget build(BuildContext context) => RawPrismSurface(
    glass: glass,
    blur: blur,
    optics: optics,
    shape: shape,
    shadow: shadow,
    renderMode: renderMode,
    child: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('shadow', shadow, defaultValue: null))
      ..add(
        EnumProperty<PrismRenderMode>(
          'renderMode',
          renderMode,
          defaultValue: null,
        ),
      );
  }
}

/// Internal surface with resolved component roles and optical state.
@internal
class RawPrismSurface extends StatefulWidget {
  const new({
    super.key,
    this.glass,
    this.blur,
    this.optics,
    this.shape,
    this.shadow,
    this.renderMode,
    this.child,
    this.role = PrismRole.surface,
    this.lensRim = 0,
    this.underlay = 0,
    this.resting = false,
    this.materialOptics = false,
    this.disabledProminent = false,
    this.thickness,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be null or in [0, $prismMaxBlur]',
       ),
       assert(lensRim >= 0, 'lensRim must be nonnegative'),
       assert(underlay >= 0, 'underlay must be nonnegative');
  final PrismGlass? glass;
  final double? blur;

  final PrismOptics? optics;

  final PrismShape? shape;

  final bool? shadow;

  final PrismRenderMode? renderMode;
  @internal
  final PrismRole role;

  @internal
  final double lensRim;

  @internal
  final double underlay;

  @internal
  final bool resting;

  @internal
  final bool materialOptics;
  @internal
  final bool disabledProminent;

  /// Greatest extent the material is treated as having.
  ///
  /// Larger glass blurs, brightens and shades more; glass that belongs with a
  /// smaller piece takes that piece's extent to look the same.
  @internal
  final double? thickness;
  final Widget? child;
  @override
  State<RawPrismSurface> createState() => _RawPrismSurfaceState();
  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismOptics>('optics', optics))
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass))
      ..add(DoubleProperty('blur', blur))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape))
      ..add(EnumProperty<PrismRenderMode>('renderMode', renderMode));
  }
}

class _RawPrismSurfaceState extends State<RawPrismSurface> {
  final _container = PrismContainer();
  PrismGlass get _material =>
      widget.glass ?? _theme.glass ?? PrismGlass.regular;
  PrismThemeData _theme = const PrismThemeData();

  bool get _frosted =>
      (widget.renderMode ?? _theme.renderMode) == PrismRenderMode.frosted;

  final ValueListenable<double?> _deviceTint =
      PrismSystemChrome.deviceGlassTintAmount;
  final ValueListenable<bool> _reduceTransparency =
      PrismSystemChrome.reduceTransparency;
  @override
  void initState() {
    super.initState();
    _deviceTint.addListener(_deviceTintChanged);
    _reduceTransparency.addListener(_reduceTransparencyChanged);
    PrismDisplay.headroom.addListener(_displayChanged);
  }

  void _displayChanged() {
    if (mounted) setState(() {});
  }

  void _deviceTintChanged() {
    if (mounted && _theme.glassTint == null) setState(() {});
  }

  void _reduceTransparencyChanged() {
    if (mounted && _theme.reduceTransparency == null) setState(() {});
  }

  double _tint = GlassTint.standard;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('glassTint', _tint));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _theme = PrismTheme.of(context);
    _ensureShader();
  }

  ui.FragmentShader? _shader;
  @override
  void didUpdateWidget(RawPrismSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureShader();
  }

  bool _loadingShader = false;
  void _ensureShader() {
    if (_material.variant == PrismGlassVariant.identity ||
        _material.isInteractive ||
        _frosted ||
        _shader != null ||
        _loadingShader) {
      return;
    }
    if (PrismShaderCache.program != null) {
      _shader = PrismShaderCache.createShader();
    } else if (PrismShaderCache.loadable) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    _loadingShader = true;
    try {
      await PrismShaderCache.ensureLoaded();
      if (mounted &&
          PrismShaderCache.program != null &&
          _material.variant != PrismGlassVariant.identity &&
          !_material.isInteractive) {
        setState(() {
          _shader = PrismShaderCache.createShader();
        });
      }
    } finally {
      _loadingShader = false;
    }
  }

  @override
  void dispose() {
    _deviceTint.removeListener(_deviceTintChanged);
    _reduceTransparency.removeListener(_reduceTransparencyChanged);
    PrismDisplay.headroom.removeListener(_displayChanged);
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_material.variant == PrismGlassVariant.identity) {
      return widget.child ?? const SizedBox.shrink();
    }
    if (_material.isInteractive) {
      return PrismPressable.feedback(
        child: RawPrismSurface(
          glass: _material.interactive(false),
          optics: widget.optics,
          shape: widget.shape,
          shadow: widget.shadow,
          blur: widget.blur,
          renderMode: widget.renderMode,
          role: widget.role,
          lensRim: widget.lensRim,
          underlay: widget.underlay,
          resting: widget.resting,
          materialOptics: widget.materialOptics,
          child: widget.child,
        ),
      );
    }
    final theme = _theme;
    final colors = PrismColorResolver.of(context);
    final material = _material.resolve(colors);
    final optics = (widget.optics ?? theme.optics)?.resolve(colors);
    final declared =
        (widget.shape ??
                (widget.optics == null ? null : _opticsShape) ??
                theme.shape ??
                (optics == null ? PrismShape.capsule : _opticsShape))
            .resolve(Directionality.maybeOf(context) ?? TextDirection.ltr);
    final shape = declared.bind(_container);
    if (widget.resting) {
      return PrismContainerBox(
        container: _container,
        shape: declared,
        child: PrismShapeClip(
          shape: shape,
          child: widget.child ?? const SizedBox.shrink(),
        ),
      );
    }
    final presenceScope = PrismPresence.maybeData(context);
    final geometry = presenceScope == null
        ? null
        : PrismPresenceGeometryScope.of(context);
    final presence = presenceScope == null
        ? 1.0
        : presenceScope.progress.value.clamp(0.0, 1.0);
    final materialize =
        (presenceScope?.materialize ?? false) &&
        (geometry?.materializes ?? true);
    final recipe =
        PrismRecipe.resolve(
              material,
              PrismTheme.materialBrightnessOf(context),
              widget.role,
              customOptics: optics != null,
              disabledProminent: widget.disabledProminent,
              reduceTransparency: colors.reduceTransparency,
              highContrast: colors.highContrast,
            )
            .withTint(GlassTint.resolve(theme.glassTint, _deviceTint.value))
            .withPresence(presence)
            .withLensRim(widget.lensRim)
            .withUnderlay(widget.underlay * (materialize ? presence : 1))
            .withShadow(widget.shadow ?? theme.shadow ?? true);
    _tint = recipe.tintAmount;
    var style = resolveSurfaceOptics(
      optics ?? recipe.optics,
      widgetOptics: widget.optics,
      widgetBlur: widget.blur,
      themeBlur: theme.blur,
      themeRefraction: theme.refraction,
    );
    final followsTint =
        widget.blur == null &&
        theme.blur == null &&
        (optics == null || widget.materialOptics);
    var frost = resolveSurfaceFrost(
      recipe,
      style.frost,
      tint: recipe.tintAmount,
      followsTint: followsTint,
    );

    final bleed =
        followsTint && recipe.kind == 1 && recipe.dark && frost.isNotEmpty
        ? presence
        : 0.0;
    if (presence < 1) {
      frost = [for (final pass in frost) pass.scaled(presence)];
      style = style.copyWith(
        refraction: materialize ? style.refraction * presence : null,
        dispersion: materialize ? style.dispersion * presence : null,
      );
    }

    style = style.copyWith(
      frost: math.min(FrostPass.effectiveSigma(frost), prismMaxBlur),
    );
    final opaque = recipe.opaque;
    final shader = opaque == null && !_frosted ? _shader : null;
    final press = PrismPressFeedback.of(context);
    final held = PrismPressFeedback.stretchOf(context);
    final motion = geometry == null ? null : presenceScope?.progress;
    final inner = widget.child ?? const SizedBox.shrink();

    final content = PrismPressFeedback(
      progress: press,
      child: PrismContentPresence(
        presence: presence * (geometry?.contentScale ?? 1),
        blur: presenceScope?.contentBlur ?? 0,
        child: PrismPresenceGeometryScope(
          geometry: null,
          child: PrismUnionScope(id: null, child: inner),
        ),
      ),
    );
    final fallbackTint = Color.alphaBlend(
      material.tintColor ?? const Color(0x00000000),
      optics?.tint ?? Color(recipe.dark ? 0x99000000 : 0x99FFFFFF),
    );
    final side = opaque == null
        ? const BorderSide(color: Color(0x55FFFFFF))
        : BorderSide.none;
    final face = CustomPaint(
      painter: PrismFace(
        shape,
        color: Color.alphaBlend(
          Color.from(alpha: 0.08 * press, red: 1, green: 1, blue: 1),
          opaque ?? fallbackTint,
        ),
        side: side,
        textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      ),
      child: content,
    );
    final glass = CustomPaint(
      painter: shader == null
          ? PrismExteriorShadow(
              shape,
              strength: recipe.shadowStrength,
              nativeControl: recipe.usesNativeControlShadow,
              hdrSurface: isHDRSurface(recipe),
            )
          : null,
      foregroundPainter: opaque == null
          ? null
          : PrismOpaqueRim(shape, dark: recipe.dark),
      child: shader != null
          ? PrismSurfaceRenderWidget(
              shader: shader,
              style: style,
              shape: shape,
              recipe: recipe,
              frost: frost,
              bleed: bleed,
              thickness: widget.thickness ?? double.infinity,
              sizedLens:
                  optics == null &&
                  theme.refraction == null &&
                  recipe.kind == 1 &&
                  widget.role == PrismRole.surface,
              press: press,
              held: held,
              geometry: geometry,
              presence: motion,
              group: PrismGroupScope.of(context),
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
              isolatedFace: Color.alphaBlend(
                Color.from(alpha: 0.08 * press, red: 1, green: 1, blue: 1),
                fallbackTint,
              ),
              union: PrismUnionScope.of(context),
              child: PrismShapeClip(shape: shape, child: content),
            )
          : PrismShapeClip(
              shape: shape,
              child: opaque != null
                  ? face
                  : BackdropFilter(
                      filter: ui.ImageFilter.blur(
                        sigmaX: frostReachOf(frost) + 4,
                        sigmaY: frostReachOf(frost) + 4,
                      ),
                      child: face,
                    ),
            ),
    );

    return PrismContainerBox(
      container: _container,
      shape: declared,
      child: shader == null
          ? PrismStretchBox(
              held: held,
              geometry: geometry,
              presence: motion,
              child: Opacity(opacity: recipe.presence, child: glass),
            )
          : glass,
    );
  }
}
