part of 'prism_toast.dart';

const _enter = PrismSpring(response: Duration(milliseconds: 300), bounce: .16);
const _exit = PrismSpring(response: Duration(milliseconds: 300), bounce: 0);

class _ToastView extends StatefulWidget {
  const new({
    required this.toast,
    required this.style,
    required this.depth,
    required this.direction,
    required this.presence,
    required this.revision,
    required this.closing,
    required this.close,
    required this.onExit,
  });

  final PrismToast toast;
  final PrismToastStyle style;
  final double depth;
  final double direction;
  final ValueNotifier<double> presence;
  final int revision;
  final bool closing;
  final bool Function(PrismToastClosedReason) close;
  final VoidCallback onExit;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with TickerProviderStateMixin {
  late final _presence = RetargetablePrismSpring(vsync: this)
    ..addListener(_notifyLayout)
    ..addStatusListener(_status);
  late final _drag = RetargetablePrismSpring(vsync: this);
  late final _depth = RetargetablePrismSpring(vsync: this)
    ..value = widget.depth;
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
  bool _moved = false;

  void _notifyLayout() => widget.presence.value = _presence.value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = prismReducedMotionOf(context);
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

  @override
  void didUpdateWidget(_ToastView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.depth != oldWidget.depth) {
      springPrism(
        _depth,
        widget.depth,
        _enter.description,
        immediate: _reduceMotion,
      );
    }
    if (widget.closing != oldWidget.closing) {
      _animate();
    } else if (widget.revision != oldWidget.revision) {
      if (widget.toast.kind != oldWidget.toast.kind) _feedback();
      if (widget.toast.onAction == null) _focused = false;
      if (_down != null) _endDrag(null);
      _schedule();
    }
  }

  void _status(AnimationStatus status) {
    if (status == AnimationStatus.completed) _settled();
  }

  bool get _skipAnimation => _reduceMotion || (_paused && widget.closing);

