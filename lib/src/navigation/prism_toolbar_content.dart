import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/controls/prism_button_style.dart';
import 'package:liquid_prism/src/controls/prism_tip_anchor.dart'
    show PrismTipPresentation;
import 'package:liquid_prism/src/core/prism_badge.dart';
import 'package:liquid_prism/src/menu/menu.dart';
import 'package:liquid_prism/src/menu/menu_elements.dart';
import 'package:liquid_prism/src/navigation/label_width.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/toolbar_route_transition.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:liquid_prism/src/theme/typography.dart';

/// Scaffold region occupied by toolbar content.
///
/// {@category Navigation & Chrome}
enum PrismToolbarPlacement {
  /// Uses the default scaffold placement.
  automatic,

  /// Places content at the top leading edge.
  topLeading,

  /// Places content at the top trailing edge.
  topTrailing,

  /// Places content in the principal title region.
  principal,

  /// Places content at the bottom leading edge.
  bottomLeading,

  /// Places content in the bottom center region.
  bottom,

  /// Places content at the bottom trailing edge.
  bottomTrailing,
}

/// Axes a toolbar item supports when system chrome becomes a rail.
///
/// {@category Navigation & Chrome}
enum PrismToolbarAxisBehavior {
  /// Chooses axis support from the item content.
  automatic,

  /// Keeps the item in horizontal chrome.
  horizontalOnly,

  /// Prefers a vertical rail for the item.
  verticalPreferred,
}

/// When a toolbar item moves into its toolbar's overflow menu.
///
/// A scaffold's toolbars fold what they have no room for. In an iPhone Duo's
/// rail, items at the bottom fold before those at the top.
///
/// {@category Navigation & Chrome}
@immutable
final class PrismToolbarOverflow with Diagnosticable {
  /// Folds when room runs out; lower priorities fold first, ties from the end.
  const new priority(int this.priority) : _always = false;

  const new _(this._always) : priority = null;

  /// Folds at the default priority, 0, when room runs out.
  static const automatic = PrismToolbarOverflow.priority(0);

  /// Stays in the bar; a toolbar that still cannot fit scrolls.
  static const never = PrismToolbarOverflow._(false);

  /// Appears only in the overflow menu, never in the bar.
  static const always = PrismToolbarOverflow._(true);

  /// Fold order when room runs out; null for [never] and [always].
  final int? priority;
  final bool _always;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('priority', priority, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('always', _always));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToolbarOverflow &&
          other.priority == priority &&
          other._always == _always;

  @override
  int get hashCode => Object.hash(priority, _always);
}

@internal
enum PrismToolbarSurface { shared, prominent, none }

/// Typed content placed in a toolbar or scaffold region.
///
/// {@category Navigation & Chrome}
@immutable
sealed class PrismToolbarContent with Diagnosticable {
  /// Creates content with an optional identity and scaffold placement.
  const new({this.key, this.placement = PrismToolbarPlacement.automatic});

  /// Identity used to preserve content across updates.
  final Key? key;

  /// Scaffold region that receives this content.
  final PrismToolbarPlacement placement;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Key>('key', key, defaultValue: null))
      ..add(
        EnumProperty<PrismToolbarPlacement>(
          'placement',
          placement,
          defaultValue: PrismToolbarPlacement.automatic,
        ),
      );
  }
}

/// An action, native menu, or custom widget in a toolbar.
///
/// {@category Navigation & Chrome}
final class PrismToolbarItem extends PrismToolbarContent {
  /// Creates a toolbar action.
  const new({
    required this.label,
    required this.onPressed,
    Widget? icon,
    this.glyphId,
    super.key,
    super.placement,
    this.role,
    this.selected = false,
    this.prominent = false,
    this.sharedBackground = true,
    this.foregroundColor,
    this.badge,
    this.tip,
    this.extent,
    this.axisBehavior = PrismToolbarAxisBehavior.automatic,
    this.overflow = PrismToolbarOverflow.automatic,
  }) : icon = icon ?? (role == PrismButtonRole.close ? _closeGlyph : null),
       menu = null,
       onSelected = null,
       _menuEnabled = false,
       child = null,
       assert(extent == null || extent >= 36, 'extent must be >= 36.');

