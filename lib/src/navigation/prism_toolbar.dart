import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/menu/menu_region.dart';
import 'package:liquid_prism/src/navigation/navigation_history.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
const double prismToolbarMergeSpacing = 12;

/// A navigation capsule that pops the current route by default.
class PrismBackButton extends StatelessWidget {
  /// Creates a back or close navigation button.
  const new({
    super.key,
    this.close = false,
    this.icon,
    this.label,
    this.onPressed,
    this.menu,
    this.size = PrismToolbarSize.navigation,
    this.style,
  });

  /// Whether to display a close glyph instead of a back chevron.
  final bool close;

  /// Icon widget displayed for this action or destination.
  final Widget? icon;

  /// Accessible name; null uses [PrismLocalizations] back or close label.
  final String? label;

  /// Callback override; null pops the nearest navigator.
  final VoidCallback? onPressed;

  /// Menu a long press opens; null lists the earlier pages of the navigator.
  final PrismMenu? menu;

  /// Toolbar sizing preset.
  final PrismToolbarSize size;

  /// Local appearance overrides merged over the component theme.
  final PrismToolbarStyle? style;

  @override
  Widget build(BuildContext context) {
    final appearance =
        (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle()).merge(
          style,
        );
    final Widget glyph;
    if (close) {
      glyph = icon ?? PrismCloseGlyph(style: style);
    } else {
      final shift = appearance.backIconShift ?? .5;
      final mirrors = appearance.backIconMirrors ?? true;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      glyph = Transform.translate(
        offset: Offset(mirrors && rtl ? shift : -shift, 0),
        child:
            icon ??
            appearance.backIcon ??
            const Icon(CupertinoIcons.chevron_back),
      );
    }
    final name =
        label ??
        (close
            ? PrismLocalizations.of(context).closeButtonLabel
            : PrismLocalizations.of(context).backButtonLabel);
    final pressed = onPressed ?? () => Navigator.of(context).maybePop();
    final route = ModalRoute.of(context);
    final menu =
        this.menu ??
        (close || route == null || appearance.showsBackHistory == false
            ? null
            : _history(route));
    return PrismToolbar.group(
      size: size,
      style: style,
      items: [
        if (menu == null)
          PrismToolbarItem(icon: glyph, label: name, onPressed: pressed)
        else
          PrismToolbarItem.menu(
            icon: glyph,
            label: name,
            menu: menu,
            primaryAction: pressed,
          ),
      ],
    );
  }

  static PrismMenu? _history(ModalRoute<Object?> route) {
    final pages = PrismNavigationHistory.below(route);
    if (pages.isEmpty) return null;
    return PrismMenu(
      children: [
        for (final page in pages)
          PrismMenuAction<Object?>(
            title: page.title,
            onSelected: () => _popTo(route, page.route),
          ),
      ],
    );
  }

  static void _popTo(ModalRoute<Object?> from, Route<Object?> target) {
    final navigator = target.navigator;
    if (navigator == null || !target.isActive || !from.isActive) return;
    if (from.popDisposition == RoutePopDisposition.doNotPop) {
      navigator.maybePop();
      return;
    }
    navigator.popUntil((route) => route == target);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('close', value: close, ifTrue: 'close'))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed))
      ..add(DiagnosticsProperty<PrismMenu>('menu', menu, defaultValue: null))
      ..add(
        EnumProperty<PrismToolbarSize>(
          'size',
          size,
          defaultValue: PrismToolbarSize.navigation,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToolbarStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }
}

/// Typed toolbar content arranged in animated glass capsules.
class PrismToolbar extends StatefulWidget {
  /// Creates a toolbar from typed content.
  const new({
    super.key,
    required this.content,
    this.axis,
    this.size,
    this.style,
  }) : items = null;

  /// Creates one capsule, split around prominent items, that animates changes.
  const new group({
    super.key,
    required List<PrismToolbarItem> this.items,
    this.axis,
    this.size,
    this.style,
  }) : content = const [];

  /// Items displayed in a capsule when using [PrismToolbar.group].
  final List<PrismToolbarItem>? items;

  /// Ordered toolbar content.
  final List<PrismToolbarContent> content;

  /// Toolbar sizing preset.
  final PrismToolbarSize? size;

  /// Local appearance overrides merged over the component theme.
  final PrismToolbarStyle? style;

  /// Bar axis; null inherits the scaffold axis, then horizontal.
  final Axis? axis;

  @override
  State<PrismToolbar> createState() => _PrismToolbarState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        IterableProperty<PrismToolbarItem>('items', items, defaultValue: null),
      )
      ..add(IterableProperty<PrismToolbarContent>('content', content))
      ..add(EnumProperty<PrismToolbarSize>('size', size, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismToolbarStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      )
      ..add(EnumProperty<Axis>('axis', axis, defaultValue: null));
  }
}

@internal
class PrismToolbarAnchor extends InheritedWidget {
  const new({
    super.key,
    required super.child,
    this.control,
    this.trailing = false,
  });

  final GlobalKey? control;
  final bool trailing;

  static GlobalKey? controlOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismToolbarAnchor>()?.control;

  static bool trailingOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismToolbarAnchor>()
          ?.trailing ??
      false;