  void _animate() {
    _timer?.cancel();
    final target = widget.closing ? 0.0 : 1.0;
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
        (_accessible && toast.onAction != null) ||
        _focused ||
        _hovering ||
        _pointers.isNotEmpty ||
        toast._persistent) {
      return;
    }
    final duration = toast.duration!;
    _timer = Timer(
      duration > const Duration(seconds: 10)
          ? const Duration(seconds: 10)
          : duration,
      () => widget.close(PrismToastClosedReason.timeout),
    );
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    _schedule();
  }

  void _startDrag(PointerDownEvent event) {
    if (_down != null || event.buttons != kPrimaryButton) return;
    _drag.stop();
    _origin = _drag.value;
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
    _drag.value = _origin + delta.dy * (outward ? 1 : .5);
  }

  bool get _tappable =>
      widget.toast.onTap != null ||
      (widget.toast.dismissible && widget.toast.tapToDismiss);

  void _tap() {
    final toast = widget.toast;
    if (toast.dismissible && toast.tapToDismiss) {
      widget.close(PrismToastClosedReason.dismissed);
    }
    toast.onTap?.call();
  }

  void _endDrag(PointerEvent? event) {
    if (event != null && event.pointer != _down?.pointer) return;
    final up = event is PointerUpEvent;
    final velocity = up
        ? _tracker!.getVelocity().pixelsPerSecond.dy.clamp(-2500.0, 2500.0)
        : 0.0;
    _down = null;
    _tracker = null;
    final distance = widget.direction * _drag.value;
    final speed = widget.direction * velocity;
    if (up &&
        widget.toast.dismissible &&
        (distance > 24 || (distance > 6 && speed > 450))) {
      if (widget.close(PrismToastClosedReason.dismissed)) {
        springPrism(
          _drag,
          _drag.value,
          (widget.style.exitSpring ?? _exit).description,
          velocity: velocity,
        );
      }
      return;
    }
    springPrism(
      _drag,
      0,
      (widget.style.enterSpring ?? _enter).description,
      velocity: velocity * .5,
      immediate: _reduceMotion || (_drag.value == 0 && velocity == 0),
    );
    if (up && !_moved && _tappable) _tap();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _presence.dispose();
    _drag.dispose();
    _depth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style.resolve(PrismColorResolver.of(context));
    final toast = widget.toast;
    final colors = PrismTheme.colorsOf(context);
    final dark = style.backgroundColor == null
        ? PrismTheme.brightnessOf(context) == Brightness.dark
        : style.backgroundColor!.computeLuminance() < .18;
    final label = style.backgroundColor == null
        ? colors.label
        : dark
        ? const Color(0xffffffff)
        : const Color(0xff000000);
    final accent =
        style.accentColor ??
        switch (toast.kind) {
          PrismToastKind.success => colors.green,
          PrismToastKind.error => colors.red,
          PrismToastKind.warning => colors.orange,
          PrismToastKind.loading => label,
          _ => PrismTheme.tintOf(context),
        };
    final leading =
        toast.leading ??
        switch (toast.kind) {
          PrismToastKind.plain => null,
          PrismToastKind.success => const Icon(
            CupertinoIcons.checkmark_circle_fill,
          ),
          PrismToastKind.info => const Icon(CupertinoIcons.info_circle),
          PrismToastKind.warning => const Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
          ),
          PrismToastKind.error => const Icon(
            CupertinoIcons.exclamationmark_circle_fill,
          ),
          PrismToastKind.loading =>
            toast.progress == null
                ? _Ring(color: accent, animate: !_reduceMotion)
                : null,
        };
    final content = _content(context, style, label, leading, accent);
    final interactive = ExcludeFocus(
      excluding: widget.depth > 0,
      child: FadeTransition(
        opacity: ReverseAnimation(_depth),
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
            if (_reduceMotion)
              content
            else
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                child: content,
              ),
          ],
        ),
      ),
    );
    final shape = style.shape ?? PrismShape.capsule;
    final background = style.backgroundColor;
    final surface = background == null
        ? PrismPresence(
            progress: _presence,
            materialize: false,
            contentBlur: 0,
            child: PrismSurface(
              glass:
                  style.glass ??
                  PrismTheme.of(context).glass ??
                  PrismGlass.regular.tint(
                    dark ? const Color(0x44000000) : const Color(0x2effffff),
                  ),
              optics: style.optics,
              blur: style.blur,
              shadow: style.shadow,
              shape: shape,
              child: interactive,
            ),
          )
        : FadeTransition(
            opacity: _presence,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: background,
                shape: shape.border(BorderSide.none),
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
      animation: Listenable.merge([_presence, _drag, _depth]),
      builder: (context, child) {
        final scale = (1 - .045 * _depth.value) * (.5 + _presence.value * .5);
        return Transform.translate(
          offset: Offset(
            0,
            _drag.value + widget.direction * 96 * (1 - _presence.value),
          ),
          child: Transform.scale(scale: scale, child: child),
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
    );
  }

  Widget _content(
    BuildContext context,
    PrismToastStyle style,
    Color label,
    Widget? leading,
    Color accent,
  ) {
    final toast = widget.toast;
    final text = prismTextStyle(
      context,
      TextStyle(
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w500,
        color: label,
      ),
    );
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;
    final lines = style.maxLines ?? (large || toast.title != null ? 3 : 1);
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (toast.title case final title?) ...[
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text
                .copyWith(fontWeight: FontWeight.w600)
                .merge(style.titleStyle),
          ),
          const SizedBox(height: 2),
        ],
        if (toast.richMessage case final rich?)
          DefaultTextStyle(style: text.merge(style.textStyle), child: rich)
        else
          Text(
            toast.message,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: text.merge(style.textStyle),
          ),
        if (toast.progress case final progress?) ...[
          const SizedBox(height: 7),
          SizedBox(
            width: 180,
            child: CupertinoLinearActivityIndicator(
              progress: progress,
              color: accent,
            ),
          ),
        ],
      ],
    );
    final action = toast.onAction;
    final button = action == null
        ? null
        : PrismButton(
            label: toast.actionLabel,
            style: PrismButtonStyle(
              variant: PrismButtonVariant.bordered,
              sizing: PrismButtonSizing.intrinsic,
              foregroundColor:
                  style.actionStyle?.textStyle?.color ??
                  style.actionStyle?.tintColor ??
                  label,
              tintColor:
                  style.actionStyle?.foregroundColor ??
                  style.actionStyle?.textStyle?.color ??
                  label,
              minimumSize: const Size(64, 28),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              textStyle: const TextStyle(
                fontSize: 16,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ).merge(style.actionStyle),
            onFocusChange: (focused) {
              _focused = focused;
              _schedule();
            },
            onPressed: () {
              if (widget.close(PrismToastClosedReason.action)) return action();
            },
          );
    return Padding(
      padding:
          style.padding ??
          EdgeInsetsDirectional.fromSTEB(
            leading == null ? 24 : 15,
            2,
            button == null ? 24 : 10,
            2,
          ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final iconSize = style.iconSize ?? 19;
          final vertical =
              (large || bounds.maxWidth < 156) && bounds.maxHeight >= 100;
          final body = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null && iconSize > 0 && bounds.maxWidth >= 64) ...[
                IconTheme.merge(
                  data: IconThemeData(size: iconSize, color: accent),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: bounds.maxWidth / 3),
                    child: leading,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.max(
                      0,
                      bounds.maxHeight - (vertical && button != null ? 68 : 16),
                    ),
                  ),
                  child: SingleChildScrollView(primary: false, child: copy),
                ),
              ),
            ],
          );
          final message = Semantics(
            container: true,
            liveRegion: true,
            excludeSemantics: true,
            label: [?toast.title, toast.message].join('\n'),
            value: toast.progress == null
                ? null
                : '${(toast.progress! * 100).round()}%',
            onDismiss: toast.dismissible
                ? () => widget.close(PrismToastClosedReason.dismissed)
                : null,
            onTap: _tappable ? _tap : null,
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _reduceMotion
                    ? body
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        switchInCurve: const Interval(
                          .25,
                          1,
                          curve: Curves.easeOut,
                        ),
                        switchOutCurve: const Interval(
                          .25,
                          1,
                          curve: Curves.easeIn,
                        ),
                        child: KeyedSubtree(
                          key: ValueKey((
                            toast.kind,
                            toast.message,
                            toast.title,
                          )),
                          child: body,
                        ),
                      ),
              ),
            ),
          );
          final row = button == null
              ? message
              : vertical
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [message, button],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: message),
                    SizedBox(width: math.min(10, bounds.maxWidth * .1)),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: bounds.maxWidth * .5,
                      ),
                      child: button,
                    ),
                  ],
                );
          return ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(
                0,
                (style.minHeight ?? 48) - (style.padding?.vertical ?? 4),
              ),
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: row),
          );
        },
      ),
    );
  }
}

class _Ring extends StatefulWidget {
  const new({required this.color, required this.animate});
  final Color color;
  final bool animate;

  @override
  State<_Ring> createState() => _RingState();
}

class _RingState extends State<_Ring> with SingleTickerProviderStateMixin {
  late final _turns = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _turns.repeat();
  }

  @override
  void didUpdateWidget(_Ring oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate == oldWidget.animate) return;
    if (widget.animate) {
      _turns.repeat();
    } else {
      _turns.stop();
    }
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: IconTheme.of(context).size,
    child: RotationTransition(
      turns: _turns,
      child: CustomPaint(painter: _RingPainter(widget.color)),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const new(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.shortestSide * .84,
      height: size.shortestSide * .84,
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .2);
    canvas
      ..drawOval(rect, pen)
      ..drawArc(rect, -math.pi / 2, math.pi * .6, false, pen..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.color != color;
}