  /// Creates a toolbar item that opens a native menu, or runs [primaryAction].
  ///
  /// With a [primaryAction], a tap runs it and a long press opens the menu.
  const new menu({
    required this.label,
    required PrismMenu this.menu,
    Widget? icon,
    this.glyphId,
    this.onSelected,
    VoidCallback? primaryAction,
    bool enabled = true,
    super.key,
    super.placement,
    this.role,
    this.selected = false,
    this.prominent = false,
    this.sharedBackground = true,
    this.foregroundColor,
    this.badge,
    this.tip,
    this.extent,
    this.axisBehavior = PrismToolbarAxisBehavior.automatic,
    this.overflow = PrismToolbarOverflow.automatic,
  }) : icon = icon ?? (role == PrismButtonRole.close ? _closeGlyph : null),
       onPressed = primaryAction,
       _menuEnabled = enabled,
       child = null,
       assert(extent == null || extent >= 36, 'extent must be >= 36.');

  /// Uses the custom widget's own gestures and semantics.
  const new custom({
    required Widget this.child,
    this.extent,
    super.key,
    super.placement,
    this.axisBehavior = PrismToolbarAxisBehavior.automatic,
  }) : label = '',
       icon = null,
       glyphId = null,
       onPressed = null,
       menu = null,
       onSelected = null,
       _menuEnabled = false,
       role = null,
       selected = false,
       prominent = false,
       sharedBackground = true,
       foregroundColor = null,
       badge = null,
       tip = null,
       overflow = PrismToolbarOverflow.never,
       assert(extent == null || extent >= 0, 'extent must be >= 0.');

  static const _closeGlyph = PrismCloseGlyph();

  /// Optional action icon; an omitted icon displays the label.
  final Widget? icon;

  /// Optional route-flight identity for [icon], separate from its widget key.
  ///
  /// Lets a stateful custom glyph declare what it shows for route flights
  /// without changing its widget key and remounting on in-place updates.
  final Object? glyphId;

  /// Custom content that retains its own gestures and semantics.
  final Widget? child;

  /// Accessible label, also displayed when an icon is omitted.
  final String label;

  /// Tap action, or a menu item's primary action; null disables an action.
  final FutureOr<void> Function()? onPressed;

  /// What this action does; sets its default look and glyph.
  ///
  /// [PrismButtonRole.confirm] gives the item the [prominent] look.
  final PrismButtonRole? role;

  /// Whether this action reports selected semantics.
  final bool selected;

  /// Whether this action stands alone in a capsule of tinted glass.
  ///
  /// A look, independent of [role]: a prominent destructive item tints red.
  final bool prominent;

  /// Whether this action sits on glass; false stands it alone without glass.
  final bool sharedBackground;

  /// Optional foreground color for this item.
  final Color? foregroundColor;

  /// Optional status or count badge.
  final PrismBadge? badge;

  /// Tip pointing at the item while it is in the bar, not in the overflow menu.
  final PrismTipPresentation? tip;

  /// Native menu presented when this item is activated.
  final PrismMenu? menu;

  /// Callback receiving the selected native menu value.
  ///
  /// The value is `Object?` by design: a menu mixes action value types.
  final ValueChanged<Object?>? onSelected;
  final bool _menuEnabled;

  /// Whether the action or native menu can be activated.
  @internal
  bool get isEnabled => menu == null ? onPressed != null : _menuEnabled;

  /// The glass drawn by this item's capsule.
  @internal
  PrismToolbarSurface get surface => !sharedBackground
      ? PrismToolbarSurface.none
      : prominent || role == PrismButtonRole.confirm
      ? PrismToolbarSurface.prominent
      : PrismToolbarSurface.shared;

  /// Whether this item takes a capsule of its own.
  @internal
  bool get standsAlone => surface != PrismToolbarSurface.shared;

  /// Identity that matches this item across updates: its key, else its label.
  @internal
  Key get identity => key ?? ValueKey<String>(label);

