part of 'prism_toast.dart';

const _stackLayers = 2;

EdgeInsets _combineInsets(EdgeInsets a, EdgeInsets b) => EdgeInsets.fromLTRB(
  math.max(a.left, b.left),
  math.max(a.top, b.top),
  math.max(a.right, b.right),
  math.max(a.bottom, b.bottom),
);

EdgeInsets _systemInsets(BuildContext context) => _combineInsets(
  MediaQuery.paddingOf(context),
  MediaQuery.viewInsetsOf(context),
);

bool _largeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) > 21;

@internal
class ToastConstraints extends BoxConstraints {
  new(super.size, this.insets) : super.tight();
  final EdgeInsets insets;

  @override
  bool operator ==(Object other) =>
      other is ToastConstraints && other.insets == insets && super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, insets);
}

@internal
class ToastLayer extends StatefulWidget {
  new(PrismToastController controller, {this.insets = EdgeInsets.zero})
    : super(key: controller._key);

  final EdgeInsets insets;

  @override
  State<ToastLayer> createState() => _ToastLayerState();
}

class _ToastLayerState extends State<ToastLayer> {
  final _queue = <PrismToastHandle>[];
  final _observers = <Object, EdgeInsets>{};
  final _visible = <PrismToastHandle>{};
  PrismToastHandle? _acting;
  bool _expanded = false;
  Set<PrismToastHandle> _hidden = {};

