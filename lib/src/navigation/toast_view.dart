part of 'prism_toast.dart';

const _enter = PrismSpring(response: Duration(milliseconds: 360), bounce: .22);
const _exit = PrismSpring(response: Duration(milliseconds: 260), bounce: 0);

class _ToastView extends StatefulWidget {
  const new({
    required this.toast,
    required this.style,
    required this.shape,
    required this.bounds,
    required this.onExpand,
    required this.depth,
    required this.direction,
    required this.handle,
    required this.revision,
    required this.closing,
    required this.close,
    required this.onAction,
    required this.onExit,
  });

  final PrismToast toast;
  final PrismToastStyle style;
  final PrismShape shape;
  final _ToastBounds bounds;
  final VoidCallback? onExpand;
  final int depth;
  final double direction;
  final PrismToastHandle handle;
  final int revision;
  final bool closing;
  final bool Function(PrismToastClosedReason) close;
  final FutureOr<void> Function() onAction;
  final VoidCallback onExit;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with TickerProviderStateMixin {
  late final _presence = RetargetablePrismSpring(vsync: this)
    ..addListener(_notifyLayout)
    ..addStatusListener(_status);
  late final _drag = RetargetablePrismSpring(vsync: this)
    ..addListener(_notifyLayout);
  late final _handoff = AnimationController(vsync: this, value: 1);
  late final _surfacePresence = _ToastPresence(_presence, _handoff);
  Timer? _timer;
  bool _started = false;
  bool _reduceMotion = false;
  bool _paused = false;
  bool _accessible = false;
  final _pointers = <int>{};
  bool _hovering = false;
  bool _focused = false;
  PointerDownEvent? _down;
  VelocityTracker? _tracker;
  double _origin = 0;
  double _dragGain = 1;
  late double _travel = widget.onExpand == null ? 42 : 20;
  bool _throwing = false;
  bool _caught = false;
  bool _moved = false;

  void _notifyLayout() => widget.handle._layout.value = (
    progress: _presence.value,
    offset: _drag.value + widget.direction * _travel * (1 - _presence.value),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = prismReducedMotionOf(context);
    if (_reduceMotion && _handoff.isAnimating) _handoff.value = 1;
    final paused =
        !TickerMode.valuesOf(context).enabled ||
        ModalRoute.isCurrentOf(context) == false;
    final accessible = MediaQuery.accessibleNavigationOf(context);
    final changed = _paused != paused || _accessible != accessible;
    _accessible = accessible;
    _paused = paused;
    if (!_started || (_skipAnimation && _presence.isAnimating)) {
      if (!_started) _feedback();
      _started = true;
      _animate();
    } else if (changed) {
      _schedule();
    }
  }

  void _feedback() {
    final haptic = widget.style.haptic;
    if (haptic == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.closing && !_paused) haptic();
    });
  }

  Duration get _resizeDuration {
    final duration =
        widget.style.updateDuration ?? const Duration(milliseconds: 280);
    return _reduceMotion || duration.isNegative ? Duration.zero : duration;
  }

  @override
  void didUpdateWidget(_ToastView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateHandoff(oldWidget.depth);
    if (widget.closing != oldWidget.closing) {
      _animate();
    } else if (widget.revision != oldWidget.revision ||
        widget.handle != oldWidget.handle) {
      if (widget.handle != oldWidget.handle ||
          widget.toast.kind != oldWidget.toast.kind) {
        _feedback();
      }
      if (_down != null) _endDrag(null);
      _schedule();
    }
  }

  void _updateHandoff(int previousDepth) {
    final resize = _resizeDuration;
    if (resize == Duration.zero) {
      if (_handoff.isAnimating) _handoff.value = 1;
    } else if (widget.bounds.preview != null && widget.depth > previousDepth) {
      _handoff.duration = resize;
      _handoff.forward(from: math.min(_handoff.value, 1 - _handoff.value));
    } else if (widget.bounds.preview == null &&
        _handoff.isAnimating &&
        _handoff.value < .5) {
      _handoff.forward(from: 1 - _handoff.value);
    }
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.completed) _settled();
  }

  bool get _skipAnimation => _reduceMotion || (_paused && widget.closing);

  void _animate() {
    _timer?.cancel();
    final target = widget.closing ? 0.0 : 1.0;
    if (widget.closing && _presence.value >= 1) {
      _travel = _throwing || widget.depth != 0 ? 0 : 42;
    }
    if (_skipAnimation || _presence.value == target) {
      _presence.value = target;
      _settled();
      return;
    }
    final spring = widget.closing
        ? widget.style.exitSpring ?? _exit
        : widget.style.enterSpring ?? _enter;
    springPrism(_presence, target, spring.description);
  }

  void _settled() {
    if (widget.closing) {
      scheduleMicrotask(() {
        if (mounted) widget.onExit();
      });
    } else {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    final toast = widget.toast;
    if (widget.closing ||
        _presence.isAnimating ||
        _paused ||
        (_accessible && (toast.onAction != null || toast.builder != null)) ||
        _focused ||
        _hovering ||
        _pointers.isNotEmpty ||
        toast._persistent) {
      return;
    }
    _timer = Timer(
      toast.duration!,
      () => widget.close(PrismToastClosedReason.timeout),
    );
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    _schedule();
  }

  void _startDrag(PointerDownEvent event) {
    if (_down != null || event.buttons != kPrimaryButton) return;
    _caught = _presence.isAnimating;
    if (_caught) _presence.stop();
    _drag.stop();
    _origin = _drag.value;
    _dragGain = 1;
    _moved = false;
    _down = event;
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _down?.pointer) return;
    _tracker!.addPosition(event.timeStamp, event.position);
    final delta = event.position - _down!.position;
    _moved = _moved || delta.distance > 6;
    final outward = delta.dy * widget.direction > 0 && widget.toast.dismissible;
    final travel = delta.dy.abs();
    final resistance = 1 / (1 + travel / 30);
    _dragGain = outward ? 1 : resistance * resistance;
    _drag.value = _origin + delta.dy * (outward ? 1 : resistance);
  }

  bool get _tappable =>
      widget.onExpand != null ||
      widget.toast.onTap != null ||
      (widget.toast.dismissible && widget.toast.tapToDismiss);

  void _tap() {
    final toast = widget.toast;
    if (toast.dismissible && toast.tapToDismiss) {
      widget.close(PrismToastClosedReason.dismissed);
    } else if (toast.onTap == null) {
      widget.onExpand?.call();
    }
    toast.onTap?.call();
  }

  void _endDrag(PointerEvent? event) {
    if (event != null && event.pointer != _down?.pointer) return;
    final up = event is PointerUpEvent;
    if (up) _tracker!.addPosition(event.timeStamp, event.position);
    final velocity = up
        ? (_tracker!.getVelocity().pixelsPerSecond.dy * _dragGain).clamp(
            -2500.0,
            2500.0,
          )
        : 0.0;
    _down = null;
    _tracker = null;
    final distance = widget.direction * _drag.value;
    final speed = widget.direction * velocity;
    final projected = distance + speed * .10;
    if (up &&
        widget.toast.dismissible &&
        ((distance > 24 && projected > 0) ||
            (distance > 6 && projected > 48))) {
      if (widget.close(PrismToastClosedReason.dismissed)) {
        _throwing = true;
        springPrism(
          _drag,
          _drag.value + widget.direction * 64,
          (widget.style.exitSpring ?? _exit).description,
          velocity: velocity,
          immediate: _reduceMotion,
        );
        return;
      }
    }
    if (_caught && !widget.closing) _animate();
    _caught = false;
    springPrism(
      _drag,
      0,
      (widget.style.enterSpring ?? _enter).description,
      velocity: velocity,
      immediate: _reduceMotion || (_drag.value == 0 && velocity == 0),
    );
    if (up && !_moved && _tappable) _tap();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _presence.dispose();
    _drag.dispose();
    _handoff.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.resolve(PrismColorResolver.of(context));
    final toast = widget.toast;
    final dark = style.backgroundColor == null
        ? PrismTheme.brightnessOf(context) == Brightness.dark
        : style.backgroundColor!.computeLuminance() < .18;
    final duration = style.updateDuration;
    final content = _ToastContent(
      toast: toast,
      style: style,
      dark: dark,
      animate: !_reduceMotion,
      handle: widget.handle,
      onAction: widget.onAction,
      onDismiss: () => widget.close(PrismToastClosedReason.dismissed),
      onTap: _tappable ? _tap : null,
    );
    final behind = widget.bounds.preview != null;
    final resize = _resizeDuration;
    final interactive = ExcludeFocus(
      excluding: behind,
      child: AnimatedOpacity(
        opacity: behind ? 0 : 1,
        duration: behind ? resize ~/ 3 : resize * .75,
        curve: Curves.easeInOut,
        child: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _startDrag,
                onPointerMove: _move,
                onPointerUp: _endDrag,
                onPointerCancel: _endDrag,
              ),
            ),
            _ToastSize(
              bounds: widget.bounds,
              duration: resize,
              child: resize == Duration.zero
                  ? content
                  : AnimatedSwitcher(
                      duration: duration ?? const Duration(milliseconds: 200),
                      switchInCurve: Curves.easeInOut,
                      switchOutCurve: Curves.easeInOut,
                      layoutBuilder: _replacementLayout,
                      transitionBuilder: _transition,
                      child: KeyedSubtree(
                        key: ValueKey((
                          toast.kind,
                          toast.builder != null,
                          toast.progress == null && toast.builder == null
                              ? toast.message
                              : null,
                          toast.title,
                          toast.actionLabel,
                        )),
                        child: content,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
    final background = style.backgroundColor;
    final surface = background == null
        ? PrismPresence(
            progress: _surfacePresence,
            contentBlur: 2,
            child: PrismSurface(
              glass:
                  style.glass ??
                  PrismTheme.of(context).glass ??
                  PrismGlass.regular.tint(
                    dark ? const Color(0x7006070b) : const Color(0x52ffffff),
                  ),
              optics: style.optics,
              blur: style.blur,
              shadow: style.shadow,
              shape: widget.shape,
              child: interactive,
            ),
          )
        : FadeTransition(
            opacity: _surfacePresence,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: background,
                shape: widget.shape.border(BorderSide.none),
                shadows: (style.shadow ?? !dark)
                    ? const [
                        BoxShadow(
                          color: Color(0x1a000000),
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: interactive,
            ),
          );
    return AnimatedBuilder(
      animation: Listenable.merge([_presence, _drag]),
      builder: (context, child) {
        final pull = _reduceMotion
            ? 0.0
            : (_drag.value / 72).clamp(-1.0, 1.0).abs();
        final scale = .84 + _presence.value * .16;
        return Transform.scale(
          scaleX: scale * (1 - .035 * pull),
          scaleY: scale * (1 + .035 * pull),
          child: child,
        );
      },
      child: IgnorePointer(
        ignoring: widget.closing,
        child: MouseRegion(
          onEnter: (_) {
            _hovering = true;
            _schedule();
          },
          onExit: (_) {
            _hovering = false;
            _schedule();
          },
          child: Focus(
            canRequestFocus: false,
            onFocusChange: (focused) {
              _focused = focused;
              _schedule();
            },
            child: Listener(
              onPointerDown: (event) {
                _pointers.add(event.pointer);
                _timer?.cancel();
              },
              onPointerUp: _release,
              onPointerCancel: _release,
              child: surface,
            ),
          ),
        ),
      ),
    );
  }

  static Widget _transition(Widget child, Animation<double> progress) =>
      AnimatedBuilder(
        animation: progress,
        builder: (context, child) {
          final direction = progress.status == AnimationStatus.reverse ? -1 : 1;
          return Transform.translate(
            offset: Offset(0, direction * 8 * (1 - progress.value)),
            child: PrismContentPresence(
              presence: progress.value,
              blur: 5,
              child: child!,
            ),
          );
        },
        child: child,
      );

  static Widget _replacementLayout(Widget? current, List<Widget> previous) =>
      Stack(
        alignment: Alignment.center,
        children: [
          for (final child in [...previous, ?current])
            Align(
              key: child.key,
              widthFactor: child == current ? 1 : 0,
              heightFactor: child == current ? 1 : 0,
              child: ExcludeSemantics(
                excluding: child != current,
                child: ExcludeFocus(
                  excluding: child != current,
                  child: IgnorePointer(
                    ignoring: child != current,
                    child: child,
                  ),
                ),
              ),
            ),
        ],
      );
}

class _ToastPresence extends CompoundAnimation<double> {
  new(Animation<double> presence, Animation<double> handoff)
    : super(first: presence, next: handoff);

  @override
  double get value {
    final blend = math.sin(math.pi * next.value);
    return first.value.clamp(0.0, 1.0) * (1 - .62 * blend * blend);
  }
}

class _ToastSize extends StatelessWidget {
  const new({
    required this.bounds,
    required this.duration,
    required this.child,
  });

  final _ToastBounds bounds;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final frame = SizedBox.fromSize(
      size: bounds.preview,
      child: OverflowBox(
        fit: OverflowBoxFit.deferToChild,
        minWidth: 0,
        minHeight: 0,
        maxWidth: bounds.content.width,
        maxHeight: bounds.content.height,
        child: child,
      ),
    );
    return duration == Duration.zero
        ? frame
        : AnimatedSize(
            duration: duration,
            curve: bounds.preview == null
                ? Curves.easeOutCubic
                : Curves.easeInOut,
            child: frame,
          );
  }
}
