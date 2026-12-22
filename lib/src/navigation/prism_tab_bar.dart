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
import 'package:liquid_prism/src/controls/prism_tip_anchor.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/core/prism_colors.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_haptics.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';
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

/// Special placement a tab can take in a `PrismTabBar`.
///
/// {@category Navigation & Chrome}
enum PrismTabRole {
  /// Draws the tab as a separate glass circle after the bar's housing.
  prominent,

  /// Marks the search destination; it takes the trailing circle while the
  /// bar is minimized or the scaffold has a `PrismTabBarSearch`.
  search,
}

/// When a scaffold's bottom tab bar collapses to its selected tab.
///
/// {@category Navigation & Chrome}
enum PrismTabBarMinimizeBehavior {
  /// Never collapses the bar.
  never,

  /// Collapses after 65 points of downward scroll in one drag.
  onScrollDown,

  /// Collapses after 65 points of upward scroll in one drag.
  onScrollUp,
}

/// A destination with a label, icons, and optional badge.
///
/// {@category Navigation & Chrome}
@immutable
final class PrismTab with Diagnosticable {
  /// Creates a destination descriptor.
  const new({
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.badge,
    this.role,
    this.tip,
  });

  /// Accessible label, also displayed when an icon is omitted.
  final String label;

  /// Icon widget displayed for this action or destination.
  final Widget icon;

  /// Icon displayed for the selected destination; defaults to [icon].
  final Widget? selectedIcon;

  /// Optional status or count badge.
  final PrismBadge? badge;

  /// Special placement of this tab; null is an ordinary tab.
  final PrismTabRole? role;

