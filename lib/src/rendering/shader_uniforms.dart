import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The float uniforms of each package shader, by name, in declaration order.
@internal
enum PrismUniformLayout {
  glass([
    ('u_textureSize', 2),
    ('u_origin', 2),
    ('u_extent', 2),
    ('u_transform', 4),
    ('u_optics', 4),
    ('u_tint', 4),
    ('u_finish', 4),
    ('u_geometry', 4),
    ('u_material', 4),
    ('u_tintRed', 4),
    ('u_tintGreen', 4),
    ('u_tintBlue', 4),
    ('u_state', 4),
    ('u_shapeA', 4),
    ('u_shapeB', 4),
    ('u_shapeC', 4),
    ('u_shapeD', 4),
    ('u_curve', 260),
    ('u_derived', 16),
    ('u_face', 4),
    ('u_frost', 4),
    ('u_headroom', 1),
  ]),
  batch([
    ('u_textureSize', 2),
    ('u_count', 1),
    ('u_headroom', 1),
    ('u_lenses', 1024),
  ]),
  merge([
    ('u_textureSize', 2),
    ('u_merge', 4),
    ('u_cluster', 4),
    ('u_members', 416),
  ]),
  edgeBlur([
    ('u_size', 2),
    ('u_pass', 4),
    ('u_box', 4),
    ('u_matrix', 4),
    ('u_inverse', 4),
    ('u_start', 4),
    ('u_end', 4),
  ]),
  tabContent([
    ('u_textureSize', 2),
    ('u_origin', 2),
    ('u_extent', 2),
    ('u_geometry', 4),
    ('u_shapeA', 4),
    ('u_shapeB', 4),
    ('u_shapeC', 4),
    ('u_shapeD', 4),
    ('u_curve', 260),
    ('u_effect', 4),
    ('u_tone', 1),
    ('u_wrapper', 1),
  ]),
  refresh([
    ('u_frame', 2),
    ('u_anchor', 4),
    ('u_tongue', 4),
    ('u_shape', 2),
    ('u_outline', 2),
  ]);

  new(this.uniforms);

  /// Each uniform's name and float count; array uniforms count every element.
  final List<(String, int)> uniforms;

  /// The number of floats across all uniforms.
  int get length => uniforms.fold(0, (sum, uniform) => sum + uniform.$2);

  /// Resolves the float at [index] of the packed layout on [shader] by name.
  ui.UniformFloatSlot slot(ui.FragmentShader shader, int index) {
    var start = 0;
    for (final (name, count) in uniforms) {
      if (index < start + count) {
        return shader.getUniformFloat(name, index - start);
      }
      start += count;
    }
    throw RangeError.range(index, 0, start - 1, 'index');
  }
}

/// Writes a shader's floats by packed index through named slots resolved once.
@internal
class PrismUniforms {
  new(this.shader, this.layout)
    : _slots = List<ui.UniformFloatSlot?>.filled(layout.length, null);

  /// The shader the uniforms belong to.
  final ui.FragmentShader shader;

  /// The declared uniforms of [shader].
  final PrismUniformLayout layout;

  final List<ui.UniformFloatSlot?> _slots;

  /// Sets the float at [index] of [layout] to [value].
  void set(int index, double value) =>
      (_slots[index] ??= layout.slot(shader, index)).set(value);
}
