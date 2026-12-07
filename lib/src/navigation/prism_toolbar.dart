import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/toolbar_capsule.dart';
import 'package:liquid_prism/src/navigation/toolbar_stretch.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
const double prismToolbarMergeSpacing = 12;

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
    final center = toolbarCenter(segment.layoutKey);
    final material = _material(segment.content);
    final leading = material == (PrismToolbarSurface.shared, _appearance.glass)
        ? PrismToolbarAnchor.controlOf(context)
        : null;
    final leadingCenter = toolbarCenter(leading);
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
      final point = toolbarCenter(candidate.layoutKey);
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
      return ToolbarCapsule(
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
            PrismToolbarGroup(:final items, :final style) => ToolbarCapsule(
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
            group = ToolbarStretch(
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
                  child: ToolbarGroupPresenceOwner(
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