  void _fit(Set<PrismToastHandle> hidden) {
    if (setEquals(hidden, _hidden)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _hidden = hidden);
    });
  }

  PrismToastStyle get _theme =>
      PrismTheme.of(context).toast ?? const PrismToastStyle();

  Iterable<PrismToastHandle> get _active => _queue.where((h) => h.isActive);

  PrismToastHandle? _find(Object id) =>
      _active.where((h) => h._id == id).firstOrNull;

  void _observe(Object key, EdgeInsets? insets) {
    if (!mounted || _observers[key] == insets) return;
    setState(() {
      if (insets == null) {
        _observers.remove(key);
      } else {
        _observers[key] = insets;
      }
    });
  }

  @override
  void dispose() {
    for (final handle in _queue) {
      handle._finish();
    }
    super.dispose();
  }

  PrismToastHandle _show(PrismToast toast, Object? id) {
    final acting = _acting;
    _acting = null;
    final existing = id == null ? null : _find(id);
    if (existing != null) return existing..update(toast);
    if (acting != null && _canReplace(acting, toast)) {
      final next = PrismToastHandle._(this, toast, id, replacing: acting);
      setState(() {
        _queue[_queue.indexOf(acting)] = next;
        _visible
          ..remove(acting)
          ..add(next);
        acting._finish(keepLayout: true);
      });
      return next;
    }
    final handle = PrismToastHandle._(this, toast, id);
    setState(() => _queue.add(handle));
    return handle;
  }

  bool _canReplace(PrismToastHandle acting, PrismToast next) {
    final theme = _theme;
    if (theme.layout == PrismToastLayout.queue && _queue.length > 1) {
      return false;
    }
    final direction = Directionality.of(context);
    final previous = theme.merge(acting._toast!.style);
    return previous._placement(direction) ==
        theme.merge(next.style)._placement(direction);
  }

  FutureOr<void> _act(PrismToastHandle handle, int revision) {
    if (handle._revision != revision) return null;
    final action = handle._toast?.onAction;
    if (action == null || !handle._close(PrismToastClosedReason.action)) {
      return null;
    }
    _acting = handle;
    try {
      return action();
    } finally {
      _acting = null;
    }
  }

  void _changed(PrismToastHandle handle) {
    if (handle._reason != null && !_visible.contains(handle)) {
      _remove(handle);
    } else {
      setState(() {});
    }
  }

  void _remove(PrismToastHandle handle) {
    if (!_queue.remove(handle)) return;
    _visible.remove(handle);
    _hidden.remove(handle);
    handle._finish();
    setState(() {
      if (_queue.length < 2) _expanded = false;
    });
  }

  void _clear() {
    for (final handle in _active.toList()) {
      handle.dismiss();
    }
  }

  List<_SlotData> _slots(PrismToastStyle theme, TextDirection direction) {
    final layout = theme.layout ?? PrismToastLayout.list;
    final limit = theme.maxVisible ?? 5;
    final slots = <_SlotData>[];
    final counts = <bool, int>{};
    final timed = <bool>{};
    final selected = <PrismToastHandle>{};
    if (layout == PrismToastLayout.queue) {
      selected.add(_queue.first);
    } else {
      final open = _active.toList();
      for (final handle in [
        ...open.where((h) => h._toast!._persistent),
        ...open.reversed.where((h) => !h._toast!._persistent),
      ]) {
        final toast = handle._toast!;
        final top = theme.merge(toast.style)._placement(direction).$1.y < 0;
        final count = counts[top] ?? 0;
        if (count < limit) {
          if (!toast._persistent) timed.add(top);
          selected.add(handle);
          counts[top] = count + 1;
        } else if (!toast._persistent && timed.contains(top)) {
          handle._reason = PrismToastClosedReason.overflow;
        }
      }
    }
    final depth = <bool, int>{};
    final shapes = <bool, PrismShape>{};
    final large = _largeText(context);
    final stacking = layout == PrismToastLayout.stack && !_expanded;
    for (final handle in _queue.reversed.toList()) {
      if (!selected.contains(handle)) {
        if (handle._reason == null) continue;
        if (!_visible.contains(handle)) {
          _queue.remove(handle);
          handle._finish();
          continue;
        }
      }
      final closed = handle._reason == null ? null : handle._slot;
      if (closed != null) {
        slots.add(closed);
        continue;
      }
      final toast = handle._toast!;
      final style = theme.merge(toast.style);
      final (alignment, margin) = style._placement(direction);
      final top = alignment.y < 0;
      final shape =
          style.shape ??
          (toast.title != null || toast.progress != null || large
              ? const PrismShape.rect(cornerRadius: 24)
              : PrismShape.capsule);
      final level = depth[top] ?? 0;
      if (level == 0) shapes[top] = shape;
      final slot = handle._slot = (
        handle: handle,
        style: style,
        alignment: alignment,
        margin: margin,
        depth: level,
        shape: stacking ? shapes[top]! : shape,
        expandable: stacking && level == 0 && (counts[top] ?? 0) > 1,
      );
      slots.add(slot);
      if (handle._reason == null) depth[top] = level + 1;
    }
    _visible
      ..clear()
      ..addAll(slots.map((s) => s.handle));
    return slots;
  }

  @override
  Widget build(BuildContext context) {
    if (_queue.isEmpty) return const SizedBox.shrink();
    final theme = _theme;
    final slots = _slots(theme, Directionality.of(context));
    final reduced = prismReducedMotionOf(context);
    if (theme.layout != PrismToastLayout.stack) _expanded = false;
    final stack = theme.layout == PrismToastLayout.stack && !_expanded;
    final observed = _observers.values.fold(EdgeInsets.zero, _combineInsets);
    return LayoutBuilder(
      builder: (context, constraints) {
        final base = constraints is ToastConstraints
            ? constraints.insets
            : widget.insets;
        final insets = _combineInsets(base, observed);
        final content = TweenAnimationBuilder<double>(
          tween: Tween(end: stack ? 1 : 0),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (context, overlap, _) => CustomMultiChildLayout(
            delegate: _ToastLayout(slots, stack, overlap, _fit),
            children: [
              for (final slot in slots.reversed)
                LayoutId(
                  key: ObjectKey(slot.handle._layout),
                  id: slot.handle,
                  child: LayoutBuilder(
                    builder: (context, bounds) =>
                        _card(slot, bounds as _ToastBounds, stack, overlap),
                  ),
                ),
            ],
          ),
        );
        return AnimatedPadding(
          padding: insets,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: content,
        );
      },
    );
  }

  void _expand() => setState(() => _expanded = true);

  Widget _card(
    _SlotData slot,
    _ToastBounds bounds,
    bool stack,
    double overlap,
  ) {
    final handle = slot.handle;
    final revision = handle._revision;
    final behind = stack && slot.depth > 0;
    final covered = slot.depth > _stackLayers && overlap == 1;
    final view = _ToastView(
      toast: handle._toast!,
      style: slot.style,
      shape: slot.shape,
      bounds: bounds,
      onExpand: slot.expandable ? _expand : null,
      front: slot.depth == 0,
      direction: slot.alignment.y < 0 ? -1 : 1,
      handle: handle,
      revision: revision,
      closing: handle._reason != null,
      close: (reason) => revision == handle._revision && handle._close(reason),
      onAction: () => _act(handle, revision),
      onExit: () => _remove(handle),
    );
    return TickerMode(
      enabled: !_hidden.contains(handle),
      child: Visibility(
        maintainSize: true,
        maintainState: true,
        maintainAnimation: true,
        visible: !covered && !_hidden.contains(handle),
        child: Stack(
          children: [
            if (behind)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _expand,
                  child: Semantics(
                    label: slot.handle._toast!.message,
                    button: true,
                  ),
                ),
              ),
            IgnorePointer(ignoring: behind, child: view),
          ],
        ),
      ),
    );
  }
}