  /// Tip pointing at the tab while the bar shows it.
  final PrismTipPresentation? tip;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(DiagnosticsProperty<Widget>('icon', icon))
      ..add(
        DiagnosticsProperty<Widget>(
          'selectedIcon',
          selectedIcon,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismBadge>('badge', badge, defaultValue: null))
      ..add(EnumProperty<PrismTabRole>('role', role, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismTipPresentation>(
          'tip',
          tip,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTab &&
          other.label == label &&
          other.icon == icon &&
          other.selectedIcon == selectedIcon &&
          other.badge == badge &&
          other.role == role &&
          other.tip == tip;

  @override
  int get hashCode => Object.hash(label, icon, selectedIcon, badge, role, tip);
}

@internal
bool prismMinimizedTrailing(List<PrismTab> tabs, int selectedIndex) {
  if (tabs.any((tab) => tab.role == PrismTabRole.prominent)) return true;
  final search = tabs.indexWhere((tab) => tab.role == PrismTabRole.search);
  return search >= 0 && search != selectedIndex;
}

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

  late final _pullScaleX = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _pullScaleY = RetargetablePrismSpring(vsync: this)..value = 1;
  late final _pullDriftX = RetargetablePrismSpring(vsync: this);
  late final _pullDriftY = RetargetablePrismSpring(vsync: this);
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
  final _focusNodes = <FocusNode>[];
  @override
  void initState() {
    super.initState();
    _syncFocus();
    _position.addListener(_followVelocity);
    _lift.addListener(_updateWindow);
    _position.addListener(_updateWindow);
  }

  void _syncTabs() {
    final prominent = widget.tabs.indexWhere(
      (tab) => tab.role == PrismTabRole.prominent,
    );
    final search = _search?.search;
    _circled = prominent >= 0
        ? prominent
        : search != null &&
              search < widget.tabs.length &&
              widget.tabs[search].role == PrismTabRole.search
        ? search
        : null;
    _slots = [
      for (var index = 0; index < widget.tabs.length; index++)
        if (index != _circled) index,
    ];
    if (!_circledSelected) {
      _parked = widget.selectedIndex;
    } else if (_searchActive && _slots.contains(_search!.previous)) {
      _parked = _search!.previous;
    } else if (!_slots.contains(_parked)) {
      _parked = _slots.first;
    }
  }

  bool get _searchActive =>
      (_search?.active ?? false) && _circled == _search!.search;

  bool get _searchDriven =>
      _search != null && _circled == _search!.search && _search!.engaged;

  double get _searchBase =>
      widget.minimized ||
          (PrismChrome.maybeOf(context)?.tabBarMinimized ?? false)
      ? 1
      : 0;

  bool get _circledSelected => widget.selectedIndex == _circled;

  bool get _pillShown =>
      !_circledSelected || (_pointer != null && !_cancelled) || _dragging;

  void _syncPill() {
    if (_circled == null) return;
    final target = _pillShown ? 1.0 : 0.0;
    if (_reduceMotion) {
      _pill.value = target;
      _pillTarget = target;
      return;
    }
    if (target == _pillTarget && (_pill.isAnimating || _pill.value == target)) {
      return;
    }
    _pillTarget = target;
    _pill.animateTo(
      target,
      duration: NativeMotion.prominentPill,
      curve: NativeMotion.prominentPillCurve,
    );
  }

  void _rest() {
    _position.value = _physical(widget.selectedIndex);
    _stretch.value = 0;
    _crossStretch.value = 0;
    _deformationTarget = null;
    _lift.value = 0;
    if (!_vertical) {
      _pill.value = 1;
      _pillTarget = 1;
    }
  }

  void _appear() {
    _position.value = _physical(widget.selectedIndex);
    _stretch.value = 0;
    _crossStretch.value = 0;
    _deformationTarget = null;
    if (_spatial) {
      _lift.value = 1;
      _dropLens(delay: NativeMotion.prominentPill);
    }
  }

  bool get _minimizeRequested =>
      !_vertical &&
      (widget.minimized ||
          _searchActive ||
          (PrismChrome.maybeOf(context)?.tabBarMinimized ?? false));

  bool get _collapsing =>
      _searchDriven ||
      (_minimizeTarget ?? 0) > 0 ||
      _minimize.value != 0 ||
      _minimizeCentre.value != 0;

  int get _leading => _circledSelected ? _parked : widget.selectedIndex;

  void _syncMinimize() {
    final target = _minimizeRequested ? 1.0 : 0.0;
    final first = _minimizeTarget == null;
    if (target == _minimizeTarget) return;
    _minimizeTarget = target;
    if (!first && target == 1) _reset();
    final immediate = first || _reduceMotion || _searchDriven;
    final toward = target == 1 ? 1.0 : -1.0;
    final precision = PrismSettle.precision(
      pixelsPerUnit: _barWidth * _pixelRatio,
    );
    _pressCarry = target == 0 && !immediate ? _circlePress.value - 1 : 0;
    _circleHeld = false;
    _circlePress
      ..stop()
      ..value = 1;
    springPrism(
      _circleGlow,
      0,
      NativeMotion.buttonGlowOut,
      immediate: immediate,
    );
    springPrism(
      _minimize,
      target,
      NativeMotion.tabMorph,
      velocity: _minimize.isAnimating
          ? null
          : toward * NativeMotion.tabMorphVelocity,
      immediate: immediate,
      precision: precision,
    );
    final minimizing = target == 1;
    springPrism(
      _minimizeCentre,
      target,
      minimizing ? NativeMotion.tabMinimizeCentre : NativeMotion.tabMorph,
      velocity: _minimizeCentre.isAnimating
          ? null
          : toward *
                (minimizing
                    ? NativeMotion.tabMinimizeCentreVelocity
                    : NativeMotion.tabMorphVelocity),
      immediate: immediate,
      precision: precision,
    );
  }

  void _pressMinimized(bool held) {
    if (!mounted || (_minimizeTarget ?? 0) == 0) return;
    if (held == _circleHeld) return;
    _circleHeld = held;
    if (_reduceMotion) {
      _circlePress.value = 1;
      _circleGlow.value = held ? 1 : 0;
      return;
    }
    final size = Size.square(TabBarMetrics.collapsedExtent(_barSize.height));
    final physics = _motion.resolveStretch();
    final transform = held
        ? physics.evaluate(size, Offset.zero)
        : PrismStretchTransform.identity;
    springPrism(
      _circlePress,
      transform.scaleX,
      (held ? physics.trackingSpringFor(size) : physics.releaseSpringFor(size))
          .description,
      precision: PrismSettle.precision(pixelsPerUnit: 34 * _pixelRatio),
    );
    springPrism(
      _circleGlow,
      held ? 1 : 0,
      held ? NativeMotion.buttonGlowIn : NativeMotion.buttonGlowOut,
    );
  }

  void _closeSearch() => _search?.onClose();

  void _expand() {
    widget.onExpand?.call();
    context
        .getInheritedWidgetOfExactType<PrismChrome>()
        ?.onTabBarExpand
        ?.call();
  }

  List<int> get _order => [..._slots, ?_circled];

  void _keyboardStep(int index, int step) {
    final order = _order;
    _keyboardSelect(
      order[(order.indexOf(index) + step).clamp(0, order.length - 1)],
    );
  }

  void _syncFocus() {
    while (_focusNodes.length < widget.tabs.length) {
      _focusNodes.add(FocusNode());
    }
    while (_focusNodes.length > widget.tabs.length) {
      _focusNodes.removeLast().dispose();
    }
  }

  void _keyboardSelect(int index) {
    if (widget.onSelected == null) return;
    _focusNodes[index].requestFocus();
    _commit(index);
  }

  PrismMotion get _motion =>
      (PrismTheme.of(context).motion ?? const PrismMotion()).merge(
        _style.motion,
      );
  PrismTabBarStyle get _style =>
      (PrismTheme.of(context).tabBar ?? const PrismTabBarStyle()).merge(
        widget.style,
      );
  double get _pressScale => _motion.pressScale ?? NativeMotion.pressScale;

  bool get _spatial => !_reduceMotion && _pressScale > 1;

  double get _liftFactor =>
      ((_pressScale - 1) / (NativeMotion.pressScale - 1)).clamp(0.0, 2.0);

  PrismSpring get _travel => _motion.travel ?? NativeMotion.selectionTravel;

  bool get _mirrored => _rtl && !_vertical;
  double _physical(int index) {
    final slot = _slots.indexOf(index == _circled ? _parked : index);
    return (_mirrored ? _slots.length - 1 - slot : slot).toDouble();
  }

  int _logical(double position) {
    final slot = position.round().clamp(0, _slots.length - 1);
    return _slots[_mirrored ? _slots.length - 1 - slot : slot];
  }

  double _main(Offset point) => _vertical ? point.dy : point.dx;

  double _slotAt(Offset point) {
    final centre = _padLeft + _slotWidth * _slots.length / 2;
    final local = centre + (_main(point) - centre) / _lensScale.value;
    return _resisted(
      (local - _padLeft) / _slotWidth - .5,
      (_slots.length - 1).toDouble(),
    );
  }

  void _updateWindow() {
    final away =
        (_position.value - _physical(widget.selectedIndex)).abs() > .001;
    final active = _pointer != null || _lift.value > .001 || away;
    if (_window.value != active) _window.value = active;
  }

  double _stretchTarget = 0;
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

  double _pixelRatio = 1;

  double? get _barPrecision =>
      PrismSettle.precision(pixelsPerUnit: _barWidth * .6 * _pixelRatio);

  double? get _positionPrecision =>
      PrismSettle.precision(pixelsPerUnit: _slotWidth * 1.2 * _pixelRatio);

  double? get _liftPrecision => PrismSettle.precision(
    alphaPerUnit: 1,
    pixelsPerUnit: _liftReach * _pixelRatio,
  );
  static const _liftReach = 32.0;

  static final double? _glowPrecision = PrismSettle.precision(
    alphaPerUnit: NativeMotion.glowOpacity * .9 * .2,
  );

  void _travelShape(double target, {bool contact = false}) {
    if (_trackingDeformation ||
        (!_spatial) ||
        (!contact && target == _deformationTarget)) {
      return;
    }
    _deformationTarget = target;
    final distance = (target - _position.value).abs().clamp(0.0, 1.0);
    final travel = distance * _liftFactor;
    final timeScale =
        _travel.response.inMicroseconds /
        NativeMotion.selectionTravel.response.inMicroseconds;
    for (final axis in [(_stretch, false), (_crossStretch, true)]) {
      unawaited(
        axis.$1.animateWith(
          NativeLensDeformation(
            vertical: axis.$2,
            travel: travel,
            timeScale: timeScale,
            value: axis.$1.value,
            velocity: axis.$1.velocity,
          ),
        ),
      );
    }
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
      _pullScaleX.value = 1;
      _pullScaleY.value = 1;
      _pullDriftX.value = 0;
      _pullDriftY.value = 0;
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

  bool _resolveVertical() =>
      (widget.axis ?? PrismChrome.maybeOf(context)?.axis) == Axis.vertical;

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

  void _reset() {
    _cancelLensDwell();
    _epoch++;
    _cancelled = true;
    _dragging = false;
    _pointer = null;
    _position.value = _physical(widget.selectedIndex);
    _lift.value = 0;
    _lensScale.value = 1;
    _glow.value = 0;
    _stretch.value = 0;
    _crossStretch.value = 0;
    _pullScaleX.value = 1;
    _pullScaleY.value = 1;
    _pullDriftX.value = 0;
    _pullDriftY.value = 0;
    _trackingDeformation = false;
    _deformationTarget = null;
    _stretchTarget = 0;
    _halo.value = 1;
    _pillTarget = _pillShown ? 1 : 0;
    _pill.value = _pillTarget;

    _updateWindow();
  }

  void _settle({double? velocity}) {
    _travelShape(_physical(widget.selectedIndex));
    springPrism(
      _position,
      _physical(widget.selectedIndex),
      _travel.description,
      velocity: velocity,
      immediate: _reduceMotion,
      precision: _positionPrecision,
    );
    _syncPill();
  }

  void _cancelLensDwell() {
    _lensDwell?.cancel();
    _lensDwell = null;
    _releaseLensPending = false;
  }

  void _dropLens({Duration delay = Duration.zero}) {
    springPrism(
      _lift,
      0,
      NativeMotion.liftOut,
      immediate: _reduceMotion,
      precision: _liftPrecision,
      delay: delay,
    );
  }

  void _feedback(bool held, {bool finishLift = false}) {
    if (!held) _updatePullStretch(null);
    final spatial = _spatial;
    final factor = _liftFactor;
    final releasing = !held && _glow.value > .001 && spatial;
    final keepLens = finishLift && _lensDwell != null && spatial;
    if (keepLens) {
      _releaseLensPending = true;
    } else {
      if (!held) _cancelLensDwell();
      springPrism(
        _lift,
        held && spatial ? 1 : 0,
        held ? NativeMotion.liftIn : NativeMotion.liftOut,
        immediate: _reduceMotion,
        precision: _liftPrecision,
      );
    }
    springPrism(
      _lensScale,
      held && spatial ? 1 + NativeMotion.barExpansion / _barWidth * factor : 1,
      held ? NativeMotion.barScaleIn : NativeMotion.barScaleOut,
      immediate: _reduceMotion,
      precision: _barPrecision,
    );
    springPrism(
      _glow,
      held ? 1 : 0,
      held ? NativeMotion.glowIn : NativeMotion.glowOut,
      immediate: _reduceMotion,
      precision: _glowPrecision,
    );
    if (releasing) {
      _halo.forward(from: 0);
    } else if (held) {
      _halo.value = 1;
    }
  }

  void _commit(int index, {double? velocity, bool fromDrag = false}) {
    if (widget.onSelected == null) return;
    if (index == widget.selectedIndex && !fromDrag) {
      PrismTabReselection.maybeOf(context)?.reselect();
    }
    if (!fromDrag) _trackingDeformation = false;
    final epoch = _epoch;
    final settleVelocity = velocity ?? _position.velocity;
    _committing = true;
    if ((_style.haptics ?? true) && index != widget.selectedIndex) {
      dispatchPrismHaptic(
        context,
        const PrismHapticEvent(
          PrismHapticComponent.tabBar,
          PrismHapticKind.selectionChange,
        ),
      );
    }
    widget.onSelected!(index);
    _committing = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && epoch == _epoch && _pointer == null) {
        _settle(velocity: settleVelocity);
      }
    });
    if (mounted) setState(() {});
  }

  void _longPress(int index) {
    if (_cancelled ||
        widget.onSelected == null ||
        widget.onLongPressed == null) {
      return;
    }
    _cancelled = true;
    _dragging = false;
    _feedback(false);
    _settle();
    if (_style.haptics ?? true) {
      dispatchPrismHaptic(
        context,
        const PrismHapticEvent(
          PrismHapticComponent.tabBar,
          PrismHapticKind.longPress,
        ),
      );
    }
    widget.onLongPressed!(index);
  }

  void _pointerDown(PointerDownEvent event) {
    _contacts.add(event.pointer);
    if (_contacts.length > 1) {
      _cancelled = true;
      _dragging = false;
      _feedback(false);
      _settle();
      return;
    }
    if (widget.onSelected == null || (event.buttons & kPrimaryButton) == 0) {
      return;
    }
    _epoch++;
    _pointer = event.pointer;
    _cancelled = false;
    _cancelLensDwell();
    if (_spatial) {
      _lensDwell = Timer(NativeMotion.lensDwell, () {
        _lensDwell = null;
        if (_releaseLensPending) {
          _releaseLensPending = false;
          _dropLens();
        }
      });
    }
    _pullOrigin = event.localPosition;
    _touch = event.localPosition;
    _fingerSlot = _slotAt(event.localPosition);
    final slot = _fingerSlot.roundToDouble().clamp(
      0.0,
      (_slots.length - 1).toDouble(),
    );
    _trackingDeformation = false;
    if (_pillTarget == 0) {
      _position.value = slot;
      if (_spatial) _lift.value = 1;
    }
    _syncPill();
    _travelShape(slot, contact: true);
    springPrism(
      _position,
      slot,
      _travel.description,
      immediate: _reduceMotion,
      precision: _positionPrecision,
    );
    _feedback(true);
    _updateWindow();
  }

  void _pointerMove(PointerMoveEvent event) {
    if (_pointer != event.pointer || _cancelled) return;
    _touch = event.localPosition;
    _updatePullStretch(event.localPosition);
  }

  void _pointerUp(PointerEvent event) {
    _contacts.remove(event.pointer);
    if (_pointer != event.pointer) return;
    _pointer = null;
    _feedback(false, finishLift: event is PointerUpEvent && !_cancelled);
    if (event is PointerCancelEvent) {
      _cancelled = true;
      _dragging = false;
      _settle();
    } else if (_circledSelected) {
      final epoch = _epoch;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && epoch == _epoch && _pointer == null && !_dragging) {
          _settle();
        }
      });
    }
    _updateWindow();
  }

  double _resisted(double value, double maximum) {
    final bound = value.clamp(0.0, maximum);
    final excess = value - bound;
    return bound +
        excess /
            (1 + excess.abs() * _slotWidth * NativeMotion.pillOvershootRate);
  }

  Offset? _pullOrigin;
  Offset? _touch;

  void _updatePullStretch(Offset? location) {
    if (!_spatial || _barSize.isEmpty) return;
    final origin = _pullOrigin;
    final longest = _barSize.longestSide;
    final resolved = _motion.resolveStretch();
    final physics =
        (_motion.stretch == null
                ? resolved.copyWith(
                    insideRate: NativeMotion.barPullInsideRate * longest,
                    outsideRate:
                        (_vertical
                            ? NativeMotion.railPullOutsideRate
                            : NativeMotion.barPullOutsideRate) *
                        longest,
                  )
                : resolved)
            .copyWith(pressScale: 1);
    final pulled = location == null || origin == null
        ? PrismStretchTransform.identity
        : physics.evaluate(_barSize, location - origin, origin: origin);
    final factor = _liftFactor;
    final target = PrismStretchTransform(
      scaleX: 1 + (pulled.scaleX - 1) * factor,
      scaleY: 1 + (pulled.scaleY - 1) * factor,
      offset: pulled.offset * factor,
    );
    final spring = location == null
        ? physics.releaseSpringFor(_barSize).description
        : physics.trackingSpringFor(_barSize).description;
    final driftPrecision = PrismSettle.precision(pixelsPerUnit: _pixelRatio);
    springPrism(
      _pullScaleX,
      target.scaleX,
      spring,
      immediate: _reduceMotion,
      precision: _barPrecision,
    );
    springPrism(
      _pullScaleY,
      target.scaleY,
      spring,
      immediate: _reduceMotion,
      precision: _barPrecision,
    );
    springPrism(
      _pullDriftX,
      target.offset.dx,
      spring,
      immediate: _reduceMotion,
      precision: driftPrecision,
    );
    springPrism(
      _pullDriftY,
      target.offset.dy,
      spring,
      immediate: _reduceMotion,
      precision: driftPrecision,
    );
  }

  void _drag(Offset location) {
    if (_cancelled || _slotWidth <= 0) return;
    if (!_dragging) _feedback(true);
    _dragging = true;
    _trackingDeformation = true;
    _fingerSlot = _slotAt(location);
    if (_reduceMotion) {
      _position.value = _fingerSlot;
    } else {
      springPrism(
        _position,
        _fingerSlot,
        NativeMotion.tracking,
        precision: _positionPrecision,
      );
    }
  }

  void _dragEnd(DragEndDetails details) {
    if (_cancelled || !_dragging) {
      _settle();
      return;
    }
    _dragging = false;
    final velocity = (details.primaryVelocity ?? 0) / _slotWidth;
    final projected =
        _fingerSlot +
        velocity * (_motion.dragProjection ?? NativeMotion.dragProjection);
    _commit(_logical(projected), velocity: _position.velocity, fromDrag: true);
  }

  @override
  void deactivate() {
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
    _pullScaleX,
    _pullScaleY,
    _pullDriftX,
    _pullDriftY,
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
      :textHeight,
      :inline,
    ) = TabBarMetrics.of(context, style, [
      for (final index in _slots) widget.tabs[index],
    ], vertical: vertical);
    final preferredWidth = slot * widget.tabs.length + mainPadding;
    final prominent = _circled;
    final count = _slots.length;
    final circle = prominent == null
        ? 0.0
        : height + (vertical ? padding.horizontal : padding.vertical);
    final chrome = PrismChrome.maybeOf(context);
    final compact = chrome?.compactHeight ?? false;
    final minimumGap = prominent == null
        ? 0.0
        : vertical
        ? TabBarMetrics.railProminentGap
        : TabBarMetrics.prominentGap;
    final pillOutset = TabBarMetrics.pillOutset(inline: inline);
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = vertical
            ? constraints.maxHeight
            : constraints.maxWidth;
        final fill =
            style.sizing == PrismTabBarSizing.fill && available.isFinite;
        final double barWidth;
        var gap = minimumGap;
        final room = available - circle - gap;
        final hugging = math.min(slot * count + mainPadding, room);
        if (fill) {
          barWidth = room;
        } else if (vertical || compact) {
          barWidth = hugging;
        } else if (prominent != null && chrome?.tabBarRow != null) {
          barWidth = count < _fillingTabs ? hugging : room;
        } else {
          barWidth = math.min(preferredWidth, available) - circle - gap;
        }
        if (!vertical &&
            prominent != null &&
            chrome?.tabBarRow != null &&
            available.isFinite) {
          gap = available - circle - barWidth;
        }
        final width = (barWidth - mainPadding) / count;
        if (!width.isFinite || width <= 0) return const SizedBox.shrink();
        _padLeft = vertical ? padding.top : padding.left;
        _barWidth = barWidth;
        if (width != _slotWidth) {
          _slotWidth = width;
          if (_pointer != null || _dragging) _reset();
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
                    inline: inline,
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
                  inline: inline,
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
                              inline: inline,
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
                _pullScaleX,
                _pullScaleY,
                _pullDriftX,
                _pullDriftY,
                _halo,
                _pill,
                _window,
              ]),
              child: content,
              builder: (context, child) {
                final lift = _lift.value.clamp(0.0, 1.0);
                final deformation = _stretch.value.clamp(-.24, .24);
                final pullX = _pullScaleX.value;
                final pullY = _pullScaleY.value;
                final pullDrift = Offset(_pullDriftX.value, _pullDriftY.value);
                final inset = NativeMotion.lensInset * lift * _liftFactor;
                final along =
                    (width + pillOutset + 2 * inset) * (1 + deformation);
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
                      for (final index in _slots)
                        if (widget.tabs[index].tip case final tip?)
                          Positioned.fromRect(
                            key: ValueKey(('tab-tip', index)),
                            rect: _tipTarget(
                              _physical(index),
                              barSize,
                              padding,
                              width,
                              vertical: vertical,
                            ),
                            child: _tipAnchor(tip),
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
                  inline: inline,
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
                        ? inline
                              ? Offset(
                                  (_rtl ? -1 : 1) *
                                      (TabBarMetrics.inlineLabelGap +
                                          TabBarMetrics.labelWidth(
                                            context,
                                            widget.tabs[_leading].label,
                                            textStyle,
                                          )) /
                                      2,
                                  0,
                                )
                              : Offset(0, (textHeight + 2) / 2)
                        : Offset.zero,
                    pillOutset: pillOutset,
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

  Widget _collapsed({
    required Size barSize,
    required double gap,
    required double circle,
    required double height,
    required double width,
    required EdgeInsets padding,
    required double iconSize,
    required Offset labelShift,
    required double pillOutset,
    required PrismColors colors,
    required Color selectedAccent,
    required PrismTabBarStyle style,
    required PrismShape selectionShape,
    required Widget row,
    required Widget? badges,
  }) {
    final prominent = _circled;
    final barHeight = barSize.height;
    final groupWidth = barSize.width + (prominent == null ? 0 : gap + circle);
    final driven = _searchDriven;
    final searchProgress = driven
        ? math.max(_search!.progress.value, _searchBase)
        : 0.0;
    final progress = driven ? searchProgress : _minimize.value;
    final centring = driven ? searchProgress : _minimizeCentre.value;
    final extent = TabBarMetrics.collapsedExtent(barHeight);
    final inset = TabBarMetrics.minimizedInset(
      barHeight,
      group: groupWidth,
      row: PrismChrome.maybeOf(context)?.tabBarRow,
    );
    Rect place(Rect rect) => _rtl
        ? Rect.fromLTWH(
            groupWidth - rect.right,
            rect.top,
            rect.width,
            rect.height,
          )
        : rect;
    Rect morph(Rect from, Rect to) => Rect.fromCenter(
      center: Offset.lerp(from.center, to.center, centring)!,
      width: math.max(0, ui.lerpDouble(from.width, to.width, progress)!),
      height: math.max(0, ui.lerpDouble(from.height, to.height, progress)!),
    );
    Rect circleAt(double x) => Rect.fromCenter(
      center: Offset(x, barHeight / 2),
      width: extent,
      height: extent,
    );
    final rest = place(Offset.zero & barSize);
    final target = place(circleAt(inset + extent / 2));
    final housing = morph(rest, target);
    Offset slotCentre(int index) =>
        rest.topLeft +
        Offset(
          padding.left + width * (_physical(index) + .5),
          padding.top + height / 2,
        );

    final leading = _leading;
    final tab = widget.tabs[leading];
    final selected = leading == widget.selectedIndex;
    final searching = _searchActive;
    final accented = selected || searching;
    final color = widget.onSelected == null
        ? colors.disabledLabel
        : accented
        ? selectedAccent
        : style.unselectedColor ?? colors.label;
    final glyph = Offset.lerp(
      slotCentre(leading) - labelShift,
      target.center,
      centring,
    )!;
    final faded = (1 - progress).clamp(0.0, 1.0);
    final pill = (prominent == null ? 1.0 : _pill.value) * faded;
    final blur = NativeMotion.tabMorphBlur * progress.clamp(0.0, 1.0);
    final contentScale = housing.height / barHeight;
    final contentShift = housing.center - rest.center;
    final pressScale = _circleHeld || _circlePress.isAnimating
        ? _circlePress.value
        : 1 + _pressCarry * progress;
    final body = PrismPressFeedback(
      progress: _circleGlow.value.clamp(0, 1) * NativeMotion.buttonGlowOpacity,
      scale: pressScale,
      stretch: PrismStretchTransform(scaleX: pressScale, scaleY: pressScale),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          RawPrismSurface(
            glass: style.glass,
            optics: style.optics,
            blur: style.blur,
            shape: style.shape,
            role: PrismRole.tabBar,
            child: SizedBox.fromSize(size: housing.size),
          ),
          if (pill > 0)
            Positioned.fromRect(
              key: const ValueKey('tab-selection'),
              rect: morph(
                Rect.fromCenter(
                  center: slotCentre(widget.selectedIndex),
                  width: width + pillOutset,
                  height: height,
                ),
                target,
              ).shift(-housing.topLeft),
              child: IgnorePointer(
                child: Opacity(
                  opacity: pill,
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
          if (faded > 0)
            Positioned.fill(
              key: const ValueKey('tab-minimizing-content'),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: ClipPath(
                    clipper: _ShapeClipper(style.shape ?? PrismShape.capsule),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fromRect(
                          rect: rest.shift(-housing.topLeft),
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.translationValues(
                              contentShift.dx,
                              contentShift.dy,
                              0,
                            )..scaleByDouble(contentScale, contentScale, 1, 1),
                            child: ImageFiltered(
                              enabled: blur > 0,
                              imageFilter: ui.ImageFilter.blur(
                                sigmaX: blur,
                                sigmaY: blur,
                              ),
                              child: Opacity(
                                opacity: faded,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Positioned.fill(
                                      child: Padding(
                                        padding: padding,
                                        child: Stack(children: [row, ?badges]),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: glyph - housing.topLeft,
              width: extent,
              height: extent,
            ),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(size: iconSize, color: color),
                    child: KeyedSubtree(
                      key: const ValueKey('tab-minimized-icon'),
                      child: accented ? tab.selectedIcon ?? tab.icon : tab.icon,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final expandable =
        searching ||
        widget.onExpand != null ||
        PrismChrome.maybeOf(context)?.onTabBarExpand != null;
    final restore = searching ? _closeSearch : _expand;
    final search = prominent == null
        ? widget.tabs.indexWhere((tab) => tab.role == PrismTabRole.search)
        : -1;
    final trailing =
        prominent ?? (search < 0 || search == leading ? null : search);
    final trailingTarget = place(circleAt(groupWidth - inset - extent / 2));
    final trailingRect = trailing == null
        ? null
        : prominent != null
        ? morph(
            place(Rect.fromLTWH(barSize.width + gap, 0, circle, circle)),
            trailingTarget,
          )
        : morph(
            Rect.fromCenter(
              center: slotCentre(search),
              width: width + pillOutset,
              height: height,
            ),
            trailingTarget,
          );
    return SizedBox(
      width: groupWidth,
      height: barHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: housing,
            child: Semantics(
              key: const ValueKey('tab-minimized'),
              container: true,
              button: true,
              selected: selected,
              enabled: expandable,
              label: tab.label,
              value: PrismLocalizations.of(context).collapsedTabBarValue,
              sortKey: const OrdinalSortKey(0, name: _semanticOrder),
              excludeSemantics: true,
              onTap: expandable ? restore : null,
              child: FocusableActionDetector(
                focusNode: _focusNodes[leading],
                enabled: expandable,
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      restore();
                      return null;
                    },
                  ),
                },
                child: expandable
                    ? Listener(
                        onPointerDown: (_) => _pressMinimized(true),
                        onPointerUp: (_) => _pressMinimized(false),
                        onPointerCancel: (_) => _pressMinimized(false),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: restore,
                          child: body,
                        ),
                      )
                    : body,
              ),
            ),
          ),
          if (trailing != null && trailingRect != null && !driven)
            Positioned.fromRect(
              rect: trailingRect,
              child: _circle(
                trailing,
                trailingRect.size,
                iconSize,
                colors,
                selectedAccent,
                style,
                vertical: false,
                collapsed: true,
                appearing: prominent == null ? progress.clamp(0.0, 1.0) : 1,
                capsule: prominent == null,
              ),
            ),
        ],
      ),
    );
  }

  static Rect _tipTarget(
    double slot,
    Size bar,
    EdgeInsets padding,
    double extent, {
    required bool vertical,
  }) => vertical
      ? Rect.fromLTWH(0, padding.top + extent * slot, bar.width, extent)
      : Rect.fromLTWH(padding.left + extent * slot, 0, extent, bar.height);

  static Widget _tipAnchor(PrismTipPresentation tip) => IgnorePointer(
    child: PrismTipAnchor.presentation(
      presentation: tip,
      child: const SizedBox.expand(),
    ),
  );

  Widget _searchCircle(Widget circle, Size size) =>
      _searchDriven ? SizedBox.fromSize(size: size) : circle;

  Widget _presence(Widget child) => _circled == null
      ? child
      : PrismPresence(
          progress: _pill,
          contentBlur: 0,
          materialize: false,
          child: child,
        );

  Widget _circle(
    int index,
    Size size,
    double iconSize,
    PrismColors colors,
    Color selectedAccent,
    PrismTabBarStyle style, {
    required bool vertical,
    bool collapsed = false,
    double appearing = 1,
    bool capsule = false,
  }) {
    final tab = widget.tabs[index];
    final enabled = widget.onSelected != null;
    final selected = widget.selectedIndex == index;
    final icon = selected ? tab.selectedIcon ?? tab.icon : tab.icon;
    void activate() {
      _commit(index);
      if (collapsed) _expand();
    }

    final color = !enabled
        ? colors.disabledLabel
        : selected
        ? selectedAccent
        : style.unselectedColor ?? colors.label;
    final glyph = IconTheme.merge(
      data: IconThemeData(size: iconSize, color: color),
      child: Center(
        child: ValueListenableBuilder<int?>(
          valueListenable: _circleDown,
          builder: (context, down, child) => Opacity(
            opacity:
                appearing *
                (down == index ? NativeMotion.pressedGlyphOpacity : 1),
            child: child,
          ),
          child: icon,
        ),
      ),
    );
    final body = Stack(
      clipBehavior: Clip.none,
      children: [
        RawPrismSurface(
          glass: style.glass,
          optics: style.optics,
          blur: style.blur,
          shape: capsule ? PrismShape.capsule : PrismShape.circle,
          role: PrismRole.tabBar,
          child: SizedBox.fromSize(size: size, child: glyph),
        ),
        if (tab.tip case final tip? when !collapsed)
          Positioned.fill(child: _tipAnchor(tip)),
        if (tab.badge != null)
          Positioned.fill(
            key: const ValueKey('tab-prominent-badge'),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: IconTheme.merge(
                    data: IconThemeData(size: iconSize),
                    child: PrismBadgedIcon(
                      badge: tab.badge,
                      color: style.badgeColor,
                      textStyle: style.badgeTextStyle,
                      child: Visibility(
                        visible: false,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: icon,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    void longPress() {
      _cancelled = false;
      _longPress(index);
    }

    final hold = enabled && widget.onLongPressed != null ? longPress : null;
    final focusable = FocusableActionDetector(
      focusNode: _focusNodes[index],
      enabled: enabled,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            activate();
            return null;
          },
        ),
      },
      child: SizedBox.fromSize(
        size: size,
        child: enabled
            ? Listener(
                onPointerDown: (_) => _circleDown.value = index,
                onPointerUp: (_) => _circleDown.value = null,
                onPointerCancel: (_) => _circleDown.value = null,
                child: PrismPressable.feedback(
                  motion: style.motion,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTap: activate,
                    onLongPress: hold,
                    child: body,
                  ),
                ),
              )
            : body,
      ),
    );
    return Semantics(
      key: ValueKey(
        tab.role == PrismTabRole.search ? 'tab-search' : 'tab-prominent',
      ),
      container: true,
      button: true,
      selected: selected,
      enabled: enabled,
      label: tab.label,
      value: tab.badge?.semanticLabelOf(context),
      sortKey: OrdinalSortKey(
        collapsed ? 1 : index.toDouble(),
        name: _semanticOrder,
      ),
      excludeSemantics: true,
      onTap: enabled ? activate : null,
      onLongPress: hold,
      child: collapsed
          ? focusable
          : _arrows(
              index,
              enabled: enabled,
              vertical: vertical,
              child: focusable,
            ),
    );
  }

  static const _semanticOrder = 'PrismTabBar';

  /// Tabs from which a bar beside a circle takes all the room, as native does.
  static const _fillingTabs = 3;

  Widget _arrows(
    int index, {
    required bool enabled,
    required bool vertical,
    required Widget child,
  }) => CallbackShortcuts(
    bindings: {
      SingleActivator(
        vertical ? LogicalKeyboardKey.arrowDown : LogicalKeyboardKey.arrowRight,
      ): () {
        if (enabled) _keyboardStep(index, _mirrored ? -1 : 1);
      },
      SingleActivator(
        vertical ? LogicalKeyboardKey.arrowUp : LogicalKeyboardKey.arrowLeft,
      ): () {
        if (enabled) _keyboardStep(index, _mirrored ? 1 : -1);
      },
    },
    child: child,
  );

  Widget _tab(
    int index,
    double height,
    double iconSize,
    TextStyle labelStyle,
    PrismTabLabelBehavior labels,
    PrismColors colors,
    Color selectedAccent,
    PrismTabBarStyle style, {
    required bool window,
    required bool vertical,
    required bool inline,
    bool badgeLayer = false,
    bool selectedCopy = false,
    bool decorative = false,
    bool hideIcon = false,
    double magnify = 1,
  }) {
    final committed = widget.selectedIndex == index;
    final selected = selectedCopy || (committed && !window);
    final enabled = widget.onSelected != null;
    final tab = widget.tabs[index];
    final icon = selected ? tab.selectedIcon ?? tab.icon : tab.icon;
    final color = !enabled
        ? colors.disabledLabel
        : selected
        ? selectedAccent
        : style.unselectedColor ?? colors.label;

    Widget hidden(Widget child) => badgeLayer || hideIcon
        ? Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: child,
          )
        : child;
    Widget label(Widget text) => inline ? Flexible(child: text) : text;
    final content = Flex(
      direction: inline ? Axis.horizontal : Axis.vertical,
      mainAxisSize: MainAxisSize.min,
      children: [
        IconTheme.merge(
          data: IconThemeData(size: iconSize, color: color),
          child: PrismBadgedIcon(
            badge: badgeLayer ? tab.badge : null,
            color: style.badgeColor,
            textStyle: style.badgeTextStyle,
            child: hidden(icon),
          ),
        ),
        if (labels != PrismTabLabelBehavior.never &&
            (labels != PrismTabLabelBehavior.selected || selected)) ...[
          SizedBox(
            width: inline ? TabBarMetrics.inlineLabelGap : null,
            height: inline ? null : 2,
          ),
          if (badgeLayer)
            label(
              hidden(
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: labelStyle.copyWith(
                    fontWeight:
                        labelStyle.fontWeight ??
                        (selected ? FontWeight.w600 : FontWeight.w500),
                  ),
                ),
              ),
            )
          else
            label(
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle.copyWith(
                  color: labelStyle.color ?? color,
                  fontWeight:
                      labelStyle.fontWeight ??
                      (selected ? FontWeight.w600 : FontWeight.w500),
                ),
              ),
            ),
        ],
      ],
    );
    if (badgeLayer || selectedCopy || decorative) {
      return SizedBox(
        width: vertical ? height : null,
        height: vertical ? null : height,
        child: Center(
          child: magnify == 1
              ? content
              : Transform.scale(scale: magnify, child: content),
        ),
      );
    }
    return Semantics(
      container: true,
      button: true,
      selected: committed,
      enabled: enabled,
      label: tab.label,
      value: tab.badge?.semanticLabelOf(context),
      sortKey: _circled == null
          ? null
          : OrdinalSortKey(index.toDouble(), name: _semanticOrder),
      excludeSemantics: true,
      onTap: enabled ? () => _commit(index) : null,
      onLongPress: enabled && widget.onLongPressed != null
          ? () {
              _cancelled = false;
              _longPress(index);
            }
          : null,
      child: _arrows(
        index,
        enabled: enabled,
        vertical: vertical,
        child: FocusableActionDetector(
          focusNode: _focusNodes[index],
          enabled: enabled,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _commit(index);
                return null;
              },
            ),
          },
          child: SizedBox(
            width: vertical ? height : null,
            height: vertical ? null : height,
            child: Center(child: content),
          ),
        ),
      ),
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
