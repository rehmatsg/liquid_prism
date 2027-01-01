import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_tip_anchor.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/menu/menu_region.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/rendering/chrome_material.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
PrismTransitionStyle toolbarItemTransition(
  BuildContext context,
  PrismToolbarStyle appearance,
) => (PrismTheme.of(context).transition ?? const PrismTransitionStyle()).merge(
  appearance.itemTransitionStyle,
);

@internal
EdgeInsetsGeometry toolbarAxisPadding({
  required bool vertical,
  double start = 0,
  double end = 0,
}) => vertical
    ? EdgeInsets.only(top: start, bottom: end)
    : EdgeInsetsDirectional.only(start: start, end: end);

@internal
class ToolbarGroupPresenceOwner extends InheritedWidget {
  const new({super.key, required this.group, required super.child});
  final Widget group;
  @override
  bool updateShouldNotify(ToolbarGroupPresenceOwner oldWidget) =>
      group != oldWidget.group;
}

@internal
class ToolbarCapsule extends StatefulWidget {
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
  State<ToolbarCapsule> createState() => _PrismToolbarGroupState();
}

/// Owns the springs that bring a toolbar's parts in and out.
@internal
mixin ToolbarPresences<T extends StatefulWidget>
    on State<T>, TickerProviderStateMixin<T> {
  /// Creates a spring that rebuilds this widget whenever it comes to rest.
  ///
  /// When it rests at zero while its part is [leaving], it is disposed once
  /// [remove] has dropped that part.
  RetargetablePrismSpring presenceSpring({
    required ValueGetter<bool> leaving,
    required ValueGetter<bool> remove,
    double value = 0,
  }) {
    final spring = RetargetablePrismSpring(vsync: this)..value = value;
    return spring..addStatusListener((status) {
      if (!mounted || status.isAnimating) return;
      if (!leaving() || spring.value > 0) {
        setState(() {});
        return;
      }
      scheduleMicrotask(() {
        if (!mounted || !leaving() || !remove()) return;
        spring.dispose();
        setState(() {});
      });
    });
  }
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

  double width = prismToolbarItemExtentMin;
}

