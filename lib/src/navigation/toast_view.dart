part of 'prism_toast.dart';

class _ToastView extends StatefulWidget {
  const new({
    required super.key,
    required this.toast,
    required this.revision,
    required this.closing,
    required this.close,
    required this.onExit,
  });

  final PrismToast toast;
  final int revision;
  final bool closing;
  final bool Function(PrismToastClosedReason) close;
  final VoidCallback onExit;

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final _presence = RetargetablePrismSpring(vsync: this)
    ..addStatusListener(_status);
  Timer? _timer;
  bool _started = false;
  bool _reduceMotion = false;
  bool _paused = false;
  bool _accessible = false;
  final _pointers = <int>{};
  bool _hovering = false;
  bool _focused = false;
  double _drag = 0;

  PrismToastStyle get _style =>
      (PrismTheme.of(context).toast ?? const PrismToastStyle()).merge(
        widget.toast.style,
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
      _started = true;
      _animate();
    } else if (changed) {
      _schedule();
    }
  }

  @override
  void didUpdateWidget(_ToastView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.closing != oldWidget.closing) {
      _animate();
    } else if (widget.revision != oldWidget.revision) {
      if (widget.toast.onAction == null) _focused = false;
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
    final style = _style;
    final spring = widget.closing
        ? style.exitSpring ??
              const PrismSpring(
                response: Duration(milliseconds: 260),
                bounce: 0,
              )
        : style.enterSpring ??
              const PrismSpring(
                response: Duration(milliseconds: 380),
                bounce: .23,
              );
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
    final duration = toast.duration;
    if (widget.closing ||
        _presence.isAnimating ||
        _paused ||
        (_accessible && toast.onAction != null) ||
        _focused ||
        _hovering ||
        _pointers.isNotEmpty ||
        duration == null ||
        toast.kind == PrismToastKind.loading ||
        toast.progress != null) {
      return;
    }
    _timer = Timer(
      duration,
      () => widget.close(PrismToastClosedReason.timeout),
    );
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _presence.dispose();
    super.dispose();
  }

  Widget _swipe(double direction, Widget child) {
    if (!widget.toast.dismissible) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onVerticalDragStart: (_) {
        _timer?.cancel();
        _drag = 0;
      },
      onVerticalDragUpdate: (details) {
        _drag = math.max(0, _drag + direction * details.primaryDelta!);
        if (!_reduceMotion) {
          _presence.value = (1 - _drag / 100).clamp(.35, 1.0);
        }
      },
      onVerticalDragCancel: _animate,
      onVerticalDragEnd: (details) {
        if (_drag > 32 || direction * details.primaryVelocity! > 450) {
          widget.close(PrismToastClosedReason.dismissed);
        } else {
          _animate();
        }
      },
      child: child,
    );
  }

  Widget _message(
    BuildContext context,
    PrismToastStyle style,
    BoxConstraints bounds,
    Widget? leading,
    Color accent,
    double direction,
  ) {
    final toast = widget.toast;
    final text = prismTextStyle(
      context,
      TextStyle(
        fontSize: 15,
        height: 1.25,
        fontWeight: FontWeight.w500,
        color: PrismTheme.colorsOf(context).label,
      ),
    );
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null && bounds.maxWidth >= 64) ...[
          IconTheme.merge(
            data: IconThemeData(size: 22, color: accent),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: bounds.maxWidth / 3),
              child: IgnorePointer(child: leading),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (toast.title case final title?) ...[
                Text(
                  title,
                  style: text
                      .copyWith(fontWeight: FontWeight.w600)
                      .merge(style.titleStyle),
                ),
                const SizedBox(height: 2),
              ],
              if (toast.richMessage case final rich?)
                DefaultTextStyle(
                  style: text.merge(style.textStyle),
                  child: IgnorePointer(child: rich),
                )
              else
                Text(toast.message, style: text.merge(style.textStyle)),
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
          ),
        ),
      ],
    );
    final available = math.max<double>(
      0,
      bounds.maxHeight - (toast.onAction == null ? 0 : 52),
    );
    return Semantics(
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
      child: _swipe(
        direction,
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: available),
          child: SingleChildScrollView(primary: false, child: row),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = _style.resolve(PrismColorResolver.of(context));
    final alignment = style.alignment ?? Alignment.bottomCenter;
    final direction = alignment.resolve(Directionality.of(context)).y < 0
        ? -1.0
        : 1.0;
    final toast = widget.toast;
    final colors = PrismTheme.colorsOf(context);
    final accent =
        style.accentColor ??
        switch (toast.kind) {
          PrismToastKind.success => colors.green,
          PrismToastKind.error => colors.red,
          PrismToastKind.warning => colors.orange,
          _ => PrismTheme.tintOf(context),
        };
    final leading =
        toast.leading ??
        switch (toast.kind) {
          PrismToastKind.plain => null,
          PrismToastKind.success => const Icon(
            CupertinoIcons.checkmark_circle_fill,
          ),
          PrismToastKind.info => const Icon(CupertinoIcons.info_circle_fill),
          PrismToastKind.warning => const Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
          ),
          PrismToastKind.error => const Icon(
            CupertinoIcons.exclamationmark_circle_fill,
          ),
          PrismToastKind.loading =>
            toast.progress == null
                ? CupertinoActivityIndicator(
                    color: accent,
                    animating: !_reduceMotion,
                  )
                : null,
        };
    final content = OverflowBar(
      spacing: 12,
      overflowSpacing: 8,
      overflowAlignment: OverflowBarAlignment.end,
      children: [
        LayoutBuilder(
          builder: (context, bounds) =>
              _message(context, style, bounds, leading, accent, direction),
        ),
        if (toast.onAction case final action?)
          PrismButton(
            label: toast.actionLabel,
            style: const PrismButtonStyle(
              variant: PrismButtonVariant.bordered,
              size: PrismControlSize.small,
            ).merge(style.actionStyle),
            onFocusChange: (focused) {
              _focused = focused;
              _schedule();
            },
            onPressed: () {
              if (widget.close(PrismToastClosedReason.action)) action();
            },
          ),
      ],
    );
    final surface = PrismSurface(
      glass: style.glass,
      optics: style.optics,
      blur: style.blur,
      shadow: style.shadow,
      shape: style.shape ?? const PrismShape.rect(cornerRadius: 22),
      child: Padding(
        padding:
            style.padding ??
            EdgeInsetsDirectional.fromSTEB(
              leading == null ? 18 : 13,
              toast.onAction == null ? 12 : 8,
              toast.onAction == null ? 18 : 8,
              toast.onAction == null ? 12 : 8,
            ),
        child: _reduceMotion
            ? content
            : AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: content,
              ),
      ),
    );
    return Padding(
      padding:
          style.margin ??
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: style.maxWidth ?? 440),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0, direction * .8),
              end: Offset.zero,
            ).animate(_presence),
            child: PrismPresence(
              progress: _presence,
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
            ),
          ),
        ),
      ),
    );
  }
}
