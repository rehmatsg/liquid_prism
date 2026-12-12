import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
import 'package:liquid_prism/src/rendering/contour.dart';
import 'package:liquid_prism/src/rendering/layer_transform.dart';
import 'package:liquid_prism/src/rendering/presence_geometry.dart';
import 'package:liquid_prism/src/rendering/prism.dart';
import 'package:liquid_prism/src/rendering/prism_display.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/shader_uniforms.dart';
import 'package:liquid_prism/src/rendering/superellipse.dart';
import 'package:liquid_prism/src/rendering/surface_group.dart';

part 'surface_layers.dart';
part 'surface_paint.dart';

@internal
bool isHDRSurface(PrismRecipe recipe) =>
    PrismDisplay.headroom.value > 1 && recipe.kind == 1 && !recipe.dark;

@internal
PrismOptics resolveSurfaceOptics(
  PrismOptics packet, {
  PrismOptics? widgetOptics,
  double? widgetBlur,
  double? themeBlur,
  double? themeRefraction,
}) => packet.copyWith(
  frost: widgetBlur ?? (widgetOptics != null ? widgetOptics.frost : themeBlur),
  refraction: widgetOptics != null ? null : themeRefraction,
);

const int _recipeSlot = 26;
const int _contourSlot = 46;

/// First slot of the derived block in the surface shader packet.
@internal
const int glassDerivedSlot = _contourSlot + superellipseUniformCount;
const int _faceSlot = glassDerivedSlot + 16;
const int _fillSlot = _faceSlot + 4;
const int _headroomSlot = _fillSlot + 4;

/// Number of scalar uniforms in the surface shader packet.
@internal
const int glassUniformCount = _headroomSlot + 1;

@internal
List<FrostPass> resolveSurfaceFrost(
  PrismRecipe recipe,
  double frost, {
  required double tint,
  required bool followsTint,
  double fillFrost = PrismRecipe.blurFillFrost,
}) => FrostPass.resolve(
  kind: recipe.kind,
  dark: recipe.dark,
  frost: frost,
  fillFrost: fillFrost,
  tint: followsTint ? tint : null,
);

@internal
double frostReachOf(List<FrostPass> passes) =>
    passes.fold(0, (reach, pass) => math.max(reach, pass.sigma));

/// Writes the lens underlay extent into the surface shader packet.
@visibleForTesting
void writeLensUnderlayUniform(
  List<double> values,
  PrismRecipe recipe,
  Rect rect,
) {
  values[61] = recipe.kind == 3
      ? math.min(recipe.underlay, math.min(rect.width, rect.height) * 0.55)
      : 0;
}

@internal
class PrismSurfaceRenderWidget extends SingleChildRenderObjectWidget {
  const new({
    super.key,
    required this.shader,
    required this.style,
    required this.shape,
    required this.recipe,
    required this.frost,
    required this.bleed,
    required this.sizedLens,
    required this.press,
    required this.held,
    required this.geometry,
    required this.presence,
    required this.group,
    required this.pixelRatio,
    this.isolatedFace,
    this.union,
    super.child,
  });
  final ui.FragmentShader shader;
  final PrismOptics style;
  final PrismShape shape;
  final PrismRecipe recipe;
  final List<FrostPass> frost;
  final double bleed;
  final bool sizedLens;
  final double press;
  final PrismStretchTransform held;
  final PrismPresenceGeometry? geometry;
  final Listenable? presence;
  final PrismSurfaceGroup<RenderPrismSurface>? group;
  final double pixelRatio;

  /// Fill drawn in place of the optical pass while an ancestor isolates it.
  final Color? isolatedFace;
  final Object? union;
  @override
  RenderPrismSurface createRenderObject(BuildContext context) =>
      RenderPrismSurface(
          shader,
          style,
          shape,
          recipe,
          frost,
          bleed,
          sizedLens,
          press,
          pixelRatio,
          group,
        )
        ..isolatedFace = isolatedFace
        ..held = held
        ..geometry = geometry
        ..presence = presence
        ..union = union;
  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismSurface renderObject,
  ) {
    renderObject
      ..shader = shader
      ..style = style
      ..shape = shape
      ..recipe = recipe
      ..hdrShadow = isHDRSurface(recipe)
      ..frost = frost
      ..bleed = bleed
      ..sizedLens = sizedLens
      ..press = press
      ..isolatedFace = isolatedFace
      ..held = held
      ..geometry = geometry
      ..presence = presence
      ..group = group
      ..pixelRatio = pixelRatio
      ..union = union;
  }
}