class _PrismToolbarGroupState extends State<ToolbarCapsule>
    with TickerProviderStateMixin, ToolbarPresences {
  final _entries = <_ToolbarEntry>[];
  bool _synced = false;
  bool _hidden = true;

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
      prismToolbarAppearance(context, widget.style);

  List<_ToolbarEntry> get _present => [
    for (final entry in _entries)
      if (!entry.leaving) entry,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_synced) {
      _synced = true;
      _sync(animated: false);
    }
  }

  @override
  void didUpdateWidget(ToolbarCapsule oldWidget) {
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
    var key = item.identity;
    for (var n = 2; used.contains(key); n++) {
      key = ValueKey<String>('${item.label}#$n');
    }
    used.add(key);
    return key;
  }

  _ToolbarEntry _entry(Key key, PrismToolbarItem item, double presence) {
    late final _ToolbarEntry entry;
    return entry = _ToolbarEntry(
      key,
      item,
      presenceSpring(
        value: presence,
        leaving: () => entry.leaving,
        remove: () => _entries.remove(entry),
      ),
      regrouping: widget.regrouping,
    );
  }

  static bool _morphs(PrismToolbarItem item) =>
      item.key == null && item.icon != null && item.child == null;

  Map<int, _ToolbarEntry> _replacements(
    List<PrismToolbarItem> items,
    List<Key> keys,
    Map<Key, _ToolbarEntry> byKey,
  ) {
    final present = _present;
    if (present.length != items.length) return const {};
    final pairs = <int, _ToolbarEntry>{};
    for (var i = 0; i < items.length; i++) {
      final entry = present[i];
      final stays = keys.contains(entry.identity);
      final arrives = !byKey.containsKey(keys[i]);
      if (stays == arrives) return const {};
      if (stays) {
        if (entry.identity != keys[i]) return const {};
        continue;
      }
      if (!_morphs(items[i]) ||
          !_morphs(entry.item) ||
          items[i].extent != entry.item.extent) {
        return const {};
      }
      pairs[i] = entry;
    }
    for (final entry in pairs.values) {
      byKey.remove(entry.identity);
    }
    return pairs;
  }

  void _sync({required bool animated}) {
    final items = widget.items;
    if (items.isEmpty) {
      _hidden = true;
      return;
    }
    final appearance = _appearance;
    final immediate =
        !animated ||
        _hidden ||
        appearance.itemTransition == PrismTransition.identity ||
        prismReducedMotionOf(context);
    _hidden = false;
    final transition = toolbarItemTransition(context, appearance);
    final enter =
        transition.enterSpring?.description ??
        NativeGlassTransition.materialize;
    final exit =
        transition.exitSpring?.description ?? NativeGlassTransition.materialize;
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
    final (:height, :inset, :spacing) = prismToolbarCapsuleSizes(
      appearance,
      size: widget.size,
    );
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
    final present = _present;
    for (final entry in present) {
      entry.width = prismToolbarItemExtent(
        context,
        entry.item,
        appearance,
        lone: present.length == 1,
        height: height,
        inset: inset,
        vertical: vertical,
      );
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
            toolbarItemTransition(context, appearance).contentBlur ?? 4;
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
            left = right = spacing / 2;
          } else {
            left = position == 0 ? inset : spacing / 2;
            right = position == present.length - 1 ? inset : spacing / 2;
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
            _tipped(
              entry.item,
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
        capsule = SizedBox.fromSize(
          size: _axisSize(width, height, vertical: vertical),
          child: capsule,
        );
        final body = enabled
            ? PrismPressable.feedback(motion: appearance.motion, child: capsule)
            : capsule;
        final owner = context
            .dependOnInheritedWidgetOfExactType<ToolbarGroupPresenceOwner>();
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

  static Size _axisSize(double main, double cross, {required bool vertical}) =>
      vertical ? Size(cross, main) : Size(main, cross);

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
    return SizedBox.fromSize(
      size: _axisSize(extent * progress, height, vertical: vertical),
      child: badge == null
          ? null
          : OverflowBox(
              alignment: anchor,
              minWidth: vertical ? null : extent,
              maxWidth: vertical ? null : extent,
              minHeight: vertical ? extent : null,
              maxHeight: vertical ? extent : null,
              child: Padding(
                padding: toolbarAxisPadding(
                  vertical: vertical,
                  start: left,
                  end: right,
                ),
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
                          child: PrismToolbarFlightBadge(
                            identity: entry.identity,
                            badge: badge,
                            child: PrismBadgeView(
                              badge: badge,
                              height: 18,
                              color: appearance.badgeColor,
                              textStyle: appearance.badgeTextStyle,
                            ),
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

  Widget? _glyph(
    Widget? icon,
    double blur, {
    required bool animated,
    Object? glyphId,
  }) => icon == null
      ? null
      : _ToolbarGlyph(
          signature: switch (icon) {
            Icon(:final icon?) => icon,
            _ => (icon.runtimeType, icon.key),
          },
          glyphId: glyphId,
          blur: blur,
          animated: animated,
          presence: widget.glyphPresence,
          child: icon,
        );

  Widget _tipped(PrismToolbarItem item, Widget cell) => switch (item.tip) {
    null => cell,
    final tip => Stack(
      children: [
        cell,
        Positioned.fill(
          child: IgnorePointer(
            child: PrismTipAnchor.presentation(
              presentation: tip,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    ),
  };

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
      onSelected: item.onSelected,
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
    final padding = toolbarAxisPadding(
      vertical: vertical,
      start: left,
      end: right,
    );
    final size = _axisSize(extent, height, vertical: vertical);
    var cell = item.child != null
        ? SizedBox.fromSize(
            size: size,
            child: Padding(
              padding: padding,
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
                  return SizedBox.fromSize(
                    size: size,
                    child: Padding(
                      padding: padding,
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
                              glyphId: item.glyphId,
                              child:
                                  _glyph(
                                    item.icon,
                                    contentBlur,
                                    animated:
                                        appearance.itemTransition !=
                                        PrismTransition.identity,
                                    glyphId: item.glyphId,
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
    return KeyedSubtree(
      key: entry.key,
      child: ExcludeFocus(excluding: entry.leaving, child: cell),
    );
  }
}

class _ToolbarGlyph extends StatelessWidget {
  const new({
    required this.signature,
    required this.blur,
    required this.animated,
    required this.presence,
    required this.child,
    this.glyphId,
  });
  final Object signature;
  final Object? glyphId;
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
      child: PrismToolbarFlightSymbol(
        key: ValueKey<Object>(signature),
        glyphId: glyphId,
        child: child,
      ),
    );
  }
}
