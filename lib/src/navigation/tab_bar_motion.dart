part of 'prism_tab_bar.dart';

extension _TabBarMotion on _PrismTabBarState {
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
    const size = Size.square(TabBarMetrics.minimizedExtent);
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

  bool _resolveVertical() =>
      (widget.axis ?? PrismChrome.maybeOf(context)?.axis) == Axis.vertical;

  void _scheduleReset() {
    if (_resetScheduled) return;
    _resetScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _resetScheduled = false;
      if (mounted) _reset();
    });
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
    _pull.reset();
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
    if (mounted) _rebuild();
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
    _pull.animateTo(
      target,
      spring,
      immediate: _reduceMotion,
      scalePrecision: _barPrecision,
      driftPrecision: driftPrecision,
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
}
