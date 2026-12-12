import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_localizations.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/navigation/navigation_history.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// A navigation capsule that pops the current route by default.
///
/// {@category Navigation & Chrome}
class PrismBackButton extends StatelessWidget {
  /// Creates a back or close navigation button.
  const new({
    super.key,
    this.close = false,
    this.icon,
    this.glyphId,
    this.label,
    this.onPressed,
    this.menu,
    this.onSelected,
    this.size = PrismToolbarSize.navigation,
    this.style,
  });

  /// Whether to display a close glyph instead of a back chevron.
  final bool close;

  /// Icon widget displayed for this action or destination.
  final Widget? icon;

  /// Optional route-flight identity for [icon], separate from its widget key.
  final Object? glyphId;

  /// Accessible name; null uses [PrismLocalizations] back or close label.
  final String? label;

  /// Callback override; null pops the nearest navigator.
  final VoidCallback? onPressed;

  /// Menu a long press opens; null lists the earlier pages of the navigator.
  final PrismMenu? menu;

  /// Receives the value of the item chosen from a custom [menu].
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
  final ValueChanged<Object?>? onSelected;

  /// Toolbar sizing preset.
  final PrismToolbarSize size;

  /// Local appearance overrides merged over the component theme.
  final PrismToolbarStyle? style;

  @override
  Widget build(BuildContext context) {
    final appearance =
        (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle()).merge(
          style,
        );
    final Widget glyph;
    if (close) {
      glyph = icon ?? PrismCloseGlyph(style: style);
    } else {
      final shift = appearance.backIconShift ?? .5;
      final mirrors = appearance.backIconMirrors ?? true;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      glyph = Transform.translate(
        offset: Offset(mirrors && rtl ? shift : -shift, 0),
        child: PrismToolbarFlightSymbol(
          glyphId: glyphId,
          child:
              icon ??
              appearance.backIcon ??
              const Icon(CupertinoIcons.chevron_back),
        ),
      );
    }
    final name =
        label ??
        (close
            ? PrismLocalizations.of(context).closeButtonLabel
            : PrismLocalizations.of(context).backButtonLabel);
    final pressed = onPressed ?? () => Navigator.of(context).maybePop();
    final route = ModalRoute.of(context);
    final menu =
        this.menu ??
        (close || route == null || appearance.showsBackHistory == false
            ? null
            : _history(route));
    return PrismToolbar.group(
      size: size,
      style: style,
      items: [
        if (menu == null)
          PrismToolbarItem(
            icon: glyph,
            glyphId: glyphId,
            label: name,
            onPressed: pressed,
          )
        else
          PrismToolbarItem.menu(
            icon: glyph,
            glyphId: glyphId,
            label: name,
            menu: menu,
            onSelected: this.menu == null ? null : onSelected,
            primaryAction: pressed,
          ),
      ],
    );
  }

  static PrismMenu? _history(ModalRoute<Object?> route) {
    final pages = PrismNavigationHistory.below(route);
    if (pages.isEmpty) return null;
    return PrismMenu(
      children: [
        for (final page in pages)
          PrismMenuAction<Object?>(
            title: page.title,
            onSelected: () => _popTo(route, page.route),
          ),
      ],
    );
  }

  static void _popTo(ModalRoute<Object?> from, Route<Object?> target) {
    final navigator = target.navigator;
    if (navigator == null || !target.isActive || !from.isActive) return;
    if (from.popDisposition == RoutePopDisposition.doNotPop) {
      navigator.maybePop();
      return;
    }
    navigator.popUntil((route) => route == target);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('close', value: close, ifTrue: 'close'))
      ..add(DiagnosticsProperty<Widget>('icon', icon, defaultValue: null))
      ..add(DiagnosticsProperty<Object>('glyphId', glyphId, defaultValue: null))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed))
      ..add(DiagnosticsProperty<PrismMenu>('menu', menu, defaultValue: null))
      ..add(
        ObjectFlagProperty<ValueChanged<Object?>>.has('onSelected', onSelected),
      )
      ..add(
        EnumProperty<PrismToolbarSize>(
          'size',
          size,
          defaultValue: PrismToolbarSize.navigation,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToolbarStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }
}