  @override
  bool updateShouldNotify(PrismToolbarAnchor oldWidget) =>
      control != oldWidget.control || trailing != oldWidget.trailing;
}

class _ToolbarGroupPresenceOwner extends InheritedWidget {
  const new({required this.group, required super.child});
  final Widget group;
  @override
  bool updateShouldNotify(_ToolbarGroupPresenceOwner oldWidget) =>
      group != oldWidget.group;
}

class _PrismToolbarState extends State<PrismToolbar>
    with TickerProviderStateMixin {
  final _segments = <_ToolbarSegment>[];
  bool _synced = false;
  bool _regrouping = false;

  PrismToolbarStyle get _appearance =>
      (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle()).merge(
        widget.style,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_synced) {
      _synced = true;
      _sync(animated: false);
    }
  }

  @override
  void didUpdateWidget(PrismToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _regrouping = _regroups(oldWidget);
    _sync(animated: !_regrouping || _axis == Axis.vertical);
  }

  Axis get _axis =>
      widget.axis ?? PrismChrome.maybeOf(context)?.axis ?? Axis.horizontal;

  List<PrismToolbarContent> _segmentsOf(PrismToolbar toolbar) =>
      prismToolbarSegments(
        prismToolbarOverflow(
          switch (toolbar.items) {
            final items? => [PrismToolbarGroup(items: items)],
            null => toolbar.content,
          },
          label: PrismLocalizations.of(context).moreButtonLabel,
          icon: _appearance.overflowIcon,
        ),
      );

  List<PrismToolbarContent> get _content => _segmentsOf(widget);

  bool _regroups(PrismToolbar previous) {
    final before = _segmentsOf(previous);
    final after = _content;
    if ([...before, ...after].any((entry) => entry is! PrismToolbarGroup)) {
      return false;
    }
    final oldGroups = before.cast<PrismToolbarGroup>();
    final newGroups = after.cast<PrismToolbarGroup>();
    if ([...oldGroups, ...newGroups].any(
      (group) => group.items.any(
        (item) =>
            item.key == null && (item.child != null || item.label.isEmpty),
      ),
    )) {
      return false;
    }
    List<Key> identities(List<PrismToolbarGroup> groups) => [
      for (final group in groups)
        for (final item in group.items) item.key ?? ValueKey(item.label),
    ];
    return listEquals(identities(oldGroups), identities(newGroups)) &&
        !listEquals(
          [for (final group in oldGroups) (group.key, group.items.length)],
          [for (final group in newGroups) (group.key, group.items.length)],
        );
  }

  bool _sameSegment(PrismToolbarContent a, PrismToolbarContent b) {
    if (a.key != null || b.key != null) return a.key == b.key;
    return a is PrismToolbarGroup &&
        b is PrismToolbarGroup &&
        a.items.isNotEmpty &&
        listEquals(
          [for (final item in a.items) item.key ?? ValueKey(item.label)],
          [for (final item in b.items) item.key ?? ValueKey(item.label)],
        );
  }

  _ToolbarSegment _segment(PrismToolbarContent content) {
    final segment = _ToolbarSegment(
      content,
      RetargetablePrismSpring(vsync: this),
    );
    segment.spring.addStatusListener((status) {
      if (!mounted ||
          (status != AnimationStatus.completed &&
              status != AnimationStatus.dismissed)) {
        return;
      }
      if (segment.retiring && segment.spring.value <= 0) {
        scheduleMicrotask(() {
          if (!mounted || !segment.retiring || !_segments.remove(segment)) {
            return;
          }
          segment.spring.dispose();
          setState(() {});
        });
      } else {
        setState(() {});
      }
    });
    return segment;
  }

  void _sync({required bool animated}) {
    final content = _content;
    final remaining = _segments.toList();
    final matches = List<_ToolbarSegment?>.filled(content.length, null);
    for (var i = 0; i < content.length; i++) {
      final index = remaining.indexWhere(
        (old) => _sameSegment(old.content, content[i]),
      );
      if (index != -1) matches[i] = remaining.removeAt(index);
    }
    for (var i = 0; i < math.min(content.length, _segments.length); i++) {
      final candidate = _segments[i];
      final next = content[i];
      if (matches[i] == null &&
          candidate.content.key == null &&
          next.key == null &&
          candidate.content.runtimeType == next.runtimeType &&
          remaining.remove(candidate)) {
        matches[i] = candidate;
      }
    }
    final next = [
      for (var i = 0; i < content.length; i++)
        (matches[i] ?? _segment(content[i]))
          ..content = content[i]
          ..retiring = false,
    ];
    for (final segment in remaining) {
      final retiring =
          animated &&
          !_regrouping &&
          !prismReducedMotionOf(context) &&
          segment.content is PrismToolbarGroup &&
          segment.spring.value > 0 &&
          _appearance
                  .merge((segment.content as PrismToolbarGroup).style)
                  .itemTransition !=
              PrismTransition.identity;
      if (!retiring) {
        segment.spring.dispose();
        continue;
      }
      segment.retiring = true;
      next.insert(math.min(_segments.indexOf(segment), next.length), segment);
    }
    _segments
      ..clear()
      ..addAll(next);

    for (final segment in _segments) {
      final entry = segment.content;
      final appearance = _appearance.merge(
        entry is PrismToolbarGroup ? entry.style : null,
      );
      final immediate =
          !animated ||
          appearance.itemTransition == PrismTransition.identity ||
          prismReducedMotionOf(context);
      final transition =
          (PrismTheme.of(context).transition ?? const PrismTransitionStyle())
              .merge(appearance.itemTransitionStyle);
      final target = segment.visible ? 1.0 : 0.0;
      final spring = segment.spring;
      if ((spring.value == target && !spring.isAnimating) ||
          segment.target == target && spring.isAnimating && !immediate) {
        continue;
      }
      segment.target = target;
      segment.anchor =
          immediate || appearance.itemTransition == PrismTransition.materialize
          ? null
          : (spring.isAnimating ? segment.anchor : null) ?? _anchor(segment);
      final anchored = segment.anchor != null;
      springPrism(
        spring,
        target,
        target > 0
            ? transition.enterSpring?.description ??
                  (anchored
                      ? NativeGlassTransition.matchedEnter
                      : NativeGlassTransition.materialize)
            : transition.exitSpring?.description ??
                  (anchored
                      ? NativeGlassTransition.matchedExit
                      : NativeGlassTransition.materialize),
        immediate: immediate,
      );
    }
  }

  Object? _material(PrismToolbarContent content) => switch (content) {
    PrismToolbarGroup(:final style) => (
      content.surface,
      _appearance.merge(style).glass,
    ),
    _ => null,
  };

  GlobalKey? _anchor(_ToolbarSegment segment) {
    final center = _toolbarCenter(segment.layoutKey);
    final material = _material(segment.content);
    final leading = material == (PrismToolbarSurface.shared, _appearance.glass)
        ? PrismToolbarAnchor.controlOf(context)
        : null;
    final leadingCenter = _toolbarCenter(leading);
    var best = leadingCenter == null ? null : leading;
    var distance = center == null || leadingCenter == null
        ? double.infinity
        : (leadingCenter - center).distanceSquared;
    final index = _segments.indexOf(segment);
    for (var i = 0; i < _segments.length; i++) {
      final candidate = _segments[i];
      if (candidate == segment ||
          !candidate.canAnchor ||
          _material(candidate.content) != material) {
        continue;
      }
      final point = _toolbarCenter(candidate.layoutKey);
      final next = center == null || point == null
          ? (i - index).abs().toDouble()
          : (point - center).distanceSquared;
      if (next >= distance) continue;
      best = candidate.layoutKey;
      distance = next;
    }
    return best;
  }

  double _pulse(GlobalKey key, PrismTransitionStyle style) {
    final peak = style.pulse ?? NativeGlassTransition.pulse;
    var pulse = 0.0;
    for (final segment in _segments) {
      final elapsed = segment.spring.lastElapsedDuration;
      if (segment.anchor == key && elapsed != null) {
        pulse += prismNeighbourPulse(
          elapsed.inMicroseconds / Duration.microsecondsPerSecond,
          peak,
        );
      }
    }
    return pulse.clamp(-peak, peak);
  }

  @override
  void dispose() {
    for (final segment in _segments) {
      segment.spring.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    if (content case [final PrismToolbarGroup group]
        when widget.items != null) {
      return _ToolbarCapsule(
        items: group.items,
        surface: group.surface,
        axis: widget.axis,
        size: widget.size,
        style: widget.style,
      );
    }
    final vertical = _axis == Axis.vertical;
    final alignment = vertical
        ? Alignment.topCenter
        : PrismToolbarAnchor.trailingOf(context)
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    final spacing = _appearance.groupSpacing ?? prismToolbarGroupSpacing;
    return AnimatedBuilder(
      animation: Listenable.merge([
        for (final segment in _segments) segment.spring,
      ]),
      builder: (context, _) {
        final singleCapsule =
            _segments
                .where(
                  (segment) =>
                      segment.content is PrismToolbarGroup &&
                      (segment.visible || segment.spring.isAnimating),
                )
                .take(2)
                .length <
            2;
        final children = <Widget>[];
        var before = 0.0;
        for (final segment in _segments) {
          final spring = segment.spring;
          final presence = spring.value.clamp(0.0, 1.0);
          if (presence <= 0 && !spring.isAnimating) continue;
          final anchor = spring.isAnimating ? segment.anchor : null;
          final extentFactor = anchor == null ? 1.0 : presence;
          final gap = spacing * before;
          before = math.max(before, extentFactor);
          final entry = segment.content;
          if (entry case PrismToolbarSpacer(:final extent, :final flex)) {
            children.add(
              extent != null
                  ? SizedBox(
                      width: vertical ? 0 : extent,
                      height: vertical ? extent : 0,
                    )
                  : Spacer(flex: flex),
            );
            before = 0;
            continue;
          }
          var group = switch (entry) {
            PrismToolbarGroup(:final items, :final style) => _ToolbarCapsule(
              key: entry.key,
              items: items,
              surface: entry.surface,
              size: widget.size,
              style: (widget.style ?? const PrismToolbarStyle())
                  .merge(style)
                  .copyWith(
                    itemTransition: _regrouping && !vertical
                        ? PrismTransition.identity
                        : null,
                  ),
              axis: widget.axis,
              regrouping: _regrouping,
              glyphPresence: anchor == null
                  ? 1
                  : Curves.easeIn.transform(presence),
            ),
            PrismToolbarItem(:final child, :final width) => SizedBox(
              key: entry.key,
              width: vertical ? null : width,
              height: vertical ? width : null,
              child: child,
            ),
            PrismToolbarSpacer() => const SizedBox.shrink(),
          };
          final appearance = _appearance.merge(
            entry is PrismToolbarGroup ? entry.style : null,
          );
          final transition =
              (PrismTheme.of(context).transition ??
                      const PrismTransitionStyle())
                  .merge(appearance.itemTransitionStyle);
          if (entry is PrismToolbarGroup) {
            final capsule = group;
            group = _ToolbarStretch(
              key: segment.layoutKey,
              motion: (
                anchor: anchor,
                progress: anchor == null ? presence : spring.value,
                initialScale: anchor != null
                    ? transition.matchedScale ??
                          NativeGlassTransition.matchedScale
                    : singleCapsule
                    ? transition.materializeScale ??
                          NativeGlassTransition.materializeScale
                    : 1,
                pulse: prismReducedMotionOf(context)
                    ? 0
                    : _pulse(segment.layoutKey, transition),
              ),
              child: Builder(
                builder: (context) => PrismGroupScope(
                  data: anchor == null && presence < 1
                      ? null
                      : PrismGroupScope.of(context),
                  child: _ToolbarGroupPresenceOwner(
                    group: capsule,
                    child: capsule,
                  ),
                ),
              ),
            );
          }
          group = PrismPresence(
            progress: spring,
            contentBlur: transition.contentBlur ?? 4,
            materialize: !prismReducedMotionOf(context),
            child: group,
          );
          group = Padding(
            padding: vertical
                ? EdgeInsets.only(top: gap)
                : EdgeInsetsDirectional.only(start: gap),
            child: group,
          );
          children.add(
            IgnorePointer(
              key: ObjectKey(segment),
              ignoring: !segment.visible || presence < 1,
              child: Align(
                alignment: alignment,
                widthFactor: vertical ? 1 : extentFactor,
                heightFactor: vertical ? extentFactor : 1,
                child: ExcludeSemantics(
                  excluding: !segment.visible,
                  child: group,
                ),
              ),
            ),
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            if (children.isEmpty) return const SizedBox.shrink();
            final bounded = vertical
                ? constraints.hasBoundedHeight
                : constraints.hasBoundedWidth;
            if (children.length == 1 &&
                content.singleOrNull is PrismToolbarItem) {
              return children.single;
            }
            final flexible = children.any((child) => child is Spacer);
            final layout = Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisSize: flexible && bounded
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              children: [
                for (final child in children)
                  if (child is Spacer)
                    if (bounded)
                      Spacer(flex: child.flex)
                    else
                      const SizedBox.shrink()
                  else
                    child,
              ],
            );
            final bar = flexible
                ? layout
                : SingleChildScrollView(
                    clipBehavior: Clip.none,
                    scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
                    child: layout,
                  );
            final shared = PrismGroupScope.of(context);
            final hosted =
                shared != null &&
                shared.spacing > 0 &&
                (shared.mergeRoles?.contains(PrismRole.toolbar) ?? false);
            return hosted
                ? bar
                : PrismGroup(spacing: prismToolbarMergeSpacing, child: bar);
          },
        );
      },
    );
  }
}

