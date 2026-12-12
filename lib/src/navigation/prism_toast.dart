import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoIcons,
        CupertinoLinearActivityIndicator;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_toast_style.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

part 'toast_view.dart';

/// Default leading treatment for a toast.
enum PrismToastKind {
  /// A message without an icon.
  plain,

  /// A completed operation.
  success,

  /// An informational update.
  info,

  /// A condition that needs attention.
  warning,

  /// An unsuccessful operation.
  error,

  /// An operation in progress, persistent until updated or dismissed.
  loading,
}

/// A transient message presented by a [PrismToastController].
@immutable
final class PrismToast with Diagnosticable {
  /// Creates a message with an optional title, leading widget and action.
  const new(
    this.message, {
    this.title,
    this.richMessage,
    this.kind = PrismToastKind.plain,
    this.leading,
    this.progress,
    this.actionLabel,
    this.onAction,
    this.duration = const Duration(seconds: 3),
    this.dismissible = true,
    this.style,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'Provide both actionLabel and onAction.',
       ),
       assert(
         progress == null || (progress >= 0 && progress <= 1),
         'Progress must be between 0 and 1.',
       );

  /// The message shown and announced to assistive technology.
  final String message;

  /// Optional headline above the message.
  final String? title;

  /// Display-only content with [message] as its accessible description.
  final Widget? richMessage;

  /// Sets the default icon and accent.
  final PrismToastKind kind;

  /// Decorative leading widget in place of the default icon or spinner.
  final Widget? leading;

  /// Fraction complete from 0 to 1, keeping the toast visible until updated.
  final double? progress;

  /// Text for the inline action, paired with [onAction].
  final String? actionLabel;

  /// Called once when the action dismisses the toast.
  final VoidCallback? onAction;

  /// Time after entry before dismissal, null for persistent messages.
  final Duration? duration;

  /// Whether a swipe or an accessibility dismiss action can close this toast.
  final bool dismissible;

  /// Overrides the host's themed appearance and placement.
  final PrismToastStyle? style;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('message', message))
      ..add(StringProperty('title', title, defaultValue: null))
      ..add(
        DiagnosticsProperty<Widget>(
          'richMessage',
          richMessage,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<PrismToastKind>(
          'kind',
          kind,
          defaultValue: PrismToastKind.plain,
        ),
      )
      ..add(DiagnosticsProperty<Widget>('leading', leading, defaultValue: null))
      ..add(DoubleProperty('progress', progress, defaultValue: null))
      ..add(StringProperty('actionLabel', actionLabel, defaultValue: null))
      ..add(ObjectFlagProperty<VoidCallback>.has('onAction', onAction))
      ..add(
        DiagnosticsProperty<Duration>(
          'duration',
          duration,
          defaultValue: const Duration(seconds: 3),
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'dismissible',
          dismissible,
          defaultValue: true,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToastStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToast &&
          other.message == message &&
          other.title == title &&
          other.richMessage == richMessage &&
          other.kind == kind &&
          other.leading == leading &&
          other.progress == progress &&
          other.actionLabel == actionLabel &&
          other.onAction == onAction &&
          other.duration == duration &&
          other.dismissible == dismissible &&
          other.style == style;

  @override
  int get hashCode => Object.hash(
    message,
    title,
    richMessage,
    kind,
    leading,
    progress,
    actionLabel,
    onAction,
    duration,
    dismissible,
    style,
  );
}

/// How a toast left its host.
enum PrismToastClosedReason {
  /// Its display duration elapsed.
  timeout,

  /// The user selected the action.
  action,

  /// The user swiped or used the accessibility dismiss action.
  dismissed,

  /// The handle or controller dismissed the toast.
  removed,

  /// The host was disposed or changed controllers.
  detached,
}

/// A live reference to one visible or queued toast.
final class PrismToastHandle with Diagnosticable {
  new _(this._owner, this._toast, this._id);

  _ToastLayerState? _owner;
  PrismToast? _toast;
  final Object? _id;
  final _closed = Completer<PrismToastClosedReason>();
  PrismToastClosedReason? _reason;
  int _revision = 0;

  /// Completes once, including when the host goes away.
  Future<PrismToastClosedReason> get closed => _closed.future;

  /// Replaces the content in place and restarts its timeout if visible.
  void update(PrismToast toast) {
    if (_owner == null || _reason != null) return;
    _toast = toast;
    _revision++;
    _owner!._changed(this);
  }

  /// Dismisses this toast without affecting any later message.
  void dismiss() => _close(PrismToastClosedReason.removed);

  bool _close(PrismToastClosedReason reason) {
    if (_owner == null || _reason != null) return false;
    _reason = reason;
    _owner!._changed(this);
    return true;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Object>('id', _id, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('closed', _closed.isCompleted))
      ..add(
        EnumProperty<PrismToastClosedReason>(
          'reason',
          _reason,
          defaultValue: null,
        ),
      );
  }

  void _finish() {
    _owner = null;
    _toast = null;
    _closed.complete(_reason ?? PrismToastClosedReason.detached);
  }
}

/// Presents one toast at a time in the nearest scaffold or [PrismToastHost].
final class PrismToastController with Diagnosticable {
  final _key = GlobalKey<_ToastLayerState>();

  _ToastLayerState? get _layer => _key.currentState;

  /// Returns the closest controller in the widget tree, if any.
  static PrismToastController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ToastScope>()?.controller;

  /// Gets the controller below a PrismScaffold or [PrismToastHost].
  static PrismToastController of(BuildContext context) =>
      maybeOf(context) ??
      (throw FlutterError(
        'Use a context below a PrismScaffold or PrismToastHost.',
      ));

  /// Whether a host is available to present messages.
  bool get isAttached => _layer != null;

  /// Queues [toast] or updates a message with the same non-null [id].
  PrismToastHandle show(PrismToast toast, {Object? id}) {
    final layer = _layer;
    if (layer == null) {
      throw StateError(
        'Attach this controller to a PrismScaffold or PrismToastHost '
        'before showing a toast.',
      );
    }
    return layer._show(toast, id);
  }

  /// Dismisses the current toast and removes all pending messages.
  void clear() => _layer?._clear();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Key>('key', _key, level: DiagnosticLevel.fine))
      ..add(DiagnosticsProperty<bool>('isAttached', isAttached))
      ..add(IntProperty('count', _layer?._queue.length ?? 0));
  }
}

/// Adds a page-local toast queue to a bounded layout such as a Scaffold body.
class PrismToastHost extends StatefulWidget {
  /// Hosts toasts over [child] within the safe area and above the keyboard.
  const new({super.key, required this.child, this.controller});

