import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/rendering/layer_transform.dart';
import 'package:liquid_prism/src/rendering/prism.dart';
import 'package:liquid_prism/src/rendering/prism_display.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/shader_uniforms.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

/// Shares compatible backdrop captures and merges nearby glass surfaces.
///
/// Defaults to `spacing: 8` logical pixels; set `spacing: 0` to share a
/// backdrop capture without liquid merging.
///
/// ```dart
/// PrismGroup(
///   spacing: 32,
///   child: Row(
///     mainAxisSize: MainAxisSize.min,
///     children: [firstSurface, const SizedBox(width: 12), secondSurface],
///   ),
/// )
/// ```
///
/// {@category Surfaces & Glass}
class PrismGroup extends StatefulWidget {
  /// Creates a group whose members share the background and merge when close.
  const new({super.key, required this.child, this.spacing = 8})
    : assert(spacing >= 0, 'spacing must be non-negative.');

  /// Content containing surfaces that share the background.
  final Widget child;

  /// Liquid merge smoothness distance in logical pixels; zero disables merging.
  final double spacing;

  @override
  State<PrismGroup> createState() => _PrismGroupState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('spacing', spacing, defaultValue: 8));
  }
}

class _PrismGroupState extends State<PrismGroup> {
  late final _data = PrismGroupData()..spacing = widget.spacing;

  @override
  void didUpdateWidget(PrismGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spacing != widget.spacing) {
      _data.spacing = widget.spacing;
    }
  }

  @override
  Widget build(BuildContext context) => PrismGroupScope(
    data: _data,
    child: _PrismGroupRenderWidget(data: _data, child: widget.child),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('spacing', widget.spacing, defaultValue: 8))
      ..add(IntProperty('batchedSurfaces', _data.prepared.length))
      ..add(IntProperty('opticalBatches', _data._batches.length))
      ..add(IntProperty('mergedSurfaces', _data.merged.length))
      ..add(IntProperty('mergeClusters', _data._mergeClusters.length))
      ..add(IntProperty('sharedBackdropSurfaces', _data.shared.length));
  }

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }
}

/// Draws the glass inside [child] as one shape with the rest of its union.
///
/// {@category Surfaces & Glass}
class PrismUnion extends StatelessWidget {
  /// Joins the outermost glass in [child] to the union [id] of its group.
  const new({super.key, required this.id, required this.child});

  /// Glass under the same id in one [PrismGroup] draws as one shape.
  final Object id;

  /// Content whose outermost glass joins the union.
  final Widget child;

  @override
  Widget build(BuildContext context) => PrismUnionScope(id: id, child: child);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Object>('id', id));
  }
}

@internal
class PrismUnionScope extends InheritedWidget {
  const new({super.key, required this.id, required super.child});
  final Object? id;
  static Object? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismUnionScope>()?.id;
  @override
  bool updateShouldNotify(PrismUnionScope oldWidget) => id != oldWidget.id;
}

@internal
class PrismGroupHost extends StatefulWidget {
  const new({
    super.key,
    required this.child,
    this.spacing = 0,
    this.mergeRoles,
  });
  final Widget child;
  final double spacing;
  final Set<PrismRole>? mergeRoles;
  @override
  State<PrismGroupHost> createState() => _PrismGroupHostState();
}

class _PrismGroupHostState extends State<PrismGroupHost> {
  late final _data = PrismGroupData()
    ..spacing = widget.spacing
    ..mergeRoles = widget.mergeRoles;
  @override
  void didUpdateWidget(PrismGroupHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _data
      ..spacing = widget.spacing
      ..mergeRoles = widget.mergeRoles;
  }

  @override
  Widget build(BuildContext context) => _PrismGroupHostScope(
    data: _data,
    child: _PrismGroupRenderWidget(data: _data, child: widget.child),
  );
  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('spacing', widget.spacing, defaultValue: 0))
      ..add(IntProperty('batchedSurfaces', _data.prepared.length))
      ..add(IntProperty('opticalBatches', _data._batches.length))
      ..add(IntProperty('mergedSurfaces', _data.merged.length))
      ..add(IntProperty('sharedBackdropSurfaces', _data.shared.length));
  }

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }
}

class _PrismGroupHostScope extends InheritedWidget {
  const new({required this.data, required super.child});
  final PrismGroupData data;
  @override
  bool updateShouldNotify(_PrismGroupHostScope oldWidget) =>
      data != oldWidget.data;
}

