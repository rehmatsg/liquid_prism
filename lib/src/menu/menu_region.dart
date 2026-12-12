import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_anchor.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';

/// The gesture that opens a menu region.
///
/// {@category Menus}
enum PrismMenuTrigger {
  /// Opens the menu on a tap.
  tap,

  /// Opens the menu on a long press.
  longPress,
}

/// The attachment geometry used by a menu region.
///
/// {@category Menus}
enum PrismMenuAnchorMode {
  /// Anchors the menu at the last pointer position.
  tapPoint,

  /// Anchors the menu to the trigger bounds.
  triggerRect,
}

/// Opens a menu using a region gesture or an existing child handler.
///
/// {@category Menus}
final class PrismMenuRegion extends StatefulWidget {
  /// Makes a non-interactive [child] the trigger and one accessible element.
  const new({
    super.key,
    required this.menu,
    required this.child,
    this.trigger = .tap,
    this.anchor = .triggerRect,
    this.onSelected,
    this.focusNode,
    this.autofocus = false,
    this.onFocusChange,
    this.mouseCursor,
  }) : builder = null;

  /// Lets a control that owns its gesture, such as a button, call `show`.
  const new builder({
    super.key,
    required this.menu,
    required this.builder,
    this.trigger,
    this.anchor = .tapPoint,
    this.onSelected,
  }) : child = null,
       focusNode = null,
       autofocus = false,
       onFocusChange = null,
       mouseCursor = null;

  /// The menu presented by this region.
  final PrismMenu menu;

  /// The visual trigger used with the region gesture.
  final Widget? child;

  /// Builds a child that calls the supplied show callback itself.
  final Widget Function(BuildContext context, VoidCallback show)? builder;

  /// The gesture that opens the menu; a long press adds a show-menu action.
  ///
  /// With [builder], the control owns the gesture and this only describes it
  /// to assistive technology; leave it null while the control is disabled.
  final PrismMenuTrigger? trigger;

  /// The attachment mode for the presented menu.
  final PrismMenuAnchorMode anchor;

  /// Called after dismissal with the first selected value, or null.
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
  final void Function(Object? selected)? onSelected;

  /// Focus node of the [child] trigger, which keyboard activation opens.
  ///
  /// With [builder], the control focuses itself and these focus and cursor
  /// parameters are unused.
  final FocusNode? focusNode;

  /// Whether the [child] trigger requests focus on mount.
  final bool autofocus;

  /// Called when the [child] trigger's keyboard focus changes.
  final ValueChanged<bool>? onFocusChange;

  /// Pointer cursor over [child]; null defers to the region behind it.
  final MouseCursor? mouseCursor;

  /// Creates the menu region state.
  @override
  State<PrismMenuRegion> createState() => _PrismMenuRegionState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismMenu>('menu', menu))
      ..add(
        EnumProperty<PrismMenuTrigger>('trigger', trigger, defaultValue: null),
      )
      ..add(EnumProperty<PrismMenuAnchorMode>('anchor', anchor))
      ..add(
        ObjectFlagProperty<void Function(Object? selected)>.has(
          'onSelected',
          onSelected,
        ),
      )
      ..add(
        DiagnosticsProperty<FocusNode>(
          'focusNode',
          focusNode,
          defaultValue: null,
        ),
      )
      ..add(FlagProperty('autofocus', value: autofocus, ifTrue: 'autofocus'))
      ..add(
        ObjectFlagProperty<ValueChanged<bool>>.has(
          'onFocusChange',
          onFocusChange,
        ),
      )
      ..add(
        DiagnosticsProperty<MouseCursor>(
          'mouseCursor',
          mouseCursor,
          defaultValue: null,
        ),
      );
  }
}

class _PrismMenuRegionState extends State<PrismMenuRegion> {
  Offset? _lastPointer;

  void _recordPointer(PointerDownEvent event) {
    _lastPointer = event.position;
  }

  Future<void> _show() async {
    final anchor = switch (widget.anchor) {
      .tapPoint =>
        _lastPointer != null
            ? PrismMenuAnchor.point(_lastPointer!)
            : _rectAnchor(),
      .triggerRect => _rectAnchor(),
    };
    final selected = await PrismMenuEngine.instance.show(
      context: context,
      menu: widget.menu,
      anchor: anchor,
    );
    if (mounted) widget.onSelected?.call(selected);
  }

  @override
  void dispose() {
    PrismMenuEngine.instance.dismissFor(context);
    super.dispose();
  }

  PrismMenuAnchor _rectAnchor() {
    final bounds = globalBoundsOf(context);
    return bounds == null ? .point(_lastPointer ?? .zero) : .rect(bounds);
  }

  @override
  Widget build(BuildContext context) {
    final trigger = widget.trigger;
    final child = widget.child;
    final longPress = trigger == .longPress;
    var result = child == null
        ? widget.builder!(context, _show)
        : Semantics(
            button: trigger == .tap,
            child: FocusableActionDetector(
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              onFocusChange: widget.onFocusChange,
              mouseCursor: widget.mouseCursor ?? MouseCursor.defer,
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    _lastPointer = null;
                    unawaited(_show());
                    return null;
                  },
                ),
              },
              child: GestureDetector(
                behavior: .translucent,
                onTap: trigger == .tap ? _show : null,
                onLongPress: longPress ? _show : null,
                child: child,
              ),
            ),
          );
    if (longPress) {
      result = Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(
            label: PrismLocalizations.of(context).showMenuActionLabel,
          ): _show,
        },
        child: result,
      );
    }
    return Listener(
      onPointerDown: _recordPointer,
      child: child != null || longPress
          ? MergeSemantics(child: result)
          : result,
    );
  }
}
