part of 'surface_render.dart';

@internal
class PrismSurfaceLayer extends ContainerLayer {
  RenderPrismSurface? glass;
  BackdropFilterLayer? filter;
  final _filterCache = PrismFilterCache(PrismUniformLayout.glass);
  @override
  bool get alwaysNeedsAddToScene => true;
  @override
  void addToScene(ui.SceneBuilder builder) {
    final owner = glass;
    if (owner == null || !owner.attached) return;
    assert(() {
      owner
        .._debugCheckRasterTransform(this)
        .._debugCheckIsolation(this);
      return true;
    }(), 'surface diagnostics must complete');
    final group = owner._group;
    if (group == null && !owner.onScreen(this)) return;
    if (group != null && group.merged.containsKey(owner)) return;
    if (owner.isolatedAt(this)) {
      owner._addIsolatedFace(builder);
      return;
    }
    owner._clearIsolatedFace();
    final batch = group?.prepared[owner];
    final backdrop = filter!;
    if (batch == null) {
      owner.writeUniforms(_filterCache.packet.values);
      backdrop
        ..backdropKey = group != null && group.shared.contains(owner)
            ? group.sharedKey
            : null
        ..filter = _filterCache.resolve(owner.shader, 0);
    } else {
      backdrop
        ..backdropKey = batch.key
        ..filter = batch.filter;
    }
    backdrop.markNeedsAddToScene();
    addChildrenToScene(builder);
  }
}

@internal
class PrismSurfaceContentLayer extends ContainerLayer;

@internal
class PrismFrostLayer extends ContainerLayer {
  RenderPrismSurface? glass;

  final _blur = LayerHandle<BackdropFilterLayer>();
  final _fills = [
    LayerHandle<BackdropFilterLayer>(),
    LayerHandle<BackdropFilterLayer>(),
  ];
  FrostPass? _blurred;

  BackdropFilterLayer get blur => _blur.layer ??= BackdropFilterLayer();
  BackdropFilterLayer fill(int half) =>
      _fills[half].layer ??= BackdropFilterLayer();

  Rect bounds = Rect.zero;

  void addFill(ui.SceneBuilder builder, Rect bounds, Matrix4 toDevice) {
    final aligned = pixelAlignedInterior(bounds, toDevice);
    final outer = aligned ?? bounds.inflate(1);
    final middle = aligned == null
        ? outer.center.dx
        : pixelAlignedSplit(outer.center.dx, toDevice);
    for (var i = 0; i < 2; i++) {
      builder.pushClipRect(
        i == 0
            ? Rect.fromLTRB(outer.left, outer.top, middle, outer.bottom)
            : Rect.fromLTRB(middle, outer.top, outer.right, outer.bottom),
      );
      fill(i).addToScene(builder);
      builder.pop();
    }
  }

  void configureBlur(FrostPass pass, [BackdropKey? key]) {
    if (pass != _blurred) {
      _blurred = pass;
      blur.filter = ui.ImageFilter.blur(
        sigmaX: pass.sigma,
        sigmaY: pass.sigma,
        tileMode: ui.TileMode.clamp,
      );
    }
    blur
      ..backdropKey = key
      ..markNeedsAddToScene();
  }

  void configureFill(double sigma, BackdropKey key) {
    final filter = PrismShaderCache.fillFilter(sigma);
    for (var i = 0; i < 2; i++) {
      fill(i)
        ..filter = filter
        ..blendMode = BlendMode.modulate
        ..backdropKey = key
        ..markNeedsAddToScene();
    }
  }

  @override
  void dispose() {
    _blur.layer = null;
    for (var i = 0; i < 2; i++) {
      _fills[i].layer = null;
    }
    super.dispose();
  }

  @override
  bool get alwaysNeedsAddToScene => true;
  @override
  void addToScene(ui.SceneBuilder builder) {
    final owner = glass;
    if (owner == null || !owner.attached) return;
    final group = owner._group;
    if (group != null &&
        (group.prepared[owner] != null ||
            group.merged.containsKey(owner) ||
            group.shared.contains(owner))) {
      return;
    }
    if (!owner.onScreen(this) || owner.isolatedAt(this)) return;
    final pass = owner.blurPass;
    if (pass != null) configureBlur(pass);
    final sigma = owner.fillSigma;
    if (sigma != null) {
      configureFill(sigma, PrismFillShare.keyFor(owner, this, sigma));
    }
    addChildrenToScene(builder);
    if (sigma != null) addFill(builder, bounds, compositedTransform(this));
  }
}

/// Whether two layers share a clear backdrop, or null if disconnected.
@visibleForTesting
bool? sameBackdropBetween(Layer from, Layer to) =>
    PrismFillShare._clearBetween(from, to);

@internal
abstract final class PrismFillShare {
  static final _keys = <BackdropKey>[];
  static int _index = 0;
  static double? _sigma;

  static Layer? _last;
  static final _glass = <Rect>[];

  /// The layer the next surface of this frame is compared with, if any.
  @visibleForTesting
  static Layer? get debugLastLayer => _last;

  static BackdropKey keyFor(
    RenderPrismSurface glass,
    Layer at,
    double sigma, {
    bool join = false,
  }) {
    final last = _last;
    if (last == null) {
      SchedulerBinding.instance.addPostFrameCallback(
        _endFrame,
        debugLabel: 'PrismFillShare.endFrame',
      );
    }
    final clear = last == null
        ? null
        : join
        ? sigma == _sigma
        : _clearBetween(last, at);
    _last = at;
    if (clear == null) {
      _index = 0;
      _glass.clear();
    } else if (!clear ||
        sigma != _sigma ||
        _glass.any(_rectOf(glass).overlaps)) {
      _index++;
      _glass.clear();
    }
    _sigma = sigma;
    while (_keys.length <= _index) {
      _keys.add(BackdropKey());
    }
    return _keys[_index];
  }