@internal
class PrismGroupMembers extends StatelessWidget {
  const new({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final host = context
        .dependOnInheritedWidgetOfExactType<_PrismGroupHostScope>();
    if (host == null) return child;
    return PrismGroupScope(data: host.data, child: child);
  }
}

@internal
class PrismGroupScope extends InheritedWidget {
  const new({super.key, required this.data, required super.child});
  final PrismGroupData? data;
  static PrismGroupData? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismGroupScope>()?.data;
  @override
  bool updateShouldNotify(PrismGroupScope oldWidget) => data != oldWidget.data;
}

class _PrismGroupRenderWidget extends SingleChildRenderObjectWidget {
  const new({required this.data, required super.child});
  final PrismGroupData data;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPrismGroup(data);
}

class _RenderPrismGroup extends RenderProxyBox {
  new(this.data);
  final PrismGroupData data;
  final _layer = LayerHandle<PrismGroupLayer>();
  @override
  bool get alwaysNeedsCompositing => true;
  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = (_layer.layer ??= PrismGroupLayer(data, this))
      ..offset = offset;
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('spacing', data.spacing, defaultValue: 8))
      ..add(IntProperty('members', data.members.length))
      ..add(IntProperty('batched', data.prepared.length))
      ..add(IntProperty('merged', data.merged.length))
      ..add(IntProperty('shared', data.shared.length));
  }
}

@internal
class PrismGroupLayer extends ContainerLayer {
  new(this.data, this.renderBox);
  final PrismGroupData data;
  final RenderBox renderBox;
  Offset offset = Offset.zero;
  ui.Picture? _shadows;
  List<Object> _signature = [];
  void _prepareShadows() {
    final signature = <Object>[offset];
    final transforms = <RenderPrismSurface, Matrix4>{};
    for (final member in data.prepared.keys) {
      final matrix = member.getTransformTo(renderBox);
      transforms[member] = matrix;
      signature.addAll([
        member.shape,
        member.size,
        member.recipe.shadowStrength,
        member.recipe.usesNativeControlShadow,
        member.hdrShadow,
        ...matrix.storage,
      ]);
    }
    if (listEquals(_signature, signature)) return;
    _signature = signature;
    _shadows?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..translate(offset.dx, offset.dy);
    for (final entry in transforms.entries) {
      canvas
        ..save()
        ..transform(entry.value.storage);
      PrismExteriorShadow(
        entry.key.shape,
        strength: entry.key.recipe.shadowStrength,
        nativeControl: entry.key.recipe.usesNativeControlShadow,
        hdrSurface: entry.key.hdrShadow,
      ).paint(canvas, entry.key.size);
      canvas.restore();
    }
    _shadows = recorder.endRecording();
  }

  @override
  void dispose() {
    _shadows?.dispose();
    super.dispose();
  }

  @override
  bool get alwaysNeedsAddToScene => true;
  @override
  void addToScene(ui.SceneBuilder builder) {
    data.prepare(this);
    _prepareShadows();
    if (_shadows != null) builder.addPicture(Offset.zero, _shadows!);
    addChildrenToScene(builder);
  }
}

@internal
class PrismBatch {
  new() : shader = PrismShaderCache.batchProgram!.fragmentShader() {
    shader.setImageSampler(
      0,
      PrismShaderCache.linearSampler!,
      filterQuality: ui.FilterQuality.low,
    );
  }
  final BackdropKey key = BackdropKey();
  final ui.FragmentShader shader;
  late ui.ImageFilter filter;
  final _filterCache = PrismFilterCache(PrismUniformLayout.batch);
}

double _boundsGap(Rect a, Rect b) {
  final dx = math.max<double>(0, math.max(a.left - b.right, b.left - a.right));
  final dy = math.max<double>(0, math.max(a.top - b.bottom, b.top - a.bottom));
  return Offset(dx, dy).distance;
}