class _ToolbarSegment {
  new(this.content, this.spring);

  PrismToolbarContent content;
  final RetargetablePrismSpring spring;
  final GlobalKey layoutKey = GlobalKey();
  bool retiring = false;
  GlobalKey? anchor;
  double? target;

  bool get visible =>
      !retiring &&
      switch (content) {
        PrismToolbarGroup(:final items) => items.isNotEmpty,
        _ => true,
      };

  bool get canAnchor =>
      content is PrismToolbarGroup && visible && spring.value >= 1;
}

Offset? _toolbarCenter(GlobalKey? key) {
  final box = key?.currentContext?.findRenderObject();
  return box is RenderBox && box.attached && box.hasSize && !box.size.isEmpty
      ? box.localToGlobal(box.size.center(Offset.zero))
      : null;
}

typedef _ToolbarMotion = ({
  GlobalKey? anchor,
  double progress,
  double initialScale,
  double pulse,
});

class _ToolbarStretch extends SingleChildRenderObjectWidget {
  const new({required super.key, required this.motion, required super.child});

  final _ToolbarMotion motion;

  @override
  _RenderToolbarStretch createRenderObject(BuildContext context) =>
      _RenderToolbarStretch(motion);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderToolbarStretch renderObject,
  ) {
    renderObject.updateMotion(motion);
  }
}

