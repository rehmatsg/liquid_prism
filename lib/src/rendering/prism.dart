import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/rendering/prism_display.dart';

/// Entry point for renderer capabilities and shader initialization.
///
/// {@category Surfaces & Glass}
abstract final class Prism {
  /// Whether the renderer supports custom backdrop shader filters.
  static bool get isShaderSupported => ui.ImageFilter.isShaderFilterSupported;

  /// Loads rendering programs and configures optional HDR rim lighting.
  static Future<void> initialize({bool? enableHDR}) =>
      PrismShaderCache.ensureLoaded(enableHDR: enableHDR);
}

/// How glass surfaces render their material.
///
/// {@category Surfaces & Glass}
enum PrismRenderMode {
  /// The optical shader where the renderer supports it, else [frosted].
  auto,

  /// A tinted backdrop blur with a hairline rim, without the optical shader.
  frosted,
}

/// Shared shader programs, samplers, and blur-fill filters.
@internal
abstract final class PrismShaderCache {
  static const _fillAsset = 'packages/liquid_prism/shaders/frost_fill.frag';
  static const _glassAsset = 'packages/liquid_prism/shaders/glass.frag';
  static const _batchAsset = 'packages/liquid_prism/shaders/glass_batch.frag';
  static const _mergeAsset = 'packages/liquid_prism/shaders/glass_merge.frag';
  static const _edgeAsset = 'packages/liquid_prism/shaders/edge_blur.frag';
  static const _tabContentAsset =
      'packages/liquid_prism/shaders/tab_content.frag';
  static const _refreshAsset = 'packages/liquid_prism/shaders/refresh.frag';

  static ui.FragmentProgram? get program => _program;
  static ui.FragmentProgram? get batchProgram => _batchProgram;
  static ui.FragmentProgram? get mergeProgram => _mergeProgram;
  static ui.FragmentProgram? get edgeProgram => _edgeProgram;
  static ui.FragmentProgram? get fillProgram => _fillProgram;
  static ui.FragmentProgram? get tabContentProgram => _tabContentProgram;
  static ui.FragmentProgram? get refreshProgram => _refreshProgram;
  static ui.Image? get linearSampler => _linearSampler;

  static ui.FragmentProgram? _program;
  static ui.FragmentProgram? _batchProgram;
  static ui.FragmentProgram? _mergeProgram;
  static ui.FragmentProgram? _edgeProgram;
  static ui.FragmentProgram? _fillProgram;
  static ui.FragmentProgram? _tabContentProgram;
  static ui.FragmentProgram? _refreshProgram;
  static ui.FragmentShader? _fillShader;
  static final Map<double, ui.ImageFilter> _fillFilters =
      <double, ui.ImageFilter>{};

