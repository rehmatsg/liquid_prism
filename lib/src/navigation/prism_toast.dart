import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons, CupertinoLinearActivityIndicator;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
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

part 'toast_content.dart';
part 'toast_layer.dart';
part 'toast_preset.dart';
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

  /// The device or service is offline.
  offline,

  /// Work is waiting to start.
  pending,

  /// A privacy or security confirmation.
  secure,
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
    bool? dismissible,
    this.tapToDismiss = false,
    this.onTap,
    this.style,
  }) : builder = null,
       dismissible =
           dismissible ?? (kind != PrismToastKind.loading && progress == null),
       assert(
         (actionLabel == null) == (onAction == null),
         'Provide both actionLabel and onAction.',
       ),
       assert(
         progress == null || (progress >= 0 && progress <= 1),
         'Progress must be between 0 and 1.',
       );

  /// Shows custom controls and announces [message]. Persists by default.
  const new custom(
    this.message, {
    required Widget Function(BuildContext, PrismToastHandle) this.builder,
    this.duration,
    this.dismissible = true,
    this.style,
  }) : title = null,
       richMessage = null,
       kind = PrismToastKind.plain,
       leading = null,
       progress = null,
       actionLabel = null,
       onAction = null,
       tapToDismiss = false,
       onTap = null;

  /// The announcement and, for standard toasts, the displayed message.
  final String message;

  /// Replaces the standard row and receives the handle for this toast only.
  final Widget Function(BuildContext context, PrismToastHandle handle)? builder;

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
  final FutureOr<void> Function()? onAction;

  /// Time after entry before dismissal, null for persistent messages.
  final Duration? duration;

  /// Allows user dismissal, off by default during loading or progress.
  final bool dismissible;

  /// Whether tapping the message dismisses it when [dismissible] is true.
  final bool tapToDismiss;

  /// Called when the message itself is tapped, independently of [onAction].
  final VoidCallback? onTap;

  bool get _persistent =>
      duration == null || kind == PrismToastKind.loading || progress != null;

  /// Overrides the host's themed appearance and placement.
  final PrismToastStyle? style;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('message', message))
      ..add(
        ObjectFlagProperty<Widget Function(BuildContext, PrismToastHandle)>.has(
          'builder',
          builder,
        ),
      )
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
      ..add(
        ObjectFlagProperty<FutureOr<void> Function()>.has('onAction', onAction),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onTap', onTap))
      ..add(
        DiagnosticsProperty<bool>(
          'tapToDismiss',
          tapToDismiss,
          defaultValue: false,
        ),
      )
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
          other.builder == builder &&
          other.title == title &&
          other.richMessage == richMessage &&
          other.kind == kind &&
          other.leading == leading &&
          other.progress == progress &&
          other.actionLabel == actionLabel &&
          other.onAction == onAction &&
          other.duration == duration &&
          other.onTap == onTap &&
          other.tapToDismiss == tapToDismiss &&
          other.dismissible == dismissible &&
          other.style == style;

  @override
  int get hashCode => Object.hash(
    message,
    builder,
    title,
    richMessage,
    kind,
    leading,
    progress,
    actionLabel,
    onAction,
    duration,
    dismissible,
    onTap,
    tapToDismiss,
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

  /// A newer message needed its slot in a full list.
  overflow,

  /// The host was disposed or changed controllers.
  detached,
}

/// A live reference to one visible or queued toast.
final class PrismToastHandle with Diagnosticable {
  new _(this._owner, this._toast, this._id, {PrismToastHandle? replacing})
    : _layout =
          replacing?._layout ?? ValueNotifier((progress: 0.0, offset: 0.0));

  _ToastLayerState? _owner;
  PrismToast? _toast;
  final Object? _id;
  final ValueNotifier<({double progress, double offset})> _layout;
  final _closed = Completer<PrismToastClosedReason>();
  PrismToastClosedReason? _reason;
  int _revision = 0;
  _SlotData? _slot;
  _ToastAnchor? _anchor;

  /// Completes once, including when the host goes away.
  Future<PrismToastClosedReason> get closed => _closed.future;

  /// Whether this message can still be updated, including while queued.
  bool get isActive => _owner != null && _reason == null;

  /// Replaces the content in place and restarts its timeout if visible.
  void update(PrismToast toast) {
    if (!isActive) return;
    _toast = toast;
    _revision++;
    _owner!._changed(this);
  }

  /// Dismisses this toast without affecting any later message.
  void dismiss() => _close(PrismToastClosedReason.removed);

  bool _close(PrismToastClosedReason reason) {
    if (!isActive) return false;
    _reason = reason;
    _owner!._changed(this);
    return true;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Object>('id', _id, defaultValue: null))
      ..add(
        DiagnosticsProperty(
          'layout',
          _layout.value,
          level: DiagnosticLevel.fine,
        ),
      )
      ..add(DiagnosticsProperty<bool>('closed', _closed.isCompleted))
      ..add(
        EnumProperty<PrismToastClosedReason>(
          'reason',
          _reason,
          defaultValue: null,
        ),
      );
  }

  void _finish({bool keepLayout = false}) {
    _owner = null;
    _toast = null;
    if (!keepLayout) _layout.dispose();
    _closed.complete(_reason ?? PrismToastClosedReason.detached);
  }
}