  /// Optional controller for calls from outside [child].
  final PrismToastController? controller;

  /// The page beneath the toasts.
  final Widget child;

  @override
  State<PrismToastHost> createState() => _PrismToastHostState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<PrismToastController>(
        'controller',
        controller,
        defaultValue: null,
      ),
    );
  }
}

class _PrismToastHostState extends State<PrismToastHost> {
  late final _controller = PrismToastController();

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final controller = widget.controller ?? _controller;
    return ToastScope(
      controller: controller,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          Padding(
            padding: padding.copyWith(
              bottom: math.max(
                padding.bottom,
                MediaQuery.viewInsetsOf(context).bottom,
              ),
            ),
            child: ToastLayer(controller),
          ),
        ],
      ),
    );
  }
}

@internal
class ToastScope extends InheritedWidget {
  const new({super.key, required this.controller, required super.child});

  final PrismToastController controller;

  @override
  bool updateShouldNotify(ToastScope oldWidget) =>
      oldWidget.controller != controller;
}

@internal
class ToastLayer extends StatefulWidget {
  new(PrismToastController controller) : super(key: controller._key);

  @override
  State<ToastLayer> createState() => _ToastLayerState();
}

class _ToastLayerState extends State<ToastLayer> {
  final _queue = <PrismToastHandle>[];

  @override
  void dispose() {
    for (final handle in _queue) {
      handle._finish();
    }
    super.dispose();
  }

  PrismToastHandle _show(PrismToast toast, Object? id) {
    if (id != null) {
      for (final handle in _queue) {
        if (handle._id == id && handle._reason == null) {
          return handle..update(toast);
        }
      }
    }
    final handle = PrismToastHandle._(this, toast, id);
    _queue.add(handle);
    if (_queue.length == 1) setState(() {});
    return handle;
  }

  void _changed(PrismToastHandle handle) {
    if (_queue.first == handle) {
      setState(() {});
    } else if (handle._reason != null) {
      _queue.remove(handle);
      handle._finish();
    }
  }

  void _remove(PrismToastHandle handle) {
    if (!_queue.remove(handle)) return;
    handle._finish();
    setState(() {});
  }

  void _clear() {
    while (_queue.length > 1) {
      _queue.removeLast()
        .._reason = PrismToastClosedReason.removed
        .._finish();
    }
    _queue.firstOrNull?.dismiss();
  }

  @override
  Widget build(BuildContext context) {
    if (_queue.isEmpty) return const SizedBox.shrink();
    final current = _queue.first;
    final revision = current._revision;
    return _ToastView(
      key: ObjectKey(current),
      toast: current._toast!,
      revision: revision,
      closing: current._reason != null,
      close: (reason) =>
          current._revision == revision && current._close(reason),
      onExit: () => _remove(current),
    );
  }
}
