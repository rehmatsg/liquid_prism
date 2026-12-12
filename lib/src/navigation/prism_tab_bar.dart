import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/control_gesture.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/controls/prism_pressable.dart';
import 'package:liquid_prism/src/controls/prism_selection.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_spring.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
import 'package:liquid_prism/src/core/prism_stretch_controller.dart';
import 'package:liquid_prism/src/navigation/prism_tab.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_tab_reselection.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';
import 'package:liquid_prism/src/navigation/tab_bar_metrics.dart';
import 'package:liquid_prism/src/navigation/tab_lens_halo.dart';
import 'package:liquid_prism/src/navigation/tab_selection_blur.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/rendering/tab_content_lens.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/foreground.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

part 'tab_bar_collapsed.dart';
part 'tab_bar_items.dart';
part 'tab_bar_motion.dart';

const _semanticOrder = 'PrismTabBar';

/// A controlled tab bar with a draggable glass selection lens.
///
/// Uses compact sizing by default; opt into full-width tabs via
/// `PrismTabBarStyle(sizing: PrismTabBarSizing.fill)`.
///
/// ```dart
/// PrismTabBar(
///   selectedIndex: selectedTab,
///   onSelected: (index) => setState(() => selectedTab = index),
///   tabs: const [
///     PrismTab(label: 'Explore', icon: Icon(Icons.explore)),
///     PrismTab(label: 'Library', icon: Icon(Icons.grid_view)),
///   ],
/// )
/// ```
///
/// {@category Navigation & Chrome}
class PrismTabBar extends StatefulWidget {
  /// Creates a controlled tab bar with component-style appearance.
  const new({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
    this.onLongPressed,
    this.axis,
    this.style,
    this.minimized = false,
    this.onExpand,
  }) : assert(tabs.length > 1, 'At least two tabs are required.'),
       assert(
         selectedIndex >= 0 && selectedIndex < tabs.length,
         'selectedIndex must be within the tabs.',
       );

  /// Ordered tab destinations; at most one tab may have each role.
  final List<PrismTab> tabs;

  /// Parent-owned index of the selected destination.
  final int selectedIndex;

  /// Selection proposal callback; null disables interaction.
  final ValueChanged<int>? onSelected;

  /// Long-press callback, enabled only when selection is enabled.
  final ValueChanged<int>? onLongPressed;

  /// Local appearance overrides merged over the component theme.
  final PrismTabBarStyle? style;

  /// Bar axis; null inherits the scaffold axis, then horizontal.
  final Axis? axis;

  /// Whether a horizontal bar is collapsed to its selected tab.
  final bool minimized;

  /// Called when the collapsed tab is tapped, to restore the bar.
  final VoidCallback? onExpand;
  @override
  State<PrismTabBar> createState() => _PrismTabBarState();
  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<PrismTab>('tabs', tabs))
      ..add(IntProperty('selectedIndex', selectedIndex))
      ..add(DiagnosticsProperty<PrismTabBarStyle>('style', style))
      ..add(EnumProperty<Axis>('axis', axis, defaultValue: null))
      ..add(FlagProperty('minimized', value: minimized, ifTrue: 'minimized'))
      ..add(ObjectFlagProperty<ValueChanged<int>>.has('onSelected', onSelected))
      ..add(ObjectFlagProperty<VoidCallback>.has('onExpand', onExpand));
  }
}

