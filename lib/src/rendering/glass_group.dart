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
import 'package:liquid_prism/src/rendering/surface_group.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

part 'glass_group_batch.dart';
part 'glass_group_geometry.dart';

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
class PrismGroupLayer extends PrismGroupLayerBase {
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
