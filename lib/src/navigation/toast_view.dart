part of 'prism_toast.dart';

const _enter = PrismSpring(response: Duration(milliseconds: 360), bounce: .22);
const _exit = PrismSpring(response: Duration(milliseconds: 260), bounce: 0);

class _ToastView extends StatefulWidget {
  const new({
    required this.toast,
    required this.style,
    required this.depth,
    required this.front,
    required this.direction,
    required this.layout,
    required this.revision,
    required this.closing,
    required this.close,
    required this.onAction,
    required this.onExit,
  });

  final PrismToast toast;
  final PrismToastStyle style;
  final double depth;
  final bool front;
  final double direction;
  final ValueNotifier<({double progress, double offset})> layout;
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
  double _dragGain = 1;
  double _travel = 42;
  bool _throwing = false;
  bool _caught = false;
  bool _moved = false;

  void _notifyLayout() => widget.layout.value = (
    progress: _presence.value,
    offset: _drag.value + widget.direction * _travel * (1 - _presence.value),
  );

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
    } else if (widget.revision != oldWidget.revision ||
        widget.layout != oldWidget.layout) {
      if (widget.layout != oldWidget.layout ||
          widget.toast.kind != oldWidget.toast.kind) {
        _feedback();
      }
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
    if (widget.closing && _presence.value >= 1) {
      _travel = _throwing || !widget.front ? 0 : 42;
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
          PrismToastKind.loading =>
            toast.progress == null
                ? _Ring(color: accent, animate: !_reduceMotion)
                : null,
          _ => _StatusSymbol(kind: toast.kind, animate: !_reduceMotion),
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
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeInOut,
                  switchOutCurve: Curves.easeInOut,
                  layoutBuilder: _replacementLayout,
                  transitionBuilder: _transition,
                  child: KeyedSubtree(
                    key: ValueKey((
                      toast.kind,
                      toast.progress == null ? toast.message : null,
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
    final shape =
        style.shape ??
        (toast.title != null ||
                toast.progress != null ||
                MediaQuery.textScalerOf(context).scale(16) > 21
            ? const PrismShape.rect(cornerRadius: 24)
            : PrismShape.capsule);
    final background = style.backgroundColor;
    final surface = background == null
        ? PrismPresence(
            progress: _presence,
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
        final pull = _reduceMotion
            ? 0.0
            : (_drag.value / 72).clamp(-1.0, 1.0).abs();
        final scale = (1 - .055 * _depth.value) * (.84 + _presence.value * .16);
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

  Widget _actionButton(PrismButtonStyle? override, Color label) {
    final tint = override?.tintColor ?? label;
    final light = tint.computeLuminance() > .18;
    final inline = override?.variant == null && override?.glass == null;
    final filled = inline || override?.variant == PrismButtonVariant.prominent;
    final foreground = light
        ? const Color(0xff131317)
        : const Color(0xffffffff);
    final style = PrismButtonStyle(
      variant: inline ? PrismButtonVariant.plain : PrismButtonVariant.regular,
      sizing: PrismButtonSizing.intrinsic,
      foregroundColor:
          override?.textStyle?.color ?? (filled ? foreground : tint),
      tintColor: tint,
      minimumSize: const Size(64, 34),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
      textStyle: const TextStyle(
        fontSize: 15,
        height: 1.25,
        letterSpacing: -.2,
        fontWeight: FontWeight.w600,
      ),
    ).merge(override);
    return PrismButton(
      label: widget.toast.actionLabel,
      style: inline ? style.copyWith(padding: EdgeInsets.zero) : style,
      onFocusChange: (focused) {
        _focused = focused;
        _schedule();
      },
      onPressed: widget.onAction,
      child: inline
          ? DecoratedBox(
              decoration: ShapeDecoration(
                shape: (style.shape ?? PrismShape.capsule).border(
                  BorderSide.none,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(
                      tint,
                      const Color(0xffffffff).withValues(alpha: tint.a),
                      light ? .05 : .2,
                    )!,
                    Color.lerp(
                      tint,
                      const Color(0xff000000).withValues(alpha: tint.a),
                      light ? .09 : .05,
                    )!,
                  ],
                ),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: style.minimumSize!.width,
                  minHeight: style.minimumSize!.height,
                ),
                child: Padding(
                  padding: style.padding!,
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      widget.toast.actionLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            )
          : null,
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
        fontWeight: FontWeight.w600,
        letterSpacing: -.28,
        color: label,
      ),
    );
    final large = MediaQuery.textScalerOf(context).scale(16) > 21;
    final lines = style.maxLines ?? (large || toast.title != null ? 3 : 1);
    final messageStyle =
        (toast.title == null
                ? text
                : text.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -.1,
                    color: label.withValues(
                      alpha: MediaQuery.highContrastOf(context) ? 1 : .82,
                    ),
                  ))
            .merge(style.textStyle);
    final copy = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (toast.title case final title?) ...[
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.merge(style.titleStyle),
          ),
          const SizedBox(height: 2),
        ],
        if (toast.richMessage case final rich?)
          DefaultTextStyle(style: messageStyle, child: rich)
        else
          Text(
            toast.message,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            style: messageStyle,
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
    final button = toast.onAction == null
        ? null
        : _actionButton(style.actionStyle, label);
    return Padding(
      padding:
          style.padding ??
          EdgeInsetsDirectional.fromSTEB(
            leading == null || style.iconSize == 0 ? 22 : 12,
            2,
            button == null ? 22 : 7,
            2,
          ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final iconSize = style.iconSize ?? 24;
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
                const SizedBox(width: 8),
              ],
              Flexible(child: copy),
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
              child: SingleChildScrollView(
                primary: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: body,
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
                  children: [
                    Flexible(child: message),
                    button,
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: message),
                    SizedBox(width: math.min(14, bounds.maxWidth * .1)),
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

class _StatusSymbol extends StatelessWidget {
  const new({required this.kind, required this.animate});

  final PrismToastKind kind;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final icon = switch (kind) {
      PrismToastKind.success => CupertinoIcons.checkmark_circle_fill,
      PrismToastKind.info => CupertinoIcons.info_circle_fill,
      PrismToastKind.error => CupertinoIcons.exclamationmark_circle_fill,
      PrismToastKind.warning => CupertinoIcons.exclamationmark_triangle_fill,
      _ => throw StateError('No status symbol for $kind'),
    };
    final size = theme.size!;
    final color = theme.color!;
    final circular = kind != PrismToastKind.warning && color.a == 1;
    final symbol = SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (circular)
            FractionallySizedBox(
              widthFactor: .68,
              heightFactor: .68,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.computeLuminance() > .65
                      ? const Color(0xff121214)
                      : const Color(0xffffffff),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: color.a * .32),
                      blurRadius: size * .36,
                      offset: Offset(0, size * .08),
                    ),
                  ],
                ),
              ),
            ),
          Icon(icon),
          if (circular)
            const FractionallySizedBox(
              widthFactor: .87,
              heightFactor: .87,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x38ffffff),
                      Color(0x00ffffff),
                      Color(0x12000000),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (!animate) return symbol;
    return TweenAnimationBuilder(
      tween: Tween<double>(begin: .64, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: symbol,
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