class _PrismTabBarState extends State<PrismTabBar>
    with TickerProviderStateMixin {
  late final _position = RetargetablePrismSpring(vsync: this);

  late final _lift = AnimationController.unbounded(vsync: this);
  late final _lensScale = AnimationController.unbounded(vsync: this, value: 1);
  late final _glow = AnimationController.unbounded(vsync: this);

  late final _stretch = RetargetablePrismSpring(vsync: this);
  late final _crossStretch = RetargetablePrismSpring(vsync: this);
  bool _trackingDeformation = false;
  double? _deformationTarget;

  late final _pull = PrismStretchController(vsync: this);
  late final _halo = AnimationController(
    vsync: this,
    duration: NativeMotion.haloRelease,
    value: 1,
  );
  late final _pill = AnimationController(vsync: this, value: 1);
  double _pillTarget = 1;
  late final _minimize = AnimationController.unbounded(vsync: this);
  late final _minimizeCentre = AnimationController.unbounded(vsync: this);
  double? _minimizeTarget;
  late final _circlePress = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _circleGlow = RetargetablePrismSpring(vsync: this);
  double _pressCarry = 0;
  bool _circleHeld = false;
  final _circleDown = ValueNotifier<int?>(null);
  TabBarSearchChrome? _search;
  int? _circled;
  List<int> _slots = const [];
  int _parked = 0;
  Size _barSize = Size.zero;
  Timer? _lensDwell;
  bool _releaseLensPending = false;

  final _window = ValueNotifier<bool>(false);
  bool _initialized = false;
  bool _rtl = false;
  bool _reduceMotion = false;
  bool _vertical = false;
  bool _dragging = false;
  bool _cancelled = false;
  bool _committing = false;
  int? _pointer;
  final _contacts = <int>{};

  double _slotWidth = 1;
  double _barWidth = 274;
  double _padLeft = 0;
  double _fingerSlot = 0;
  int _epoch = 0;
  double _stretchTarget = 0;
  double _pixelRatio = 1;
  Offset? _pullOrigin;
  Offset? _touch;
  final _focusNodes = <FocusNode>[];
  @override
  void initState() {
    super.initState();
    _syncFocus();
    _position.addListener(_followVelocity);
    _lift.addListener(_updateWindow);
    _position.addListener(_updateWindow);
  }

  void _rebuild() => setState(() {});

  void _updateWindow() {
    final away =
        (_position.value - _physical(widget.selectedIndex)).abs() > .001;
    final active = _pointer != null || _lift.value > .001 || away;
    if (_window.value != active) _window.value = active;
  }

  void _followVelocity() {
    if (!_spatial || !_trackingDeformation) return;
    final speed = (_position.velocity * _slotWidth).abs();
    final target =
        math.min(
          NativeMotion.stretchLimit,
          NativeMotion.stretchPerSpeed * speed,
        ) /
        110 *
        _liftFactor;
    if ((target - _stretchTarget).abs() < .0001 && _stretch.isAnimating) return;
    _stretchTarget = target;
    springPrism(
      _stretch,
      target,
      NativeMotion.stretchFilter,
      precision: _barPrecision,
    );
    springPrism(
      _crossStretch,
      -target * 110 / 70,
      NativeMotion.stretchFilter,
      precision: _barPrecision,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final vertical = _resolveVertical();
    final reduced = prismReducedMotionOf(context);
    _pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    _search = PrismChrome.maybeOf(context)?.tabBarSearch;
    final circled = _circled;
    _syncTabs();
    if (!_initialized ||
        rtl != _rtl ||
        vertical != _vertical ||
        circled != _circled) {
      _rtl = rtl;
      _vertical = vertical;
      _reset();
    }
    _initialized = true;
    _reduceMotion = reduced;
    if (reduced) {
      if (!_dragging) _position.value = _physical(widget.selectedIndex);
      final held = _pointer != null && !_cancelled;
      _lift.value = 0;
      _lensScale.value = 1;
      _stretch.value = 0;
      _crossStretch.value = 0;
      _pull.reset();
      _halo.value = 1;
      _glow.value = held ? 1 : 0;
      _syncPill();
      _cancelLensDwell();
      _circlePress.value = 1;
      _pressCarry = 0;
      if (_minimizeTarget case final target?) {
        _minimize.value = target;
        _minimizeCentre.value = target;
      }
    }
    _syncMinimize();
  }

  @override
  void didUpdateWidget(PrismTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final fromSearch =
        _searchActive && oldWidget.selectedIndex == _search!.search;
    _syncFocus();
    final prominent = _circled;
    _syncTabs();
    final vertical = _resolveVertical();
    if (widget.tabs.length != oldWidget.tabs.length ||
        widget.onSelected == null ||
        vertical != _vertical ||
        prominent != _circled) {
      _vertical = vertical;
      _reset();
    } else if (widget.selectedIndex != oldWidget.selectedIndex) {
      if (!_committing && _pointer != null) {
        _cancelled = true;
        _feedback(false);
      }
      _dragging = false;
      if (!_circledSelected &&
          oldWidget.selectedIndex == _circled &&
          _pillTarget == 0) {
        if (fromSearch) {
          _rest();
        } else {
          _appear();
        }
      }
      _settle();
    }
    _syncMinimize();
    _updateWindow();
  }

  bool _resetScheduled = false;

  @override
  void deactivate() {
    _resetScheduled = false;
    _cancelled = true;
    _pointer = null;
    _dragging = false;
    _contacts.clear();
    _cancelLensDwell();
    for (final controller in _controllers) {
      controller.stop();
    }
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _reset();
  }

  List<AnimationController> get _controllers => [
    _position,
    _lift,
    _lensScale,
    _glow,
    _stretch,
    _crossStretch,
    _pull.scaleX,
    _pull.scaleY,
    _pull.driftX,
    _pull.driftY,
    _halo,
    _pill,
    _minimize,
    _minimizeCentre,
    _circlePress,
    _circleGlow,
  ];

  @override
  void dispose() {
    _cancelLensDwell();
    for (final node in _focusNodes) {
      node.dispose();
    }
    for (final controller in _controllers) {
      controller.dispose();
    }
    _window.dispose();
    _circleDown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(
      PrismTabRole.values.every(
        (role) => widget.tabs.where((tab) => tab.role == role).length < 2,
      ),
      'At most one tab may have each role.',
    );
    final colors = PrismTheme.colorsOf(context);
    final resolver = PrismColorResolver.of(context);
    final style = _style.resolve(resolver);
    final selectedAccent =
        style.selectedColor ?? prismAccentForeground(context, calibrated: true);
    final vertical = _vertical;
    final (
      :padding,
      :labels,
      :iconSize,
      :textStyle,
      :height,
      :lensStyle,
      :selectionShape,
      :mainPadding,
      :slot,
      :preferredWidth,
      :textHeight,
    ) = TabBarMetrics.of(
      context,
      style,
      widget.tabs,
      vertical: vertical,
    );
    final prominent = _circled;
    final count = _slots.length;
    final circle = prominent == null
        ? 0.0
        : height + (vertical ? padding.horizontal : padding.vertical);
    final gap = prominent == null
        ? 0.0
        : vertical
        ? TabBarMetrics.railProminentGap
        : TabBarMetrics.prominentGap;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = vertical
            ? constraints.maxHeight
            : constraints.maxWidth;
        final fill =
            style.sizing == PrismTabBarSizing.fill && available.isFinite;
        final double barWidth;
        if (vertical) {
          final room = available - circle - gap;
          barWidth = fill ? room : math.min(slot * count + mainPadding, room);
        } else {
          barWidth =
              (fill ? available : math.min(preferredWidth, available)) -
              circle -
              gap;
        }
        final width = (barWidth - mainPadding) / count;
        if (!width.isFinite || width <= 0) return const SizedBox.shrink();
        _padLeft = vertical ? padding.top : padding.left;
        _barWidth = barWidth;
        if (width != _slotWidth) {
          _slotWidth = width;
          if (_pointer != null || _dragging) {
            _cancelled = true;
            _scheduleReset();
          }
        }
        final barSize = vertical
            ? Size(height + padding.horizontal, barWidth)
            : Size(barWidth, height + padding.vertical);
        _barSize = barSize;
        final content = ValueListenableBuilder<bool>(
          valueListenable: _window,
          builder: (context, window, _) => Flex(
            direction: vertical ? Axis.vertical : Axis.horizontal,
            children: [
              for (final index in _slots)
                Expanded(
                  child: _tab(
                    index,
                    height,
                    iconSize,
                    textStyle,
                    labels,
                    colors,
                    selectedAccent,
                    style,
                    window: window,
                    vertical: vertical,
                  ),
                ),
            ],
          ),
        );
        final heldAccent =
            style.selectedColor ??
            prismAccentForeground(context, calibrated: true, held: true);
        Widget selectedContent(double lift) => Flex(
          direction: vertical ? Axis.vertical : Axis.horizontal,
          children: [
            for (final index in _slots)
              Expanded(
                child: _tab(
                  index,
                  height,
                  iconSize,
                  textStyle,
                  labels,
                  colors,
                  Color.lerp(selectedAccent, heldAccent, lift)!,
                  style,
                  window: true,
                  vertical: vertical,
                  selectedCopy: true,
                  magnify: 1 + (NativeMotion.heldSelectedScale - 1) * lift,
                ),
              ),
          ],
        );
        final badges = _slots.any((index) => widget.tabs[index].badge != null)
            ? ExcludeSemantics(
                child: IgnorePointer(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _window,
                    builder: (context, window, _) => Flex(
                      direction: vertical ? Axis.vertical : Axis.horizontal,
                      children: [
                        for (final index in _slots)
                          Expanded(
                            child: _tab(
                              index,
                              height,
                              iconSize,
                              textStyle,
                              labels,
                              colors,
                              selectedAccent,
                              style,
                              window: window,
                              vertical: vertical,
                              badgeLayer: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              )
            : null;
        final selects = widget.onSelected != null;
        void cancelDrag() {
          if (_pointer == null && !_dragging) return;
          _dragging = false;
          _cancelled = true;
          _feedback(false);
          _settle();
        }

        final surface = Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _pointerDown,
          onPointerMove: _pointerMove,
          onPointerUp: _pointerUp,
          onPointerCancel: _pointerUp,
          child: ControlGestureDetector(
            enabled: selects,
            axis: vertical ? Axis.vertical : Axis.horizontal,
            onLongPress: widget.onLongPressed == null
                ? null
                : (details) =>
                      _longPress(_logical(_slotAt(details.localPosition))),
            onTapUp: (details) {
              if (!_cancelled) {
                _commit(
                  _logical(_slotAt(details.localPosition)),
                  velocity: _position.velocity,
                );
              }
            },
            onStart: (details) => _drag(details.localPosition),
            onUpdate: (details) => _drag(details.localPosition),
            onEnd: _dragEnd,
            onCancel: cancelDrag,
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _position,
                _lift,
                _lensScale,
                _glow,
                _stretch,
                _crossStretch,
                _pull.listenable,
                _halo,
                _pill,
                _window,
              ]),
              child: content,
              builder: (context, child) {
                final lift = _lift.value.clamp(0.0, 1.0);
                final deformation = _stretch.value.clamp(-.24, .24);
                final pull = _pull.transform;
                final pullX = pull.scaleX;
                final pullY = pull.scaleY;
                final pullDrift = pull.offset;
                final inset = NativeMotion.lensInset * lift * _liftFactor;
                final along = (width + 8 + 2 * inset) * (1 + deformation);
                final across =
                    (height + 2 * inset) *
                    (1 + _crossStretch.value.clamp(-.3, .3));
                final travel = _position.value * width + width / 2;
                final pill = Rect.fromCenter(
                  center: vertical
                      ? Offset(height / 2, travel)
                      : Offset(travel, height / 2),
                  width: vertical ? across : along,
                  height: vertical ? along : across,
                );
                final lensScale = _lensScale.value;
                final barScale = lensScale;
                final foregroundPill = pill;
                final window = _window.value
                    ? selectionShape
                          .path(foregroundPill.size)
                          .shift(foregroundPill.topLeft)
                    : null;
                final centre = barSize.center(Offset.zero);
                final pillOnBar = pill.shift(padding.topLeft);
                final lensOffset = pillOnBar.center - centre;
                final lens = Rect.fromCenter(
                  center:
                      centre +
                      Offset(
                        lensOffset.dx * barScale * pullX,
                        lensOffset.dy * barScale * pullY,
                      ) +
                      pullDrift,
                  width: pillOnBar.width * lensScale * pullX,
                  height: pillOnBar.height * lensScale * pullY,
                );
                final barStretch = PrismStretchTransform(
                  scaleX: barScale * pullX,
                  scaleY: barScale * pullY,
                  offset: pullDrift,
                );
                final housingPull = PrismStretchTransform(
                  scaleX: pullX,
                  scaleY: pullY,
                  offset: pullDrift,
                );
                final housingMatrix = barStretch.matrixFor(barSize);
                final ripple = _halo.value;
                final held = _pointer != null && !_cancelled;
                final haloLevel = held ? 1.0 : (ripple < 1 ? 1 - ripple : 0.0);
                final haloScale = held
                    ? 1.0
                    : 1 + (NativeMotion.haloReleaseScale - 1) * ripple;
                final shown = prominent == null ? 1.0 : _pill.value;
                return SizedBox.fromSize(
                  size: barSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      PrismPressFeedback(
                        progress:
                            _glow.value.clamp(0, 1) * NativeMotion.glowOpacity,
                        scale: barScale,
                        stretch: barStretch,
                        child: RawPrismSurface(
                          glass: style.glass,
                          optics: style.optics,
                          blur: style.blur,
                          shape: style.shape,
                          role: PrismRole.tabBar,
                          child: SizedBox.fromSize(size: barSize),
                        ),
                      ),
                      if (haloLevel > .001)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: LensHalo(
                                _touch ?? lens.center,
                                NativeMotion.haloDiameter * haloScale,
                                NativeMotion.haloOpacity * haloLevel,
                                NativeMotion.haloBlurRadius * haloScale,
                                housing: style.shape ?? PrismShape.capsule,
                                housingTransform: housingMatrix,
                              ),
                            ),
                          ),
                        ),

                      if (lift > .001 && shown > 0)
                        Positioned.fromRect(
                          rect: lens,
                          child: IgnorePointer(
                            child: PrismPressFeedback(
                              progress: 0,
                              child: _presence(
                                ControlLens(
                                  lift: lift,
                                  shape: selectionShape,
                                  role: PrismRole.tabLens,
                                  rim: style.rimRefraction ?? 1,
                                  style: lensStyle.copyWith(
                                    shape: selectionShape,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (shown > 0)
                        Positioned.fromRect(
                          key: const ValueKey('tab-selection'),
                          rect: lens,
                          child: IgnorePointer(
                            child: Opacity(
                              opacity: (1 - lift) * shown,
                              child: PrismSelection(
                                selected: true,
                                shape: selectionShape,
                                color: style.selectionColor,
                                blur:
                                    style.selectionBlur ??
                                    selectionBlur(
                                      context,
                                      blur: style.blur,
                                      optics: style.optics,
                                      glass: style.glass,
                                    ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        key: const ValueKey('tab-foreground'),
                        child: Transform(
                          transform: housingPull.matrixFor(barSize),
                          child: Padding(
                            padding: padding,
                            child: ContentLensWindow.selection(
                              scale: barScale,
                              origin: centre - padding.topLeft,
                              path: window,
                              selected: window == null
                                  ? null
                                  : selectedContent(lift),
                              lens: foregroundPill,
                              lift: lift,
                              shape: selectionShape,
                              refraction: style.refractContent == false
                                  ? 0
                                  : style.contentRefraction ?? 14,
                              depth: style.contentDepth ?? 11.2,
                              wrapper: style.refractContent == false ? 0 : 17.5,
                              dispersion: style.refractContent == false
                                  ? 0
                                  : (lensStyle.dispersion ?? 1) *
                                        (style.rimRefraction ?? 1),
                              child: child!,
                            ),
                          ),
                        ),
                      ),
                      if (badges != null)
                        Positioned.fill(
                          key: const ValueKey('tab-badges'),
                          child: Transform(
                            transform: housingPull.matrixFor(barSize),
                            child: Padding(
                              padding: padding,
                              child: Transform(
                                transform:
                                    Matrix4.translationValues(
                                        centre.dx - padding.left,
                                        centre.dy - padding.top,
                                        0,
                                      )
                                      ..scaleByDouble(barScale, barScale, 1, 1)
                                      ..translateByDouble(
                                        -(centre.dx - padding.left),
                                        -(centre.dy - padding.top),
                                        0,
                                        1,
                                      ),
                                child: badges,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
        final housing = SizedBox.fromSize(size: barSize, child: surface);
        Widget resting() => prominent == null
            ? housing
            : Flex(
                direction: vertical ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  housing,
                  SizedBox(
                    width: vertical ? null : gap,
                    height: vertical ? gap : null,
                  ),
                  _searchCircle(
                    _circle(
                      prominent,
                      Size.square(circle),
                      iconSize,
                      colors,
                      selectedAccent,
                      style,
                      vertical: vertical,
                    ),
                    Size.square(circle),
                  ),
                ],
              );
        if (vertical) {
          return ListenableBuilder(
            listenable: Listenable.merge([?_search?.progress]),
            builder: (context, _) =>
                Align(widthFactor: 1, heightFactor: 1, child: resting()),
          );
        }
        Widget row({required bool badgeLayer}) => Flex(
          direction: Axis.horizontal,
          children: [
            for (final index in _slots)
              Expanded(
                child: _tab(
                  index,
                  height,
                  iconSize,
                  textStyle,
                  labels,
                  colors,
                  selectedAccent,
                  style,
                  window: false,
                  vertical: false,
                  badgeLayer: badgeLayer,
                  decorative: true,
                  hideIcon: !badgeLayer && index == _leading,
                ),
              ),
          ],
        );
        return Align(
          widthFactor: 1,
          heightFactor: 1,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _minimize,
              _minimizeCentre,
              _circlePress,
              _circleGlow,
              ?_search?.progress,
            ]),
            builder: (context, _) => _collapsing
                ? _collapsed(
                    barSize: barSize,
                    gap: gap,
                    circle: circle,
                    height: height,
                    width: width,
                    padding: padding,
                    iconSize: iconSize,
                    labelShift:
                        labels == PrismTabLabelBehavior.always ||
                            (labels == PrismTabLabelBehavior.selected &&
                                _leading == widget.selectedIndex)
                        ? (textHeight + 2) / 2
                        : 0,
                    colors: colors,
                    selectedAccent: selectedAccent,
                    style: style,
                    selectionShape: selectionShape,
                    row: row(badgeLayer: false),
                    badges: badges == null ? null : row(badgeLayer: true),
                  )
                : resting(),
          ),
        );
      },
    );
  }
}

class _ShapeClipper extends CustomClipper<Path> {
  const new(this.shape);

  final PrismShape shape;

  @override
  Path getClip(Size size) => shape.path(size);

  @override
  bool shouldReclip(_ShapeClipper oldClipper) => shape != oldClipper.shape;
}