@internal
class RenderPrismSurface extends RenderProxyBox with PrismPaintStretch {
  new(
    this._shader,
    this._style,
    this._shape,
    this._recipe,
    this._frost,
    this._bleed,
    this._sizedLens,
    this._press,
    this._pixelRatio,
    this._group,
  ) {
    _hdrShadow = isHDRSurface(_recipe);
  }
  bool _hdrShadow = false;
  bool get hdrShadow => _hdrShadow;
  set hdrShadow(bool value) {
    if (_hdrShadow == value) return;
    _hdrShadow = value;
    markNeedsPaint();
  }

  ui.FragmentShader _shader;
  ui.FragmentShader get shader => _shader;
  set shader(ui.FragmentShader value) {
    if (identical(value, _shader)) return;
    _shader = value;
    markNeedsPaint();
  }

  PrismOptics _style;
  PrismOptics get style => _style;
  set style(PrismOptics value) {
    if (value == _style) return;
    _style = value;
    markNeedsPaint();
  }

  Color? _isolatedFace;
  Color? get isolatedFace => _isolatedFace;
  set isolatedFace(Color? value) {
    if (value == _isolatedFace) return;
    _isolatedFace = value;
    markNeedsPaint();
  }

  static const _isolatedRim = Color(0x55FFFFFF);

  ui.Picture? _isolatedPicture;
  List<Object?>? _isolatedSignature;

  /// Whether the last composite drew the isolated face, not the optical pass.
  @visibleForTesting
  bool get debugIsolated => _isolatedPicture != null;

  void _clearIsolatedFace() {
    _isolatedPicture?.dispose();
    _isolatedPicture = null;
    _isolatedSignature = null;
  }

  void _addIsolatedFace(ui.SceneBuilder builder) {
    final local = _scaleTransform;
    final face = isolatedFace ?? Color(recipe.dark ? 0x99000000 : 0x99FFFFFF);
    final signature = <Object?>[
      size,
      shape,
      face,
      recipe.presence,
      ...?local?.storage,
    ];
    if (_isolatedPicture == null ||
        !listEquals(_isolatedSignature, signature)) {
      _isolatedPicture?.dispose();
      _isolatedSignature = signature;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      if (local != null) canvas.transform(local.storage);
      final contour = shape.path(size);
      canvas
        ..clipPath(contour)
        ..drawPath(
          contour,
          Paint()..color = face.withValues(alpha: face.a * recipe.presence),
        )
        ..drawPath(
          contour,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _isolatedRim.withValues(
              alpha: _isolatedRim.a * recipe.presence,
            ),
        );
      _isolatedPicture = recorder.endRecording();
    }
    builder.addPicture(_paintOffset, _isolatedPicture!);
  }

  PrismRecipe _recipe;
  PrismRecipe get recipe => _recipe;
  set recipe(PrismRecipe value) {
    if (value == _recipe) return;
    _recipe = value;
    markNeedsPaint();
  }

  List<FrostPass> _frost;
  List<FrostPass> get frost => _frost;
  set frost(List<FrostPass> value) {
    if (listEquals(value, _frost)) return;
    _frost = value;
    markNeedsPaint();
  }

  double get frostReach => math.max(style.frost, frostReachOf(_frost));

  bool get plainFrost =>
      (_frost.isEmpty || (_frost.length == 1 && _frost.single.covers)) &&
      bleedOpacity <= 0;

  double get _depthExtent => hasSize ? shape.rect(size).shortestSide : 0;

  double? get fillSigma {
    for (final pass in _frost) {
      if (pass.fill) return pass.sigma;
    }
    return null;
  }

