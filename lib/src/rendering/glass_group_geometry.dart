part of 'glass_group.dart';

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
class PrismMergeCluster
    implements PrismSurfaceMergeCluster<RenderPrismSurface> {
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
  @override
  bool rendered = false;

  ui.Picture? _shadowPicture;
  List<Object> _shadowSignature = const [];
  Path? _silhouette;

  /// The outline the last [paint] clipped its shadow and frost to.
  @visibleForTesting
  Path? get debugSilhouette => _silhouette;

  BackdropFilterLayer get _glass => _glassLayer.layer ??= BackdropFilterLayer();
  PrismFrostLayer get _frost => _frostLayer.layer ??= PrismFrostLayer();

  @override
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
