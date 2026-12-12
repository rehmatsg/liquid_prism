part of 'glass_group.dart';

@internal
class PrismBatch implements PrismSurfaceBatch {
  new() : shader = PrismShaderCache.batchProgram!.fragmentShader() {
    shader.setImageSampler(
      0,
      PrismShaderCache.linearSampler!,
      filterQuality: ui.FilterQuality.low,
    );
  }
  @override
  final BackdropKey key = BackdropKey();
  final ui.FragmentShader shader;
  @override
  late ui.ImageFilter filter;
  final _filterCache = PrismFilterCache(PrismUniformLayout.batch);
}

@internal
class PrismGroupData implements PrismSurfaceGroup<RenderPrismSurface> {
  double spacing = 8;

  Set<PrismRole>? mergeRoles;
  @override
  final members = <RenderPrismSurface>{};
  @override
  final prepared = <RenderPrismSurface, PrismBatch>{};
  @override
  final merged = <RenderPrismSurface, PrismMergeCluster>{};

  @override
  final shared = <RenderPrismSurface>{};
  @override
  final sharedKey = BackdropKey();

  final frostKey = BackdropKey();
  final _batches = <PrismBatch>[];
  final _scalar = Float64List(glassUniformCount);
  final _mergeClusters = <PrismMergeCluster>[];
  bool _disposed = false;

  final _clips = <RenderObject, List<Path>>{};

  @override
  RenderPrismSurface? hoistHost;
  ui.Picture? _sharedShadows;
  List<Object> _sharedSignature = [];

  @override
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