double _smoothUnit(double value) {
  final t = value.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// One shape of a merged cluster: a surface, or a union drawn as one box.
@internal
class PrismMergePiece {
  new(this.surface, this.transform, this.shape, this.members, [this.extent]);

  final RenderPrismSurface surface;

  final Matrix4 transform;

  final PrismShape shape;

  final List<RenderPrismSurface> members;

  final Size? extent;

  Size get size => extent ?? surface.size;

  Rect get bounds => MatrixUtils.transformRect(transform, shape.rect(size));

  /// The blur that replaces the backdrop, at this piece's depth.
  FrostPass? get blurPass => surface.blurPassAt(shape.rect(size).shortestSide);

  /// Writes this piece's surface packet into [out] in place.
  void writeUniforms(List<double> out) =>
      surface.writeUniforms(out, transform, extent);
}

@internal
class PrismMergeCluster {
  new() : shader = PrismShaderCache.mergeProgram!.fragmentShader() {
    shader.setImageSampler(
      0,
      PrismShaderCache.linearSampler!,
      filterQuality: ui.FilterQuality.low,
    );
  }

  final ui.FragmentShader shader;
  final _filterCache = PrismFilterCache(PrismUniformLayout.merge);
  final BackdropKey frostKey = BackdropKey();
  final _glassLayer = LayerHandle<BackdropFilterLayer>();
  final _frostLayer = LayerHandle<PrismFrostLayer>();

  late ui.ImageFilter filter;
  List<PrismMergePiece> pieces = const [];
  Rect globalBounds = Rect.zero;
  double spacing = 0;
  List<Path> clips = const [];
  bool rendered = false;

  ui.Picture? _shadowPicture;
  List<Object> _shadowSignature = const [];
  Path? _silhouette;

  /// The outline the last [paint] clipped its shadow and frost to.
  @visibleForTesting
  Path? get debugSilhouette => _silhouette;

  BackdropFilterLayer get _glass => _glassLayer.layer ??= BackdropFilterLayer();
  PrismFrostLayer get _frost => _frostLayer.layer ??= PrismFrostLayer();

  void paint(ui.SceneBuilder builder, RenderPrismSurface host, Offset offset) {
    if (pieces.isEmpty) return;
    final hostInverse = Matrix4.inverted(host.getTransformTo(null));
    final toHost = Matrix4.translationValues(offset.dx, offset.dy, 0)
      ..multiply(hostInverse);
    final hostClips = [
      for (final clip in clips) clip.transform(toHost.storage),
    ];
    final hostBounds = MatrixUtils.transformRect(
      toHost,
      globalBounds,
    ).inflate(4);

    final transforms = <PrismMergePiece, Matrix4>{};
    final signature = <Object>[offset, host, spacing];
    for (final piece in pieces) {
      final member = piece.surface;
      final matrix = toHost.clone()..multiply(piece.transform);
      transforms[piece] = matrix;
      signature.addAll([
        member,
        piece.shape,
        piece.size,
        member.recipe.shadowStrength,
        member.recipe.usesNativeControlShadow,
        member.hdrShadow,
        ...matrix.storage,
      ]);
    }

    final changed = !listEquals(_shadowSignature, signature);
    if (changed) {
      _shadowSignature = signature;
      _silhouette = _silhouetteOf(transforms);
    }
    final silhouette = _silhouette;
    if (changed) {
      _shadowPicture?.dispose();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      if (silhouette != null) {
        var maxExtent = 48.0;
        for (final piece in pieces) {
          maxExtent = math.max(
            maxExtent,
            PrismExteriorShadow.extent(
              piece.shape,
              piece.size,
              nativeControl: piece.surface.recipe.usesNativeControlShadow,
              hdrSurface: piece.surface.hdrShadow,
            ),
          );
        }
        canvas
          ..save()
          ..clipPath(
            Path()
              ..fillType = PathFillType.evenOdd
              ..addRect(hostBounds.inflate(maxExtent))
              ..addPath(silhouette, Offset.zero),
          );
        for (final MapEntry(key: piece, value: matrix) in transforms.entries) {
          final member = piece.surface;
          if (member.recipe.shadowStrength <= 0) continue;
          canvas
            ..save()
            ..transform(matrix.storage);
          PrismExteriorShadow(
            piece.shape,
            strength: member.recipe.shadowStrength,
            nativeControl: member.recipe.usesNativeControlShadow,
            hdrSurface: member.hdrShadow,
          ).paint(canvas, piece.size);
          canvas.restore();
        }
        canvas.restore();
      }
      _shadowPicture = recorder.endRecording();
    }

    hostClips.forEach(builder.pushClipPath);
    if (_shadowPicture != null) {
      builder.addPicture(Offset.zero, _shadowPicture!);
    }

    FrostPass? clusterBlur;
    double? clusterFillSigma;
    for (final piece in pieces) {
      clusterBlur ??= piece.blurPass;
      clusterFillSigma ??= piece.surface.fillSigma;
    }
    if (clusterBlur != null && clusterFillSigma != null && silhouette != null) {
      builder.pushClipPath(silhouette);
      _frost.configureBlur(clusterBlur, frostKey);
      _frost.blur.addToScene(builder);
      builder.pop();
    }
    builder.pushClipRect(hostBounds);
    if (clusterFillSigma != null) {
      final toDevice = compositedTransform(host.shadowLayer!);
      _frost
        ..configureFill(
          clusterFillSigma,
          PrismFillShare.keyFor(host, host.shadowLayer!, clusterFillSigma),
        )
        ..addFill(builder, hostBounds, toDevice);
    }
    _glass
      ..backdropKey = null
      ..filter = filter
      ..markNeedsAddToScene()
      ..addToScene(builder);
    builder.pop();

    for (final _ in hostClips) {
      builder.pop();
    }
  }

  Path? _silhouetteOf(Map<PrismMergePiece, Matrix4> transforms) {
    final contours = <PrismMergePiece, Path>{};
    final centers = <PrismMergePiece, Offset>{};
    final extents = <PrismMergePiece, double>{};
    for (final MapEntry(key: piece, value: matrix) in transforms.entries) {
      contours[piece] = piece.shape.path(piece.size).transform(matrix.storage);
      final rect = piece.shape.rect(piece.size);
      centers[piece] = MatrixUtils.transformPoint(matrix, rect.center);
      extents[piece] = rect.shortestSide;
    }

    Path? silhouette;
    for (final path in contours.values) {
      silhouette = silhouette == null
          ? path
          : Path.combine(PathOperation.union, silhouette, path);
    }
    if (spacing > 0) {
      for (var i = 0; i < pieces.length; i++) {
        for (var j = i + 1; j < pieces.length; j++) {
          final a = pieces[i];
          final b = pieces[j];
          final ra = contours[a]!.getBounds();
          final rb = contours[b]!.getBounds();
          final gap = _boundsGap(ra, rb);
          final contactRange = spacing * 0.5;
          if (gap >= contactRange) continue;
          final ca = centers[a]!;
          final cb = centers[b]!;
          final delta = cb - ca;
          final dist = delta.distance;
          if (dist < 0.001) continue;
          final connection = _smoothUnit(1 - gap / contactRange);
          final thickness =
              math.min(extents[a]!, extents[b]!) * .55 * connection;
          final bridge = _bridgePath(ca, cb, thickness);
          silhouette = Path.combine(PathOperation.union, silhouette!, bridge);
        }
      }
    }
    return silhouette;
  }

  static Path _bridgePath(Offset a, Offset b, double thickness) {
    final delta = b - a;
    final len = delta.distance;
    final half = thickness * 0.5;
    final perp = Offset(-delta.dy / len, delta.dx / len) * half;
    return Path()
      ..moveTo(a.dx + perp.dx, a.dy + perp.dy)
      ..lineTo(b.dx + perp.dx, b.dy + perp.dy)
      ..lineTo(b.dx - perp.dx, b.dy - perp.dy)
      ..lineTo(a.dx - perp.dx, a.dy - perp.dy)
      ..close();
  }

  void dispose() {
    _shadowPicture?.dispose();
    _shadowPicture = null;
    _glassLayer.layer = null;
    _frostLayer.layer = null;
    shader.dispose();
  }
}

class _PrismGroupGeometry {
  new({
    required this.transform,
    required this.tightBounds,
    required this.bounds,
    required this.painted,
    required this.sampled,
    required this.footprint,
    required this.aligned,
  });
  factory measure(RenderPrismSurface member) {
    final transform = member.glassTransform();
    final rect = member.shape.rect(member.size);
    final globalRect = MatrixUtils.transformRect(transform, rect);
    final aligned = _pixelAlignedRect(globalRect, member.pixelRatio);
    final bounds = MatrixUtils.transformRect(transform, rect.inflate(2));
    final painted = MatrixUtils.transformRect(transform, rect.inflate(18));

    final displacement = math.min(
      member.style.refraction,
      math.min(rect.width, rect.height) * .55,
    );
    final spread = .22 * member.style.dispersion * displacement;
    final reach = member.style.reflection > .001
        ? math.max(
            member.style.reflectionReach,
            1 + member.style.reflectionReach / 3,
          )
        : 0.0;
    final margin =
        math.max(displacement * .5 + spread, reach) +
        member.frostReach * 3 +
        20;

    final outside =
        math.max(
          member.style.reflection > .001 ? member.style.reflectionReach : 0,
          spread + 8 / member.pixelRatio,
        ) +
        member.frostReach * 3 +
        1;
    final sampled = MatrixUtils.transformRect(transform, rect.inflate(outside));
    final footprint = MatrixUtils.transformRect(
      transform,
      rect.inflate(margin),
    ).inflate(8 / member.pixelRatio);
    return _PrismGroupGeometry(
      transform: transform,
      tightBounds: globalRect,
      bounds: bounds,
      painted: painted,
      sampled: sampled,
      footprint: footprint,
      aligned: aligned,
    );
  }

  final Matrix4 transform;
  final Rect tightBounds;
  final Rect bounds;
  final Rect painted;
  final Rect sampled;
  final Rect footprint;
  final bool aligned;

  bool isNear(_PrismGroupGeometry other) =>
      footprint.overlaps(other.bounds) || other.footprint.overlaps(bounds);

  bool conflictsWith(_PrismGroupGeometry other) =>
      sampled.overlaps(other.painted) || other.sampled.overlaps(painted);

  bool get hasUnitScale {
    final m = transform.storage;
    return m[0] == 1 &&
        m[5] == 1 &&
        m[1] == 0 &&
        m[4] == 0 &&
        m[3] == 0 &&
        m[7] == 0 &&
        m[15] == 1;
  }
}

@internal
class PrismGroupData {
  double spacing = 8;

  Set<PrismRole>? mergeRoles;
  final members = <RenderPrismSurface>{};
  final prepared = <RenderPrismSurface, PrismBatch>{};
  final merged = <RenderPrismSurface, PrismMergeCluster>{};

  final shared = <RenderPrismSurface>{};
  final sharedKey = BackdropKey();

  final frostKey = BackdropKey();
  final _batches = <PrismBatch>[];
  final _scalar = Float64List(glassUniformCount);
  final _mergeClusters = <PrismMergeCluster>[];
  bool _disposed = false;

  final _clips = <RenderObject, List<Path>>{};

  RenderPrismSurface? hoistHost;
  ui.Picture? _sharedShadows;
  List<Object> _sharedSignature = [];

  void hoist(ui.SceneBuilder builder, RenderPrismSurface host, Offset offset) {
    final hostInverse = Matrix4.inverted(host.getTransformTo(null));
    final toHost = Matrix4.translationValues(offset.dx, offset.dy, 0)
      ..multiply(hostInverse);
    final transforms = <RenderPrismSurface, Matrix4>{};
    final clips = <RenderObject, List<Path>>{};
    final signature = <Object>[offset, host];
    for (final member in shared) {
      final matrix = toHost.clone()..multiply(member.glassTransform());
      transforms[member] = matrix;
      clips[member] = [
        for (final clip in _clips[member] ?? const <Path>[])
          clip.transform(toHost.storage),
      ];
      signature.addAll([
        member,
        member.shape,
        member.size,
        member.recipe.shadowStrength,
        member.recipe.usesNativeControlShadow,
        member.hdrShadow,
        ...matrix.storage,
        for (final clip in clips[member]!) clip.getBounds(),
      ]);
    }
    if (!listEquals(_sharedSignature, signature)) {
      _sharedSignature = signature;
      _sharedShadows?.dispose();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final entry in transforms.entries) {
        canvas.save();
        clips[entry.key]!.forEach(canvas.clipPath);
        canvas.transform(entry.value.storage);
        PrismExteriorShadow(
          entry.key.shape,
          strength: entry.key.recipe.shadowStrength,
          nativeControl: entry.key.recipe.usesNativeControlShadow,
          hdrSurface: entry.key.hdrShadow,
        ).paint(canvas, entry.key.size);
        canvas.restore();
      }
      _sharedShadows = recorder.endRecording();
    }
    builder.addPicture(Offset.zero, _sharedShadows!);
    var joined = false;
    final toDevice = compositedTransform(host.shadowLayer!);
    for (final entry in transforms.entries) {
      final member = entry.key;
      final frost = member.frostLayer;
      final blur = member.blurPass;
      final sigma = member.fillSigma;
      if (frost == null ||
          member.recipe.presence == 0 ||
          (blur == null && sigma == null)) {
        continue;
      }
      final contour = member.shape
          .path(member.size)
          .transform(entry.value.storage);
      final memberClips = clips[member]!..forEach(builder.pushClipPath);
      builder.pushClipPath(contour);
      if (blur != null) {
        frost.configureBlur(blur, frostKey);
        frost.blur.addToScene(builder);
      }
      if (sigma != null) {
        frost.configureFill(
          sigma,
          PrismFillShare.keyFor(member, host.shadowLayer!, sigma, join: joined),
        );
        joined = true;
        frost.addFill(builder, contour.getBounds(), toDevice);
      }
      builder.pop();
      for (final _ in memberClips) {
        builder.pop();
      }
    }
  }

  static List<Path>? _clipsToGroup(
    Layer? layer,
    Layer groupLayer,
    double pixelRatio,
  ) {
    final clips = <Path>[];
    for (var ancestor = layer; ancestor != groupLayer;) {
      if (ancestor == null) return null;
      Path? path;
      switch (ancestor) {
        case ClipRectLayer(:final clipRect?, :final clipBehavior)
            when clipBehavior != Clip.antiAliasWithSaveLayer:
          path = Path()..addRect(clipRect);
        case ClipRRectLayer(:final clipRRect?, :final clipBehavior)
            when clipBehavior != Clip.antiAliasWithSaveLayer:
          path = Path()..addRRect(clipRRect);
        case ClipRSuperellipseLayer(
              :final clipRSuperellipse?,
              :final clipBehavior,
            )
            when clipBehavior != Clip.antiAliasWithSaveLayer:
          path = Path()..addRSuperellipse(clipRSuperellipse);
        case ClipPathLayer(:final clipPath?, :final clipBehavior)
            when clipBehavior != Clip.antiAliasWithSaveLayer:
          path = clipPath;
        case OffsetLayer() || TransformLayer() || AnnotatedRegionLayer():
          break;
        case _ when ancestor.runtimeType == ContainerLayer:
          break;
        default:
          return null;
      }
      if (path != null) {
        final toRoot = Matrix4.diagonal3Values(
          1 / pixelRatio,
          1 / pixelRatio,
          1,
        )..multiply(compositedTransform(ancestor));
        clips.add(path.transform(toRoot.storage));
      }
      ancestor = ancestor.parent;
    }
    return clips;
  }

  void prepare(PrismGroupLayer groupLayer) {
    prepared.clear();
    merged.clear();
    shared.clear();
    _clips.clear();
    hoistHost = null;
    if (_disposed) return;
    if (isolatingAncestor(groupLayer) != null) {
      final probe = members.where((m) => m.attached && m.hasSize).firstOrNull;
      final layer = probe?.clipLayer;
      if (probe == null || layer == null || probe.isolatedAt(layer)) return;
    }
    final canBatch = PrismShaderCache.batchProgram != null;
    final surfaces = members
        .where(
          (m) =>
              m.attached &&
              m.hasSize &&
              !m.size.isEmpty &&
              m.getTransformTo(null).determinant() != 0,
        )
        .toList();
    final geometry = {
      for (final member in surfaces)
        member: _PrismGroupGeometry.measure(member),
    };
    final surfaceClips = <RenderPrismSurface, List<Path>?>{};
    final sameLayerMap = <RenderPrismSurface, bool>{};
    for (final member in surfaces) {
      var ancestor = member.clipLayer?.parent;
      var independentLayers = true;
      while (ancestor != null && ancestor != groupLayer) {
        if (ancestor is! OffsetLayer &&
            ancestor is! TransformLayer &&
            ancestor.runtimeType != ContainerLayer) {
          independentLayers = false;
          break;
        }
        ancestor = ancestor.parent;
      }
      final sameLayers = independentLayers && ancestor == groupLayer;
      sameLayerMap[member] = sameLayers;
      surfaceClips[member] = sameLayers
          ? const <Path>[]
          : _clipsToGroup(
              member.clipLayer?.parent,
              groupLayer,
              member.pixelRatio,
            );
    }

    _prepareMergeClusters(surfaces, geometry, surfaceClips);

    final groups = <double, List<RenderPrismSurface>>{};
    for (final member in surfaces) {
      if (merged.containsKey(member)) continue;
      final measured = geometry[member]!;
      final near = surfaces.any(
        (other) => other != member && measured.isNear(geometry[other]!),
      );
      final sameLayers = sameLayerMap[member]!;
      final clips = surfaceClips[member];
      final excluded = surfaces.any(
        (other) => other != member && measured.conflictsWith(geometry[other]!),
      );
      if (clips != null && !excluded && member.recipe.kind != 3) {
        shared.add(member);
        _clips[member] = clips;
      }

      if (!canBatch ||
          near ||
          !member.plainFrost ||
          member.shape.isSmooth ||
          member.shape.contour != PrismContour.box ||
          member.recipe.kind != 1 ||
          member.recipe.role == PrismRole.tabBar) {
        continue;
      }

      if (!sameLayers ||
          !measured.aligned ||
          member.pixelRatio < 1 ||
          !measured.hasUnitScale) {
        continue;
      }
      groups.putIfAbsent(member.style.frost, () => []).add(member);
    }
    _prepareBatches(groups, geometry);
    shared.removeAll(prepared.keys);
    if (shared.length < 2) shared.clear();
  }

  static bool _mergeable(
    RenderPrismSurface surface,
    Map<RenderPrismSurface, List<Path>?> surfaceClips,
  ) =>
      (surface.recipe.kind == 1 || surface.recipe.kind == 2) &&
      surface.shape.contour == PrismContour.box &&
      surface.recipe.role != PrismRole.tabBar &&
      surfaceClips[surface] != null;

  static List<Rect> _clipBounds(List<Path> clips) => [
    for (final clip in clips) clip.getBounds(),
  ];

  static int _treeOrder(RenderObject a, RenderObject b) {
    if (identical(a, b)) return 0;
    final above = <RenderObject>[];
    for (RenderObject? node = a; node != null; node = node.parent) {
      above.add(node);
    }
    final ancestors = above.toSet();
    RenderObject? branch;
    RenderObject? common = b;
    while (common != null && !ancestors.contains(common)) {
      branch = common;
      common = common.parent;
    }
    if (common == null) return 0;
    if (branch == null) return 1;
    final index = above.indexOf(common);
    if (index == 0) return -1;
    final side = above[index - 1];
    var order = 0;
    common.visitChildren((child) {
      if (order != 0) return;
      if (identical(child, side)) order = -1;
      if (identical(child, branch)) order = 1;
    });
    return order;
  }

  /// The unions among [surfaces], each drawn as one box around its members.
  @visibleForTesting
  static List<PrismMergePiece> unionsOf(
    List<RenderPrismSurface> surfaces,
    Map<RenderPrismSurface, List<Path>?> surfaceClips,
  ) {
    final unions = <Object, List<RenderPrismSurface>>{};
    for (final surface in surfaces) {
      if (surface.union case final id? when _mergeable(surface, surfaceClips)) {
        unions.putIfAbsent(id, () => []).add(surface);
      }
    }
    final pieces = <PrismMergePiece>[];
    for (final members in unions.values) {
      members.sort(_treeOrder);
      final first = members.first;
      final frame = first.getTransformTo(null);
      final inverse = Matrix4.tryInvert(frame);
      final clips = _clipBounds(surfaceClips[first]!);
      final joined = [
        for (final member in members)
          if (member.pixelRatio == first.pixelRatio &&
              listEquals(_clipBounds(surfaceClips[member]!), clips))
            member,
      ];
      if (inverse == null || joined.length < 2) continue;
      var box = Rect.zero;
      for (final (index, member) in joined.indexed) {
        final rect = MatrixUtils.transformRect(
          inverse.multiplied(member.glassTransform()),
          member.shape.rect(member.size),
        );
        box = index == 0 ? rect : box.expandToInclude(rect);
      }
      pieces.add(
        PrismMergePiece(
          first,
          frame.multiplied(Matrix4.translationValues(box.left, box.top, 0)),
          first.shape.isCircle
              ? const PrismShape.roundedRect(cornerRadius: 10000)
              : first.shape,
          joined,
          box.size,
        ),
      );
    }
    return pieces;
  }

  void _prepareMergeClusters(
    List<RenderPrismSurface> surfaces,
    Map<RenderPrismSurface, _PrismGroupGeometry> geometry,
    Map<RenderPrismSurface, List<Path>?> surfaceClips,
  ) {
    var used = 0;
    if (PrismShaderCache.mergeProgram != null) {
      final unions = unionsOf(surfaces, surfaceClips);
      final joined = {for (final union in unions) ...union.members};
      final reach = spacing;
      final components = <List<PrismMergePiece>>[
        for (final union in unions)
          if (spacing <= 0 ||
              !(mergeRoles?.contains(union.surface.recipe.role) ?? true))
            [union],
      ];
      if (spacing > 0) {
        final eligible = [
          for (final union in unions)
            if (mergeRoles?.contains(union.surface.recipe.role) ?? true) union,
          for (final m in surfaces)
            if (!joined.contains(m) &&
                _mergeable(m, surfaceClips) &&
                (mergeRoles?.contains(m.recipe.role) ?? true))
              PrismMergePiece(m, geometry[m]!.transform, m.shape, [m]),
        ];
        final visited = <PrismMergePiece>{};
        for (final start in eligible) {
          if (!visited.add(start)) continue;
          final component = <PrismMergePiece>[start];
          final startClips = surfaceClips[start.surface]!;
          final startClipBounds = _clipBounds(startClips);
          var cursor = 0;
          while (cursor < component.length) {
            final current = component[cursor++];
            final curRect = current.bounds.inflate(reach);
            for (final candidate in eligible) {
              if (visited.contains(candidate)) continue;
              if (candidate.surface.pixelRatio != start.surface.pixelRatio) {
                continue;
              }
              final candClips = surfaceClips[candidate.surface]!;
              if (candClips.length != startClips.length) continue;
              if (candClips.isNotEmpty &&
                  !listEquals(_clipBounds(candClips), startClipBounds)) {
                continue;
              }
              if (curRect.overlaps(candidate.bounds) &&
                  _boundsGap(current.bounds, candidate.bounds) < reach) {
                visited.add(candidate);
                component.add(candidate);
              }
            }
          }
          if (component.length > 1 || component.single.members.length > 1) {
            components.add(component);
          }
        }
      }
      for (final component in components) {
        for (
          var offset = 0;
          offset < component.length;
          offset += mergeMaxMembers
        ) {
          final chunk = component.skip(offset).take(mergeMaxMembers).toList();
          if (chunk.length < 2 && chunk.single.members.length < 2) continue;
          if (used == _mergeClusters.length) {
            _mergeClusters.add(PrismMergeCluster());
          }
          final cluster = _mergeClusters[used++];
          var union = chunk.first.bounds;
          var gap = reach;
          for (var i = 1; i < chunk.length; i++) {
            final bounds = chunk[i].bounds;
            for (var j = 0; j < i; j++) {
              gap = math.min(gap, _boundsGap(chunk[j].bounds, bounds));
            }
            union = union.expandToInclude(bounds);
          }
          final mergeSpacing = reach <= 0
              ? 0.0
              : spacing * _smoothUnit((reach - gap) / (reach * .5));
          final dpr = chunk.first.surface.pixelRatio;
          final values = cluster._filterCache.packet.values
            ..[2] = chunk.length.toDouble()
            ..[3] = mergeSpacing
            ..[4] = dpr
            ..[5] = PrismDisplay.headroom.value
            ..[6] = union.left * dpr
            ..[7] = union.top * dpr
            ..[8] = union.width
            ..[9] = union.height;
          var length = mergeHeaderUniformCount;
          for (final piece in chunk) {
            piece.writeUniforms(_scalar);
            writeMergeMemberUniforms(values, length, _scalar);
            length += mergeMemberStride;
            for (final member in piece.members) {
              merged[member] = cluster;
            }
          }
          FrostPass? clusterBlur;
          double? clusterFillSigma;
          for (final piece in chunk) {
            clusterBlur ??= piece.blurPass;
            clusterFillSigma ??= piece.surface.fillSigma;
          }
          final inlineFrost = clusterFillSigma == null
              ? (clusterBlur?.sigma ?? 0.0)
              : 0.0;
          cluster
            ..pieces = chunk
            ..globalBounds = union
            ..spacing = mergeSpacing
            ..clips = surfaceClips[component.first.surface]!
            ..rendered = false
            ..filter = cluster._filterCache.resolve(
              cluster.shader,
              inlineFrost,
              length,
            );
        }
      }
    }
    while (_mergeClusters.length > used) {
      _mergeClusters.removeLast().dispose();
    }
  }

  void _prepareBatches(
    Map<double, List<RenderPrismSurface>> groups,
    Map<RenderPrismSurface, _PrismGroupGeometry> geometry,
  ) {
    var used = 0;
    for (final group in groups.values) {
      for (var start = 0; start < group.length; start += batchMaxLenses) {
        final chunk = group.skip(start).take(batchMaxLenses).toList();
        if (chunk.length < 2) continue;
        if (used == _batches.length) _batches.add(PrismBatch());
        final batch = _batches[used++];
        final values = batch._filterCache.packet.values
          ..[2] = chunk.length.toDouble()
          ..[3] = PrismDisplay.headroom.value;
        var length = _batchHeaderUniformCount;
        for (final member in chunk) {
          final lens = geometry[member]!;
          member.writeUniforms(_scalar, lens.transform);
          writeBatchLensUniforms(
            values,
            length,
            lens.bounds,
            member.pixelRatio,
            _scalar,
          );
          length += batchLensStride;
          prepared[member] = batch;
        }
        batch.filter = batch._filterCache.resolve(
          batch.shader,
          chunk.first.style.frost,
          length,
        );
      }
    }
    while (_batches.length > used) {
      _batches.removeLast().shader.dispose();
    }
  }

  void dispose() {
    _disposed = true;
    prepared.clear();
    merged.clear();
    shared.clear();
    _clips.clear();
    members.clear();
    _sharedShadows?.dispose();
    _sharedShadows = null;
    for (final batch in _batches) {
      batch.shader.dispose();
    }
    _batches.clear();
    for (final cluster in _mergeClusters) {
      cluster.dispose();
    }
    _mergeClusters.clear();
  }
}