  static ui.ImageFilter? fillFilter(double sigma) {
    final program = _fillProgram;
    final sampler = _linearSampler;
    if (program == null || sampler == null) return null;

    if (_fillFilters.length > 8 && !_fillFilters.containsKey(sigma)) {
      _fillFilters.clear();
    }
    return _fillFilters[sigma] ??= ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(
        _fillShader ??= program.fragmentShader()
          ..setImageSampler(0, sampler, filterQuality: ui.FilterQuality.low),
        filterQuality: ui.FilterQuality.low,
      ),
      inner: ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: ui.TileMode.clamp,
      ),
    );
  }

  static ui.Image? _linearSampler;
  static bool _ownsSampler = false;
  static Future<void>? _loading;
  static Future<void>? _refreshLoading;
  static bool _attempted = false;
  static bool _refreshAttempted = false;
  static int _generation = 0;

  /// Overrides [Prism.isShaderSupported] for loading, when set.
  @visibleForTesting
  static bool? debugShaderSupported;

  /// Overrides [ui.FragmentProgram.fromAsset] for testing isolated loads.
  @visibleForTesting
  static Future<ui.FragmentProgram> Function(String asset)? debugProgramLoader;

  /// Whether shader filters are supported and no load attempt has completed.
  static bool get loadable =>
      (debugShaderSupported ?? Prism.isShaderSupported) && !_attempted;

  /// Whether a refresh shader load attempt has already completed.
  static bool get refreshAttempted => _refreshAttempted;

  @visibleForTesting
  static void debugInstall(
    ui.FragmentProgram? program,
    ui.Image? sampler, {
    ui.FragmentProgram? batchProgram,
    ui.FragmentProgram? mergeProgram,
    ui.FragmentProgram? edgeProgram,
    ui.FragmentProgram? fillProgram,
    ui.FragmentProgram? tabContentProgram,
    ui.FragmentProgram? refreshProgram,
  }) {
    _fillShader?.dispose();
    _fillShader = null;
    _fillFilters.clear();
    if (_ownsSampler && !identical(_linearSampler, sampler)) {
      _linearSampler?.dispose();
    }
    _program = program;
    _batchProgram = batchProgram;
    _mergeProgram = mergeProgram;
    _edgeProgram = edgeProgram;
    _fillProgram = fillProgram;
    _tabContentProgram = tabContentProgram;
    _refreshProgram = refreshProgram;
    _linearSampler = sampler;
    _ownsSampler = false;
    _loading = null;
    _refreshLoading = null;
    _attempted = false;
    _refreshAttempted = false;
    _generation++;
  }

  /// Drops every program and sampler; loads still running are discarded.
  static void reset() {
    _fillShader?.dispose();
    _fillShader = null;
    _fillFilters.clear();
    if (_ownsSampler) {
      _linearSampler?.dispose();
    }
    _program = null;
    _batchProgram = null;
    _mergeProgram = null;
    _edgeProgram = null;
    _fillProgram = null;
    _tabContentProgram = null;
    _refreshProgram = null;
    _linearSampler = null;
    _ownsSampler = false;
    _loading = null;
    _refreshLoading = null;
    _attempted = false;
    _refreshAttempted = false;
    _generation++;
    debugShaderSupported = null;
    debugProgramLoader = null;
  }

  static Future<void> ensureLoaded({bool? enableHDR}) async {
    if (Prism.isShaderSupported) await PrismDisplay.configure(enableHDR);
    if (_loading != null) return await _loading!;
    if (!loadable || (_program != null && _linearSampler != null)) return;
    await (_loading ??= _load());
  }

  static Future<void> ensureRefreshLoaded() async {
    if (_refreshProgram != null || _refreshAttempted) return;
    if (_loading != null) {
      await _loading!;
      if (_refreshProgram != null || _refreshAttempted) return;
    }
    if (loadable) {
      await ensureLoaded();
      return;
    }
    await (_refreshLoading ??= _loadRefreshOnly());
  }

  static Future<void> _load() async {
    final generation = _generation;
    ui.Image? createdSampler;
    try {
      if (_linearSampler == null) {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
        final picture = recorder.endRecording();
        try {
          createdSampler = await picture.toImage(1, 1);
        } finally {
          picture.dispose();
        }
      }

      final loader = debugProgramLoader ?? ui.FragmentProgram.fromAsset;
      Object? firstError;
      StackTrace? firstStack;
      final failedAssets = <String>[];

      Future<ui.FragmentProgram?> loadAsset(
        String asset,
        ui.FragmentProgram? current,
      ) async {
        if (current != null) return current;
        try {
          return await loader(asset);
        } on Object catch (error, stack) {
          firstError ??= error;
          firstStack ??= stack;
          failedAssets.add(asset.split('/').last);
          return null;
        }
      }

      final (fill, glass, batch, merge, edge, tabContent, refresh) = await (
        loadAsset(_fillAsset, _fillProgram),
        loadAsset(_glassAsset, _program),
        loadAsset(_batchAsset, _batchProgram),
        loadAsset(_mergeAsset, _mergeProgram),
        loadAsset(_edgeAsset, _edgeProgram),
        loadAsset(_tabContentAsset, _tabContentProgram),
        loadAsset(_refreshAsset, _refreshProgram),
      ).wait;

      if (generation != _generation) {
        createdSampler?.dispose();
        return;
      }
      final regular = glass != null && fill != null;
      _program = regular ? glass : null;
      _fillProgram = regular ? fill : null;
      _batchProgram = regular ? batch : null;
      _mergeProgram = regular ? merge : null;
      _edgeProgram = edge;
      _tabContentProgram = tabContent;
      _refreshProgram = refresh;

      _attempted = true;
      _refreshAttempted = true;

      final usesSampler =
          regular || _edgeProgram != null || _tabContentProgram != null;
      if (createdSampler != null && usesSampler) {
        _linearSampler = createdSampler;
        _ownsSampler = true;
      } else {
        createdSampler?.dispose();
      }
      createdSampler = null;

      if (failedAssets.isNotEmpty) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: firstError!,
            stack: firstStack,
            library: 'liquid_prism',
            context: ErrorDescription(
              'while loading shaders (${failedAssets.join(', ')}); '
              '${regular ? 'their effects fall back' : 'glass draws frosted'}',
            ),
          ),
        );
      }
    } on Object catch (error, stack) {
      createdSampler?.dispose();
      if (generation != _generation) return;
      _attempted = true;
      _refreshAttempted = true;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'liquid_prism',
          context: ErrorDescription(
            'while loading the glass shaders; glass draws frosted instead',
          ),
        ),
      );
    } finally {
      if (generation == _generation) _loading = null;
    }
  }

  static Future<void> _loadRefreshOnly() async {
    final generation = _generation;
    ui.FragmentProgram? program;
    try {
      final loader = debugProgramLoader ?? ui.FragmentProgram.fromAsset;
      program = await loader(_refreshAsset);
    } on Object catch (error) {
      debugPrint('PrismRefresh: refresh shader unavailable: $error');
    }
    if (generation != _generation) return;
    _refreshProgram = program;
    _refreshAttempted = true;
    _refreshLoading = null;
  }

  static ui.FragmentShader? createShader() {
    final sampler = _linearSampler;
    if (sampler == null) return null;
    return _program?.fragmentShader()
      ?..setImageSampler(0, sampler, filterQuality: ui.FilterQuality.low);
  }

  static ui.FragmentShader? createEdgeShader() {
    final shader = _edgeProgram?.fragmentShader();
    if (shader != null && _linearSampler != null) {
      shader.setImageSampler(
        0,
        _linearSampler!,
        filterQuality: ui.FilterQuality.low,
      );
    }
    return shader;
  }

  static ui.FragmentShader? createTabContentShader() {
    final sampler = _linearSampler;
    if (sampler == null) return null;
    return _tabContentProgram?.fragmentShader()
      ?..setImageSampler(0, sampler, filterQuality: ui.FilterQuality.low);
  }

  static ui.FragmentShader? createRefreshShader() =>
      _refreshProgram?.fragmentShader();
}
