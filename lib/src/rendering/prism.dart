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
  static ui.FragmentProgram? get program => _program;
  static ui.FragmentProgram? get batchProgram => _batchProgram;
  static ui.FragmentProgram? get mergeProgram => _mergeProgram;
  static ui.FragmentProgram? get edgeProgram => _edgeProgram;
  static ui.FragmentProgram? get fillProgram => _fillProgram;
  static ui.Image? get linearSampler => _linearSampler;
  static ui.FragmentProgram? _program;
  static ui.FragmentProgram? _batchProgram;
  static ui.FragmentProgram? _mergeProgram;
  static ui.FragmentProgram? _edgeProgram;
  static ui.FragmentProgram? _fillProgram;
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
  static Future<void>? _loading;
  static bool _failed = false;

  /// Overrides [Prism.isShaderSupported] for loading, when set.
  @visibleForTesting
  static bool? debugShaderSupported;

  /// Whether shader filters are supported and no earlier load failed.
  static bool get loadable =>
      (debugShaderSupported ?? Prism.isShaderSupported) && !_failed;

  @visibleForTesting
  static void debugInstall(
    ui.FragmentProgram? program,
    ui.Image? sampler, {
    ui.FragmentProgram? mergeProgram,
  }) {
    _program = program;
    _linearSampler = sampler;
    _mergeProgram = mergeProgram;
    _failed = false;
  }

  static Future<void> ensureLoaded({bool? enableHDR}) async {
    if (Prism.isShaderSupported) await PrismDisplay.configure(enableHDR);
    if (_loading != null) return await _loading!;
    if (!loadable || (_program != null && _linearSampler != null)) return;
    await (_loading ??= _load());
  }

  static Future<void> _load() async {
    try {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      final picture = recorder.endRecording();
      try {
        _linearSampler ??= await picture.toImage(1, 1);
      } finally {
        picture.dispose();
      }
      _fillProgram = await ui.FragmentProgram.fromAsset(
        'packages/liquid_prism/shaders/frost_fill.frag',
      );
      _program = await ui.FragmentProgram.fromAsset(
        'packages/liquid_prism/shaders/glass.frag',
      );
      try {
        _batchProgram = await ui.FragmentProgram.fromAsset(
          'packages/liquid_prism/shaders/glass_batch.frag',
        );
      } on Object catch (error) {
        debugPrint('RawPrismSurface: shared optical pass unavailable: $error');
      }
      try {
        _mergeProgram = await ui.FragmentProgram.fromAsset(
          'packages/liquid_prism/shaders/glass_merge.frag',
        );
      } on Object catch (error) {
        debugPrint('RawPrismSurface: merge optical pass unavailable: $error');
      }
      try {
        _edgeProgram ??= await ui.FragmentProgram.fromAsset(
          'packages/liquid_prism/shaders/edge_blur.frag',
        );
      } on Object catch (error) {
        debugPrint('RawPrismSurface: edge blur unavailable: $error');
      }
    } on Object catch (error, stack) {
      _failed = true;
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
      _loading = null;
    }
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
}