  /// The row this item becomes in an overflow menu.
  ///
  /// An enabled native menu becomes a submenu whose selections reach
  /// [onSelected] through [prismToolbarOverflowSelected].
  @internal
  PrismMenuElement get overflowElement {
    final menu = this.menu;
    final destructive = role == PrismButtonRole.destructive;
    if (menu == null || !_menuEnabled) {
      return PrismMenuAction<Object?>(
        title: label,
        state: selected ? .on : .off,
        destructive: destructive,
        enabled: isEnabled,
        onSelected: onPressed,
      );
    }
    return PrismSubmenu(
      title: label,
      icon: menu.image,
      destructive: destructive,
      preferredElementSize: menu.preferredElementSize,
      children: [
        for (final child in menu.children)
          child.mapValues((value) => _OverflowSelection(this, value)),
      ],
    );
  }

  /// Main-axis extent; null uses the native item measurement.
  final double? extent;

  /// Axes this item supports in adaptive system chrome.
  final PrismToolbarAxisBehavior axisBehavior;

  /// When this item moves into the toolbar's overflow menu.
  final PrismToolbarOverflow overflow;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Widget>('icon', icon, defaultValue: null))
      ..add(DiagnosticsProperty<Object>('glyphId', glyphId, defaultValue: null))
      ..add(DiagnosticsProperty<Widget>('child', child, defaultValue: null))
      ..add(StringProperty('label', label))
      ..add(
        ObjectFlagProperty<FutureOr<void> Function()>.has(
          'onPressed',
          onPressed,
        ),
      )
      ..add(EnumProperty<PrismButtonRole>('role', role, defaultValue: null))
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(FlagProperty('prominent', value: prominent, ifTrue: 'prominent'))
      ..add(
        DiagnosticsProperty<bool>(
          'sharedBackground',
          sharedBackground,
          defaultValue: true,
        ),
      )
      ..add(
        ColorProperty('foregroundColor', foregroundColor, defaultValue: null),
      )
      ..add(DiagnosticsProperty<PrismBadge>('badge', badge, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismTipPresentation>(
          'tip',
          tip,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismMenu>('menu', menu, defaultValue: null))
      ..add(
        ObjectFlagProperty<ValueChanged<Object?>>.has('onSelected', onSelected),
      )
      ..add(
        FlagProperty('menuEnabled', value: _menuEnabled, ifTrue: 'menuEnabled'),
      )
      ..add(DiagnosticsProperty<double>('extent', extent, defaultValue: null))
      ..add(
        EnumProperty<PrismToolbarAxisBehavior>(
          'axisBehavior',
          axisBehavior,
          defaultValue: PrismToolbarAxisBehavior.automatic,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismToolbarOverflow>(
          'overflow',
          overflow,
          defaultValue: PrismToolbarOverflow.automatic,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToolbarItem &&
          other.key == key &&
          other.placement == placement &&
          other.icon == icon &&
          other.child == child &&
          other.label == label &&
          other.onPressed == onPressed &&
          other.role == role &&
          other.selected == selected &&
          other.prominent == prominent &&
          other.sharedBackground == sharedBackground &&
          other.foregroundColor == foregroundColor &&
          other.badge == badge &&
          other.tip == tip &&
          other.menu == menu &&
          other.onSelected == onSelected &&
          other._menuEnabled == _menuEnabled &&
          other.extent == extent &&
          other.axisBehavior == axisBehavior &&
          other.overflow == overflow;

  @override
  int get hashCode => Object.hashAll([
    key,
    placement,
    icon,
    child,
    label,
    onPressed,
    role,
    selected,
    prominent,
    sharedBackground,
    foregroundColor,
    badge,
    tip,
    menu,
    onSelected,
    _menuEnabled,
    extent,
    axisBehavior,
    overflow,
  ]);
}

final class _OverflowSelection {
  const new(this.item, this.value);

  final PrismToolbarItem item;
  final Object? value;
}

/// Delivers an overflow menu result to the folded item that produced it.
@internal
void prismToolbarOverflowSelected(Object? selected) {
  if (selected case _OverflowSelection(:final item, :final value)) {
    item.onSelected?.call(value);
  }
}

/// Moves [fold] and [PrismToolbarOverflow.always] items into an overflow item.
///
/// The overflow item ends the content and lists folded items in content
/// order, then those folded [elsewhere], then [menu]. It takes a place in a
/// shared capsule that ends the content if it [joins], and its own otherwise.
/// Content without anything to list comes back unchanged.
@internal
List<PrismToolbarContent> prismToolbarOverflow(
  List<PrismToolbarContent> content, {
  required String label,
  Widget? icon,
  Set<PrismToolbarItem> fold = const {},
  List<PrismToolbarItem> elsewhere = const [],
  List<PrismMenuElement> menu = const [],
  bool joins = false,
}) {
  bool folds(PrismToolbarItem item) =>
      item.overflow == PrismToolbarOverflow.always || fold.contains(item);
  final folded = <PrismToolbarItem>[];
  final result = <PrismToolbarContent>[];
  for (final entry in content) {
    switch (entry) {
      case PrismToolbarItem() when folds(entry):
        folded.add(entry);
      case PrismToolbarGroup(:final items) when items.any(folds):
        folded.addAll(items.where(folds));
        result.add(
          _withItems(entry, [
            for (final item in items)
              if (!folds(item)) item,
          ]),
        );
      default:
        result.add(entry);
    }
  }
  folded.addAll(elsewhere);
  if (folded.isEmpty && menu.isEmpty) return content;
  final more = PrismToolbarItem.menu(
    key: _overflowKey,
    label: label,
    icon: icon ?? const _OverflowGlyph(),
    overflow: PrismToolbarOverflow.never,
    menu: PrismMenu(
      children: [for (final item in folded) item.overflowElement, ...menu],
    ),
    onSelected: prismToolbarOverflowSelected,
  );
  if (result.lastOrNull case final PrismToolbarGroup group
      when joins && group.items.isNotEmpty && !group.items.last.standsAlone) {
    result.last = _withItems(group, [...group.items, more]);
    return result;
  }
  return [...result, more];
}

PrismToolbarGroup _withItems(
  PrismToolbarGroup group,
  List<PrismToolbarItem> items,
) => PrismToolbarGroup(
  key: group.key,
  style: group.style,
  placement: group.placement,
  items: items,
);

const _overflowKey = ValueKey<Type>(_OverflowGlyph);

/// Every item of [content] in order, inside a group or not.
@internal
Iterable<PrismToolbarItem> prismToolbarItemsOf(
  List<PrismToolbarContent> content,
) => content.expand(
  (entry) => switch (entry) {
    PrismToolbarItem() => [entry],
    PrismToolbarGroup(:final items) => items,
    PrismToolbarSpacer() => const [],
  },
);

/// Items in the order they fold when room runs out.
///
/// Lower priorities fold first; equal priorities fold from the end.
/// [PrismToolbarOverflow.never], [PrismToolbarOverflow.always] and custom
/// items never take part.
@internal
List<PrismToolbarItem> prismToolbarFoldOrder(
  List<PrismToolbarContent> content,
) {
  final items =
      prismToolbarItemsOf(content).indexed
          .where((entry) => entry.$2.overflow.priority != null)
          .toList()
        ..sort((a, b) {
          final order = a.$2.overflow.priority!.compareTo(
            b.$2.overflow.priority!,
          );
          return order != 0 ? order : b.$1.compareTo(a.$1);
        });
  return [for (final (_, item) in items) item];
}

class _OverflowGlyph extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    final dot = size * .16;
    return Semantics(
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: theme.color,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ordered items sharing one animated glass capsule.
///
/// {@category Navigation & Chrome}
final class PrismToolbarGroup extends PrismToolbarContent {
  /// Creates a capsule content group, including an initially empty group.
  const new({required this.items, this.style, super.key, super.placement});

  /// Ordered items sharing the capsule.
  final List<PrismToolbarItem> items;

  /// Local appearance overrides merged over the component theme.
  final PrismToolbarStyle? style;

  /// The glass drawn by this group's capsule.
  @internal
  PrismToolbarSurface get surface =>
      items.length == 1 ? items.single.surface : PrismToolbarSurface.shared;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<PrismToolbarItem>('items', items))
      ..add(
        DiagnosticsProperty<PrismToolbarStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToolbarGroup &&
          other.key == key &&
          other.placement == placement &&
          listEquals(other.items, items) &&
          other.style == style;

  @override
  int get hashCode =>
      Object.hashAll([key, placement, Object.hashAll(items), style]);
}

/// Fixed or flexible space between toolbar capsules.
///
/// {@category Navigation & Chrome}
final class PrismToolbarSpacer extends PrismToolbarContent {
  /// Creates a fixed break between capsules.
  const new fixed(double this.extent, {super.key, super.placement})
    : flex = 1,
      assert(extent >= 0, 'extent must be >= 0.');

  /// Creates flexible space on a bounded main axis.
  const new flexible({this.flex = 1, super.key, super.placement})
    : extent = null,
      assert(flex > 0, 'flex must be > 0.');

  /// Fixed spacer extent, or null for flexible space.
  final double? extent;

  /// Flexible spacer weight.
  final int flex;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('extent', extent, defaultValue: null))
      ..add(IntProperty('flex', flex));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismToolbarSpacer &&
          other.key == key &&
          other.placement == placement &&
          other.extent == extent &&
          other.flex == flex;

  @override
  int get hashCode => Object.hashAll([key, placement, extent, flex]);
}

@internal
List<PrismToolbarContent> prismToolbarSegments(
  List<PrismToolbarContent> content,
) {
  final result = <PrismToolbarContent>[];
  List<PrismToolbarItem>? shared;
  void place(PrismToolbarItem item, [PrismToolbarGroup? owner]) {
    final key = owner != null && identical(item, owner.items.first)
        ? owner.key
        : null;
    final capsule = item.standsAlone ? null : shared;
    if (capsule != null) {
      capsule.add(item);
      return;
    }
    final items = [item];
    shared = item.standsAlone ? null : items;
    result.add(
      PrismToolbarGroup(
        key: key,
        items: items,
        style: owner?.style,
        placement: owner?.placement ?? PrismToolbarPlacement.automatic,
      ),
    );
  }

  for (final entry in content) {
    switch (entry) {
      case PrismToolbarItem(child: null):
        place(entry);
      case PrismToolbarGroup(:final items) when items.isNotEmpty:
        shared = null;
        for (final item in items) {
          place(item, entry);
        }
        shared = null;
      default:
        shared = null;
        result.add(entry);
    }
  }
  return result;
}

@internal
List<PrismToolbarContent> prismToolbarAt(
  List<PrismToolbarContent> content,
  PrismToolbarPlacement placement,
) => [
  for (final entry in content)
    if (entry.placement == placement ||
        (placement == PrismToolbarPlacement.topTrailing &&
            entry.placement == PrismToolbarPlacement.automatic))
      entry,
];

@internal
class PrismCloseGlyph extends StatelessWidget {
  const new({super.key, this.style});

  final PrismToolbarStyle? style;

  @override
  Widget build(BuildContext context) => PrismToolbarFlightSymbol(
    child:
        prismToolbarAppearance(context, style).closeIcon ??
        const Icon(CupertinoIcons.xmark),
  );
}

@internal
TextStyle prismToolbarTextStyle(
  BuildContext context,
  PrismToolbarStyle style,
) => prismTextStyle(
  context,
  const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
).merge(style.textStyle);

/// Sizes of a capsule in [style], native ones for [size] where it has none.
@internal
({double height, double inset, double spacing}) prismToolbarCapsuleSizes(
  PrismToolbarStyle style, {
  PrismToolbarSize? size,
}) {
  final navigation = (size ?? style.size) == PrismToolbarSize.navigation;
  return (
    height:
        style.height ??
        (navigation ? prismNavigationToolbarHeight : prismBottomToolbarHeight),
    inset: style.inset ?? (navigation ? 4 : 5),
    spacing: style.spacing ?? (navigation ? 16 : 14),
  );
}

/// Main-axis extent of a shared glyph item and the minimum of a label item.
@internal
const double prismToolbarItemExtentMin = 38;

@internal
double prismToolbarItemExtent(
  BuildContext context,
  PrismToolbarItem item,
  PrismToolbarStyle style, {
  required bool lone,
  required double height,
  required double inset,
  required bool vertical,
}) {
  if (item.extent != null) return item.extent!;
  if (item.icon != null || item.child != null || vertical) {
    return lone
        ? math.max<double>(height - inset * 2, 0)
        : prismToolbarItemExtentMin;
  }
  return math.max<double>(
    prismToolbarItemExtentMin,
    prismLabelWidth(
          context,
          item.label,
          prismToolbarTextStyle(context, style),
        ) +
        16,
  );
}

bool _isVertical(PrismToolbarContent entry) => switch (entry) {
  PrismToolbarItem(:final axisBehavior) => switch (axisBehavior) {
    PrismToolbarAxisBehavior.horizontalOnly => false,
    PrismToolbarAxisBehavior.verticalPreferred => true,
    PrismToolbarAxisBehavior.automatic =>
      entry.icon != null && entry.child == null,
  },
  PrismToolbarGroup(:final items) => items.every(_isVertical),
  PrismToolbarSpacer() => true,
};

@internal
({List<PrismToolbarContent> vertical, List<PrismToolbarContent> horizontal})
prismToolbarSplitByAxis(List<PrismToolbarContent> content) {
  final vertical = <PrismToolbarContent>[];
  final horizontal = <PrismToolbarContent>[];
  for (final entry in content) {
    if (entry is PrismToolbarSpacer) {
      if (entry.extent != null) vertical.add(entry);
    } else if (_isVertical(entry)) {
      vertical.add(entry);
    } else {
      horizontal.add(entry);
    }
  }
  return (vertical: vertical, horizontal: horizontal);
}

@internal
List<PrismToolbarContent> prismBottomToolbarContent(
  List<PrismToolbarContent> content,
) {
  final leading = prismToolbarAt(content, PrismToolbarPlacement.bottomLeading);
  final center = prismToolbarAt(content, PrismToolbarPlacement.bottom);
  final trailing = prismToolbarAt(
    content,
    PrismToolbarPlacement.bottomTrailing,
  );
  if (leading.isEmpty && center.isEmpty && trailing.isEmpty) return const [];
  return [
    ...leading,
    if (center.isNotEmpty || trailing.isNotEmpty)
      const PrismToolbarSpacer.flexible(),
    ...center,
    if (center.isNotEmpty || leading.isNotEmpty)
      const PrismToolbarSpacer.flexible(),
    ...trailing,
  ];
}

@internal
int prismToolbarItemCount(List<PrismToolbarContent> content) =>
    prismToolbarItemsOf(content).length;

@internal
bool prismToolbarHasContent(List<PrismToolbarContent> content) =>
    prismToolbarItemsOf(content).isNotEmpty;

/// The toolbar theme with [style] merged over it.
@internal
PrismToolbarStyle prismToolbarAppearance(
  BuildContext context,
  PrismToolbarStyle? style,
) => (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle()).merge(style);

@internal
PrismToolbarStyle prismToolbarStyleFor(
  BuildContext context,
  PrismToolbarSize size, {
  bool compactRail = false,
  bool duoRow = false,
}) =>
    (compactRail
            ? prismCompactRailToolbar
            : duoRow
            ? prismDuoRowToolbar
            : const PrismToolbarStyle())
        .merge(PrismToolbarStyle(size: size))
        .merge(PrismTheme.of(context).toolbar);

/// Sizes of a rail's toolbars in a window of compact height.
@internal
const prismCompactRailToolbar = PrismToolbarStyle(height: 44, inset: 3);

/// Spacing of the top toolbar in an open iPhone Duo's horizontal bar.
@internal
const prismDuoRowToolbar = PrismToolbarStyle(inset: 4, spacing: 16);