  static void _endFrame(Duration _) {
    _last = null;
    _glass.clear();
  }

  static void reset() {
    _keys.clear();
    _index = 0;
    _sigma = null;
    _last = null;
    _glass.clear();
  }

  static Rect _rectOf(RenderPrismSurface glass) => MatrixUtils.transformRect(
    glass.glassTransform(),
    Offset.zero & glass.size,
  );

  static bool? _clearBetween(Layer from, Layer to) {
    final ancestors = <Layer>{};
    for (Layer? layer = to.parent; layer != null; layer = layer.parent) {
      ancestors.add(layer);
    }
    var clear = true;
    var descend = false;
    Layer? layer = from;
    while (true) {
      Layer? next;
      if (descend && layer is ContainerLayer) next = layer.firstChild;
      for (var up = layer; next == null && up != null; up = up.parent) {
        next = up.nextSibling;

        if (next == null && up.parent != null && !_transparent(up.parent!)) {
          clear = false;
        }
      }
      if (next == null) return null;
      if (identical(next, to)) return clear;
      layer = next;
      if (layer is PrismSurfaceLayer ||
          layer is PrismSurfaceShadowLayer ||
          layer is PrismFrostLayer ||
          layer is PrismSurfaceContentLayer) {
        final owner = layer is PrismSurfaceLayer ? layer.glass : null;
        if (owner != null && owner.attached && owner.hasSize) {
          _glass.add(_rectOf(owner));
        }

        descend = ancestors.contains(layer);
        if (descend) clear = false;
      } else {
        descend = true;
        if (!_transparent(layer)) clear = false;
      }
    }
  }

  static bool _transparent(Layer layer) => switch (layer) {
    ClipRectLayer(:final clipBehavior) ||
    ClipRRectLayer(:final clipBehavior) ||
    ClipRSuperellipseLayer(:final clipBehavior) ||
    ClipPathLayer(
      :final clipBehavior,
    ) => clipBehavior != Clip.antiAliasWithSaveLayer,
    AnnotatedRegionLayer() ||
    LeaderLayer() ||
    FollowerLayer() ||
    PrismGroupLayerBase() => true,
    _ => const {
      ContainerLayer,
      OffsetLayer,
      TransformLayer,
    }.contains(layer.runtimeType),
  };
}

/// Float uniforms rewritten in place each frame and sent only where changed.
@internal
class PrismUniformPacket {
  new(this.layout)
    : values = Float32List(layout.length),
      _sent = Int32List(layout.length);

  /// The uniforms of the shaders this packet is sent to.
  final PrismUniformLayout layout;

  /// The packet; slots 0 and 1 belong to the engine and are never sent.
  final Float32List values;
  late final Int32List _bits = values.buffer.asInt32List();
  final Int32List _sent;
  PrismUniforms? _uniforms;
  int _sentLength = 0;

  /// Sends [shader] the slots below [length] that changed; true if any did.
  bool send(ui.FragmentShader shader, int length) {
    var uniforms = _uniforms;
    if (uniforms == null || !identical(shader, uniforms.shader)) {
      _uniforms = uniforms = PrismUniforms(shader, layout);
      _sentLength = 2;
    }
    var changed = false;
    for (var i = 2; i < length; i++) {
      final bits = _bits[i];
      if (i < _sentLength && bits == _sent[i]) continue;
      uniforms.set(i, values[i]);
      _sent[i] = bits;
      changed = true;
    }
    _sentLength = math.max(_sentLength, length);
    return changed;
  }
}

/// An optical filter rebuilt only when its packet or frost changes.
@internal
class PrismFilterCache {
  new(PrismUniformLayout layout) : packet = PrismUniformPacket(layout);

  final PrismUniformPacket packet;
  double? _frost;
  ui.ImageFilter? _filter;

  /// The filter for the first [length] slots of [packet] (all by default).
  ui.ImageFilter resolve(
    ui.FragmentShader shader,
    double frost, [
    int? length,
  ]) {
    final sent = packet.send(shader, length ?? packet.values.length);
    if (sent || frost != _frost || _filter == null) {
      _filter = _opticalFilter(shader, frost);
      _frost = frost;
    }
    return _filter!;
  }
}

ui.ImageFilter _opticalFilter(ui.FragmentShader shader, double frost) =>
    frost > 0.05
    ? ui.ImageFilter.compose(
        outer: ui.ImageFilter.shader(
          shader,
          filterQuality: ui.FilterQuality.low,
        ),
        inner: ui.ImageFilter.blur(
          sigmaX: frost,
          sigmaY: frost,
          tileMode: ui.TileMode.clamp,
        ),
      )
    : ui.ImageFilter.shader(shader, filterQuality: ui.FilterQuality.low);

@internal
class PrismSurfaceShadowLayer extends ContainerLayer {
  new(this.glass);
  final RenderPrismSurface glass;
  @override
  bool get alwaysNeedsAddToScene => true;
  @override
  void addToScene(ui.SceneBuilder builder) {
    if (!glass.attached) return;
    final group = glass._group;
    if (group == null) {
      addChildrenToScene(builder);
      return;
    }
    if (group.merged[glass] case final cluster?) {
      if (!cluster.rendered) {
        cluster
          ..rendered = true
          ..paint(builder, glass, glass._paintOffset);
      }
      return;
    }
    if (group.prepared.containsKey(glass)) return;
    if (!group.shared.contains(glass)) {
      addChildrenToScene(builder);
      return;
    }
    if (group.hoistHost == null) {
      group
        ..hoistHost = glass
        ..hoist(builder, glass, glass._paintOffset);
    }
  }
}