class _RenderToolbarStretch extends RenderProxyBox {
  new(this._motion);

  _ToolbarMotion _motion;
  Offset? _lastAnchor;

  void updateMotion(_ToolbarMotion value) {
    if (value == _motion) return;
    if (value.anchor != _motion.anchor) _lastAnchor = null;
    _motion = value;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  bool get _identity =>
      _motion.anchor == null &&
      _motion.pulse == 0 &&
      (_motion.progress == 1 || _motion.initialScale == 1);

  Matrix4 _paintTransform() {
    final (:anchor, :progress, :initialScale, :pulse) = _motion;
    final center = size.center(Offset.zero);
    _lastAnchor = _toolbarCenter(anchor) ?? _lastAnchor;
    final source = _lastAnchor;
    final stretch = anchor == null
        ? prismMaterializeStretch(progress, initialScale)
        : prismMatchedStretch(
            progress: progress,
            scale: initialScale,
            from: source == null ? center : globalToLocal(source),
            centre: center,
          );
    final scale = math.max(.01, stretch.scaleX * (1 + pulse));
    final shift = stretch.offset + center * (1 - scale);
    return Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(shift.dx, shift.dy, 0);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_identity) {
      layer = null;
      super.paint(context, offset);
    } else {
      layer = context.pushTransform(
        needsCompositing,
        offset,
        _paintTransform(),
        super.paint,
        oldLayer: layer as TransformLayer?,
      );
    }
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (!_identity) transform.multiply(_paintTransform());
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _identity
      ? super.hitTestChildren(result, position: position)
      : result.addWithPaintTransform(
          transform: _paintTransform(),
          position: position,
          hitTest: (result, position) =>
              super.hitTestChildren(result, position: position),
        );
}

class _ToolbarCapsule extends StatefulWidget {
  const new({
    super.key,
    required this.items,
    required this.surface,
    this.size,
    this.style,
    this.axis,
    this.regrouping = false,
    this.glyphPresence = 1,
  });
  final List<PrismToolbarItem> items;
  final PrismToolbarSurface surface;
  final PrismToolbarSize? size;
  final PrismToolbarStyle? style;
  final Axis? axis;
  final bool regrouping;
  final double glyphPresence;

