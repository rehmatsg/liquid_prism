part of 'prism_toast.dart';

class _ToastContent extends StatelessWidget {
  const new({
    required this.toast,
    required this.style,
    required this.dark,
    required this.animate,
    required this.handle,
    required this.onAction,
    required this.onDismiss,
    required this.onTap,
  });

  final PrismToast toast;
  final PrismToastStyle style;
  final bool dark;
  final bool animate;
  final PrismToastHandle handle;
  final FutureOr<void> Function() onAction;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  Widget _actionButton(PrismButtonStyle? override, Color label) {
    final tint = override?.tintColor ?? label;
    final light = tint.computeLuminance() > .18;
    final inline = override?.variant == null && override?.glass == null;
    final filled = inline || override?.variant == PrismButtonVariant.prominent;
    final foreground = light
        ? const Color(0xff131317)
        : const Color(0xffffffff);
    final buttonStyle = PrismButtonStyle(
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
      label: toast.actionLabel,
      style: inline
          ? buttonStyle.copyWith(padding: EdgeInsets.zero)
          : buttonStyle,
      onPressed: onAction,
      child: inline
          ? DecoratedBox(
              decoration: ShapeDecoration(
                shape: (buttonStyle.shape ?? PrismShape.capsule).border(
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
                  minWidth: buttonStyle.minimumSize!.width,
                  minHeight: buttonStyle.minimumSize!.height,
                ),
                child: Padding(
                  padding: buttonStyle.padding!,
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      toast.actionLabel!,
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

  @override
  Widget build(BuildContext context) {
    final colors = PrismTheme.colorsOf(context);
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
          PrismToastKind.warning || PrismToastKind.offline => colors.orange,
          PrismToastKind.pending =>
            style.backgroundColor == null
                ? colors.secondaryLabel
                : label.withValues(alpha: .7),
          PrismToastKind.secure => colors.blue,
          PrismToastKind.loading => label,
          _ => PrismTheme.tintOf(context),
        };
    final leading =
        toast.leading ??
        switch (toast.kind) {
          PrismToastKind.plain => null,
          PrismToastKind.loading =>
            toast.progress == null
                ? _Ring(color: accent, animate: animate)
                : null,
          _ => _StatusSymbol(kind: toast.kind, animate: animate),
        };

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
    if (toast.builder case final builder?) {
      return Semantics(
        container: true,
        explicitChildNodes: true,
        liveRegion: true,
        label: toast.message,
        onDismiss: toast.dismissible ? onDismiss : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: style.minHeight ?? 48),
          child: Padding(
            padding:
                style.padding ??
                const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: IconTheme.merge(
              data: IconThemeData(color: accent, size: style.iconSize ?? 24),
              child: DefaultTextStyle(
                style: text.merge(style.textStyle),
                child: Builder(builder: (context) => builder(context, handle)),
              ),
            ),
          ),
        ),
      );
    }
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
            onDismiss: toast.dismissible ? onDismiss : null,
            onTap: onTap,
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
    final (icon, disc) = switch (kind) {
      PrismToastKind.success => (CupertinoIcons.checkmark_circle_fill, true),
      PrismToastKind.info => (CupertinoIcons.info_circle_fill, true),
      PrismToastKind.error => (
        CupertinoIcons.exclamationmark_circle_fill,
        true,
      ),
      PrismToastKind.warning => (
        CupertinoIcons.exclamationmark_triangle_fill,
        false,
      ),
      PrismToastKind.offline => (CupertinoIcons.wifi_slash, false),
      PrismToastKind.pending => (CupertinoIcons.clock_fill, false),
      PrismToastKind.secure => (CupertinoIcons.lock_shield_fill, false),
      PrismToastKind.plain ||
      PrismToastKind.loading => throw StateError('No status symbol for $kind'),
    };
    final size = theme.size!;
    final color = theme.color!;
    final circular = disc && color.a == 1;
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
    return _symbolEntrance(symbol, animate: animate);
  }
}

Widget _symbolEntrance(Widget symbol, {required bool animate}) {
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