  void _writeFillUniforms(List<double> out, double depth) {
    final sigma = fillSigma;
    if (sigma == null) {
      out
        ..[_fillSlot] = 0
        ..[_fillSlot + 1] = 0
        ..[_fillSlot + 2] = 0
        ..[_fillSlot + 3] = -1;
      return;
    }
    var directional = 0.0;
    var normal = 0.0;
    for (final pass in _frost) {
      if (!pass.fill) continue;
      if (pass.blendMode == BlendMode.srcOver) {
        normal = pass.opacity;
      } else {
        directional = pass.opacity;
      }
    }
    out
      ..[_fillSlot] = directional
      ..[_fillSlot + 1] = normal
      ..[_fillSlot + 2] = _bleedOpacityAt(depth)
      ..[_fillSlot + 3] = NativeGlassDepth.bleedRadius(depth, sigma);
  }

  FrostPass? get blurPass => blurPassAt(_depthExtent);

  /// The blur that replaces the backdrop of glass [depth] points deep.
  FrostPass? blurPassAt(double depth) {
    for (final pass in _frost) {
      if (pass.fill) continue;
      if (!pass.depthFade) return pass;
      final sigma = pass.sigma * NativeGlassDepth.amount(depth) * _baseTaper;
      return sigma >= .5 ? FrostPass(sigma) : null;
    }
    return null;
  }

  static const double _baseTaper = .8;

  /// Whether glass composited at [layer] has no usable backdrop.
  bool isolatedAt(Layer layer) {
    final root = owner?.rootNode;
    if (!attached || !hasSize || root is! RenderView) return false;
    if (isolatingAncestor(layer) == null) return false;
    return isolatedFromBackdrop(
      layer,
      root: root.paintBounds,
      movedAfterRaster: transformedAfterRaster(
        composited: compositedTransform(layer),
        paintOffset: _paintOffset,
        global: getTransformTo(null),
        pixelRatio: pixelRatio,
        bounds: Offset.zero & size,
      ),
      isGlass: (layer) =>
          layer is PrismSurfaceLayer ||
          layer is PrismSurfaceShadowLayer ||
          layer is PrismFrostLayer ||
          layer is PrismSurfaceContentLayer,
      isGlassContent: (layer) => layer is PrismSurfaceContentLayer,
    );
  }

  bool onScreen(Layer layer) {
    final root = owner?.rootNode;
    if (!attached || !hasSize || root is! RenderView) return true;
    final bounds = MatrixUtils.transformRect(
      compositedTransform(layer),
      (_paintOffset & size).inflate(48),
    );
    return bounds.overlaps(root.paintBounds);
  }

  bool _sizedLens;
  bool get sizedLens => _sizedLens;
  set sizedLens(bool value) {
    if (value == _sizedLens) return;
    _sizedLens = value;
    markNeedsPaint();
  }

  double _lensAt(double depth) => _sizedLens ? NativeGlassDepth.lens(depth) : 1;

  double _bleed;
  double get bleed => _bleed;
  set bleed(double value) {
    if (value == _bleed) return;
    _bleed = value;
    markNeedsPaint();
  }

  double get bleedOpacity => _bleedOpacityAt(_depthExtent);

  double _bleedOpacityAt(double depth) =>
      _bleed * NativeGlassDepth.bleedBlend * NativeGlassDepth.amount(depth);

  PrismShape _shape;
  late PrismShape _drawn = _shape.live;

  /// The contour drawn this frame, with a concentric shape resolved at paint.
  PrismShape get shape => _drawn;
  set shape(PrismShape value) {
    if (value == _shape) return;
    _shape = value;
    _drawn = value.live;
    markNeedsPaint();
  }

  double _press;
  double get press => _press;
  set press(double value) {
    if (value == _press) return;
    _press = value;
    markNeedsPaint();
  }

  final _pulses = <Object, double>{};

  void setPulse(Object source, double value) {
    if (!attached || (_pulses[source] ?? 0) == value) return;
    if (value == 0) {
      _pulses.remove(source);
    } else {
      _pulses[source] = value;
    }
    markNeedsPaint();
  }

  Matrix4? get _scaleTransform {
    if (_pulses.isEmpty) {
      return _stretch.isIdentity ? null : _stretch.matrixFor(size);
    }
    var sum = 0.0;
    var low = double.infinity;
    var high = double.negativeInfinity;
    for (final value in _pulses.values) {
      sum += value;
      low = math.min(low, value);
      high = math.max(high, value);
    }
    final pulse = 1 + sum.clamp(low, high);
    return PrismStretchTransform(
      scaleX: _stretch.scaleX * pulse,
      scaleY: _stretch.scaleY * pulse,
      offset: _stretch.offset,
    ).matrixFor(size);
  }