extension on PrismToastStyle {
  (Alignment, EdgeInsets) _placement(TextDirection direction) => (
    (alignment ?? Alignment.bottomCenter).resolve(direction),
    (margin ?? const EdgeInsets.all(16)).resolve(direction),
  );

  double get _minHeight => minHeight ?? 48;
  double get _iconSize => iconSize ?? 24;
  SpringDescription get _enter =>
      (enterSpring ??
              const PrismSpring(
                response: Duration(milliseconds: 360),
                bounce: .22,
              ))
          .description;
  SpringDescription get _exit =>
      (exitSpring ??
              const PrismSpring(
                response: Duration(milliseconds: 260),
                bounce: 0,
              ))
          .description;
}

typedef _ToastAnchor = ({Rect rect, double progress});

typedef _SlotData = ({
  PrismToastHandle handle,
  PrismToastStyle style,
  Alignment alignment,
  EdgeInsets margin,
  int depth,
  PrismShape shape,
  bool expandable,
});

class _ToastBounds extends BoxConstraints {
  new(this.content, this.preview)
    : super(
        maxWidth: math.max(content.width, preview?.width ?? 0),
        maxHeight: math.max(content.height, preview?.height ?? 0),
      );

  final Size content;
  final Size? preview;

  @override
  bool operator ==(Object other) =>
      other is _ToastBounds &&
      content == other.content &&
      preview == other.preview;

  @override
  int get hashCode => Object.hash(content, preview);
}

class _ToastLayout extends MultiChildLayoutDelegate {
  new(this.slots, this.stack, this.overlap, this.onFit)
    : super(
        relayout: Listenable.merge([
          for (final slot in slots) slot.handle._layout,
        ]),
      );

  final List<_SlotData> slots;
  final bool stack;
  final double overlap;
  final ValueChanged<Set<PrismToastHandle>> onFit;

  @override
  void performLayout(Size size) {
    final offsets = <bool, double>{};
    final fronts = <bool, _ToastAnchor>{};
    final hidden = <PrismToastHandle>{};
    var occupied = 0.0;
    for (final slot in slots) {
      final top = slot.alignment.y < 0;
      final closing = slot.handle._reason != null;
      final front = closing
          ? slot.handle._anchor
          : slot.handle._anchor = slot.depth > 0 ? fronts[top] : null;
      final fold = front == null ? 0.0 : overlap;
      final margin = slot.margin;
      final available = margin.deflateSize(size);
      final content = Size(
        math.max(0, math.min(slot.style.maxWidth ?? 440, available.width)),
        math.max(0, available.height),
      );
      final preview = stack && front != null
          ? Size(
              front.rect.width * (1 - .12 * math.min(slot.depth, _stackLayers)),
              front.rect.height,
            )
          : null;
      final child = layoutChild(slot.handle, _ToastBounds(content, preview));
      final spacing = slot.style.spacing ?? 8;
      final gap = slot.depth > _stackLayers ? spacing * (1 - fold) : spacing;
      final height = child.height * (1 - fold);
      final extent = height + (occupied > 0 ? gap : 0);
      if (occupied > 0 && occupied + extent > available.height + .01) {
        hidden.add(slot.handle);
        positionChild(slot.handle, Offset(-size.width - child.width, 0));
        continue;
      }
      occupied += extent;
      final offset = offsets[top] ?? 0;
      final origin = slot.alignment.alongOffset(
        Offset(available.width - child.width, available.height - child.height),
      );
      final y = origin.dy - slot.alignment.y * offset;
      final natural = Offset(
        margin.left + origin.dx,
        margin.top + y.clamp(0, math.max(0, available.height - child.height)),
      );
      final motion = slot.handle._layout.value;
      if (slot.depth == 0 && !closing) {
        fronts[top] = (
          rect: natural & child,
          progress: motion.progress.clamp(0.0, 1.0),
        );
      }
      var position = natural;
      if (front != null && fold > 0) {
        final widthChange = (preview?.width ?? child.width) - child.width;
        final aligned = Offset(
          front.rect.center.dx -
              child.width / 2 +
              slot.alignment.x * widthChange / 2,
          top
              ? front.rect.top + offset
              : front.rect.bottom - child.height - offset,
        );
        position = Offset.lerp(natural, aligned, fold * front.progress)!;
      }
      positionChild(slot.handle, position.translate(0, motion.offset));
      offsets[top] =
          offset + (child.height * (1 - overlap) + gap) * motion.progress;
    }
    onFit(hidden);
  }

  @override
  bool shouldRelayout(_ToastLayout oldDelegate) =>
      oldDelegate.slots != slots ||
      oldDelegate.stack != stack ||
      oldDelegate.overlap != overlap;
}