/// Presents toasts in the nearest scaffold or [PrismToastHost].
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

  /// Number of open messages, including those waiting for a slot.
  int get activeCount => _layer?._active.length ?? 0;

  /// Identifiers of open messages in order, excluding anonymous ones.
  List<Object> get activeIds => List.unmodifiable([
    for (final handle in _layer?._active ?? const <PrismToastHandle>[])
      ?handle._id,
  ]);

  /// Dismisses the open message with this identifier, if present.
  void dismiss(Object id) => _layer?._find(id)?.dismiss();

  /// Shows [toast] or updates a message with the same non-null [id].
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

  /// Replaces a protected loading capsule with the task result or error.
  Future<T> showTask<T>({
    required String message,
    required Future<T> Function() task,
    required PrismToast Function(T value) onSuccess,
    required PrismToast Function(Object error) onFailure,
    Object? id,
    PrismToastStyle? style,
  }) async {
    if (!isAttached) return await task();
    final handle = show(
      PrismToast(
        message,
        kind: PrismToastKind.loading,
        dismissible: false,
        style: style,
      ),
      id: id,
    );
    final revision = handle._revision;
    bool current() => handle.isActive && handle._revision == revision;
    final T value;
    try {
      value = await task();
    } on Object catch (error) {
      if (current()) handle.update(onFailure(error));
      rethrow;
    }
    if (current()) handle.update(onSuccess(value));
    return value;
  }

  /// Dismisses all visible and pending messages.
  void clear() => _layer?._clear();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Key>('key', _key, level: DiagnosticLevel.fine))
      ..add(DiagnosticsProperty<bool>('isAttached', isAttached))
      ..add(IntProperty('activeCount', activeCount))
      ..add(IterableProperty<Object>('activeIds', activeIds));
  }
}

/// Adds a page-local toast host to a bounded layout such as a Scaffold body.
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
          ToastLayer(
            controller,
            insets: _combineInsets(padding, MediaQuery.viewInsetsOf(context)),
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

/// Reports descendant safe-area changes to the nearest toast host.
class PrismToastSafeArea extends StatefulWidget {
  /// Observes media padding and the keyboard unless [insets] is set.
  const new({super.key, required this.child, this.insets});

  /// Minimum clearances from the host edges, including any system insets.
  final EdgeInsetsGeometry? insets;

  /// Content in the region being observed.
  final Widget child;

  @override
  State<PrismToastSafeArea> createState() => _PrismToastSafeAreaState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<EdgeInsetsGeometry>(
        'insets',
        insets,
        defaultValue: null,
      ),
    );
  }
}

class _PrismToastSafeAreaState extends State<PrismToastSafeArea> {
  _ToastLayerState? _host;

  @override
  void dispose() {
    final host = _host;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => host?._observe(this, null),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = PrismToastController.of(context);
    final enabled =
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    final insets =
        widget.insets?.resolve(Directionality.of(context)) ??
        _combineInsets(
          MediaQuery.paddingOf(context),
          MediaQuery.viewInsetsOf(context),
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final host = controller._layer;
      if (_host != host) _host?._observe(this, null);
      _host = host;
      host?._observe(this, enabled ? insets : null);
    });
    return widget.child;
  }
}