bool _pixelAlignedRect(Rect rect, double pixelRatio) {
  for (final value in [rect.left, rect.top, rect.right, rect.bottom]) {
    final physical = value * pixelRatio;
    if (!physical.isFinite ||
        (physical - physical.roundToDouble()).abs() >= 1e-6) {
      return false;
    }
  }
  return true;
}

const int _batchHeaderUniformCount = 4;

/// Writes one batched lens's bounds and surface values into [out] at [at].
@visibleForTesting
void writeBatchLensUniforms(
  List<double> out,
  int at,
  Rect bounds,
  double dpr,
  List<double> scalar,
) {
  out
    ..[at] = bounds.left * dpr
    ..[at + 1] = bounds.top * dpr
    ..[at + 2] = bounds.right * dpr
    ..[at + 3] = bounds.bottom * dpr
    ..setRange(at + 4, at + 48, scalar, 2)
    ..setRange(at + 48, at + batchLensStride, scalar, glassDerivedSlot);
}

final List<int> _mergeMemberSlots = [
  for (var i = 2; i < 10; i++) i,
  22,
  43,
  10,
  11,
  for (var i = 14; i < 22; i++) i,
  for (var i = 26; i < 43; i++) i,
  13,
  24,
  25,
  for (var i = 16; i < 24; i++) glassDerivedSlot + i,
];

/// Writes one merged member's uniforms into [out] at [at].
@visibleForTesting
void writeMergeMemberUniforms(List<double> out, int at, List<double> scalar) {
  for (var i = 0; i < _mergeMemberSlots.length; i++) {
    out[at + i] = scalar[_mergeMemberSlots[i]];
  }
  out
    ..[at + 48] = 1 - scalar[44]
    ..[at + 49] = scalar[glassDerivedSlot + 9]
    ..[at + 50] = scalar[12]
    ..[at + 51] = 0;
}

/// Number of scalar uniforms reserved for each batched lens.
@visibleForTesting
const int batchLensStride = 68;

/// Maximum number of lenses supported by one shader batch.
@visibleForTesting
const int batchMaxLenses = 12;

/// Number of scalar uniforms reserved for each merged cluster member.
@visibleForTesting
const int mergeMemberStride = 52;

/// Maximum number of members supported in one merged glass cluster.
@visibleForTesting
const int mergeMaxMembers = 8;

/// Scalar header uniform count preceding members in `glass_merge.frag`.
@visibleForTesting
const int mergeHeaderUniformCount = 10;