  @override
  State<_ToolbarCapsule> createState() => _PrismToolbarGroupState();
}

class _ToolbarEntry {
  new(this.identity, this.item, this.presence, {required this.regrouping}) {
    key = item.key == identity ? identity : ObjectKey(this);
  }
  late final Key key;
  Key identity;
  PrismToolbarItem item;
  final RetargetablePrismSpring presence;
  final bool regrouping;
  bool leaving = false;

  double width = 38;
}

class _PrismToolbarGroupState extends State<_ToolbarCapsule>
    with TickerProviderStateMixin {
  final _entries = <_ToolbarEntry>[];
  bool _synced = false;

  double? _anchorX;
  double? _anchorY;
  Rect? _origin;
  bool _observing = false;

  static double? _still(double start, double end) {
    final travel = start.abs() + end.abs();
    return travel > .5 ? (start.abs() - end.abs()) / travel : null;
  }

  void _observeEdges() {
    if (_observing) return;
    _observing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _observing = false;
      if (!mounted) return;
      if (!_entries.any((entry) => entry.presence.isAnimating)) {
        _origin = null;
        return;
      }
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final origin = _origin ??= rect;
      _anchorX =
          _still(rect.left - origin.left, rect.right - origin.right) ??
          _anchorX;
      _anchorY =
          _still(rect.top - origin.top, rect.bottom - origin.bottom) ??
          _anchorY;
    });
  }

  Alignment _itemAnchor(bool vertical) {
    if (vertical) return Alignment(0, _anchorY ?? -1);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Alignment(_anchorX ?? (rtl ? -1 : 1), 0);
  }

  PrismToolbarStyle get _appearance =>
      (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle()).merge(
        widget.style,
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_synced) {
      _synced = true;
      _sync(animated: false);
    }
  }

  @override
  void didUpdateWidget(_ToolbarCapsule oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(animated: true);
  }

  @override
  void dispose() {
    for (final entry in _entries) {
      entry.presence.dispose();
    }
    super.dispose();
  }

  static Key _keyFor(PrismToolbarItem item, Set<Key> used) {
    var key = item.key ?? ValueKey<String>(item.label);
    for (var n = 2; used.contains(key); n++) {
      key = ValueKey<String>('${item.label}#$n');
    }
    used.add(key);
    return key;
  }

  _ToolbarEntry _entry(Key key, PrismToolbarItem item, double presence) {
    final spring = RetargetablePrismSpring(vsync: this)..value = presence;
    final entry = _ToolbarEntry(
      key,
      item,
      spring,
      regrouping: widget.regrouping,
    );
    spring.addStatusListener((status) {
      if (!mounted) return;
      if (entry.leaving && !spring.isAnimating && spring.value <= 0) {
        scheduleMicrotask(() {
          if (!mounted || !entry.leaving || !_entries.remove(entry)) return;
          spring.dispose();
          setState(() {});
        });
      } else if (status.isCompleted || status.isDismissed) {
        setState(() {});
      }
    });
    return entry;
  }

  static bool _morphs(PrismToolbarItem item) =>
      item.key == null && item.icon != null && item.child == null;

  Map<int, _ToolbarEntry> _replacements(
    List<PrismToolbarItem> items,
    List<Key> keys,
    Map<Key, _ToolbarEntry> byKey,
  ) {
    final present = [
      for (final entry in _entries)
        if (!entry.leaving) entry,
    ];
    if (present.length != items.length) return const {};
    final pairs = <int, _ToolbarEntry>{};
    for (var i = 0; i < items.length; i++) {
      final entry = present[i];
      final stays = keys.contains(entry.identity);
      final arrives = !byKey.containsKey(keys[i]);
      if (!stays && !arrives) return const {};
      if (stays && arrives) return const {};
      if (stays) {
        if (entry.identity != keys[i]) return const {};
        continue;
      }
      if (!_morphs(items[i]) ||
          !_morphs(entry.item) ||
          items[i].width != entry.item.width) {
        return const {};
      }
      pairs[i] = entry;
    }
    final outgoing = pairs.values;
    for (final entry in outgoing) {
      byKey.remove(entry.identity);
    }
    return pairs;
  }

  bool _hidden = true;

  void _sync({required bool animated}) {
    final items = widget.items;
    if (items.isEmpty) {
      _hidden = true;
      return;
    }
    final immediate =
        !animated ||
        _hidden ||
        _appearance.itemTransition == PrismTransition.identity ||
        prismReducedMotionOf(context);
    _hidden = false;
    final transition =
        (PrismTheme.of(context).transition ?? const PrismTransitionStyle())
            .merge(_appearance.itemTransitionStyle);
    final enter =
        transition.enterSpring?.description ??
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 280),
        );
    final exit =
        transition.exitSpring?.description ??
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 280),
        );
    final used = <Key>{};
    final keys = [for (final item in items) _keyFor(item, used)];
    final byKey = {for (final entry in _entries) entry.identity: entry};
    final replaced = _replacements(items, keys, byKey);
    final next = <_ToolbarEntry>[];
    for (var i = 0; i < items.length; i++) {
      final existing = byKey.remove(keys[i]) ?? replaced[i];
      if (existing != null) {
        existing
          ..identity = keys[i]
          ..item = items[i];
        if (existing.leaving) {
          existing.leaving = false;
          springPrism(existing.presence, 1, enter, immediate: immediate);
        }
        next.add(existing);
      } else {
        final entry = _entry(keys[i], items[i], immediate ? 1 : 0);
        if (!immediate) springPrism(entry.presence, 1, enter);
        next.add(entry);
      }
    }
    for (var index = 0; index < _entries.length; index++) {
      final entry = _entries[index];
      if (!identical(byKey[entry.identity], entry)) continue;
      if (immediate || widget.regrouping) {
        entry.presence.dispose();
        continue;
      }
      if (!entry.leaving) {
        entry.leaving = true;
        springPrism(entry.presence, 0, exit);
      }
      var insertAt = 0;
      for (var j = index - 1; j >= 0; j--) {
        final at = next.indexOf(_entries[j]);
        if (at >= 0) {
          insertAt = at + 1;
          break;
        }
      }
      next.insert(insertAt, entry);
    }
    _entries
      ..clear()
      ..addAll(next);
  }

  @override
  Widget build(BuildContext context) {
    final vertical =
        (widget.axis ?? PrismChrome.maybeOf(context)?.axis) == Axis.vertical;
    final theme = PrismTheme.of(context);
    final colors = PrismColors.of(context);
    final resolver = PrismColorResolver.of(context);
    final appearance = _appearance.resolve(resolver);
    final placement = widget.size ?? appearance.size ?? PrismToolbarSize.bottom;
    final navigation = placement == PrismToolbarSize.navigation;
    final height = appearance.height ?? (navigation ? 44.0 : 48.0);
    final inset = appearance.inset ?? (navigation ? 4.0 : 5.0);
    final gap = appearance.spacing ?? (navigation ? 16.0 : 14.0);
    final enabled = widget.items.any((item) => item.isEnabled);
    final destructive = widget.items.every(
      (item) => item.role == PrismButtonRole.destructive,
    );
    final look = widget.surface == PrismToolbarSurface.prominent
        ? prismProminentLook(
            context,
            base: appearance.glass ?? theme.glass ?? PrismGlass.regular,
            enabled: enabled,
            tintColor:
                appearance.glass?.tintColor ??
                (destructive ? null : theme.button?.tintColor),
            foregroundColor:
                appearance.foregroundColor ??
                theme.button?.foregroundColor ??
                theme.button?.textStyle?.color,
            destructive: destructive,
          )
        : null;
    final foreground =
        look?.foreground ?? appearance.foregroundColor ?? colors.label;
    final present = [
      for (final entry in _entries)
        if (!entry.leaving) entry,
    ];
    final widths = [
      for (final entry in present)
        prismToolbarItemExtent(
          context,
          entry.item,
          appearance,
          lone: present.length == 1,
          height: height,
          inset: inset,
          vertical: vertical,
        ),
    ];
    for (var i = 0; i < present.length; i++) {
      present[i].width = widths[i];
    }
    final presence = present.isEmpty
        ? const <RetargetablePrismSpring>[]
        : [for (final entry in _entries) entry.presence];
    return AnimatedBuilder(
      animation: Listenable.merge(presence),
      builder: (context, _) {
        _observeEdges();
        final anchor = _itemAnchor(vertical);
        final contentBlur =
            (theme.transition ?? const PrismTransitionStyle())
                .merge(appearance.itemTransitionStyle)
                .contentBlur ??
            4;
        var width = 0.0;
        final cells = <Widget>[];
        final badges = <Widget>[];
        final badged = _entries.any((entry) => entry.item.badge != null);
        var position = 0;
        for (final entry in _entries) {
          final itemAnchor = vertical && entry.regrouping && !entry.leaving
              ? Alignment.bottomCenter
              : anchor;
          final double left;
          final double right;
          if (entry.leaving) {
            left = right = gap / 2;
          } else {
            left = position == 0 ? inset : gap / 2;
            right = position == present.length - 1 ? inset : gap / 2;
            position++;
          }
          final extent = entry.width + left + right;
          final progress = entry.presence.value.clamp(0.0, 1.0);
          width += extent * progress;
          if (badged) {
            badges.add(
              _badge(
                entry,
                extent,
                left,
                right,
                progress,
                height,
                appearance,
                vertical,
                contentBlur,
                itemAnchor,
                inset,
              ),
            );
          }
          cells.add(
            _action(
              entry,
              left,
              right,
              progress,
              height,
              inset,
              colors,
              foreground,
              look?.foreground ?? colors.red,
              appearance,
              vertical,
              contentBlur,
              itemAnchor,
            ),
          );
        }
        final content = PrismShapeClip(
          shape: appearance.shape ?? PrismShape.capsule,
          child: SingleChildScrollView(
            scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
            child: Flex(
              direction: vertical ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              children: cells,
            ),
          ),
        );
        Widget capsule = widget.surface == PrismToolbarSurface.none
            ? content
            : ChromeMaterial(
                height: height,
                role: PrismRole.toolbar,
                glass: look?.glass ?? appearance.glass,
                disabledProminent: look?.disabledProminent ?? false,
                optics: appearance.optics,
                blur: appearance.blur,
                shape: appearance.shape,
                child: content,
              );
        if (badged) {
          capsule = Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: capsule),
              Positioned.fill(
                child: Builder(
                  builder: (context) {
                    final stretch = PrismPressFeedback.stretchOf(context);
                    return Transform.translate(
                      offset: stretch.offset,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.diagonal3Values(
                          stretch.scaleX,
                          stretch.scaleY,
                          1,
                        ),
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: OverflowBox(
                              alignment: AlignmentDirectional.topStart,
                              maxWidth: vertical ? null : double.infinity,
                              maxHeight: vertical ? double.infinity : null,
                              child: Flex(
                                direction: vertical
                                    ? Axis.vertical
                                    : Axis.horizontal,
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: badges,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        }
        capsule = SizedBox(
          width: vertical ? height : width,
          height: vertical ? width : height,
          child: capsule,
        );
        final body = enabled
            ? _withFeedback(capsule, width, appearance, theme)
            : capsule;
        final owner = context
            .dependOnInheritedWidgetOfExactType<_ToolbarGroupPresenceOwner>();
        if (identical(owner?.group, widget)) {
          final hidden = widget.items.isEmpty;
          return IgnorePointer(
            ignoring: hidden,
            child: ExcludeSemantics(
              excluding: hidden,
              child: ExcludeFocus(excluding: hidden, child: body),
            ),
          );
        }
        return PrismVisibility(
          visible: widget.items.isNotEmpty,
          transition: appearance.itemTransition ?? PrismTransition.materialize,
          style: appearance.itemTransitionStyle,
          child: body,
        );
      },
    );
  }

  Widget _withFeedback(
    Widget capsule,
    double width,
    PrismToolbarStyle appearance,
    PrismThemeData theme,
  ) => PrismPressable.feedback(
    motion: appearance.motion ?? theme.motion,
    child: capsule,
  );

  Widget _badge(
    _ToolbarEntry entry,
    double extent,
    double left,
    double right,
    double progress,
    double height,
    PrismToolbarStyle appearance,
    bool vertical,
    double contentBlur,
    Alignment anchor,
    double inset,
  ) {
    final badge = entry.item.badge;
    return SizedBox(
      width: vertical ? height : extent * progress,
      height: vertical ? extent * progress : height,
      child: badge == null
          ? null
          : OverflowBox(
              alignment: anchor,
              minWidth: vertical ? null : extent,
              maxWidth: vertical ? null : extent,
              minHeight: vertical ? extent : null,
              maxHeight: vertical ? extent : null,
              child: Padding(
                padding: vertical
                    ? EdgeInsets.only(top: left, bottom: right)
                    : EdgeInsetsDirectional.only(start: left, end: right),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PositionedDirectional(
                      top: -2.8 - (vertical ? left : 0),
                      end: vertical ? inset - 3 : -3,
                      child: Builder(
                        builder: (context) => PrismContentPresence(
                          presence: progress * PrismPresence.of(context),
                          blur:
                              PrismPresence.maybeData(context)?.contentBlur ??
                              contentBlur,
                          child: PrismBadgeView(
                            badge: badge,
                            height: 18,
                            color: appearance.badgeColor,
                            textStyle: appearance.badgeTextStyle,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget? _glyph(Widget? icon, double blur, {required bool animated}) =>
      icon == null
      ? null
      : _ToolbarGlyph(
          signature: switch (icon) {
            Icon(:final icon?) => icon,
            _ => (icon.runtimeType, icon.key),
          },
          blur: blur,
          animated: animated,
          presence: widget.glyphPresence,
          child: icon,
        );

  Widget _menuOwner(
    PrismToolbarItem item,
    Widget Function(VoidCallback? onPressed, VoidCallback? onLongPress)
    pressable,
  ) {
    final menu = item.menu;
    if (menu == null) return pressable(item.onPressed, null);
    final enabled = item.isEnabled;
    final primary = item.onPressed;
    return PrismMenuRegion.builder(
      menu: menu,
      anchor: .triggerRect,
      trigger: primary == null
          ? .tap
          : enabled
          ? .longPress
          : null,
      onSelected: item.onMenuSelected,
      builder: (context, show) => !enabled
          ? pressable(null, null)
          : primary == null
          ? pressable(show, null)
          : pressable(primary, () {
              dispatchPrismHaptic(
                context,
                const PrismHapticEvent(
                  PrismHapticComponent.button,
                  PrismHapticKind.longPress,
                ),
              );
              show();
            }),
    );
  }

  Widget _action(
    _ToolbarEntry entry,
    double left,
    double right,
    double progress,
    double height,
    double inset,
    PrismColors colors,
    Color foreground,
    Color destructiveForeground,
    PrismToolbarStyle appearance,
    bool vertical,
    double contentBlur,
    Alignment anchor,
  ) {
    final item = entry.item;
    final extent = entry.width + left + right;
    var cell = item.child != null
        ? SizedBox(
            width: vertical ? height : extent,
            height: vertical ? extent : height,
            child: Padding(
              padding: vertical
                  ? EdgeInsets.only(top: left, bottom: right)
                  : EdgeInsetsDirectional.only(start: left, end: right),
              child: Center(child: item.child),
            ),
          )
        : _menuOwner(
            item,
            (onPressed, onLongPress) => PrismPressable.glass(
              label: item.badge == null
                  ? item.label
                  : '${item.label}, ${item.badge!.semanticLabelOf(context)}',
              selected: item.selected,
              motion: appearance.motion,
              onPressed: onPressed,
              onLongPress: onLongPress,
              child: Builder(
                builder: (context) {
                  final press = PrismPressFeedback.of(context);
                  final color = !item.isEnabled
                      ? colors.disabledLabel
                      : PrismColorResolver.of(context)
                                .maybe(item.foregroundColor) ??
                            (item.role == PrismButtonRole.destructive
                                ? destructiveForeground
                                : foreground);
                  return SizedBox(
                    width: vertical ? height : extent,
                    height: vertical ? extent : height,
                    child: Padding(
                      padding: vertical
                          ? EdgeInsets.only(top: left, bottom: right)
                          : EdgeInsetsDirectional.only(start: left, end: right),
                      child: Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          if (appearance.pressedColor case final pressedColor?)
                            Padding(
                              padding: vertical
                                  ? EdgeInsets.symmetric(horizontal: inset)
                                  : EdgeInsets.symmetric(vertical: inset),
                              child: PrismShapeClip(
                                shape:
                                    appearance.itemShape ?? PrismShape.capsule,
                                child: ColoredBox(
                                  color: pressedColor.withValues(
                                    alpha: pressedColor.a * press,
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                            ),
                          IconTheme.merge(
                            data: IconThemeData(
                              color: color,
                              size: appearance.iconSize ?? 25.5,
                            ),
                            child: PrismToolbarFlightGlyph(
                              identity: entry.identity,
                              child:
                                  _glyph(
                                    item.icon,
                                    contentBlur,
                                    animated:
                                        appearance.itemTransition !=
                                        PrismTransition.identity,
                                  ) ??
                                  DefaultTextStyle(
                                    style: prismToolbarTextStyle(
                                      context,
                                      appearance,
                                    ).copyWith(color: color),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    child: Text(item.label),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          );
    if (progress < 1) {
      cell = IgnorePointer(
        ignoring: entry.leaving,
        child: ExcludeSemantics(
          excluding: entry.leaving,
          child: SizedBox(
            width: vertical ? null : extent * progress,
            height: vertical ? extent * progress : null,
            child: OverflowBox(
              alignment: anchor,
              minWidth: vertical ? null : 0,
              maxWidth: vertical ? null : double.infinity,
              minHeight: vertical ? 0 : null,
              maxHeight: vertical ? double.infinity : null,
              child: PrismContentPresence(
                presence: progress,
                blur: contentBlur,
                child: cell,
              ),
            ),
          ),
        ),
      );
    }
    return KeyedSubtree(key: entry.key, child: cell);
  }
}

class _ToolbarGlyph extends StatelessWidget {
  const new({
    required this.signature,
    required this.blur,
    required this.animated,
    required this.presence,
    required this.child,
  });
  final Object signature;
  final double blur;
  final bool animated;
  final double presence;
  final Widget child;

  static const _enter = Duration(milliseconds: 320);
  static const _exit = Duration(milliseconds: 200);
  static const _enterCurve = Cubic(.2, .9, .3, 1);
  static const _startScale = .55;

  @override
  Widget build(BuildContext context) {
    final still = !animated || prismReducedMotionOf(context);
    return AnimatedSwitcher(
      duration: still ? Duration.zero : _enter,
      reverseDuration: still ? Duration.zero : _exit,
      switchInCurve: _enterCurve,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          if (animation.isCompleted && presence == 1) return child!;
          return Transform.scale(
            scale: _startScale + (1 - _startScale) * animation.value,
            child: PrismContentPresence(
              presence: presence * animation.value,
              blur: blur,
              child: child!,
            ),
          );
        },
      ),
      child: KeyedSubtree(key: ValueKey<Object>(signature), child: child),
    );
  }
}