  Matrix4 glassTransform([Matrix4? globalTransform]) {
    final transform = globalTransform ?? getTransformTo(null);
    final local = _scaleTransform;
    return local == null ? transform : transform.multiplied(local);
  }

  double _pixelRatio;
  double get pixelRatio => _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
    markNeedsPaint();
  }

  Object? _union;

  /// The union this glass joins in its group, if any.
  Object? get union => _union;
  set union(Object? value) {
    if (value == _union) return;
    _union = value;
    markNeedsPaint();
  }

  PrismSurfaceGroup<RenderPrismSurface>? _group;
  PrismSurfaceGroup<RenderPrismSurface>? get group => _group;
  set group(PrismSurfaceGroup<RenderPrismSurface>? value) {
    if (value == _group) return;
    if (attached) _group?.members.remove(this);
    _group = value;
    if (attached) _group?.members.add(this);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _group?.members.add(this);
  }

  final _shadowLayer = LayerHandle<PrismSurfaceShadowLayer>();
  final _glassLayer = LayerHandle<PrismSurfaceLayer>();
  final _filterLayer = LayerHandle<BackdropFilterLayer>();
  final _clipLayer = LayerHandle<ClipRectLayer>();
  final _contentLayer = LayerHandle<PrismSurfaceContentLayer>();
  final _contentTransform = LayerHandle<TransformLayer>();
  final _frostClip = LayerHandle<ClipPathLayer>();
  final _frostLayer = LayerHandle<PrismFrostLayer>();
  ClipRectLayer? get clipLayer => _clipLayer.layer;
  PrismFrostLayer? get frostLayer => _frostLayer.layer;
  PrismSurfaceShadowLayer? get shadowLayer => _shadowLayer.layer;
  Offset get paintOffset => _paintOffset;

  @override
  bool get alwaysNeedsCompositing => true;
  Size? _contourSize;
  PrismShape? _contourShape;
  List<double> _contour = List.filled(superellipseUniformCount, 0);

  /// A fresh copy of the packet [writeUniforms] writes.
  @visibleForTesting
  List<double> uniforms([Matrix4? resolvedTransform, Size? extent]) {
    final values = Float64List(glassUniformCount);
    writeUniforms(values, resolvedTransform, extent);
    return values;
  }

  /// Writes every slot of the surface shader packet into [out] in place,
  /// drawn over [extent] instead of this box when given.
  void writeUniforms(
    List<double> out, [
    Matrix4? resolvedTransform,
    Size? extent,
  ]) {
    final bounds = extent ?? size;
    if (bounds != _contourSize || shape != _contourShape) {
      _contourSize = bounds;
      _contourShape = shape;
      _contour = contourUniforms(shape, bounds);
    }
    final transform = resolvedTransform ?? glassTransform();
    final m = transform.storage;
    final rect = extent == null ? shape.rect(size) : Offset.zero & extent;
    final depth = rect.shortestSide;
    final lens = _lensAt(depth);
    final origin = MatrixUtils.transformPoint(transform, rect.topLeft);
    out
      ..[0] = 0
      ..[1] = 0
      ..[2] = origin.dx * pixelRatio
      ..[3] = origin.dy * pixelRatio
      ..[4] = rect.width
      ..[5] = rect.height
      ..[6] = m[0]
      ..[7] = m[4]
      ..[8] = m[1]
      ..[9] = m[5]
      ..[10] = style.edgeWidth
      ..[11] = style.refraction * lens
      ..[12] = style.frost
      ..[13] = style.dispersion * lens
      ..[14] = style.tint.r
      ..[15] = style.tint.g
      ..[16] = style.tint.b
      ..[17] = style.tint.a
      ..[18] = style.saturation
      ..[19] = style.light
      ..[20] = style.reflection
      ..[21] = style.splay
      ..[22] = shape.radius
      ..[23] = pixelRatio
      ..[24] = style.reflectionReach
      ..[25] = style.brightness
      ..setRange(_contourSlot, glassDerivedSlot, _contour)
      ..[_headroomSlot] = PrismDisplay.headroom.value;
    recipe
      ..writeUniforms(out, _recipeSlot)
      ..writeFaceUniforms(out, _faceSlot, depth);
    _writeDerivedUniforms(out, rect, m, lens);
    _writeFillUniforms(out, depth);
    writeLensUnderlayUniform(out, recipe, rect);
    out
      ..[42] = press
      ..[43] = contourCode(shape);
  }

  void _writeDerivedUniforms(
    List<double> out,
    Rect rect,
    List<double> m,
    double lens,
  ) {
    final minExtent = math.min(rect.width, rect.height);
    final edge = math.min(style.edgeWidth, minExtent * 0.49);
    final displacement = math.min(style.refraction * lens, minExtent * 0.55);
    final dpr = pixelRatio;
    final sigma = style.frost * dpr;

    final rimWidth = math.max(math.min<double>(4, minExtent * 0.25), 0.001);
    var rimEnd = 0.0;
    if (style.reflection > 0.001 && style.reflectionReach > 0.001) {
      final invisible = 0.00784 / math.max(style.reflection, 0.0001);
      rimEnd =
          rimWidth * (1 - math.pow(math.min(invisible, 1), 2 / 3).toDouble());
    }
    final radius = math.min(shape.radius, minExtent * 0.5);

    final det = (m[0] * m[5] - m[4] * m[1]).abs();
    final pixel = 1 / (dpr * math.sqrt(math.max(det, 1e-8)));
    final bypass =
        math.max(math.max<double>(24, 2.5 * pixel), edge) + 0.5 + 0.02 * radius;
    const at = glassDerivedSlot;
    out
      ..[at] = 1 / math.max(edge, 0.001)
      ..[at + 1] = displacement
      ..[at + 2] = 0.2 * style.dispersion * displacement * dpr
      ..[at + 3] = 0.2025 * style.frost * style.frost * dpr * dpr
      ..[at + 4] = sigma
      ..[at + 5] = math.max(2.25, 0.09 * sigma * sigma)
      ..[at + 6] = 4.84 * sigma * sigma
      ..[at + 7] = 0
      ..[at + 8] = rimWidth
      ..[at + 9] = rimEnd
      ..[at + 10] = style.frost * 0.85
      ..[at + 11] = radius
      ..[at + 12] = rimEnd
      ..[at + 13] = 1 / dpr
      ..[at + 14] = rect.width / rect.height
      ..[at + 15] = bypass;
  }

  Offset _paintOffset = Offset.zero;

  static bool _debugReportedRasterTransform = false;

  void _debugCheckRasterTransform(Layer layer) {
    if (_debugReportedRasterTransform || !attached || !hasSize) return;
    if (!transformedAfterRaster(
      composited: compositedTransform(layer),
      paintOffset: _paintOffset,
      global: getTransformTo(null),
      pixelRatio: pixelRatio,
      bounds: Offset.zero & size,
    )) {
      return;
    }
    _debugReportedRasterTransform = true;
    debugPrint(
      'RawPrismSurface: an ancestor moves this glass after rasterization, so '
      'it draws a flat tinted face in place of glass. '
      'Transform(filterQuality: ...) and other ImageFilter.matrix layers do '
      "this, as Flutter's Cupertino sheet does to the page it covers. Remove "
      'filterQuality from the ancestor Transform; a plain transform keeps '
      'the glass. See doc/rendering.md.',
    );
  }

  bool _debugReportedIsolation = false;

  void _debugCheckIsolation(Layer layer) {
    final isolating = _debugReportedIsolation ? null : isolatingAncestor(layer);
    if (isolating == null || !isolatedAt(layer)) return;
    _debugReportedIsolation = true;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: FlutterError.fromParts([
          ErrorSummary(
            'RawPrismSurface: an ancestor ${isolating.runtimeType} isolates '
            'the backdrop of this glass.',
          ),
          ErrorDescription(
            'The glass renders into the pass that layer opens, where the '
            'backdrop is empty or offset, so it draws a flat tinted face '
            'without blur or refraction while that layer is there.',
          ),
          ErrorHint(
            'Fade glass with PrismVisibility or PrismVisibility.driven instead '
            'of Opacity or FadeTransition, and keep filters, masks and '
            'saveLayer clips off its ancestors. See doc/rendering.md.',
          ),
        ]),
        library: 'liquid_prism',
      ),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _drawn = _shape.live;
    resolveStretch();
    if (size.isEmpty) return;
    _paintOffset = offset;
    final shadow = _shadowLayer.layer ??= PrismSurfaceShadowLayer(this);
    context.pushLayer(shadow, (context, offset) {
      final canvas = context.canvas
        ..save()
        ..translate(offset.dx, offset.dy);
      final local = _scaleTransform;
      if (local != null) canvas.transform(local.storage);
      PrismExteriorShadow(
        shape,
        strength: recipe.shadowStrength,
        nativeControl: recipe.usesNativeControlShadow,
        hdrSurface: hdrShadow,
      ).paint(canvas, size);
      canvas.restore();
    }, offset);

    final present = recipe.presence > 0;
    final blur = present && blurPass != null;
    final fill = present && fillSigma != null;
    if (blur || fill) {
      final frost = (_frostLayer.layer ??= PrismFrostLayer())..glass = this;
      final local = _scaleTransform;
      final contour = local == null
          ? shape.path(size)
          : shape.path(size).transform(local.storage);
      final bounds = contour.getBounds();
      _frostClip.layer = context.pushClipPath(
        needsCompositing,
        offset,
        bounds,
        contour,
        (context, offset) => context.pushLayer(frost, (context, offset) {
          frost.bounds = bounds.shift(offset);
          if (blur) context.pushLayer(frost.blur, (_, _) {}, offset);
        }, offset),
        oldLayer: _frostClip.layer,
      );
    } else {
      _frostClip.layer = null;
    }
    final layer = (_glassLayer.layer ??= PrismSurfaceLayer())
      ..glass = this
      ..filter = _filterLayer.layer ??= BackdropFilterLayer();
    _clipLayer.layer = context.pushClipRect(
      needsCompositing,
      offset,
      MatrixUtils.transformRect(
        _scaleTransform ?? Matrix4.identity(),
        Offset.zero & size,
      ).inflate(2),
      (context, offset) {
        if (!present) return;
        context.pushLayer(
          layer,
          (context, offset) =>
              context.pushLayer(layer.filter!, (context, offset) {}, offset),
          offset,
        );
      },
      oldLayer: _clipLayer.layer,
    );
    final content = _contentLayer.layer ??= PrismSurfaceContentLayer();
    context.pushLayer(content, (context, offset) {
      final local = _scaleTransform;
      if (local == null) {
        _contentTransform.layer = null;
        super.paint(context, offset);
      } else {
        _contentTransform.layer = context.pushTransform(
          needsCompositing,
          offset,
          local,
          super.paint,
          oldLayer: _contentTransform.layer,
        );
      }
    }, offset);
  }

  @override
  void detach() {
    _pulses.clear();
    _group?.members.remove(this);
    _glassLayer.layer?.glass = null;
    _frostLayer.layer?.glass = null;
    super.detach();
  }

  @override
  void dispose() {
    _clearIsolatedFace();
    _glassLayer.layer?.glass = null;
    _frostLayer.layer?.glass = null;
    _frostClip.layer = null;
    _frostLayer.layer = null;
    _shadowLayer.layer = null;
    _glassLayer.layer = null;
    _filterLayer.layer = null;
    _clipLayer.layer = null;
    _contentLayer.layer = null;
    _contentTransform.layer = null;
    super.dispose();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismShape>('shape', _shape))
      ..add(DiagnosticsProperty<PrismOptics>('style', _style))
      ..add(DoubleProperty('press', _press, defaultValue: 0))
      ..add(DoubleProperty('bleed', _bleed, defaultValue: 0))
      ..add(DoubleProperty('pixelRatio', _pixelRatio))
      ..add(FlagProperty('sizedLens', value: _sizedLens, ifTrue: 'sizedLens'))
      ..add(FlagProperty('hdrShadow', value: _hdrShadow, ifTrue: 'hdrShadow'))
      ..add(DiagnosticsProperty<Object>('union', _union, defaultValue: null))
      ..add(ColorProperty('isolatedFace', _isolatedFace, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismStretchTransform>(
          'stretch',
          stretch,
          defaultValue: PrismStretchTransform.identity,
        ),
      );
  }
}
