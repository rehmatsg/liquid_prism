import 'package:flutter/foundation.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_tab_section.dart';

/// Which tabs a person hid and how they ordered each section, by id.
@immutable
final class PrismTabCustomization with Diagnosticable {
  /// Creates a customization; the defaults hide nothing and keep every order.
  new({
    Set<String> hiddenTabs = const {},
    Map<String, List<String>> sectionOrder = const {},
  }) : hiddenTabs = Set.unmodifiable(hiddenTabs),
       sectionOrder = Map.unmodifiable({
         for (final MapEntry(:key, :value) in sectionOrder.entries)
           key: List<String>.unmodifiable(value),
       });

  /// Reads a value written by [toJson], ignoring entries it does not know.
  factory fromJson(Map<String, Object?> json) {
    final hidden = json['hiddenTabs'];
    final order = json['sectionOrder'];
    return PrismTabCustomization(
      hiddenTabs: {
        if (hidden is List)
          for (final id in hidden)
            if (id is String) id,
      },
      sectionOrder: {
        if (order is Map)
          for (final MapEntry(:key, :value) in order.entries)
            if (key is String && value is List)
              key: [
                for (final id in value)
                  if (id is String) id,
              ],
      },
    );
  }

  /// Format version that [toJson] writes.
  static const int version = 1;

  /// Ids of the tabs left out of the sidebar and the bar.
  final Set<String> hiddenTabs;

  /// Order of the tab ids inside each section, by section id.
  final Map<String, List<String>> sectionOrder;

  /// Returns a copy with the given fields replaced.
  PrismTabCustomization copyWith({
    Set<String>? hiddenTabs,
    Map<String, List<String>>? sectionOrder,
  }) => PrismTabCustomization(
    hiddenTabs: hiddenTabs ?? this.hiddenTabs,
    sectionOrder: sectionOrder ?? this.sectionOrder,
  );

  /// A JSON-compatible map with sorted keys, for the app to persist.
  Map<String, Object?> toJson() => {
    'version': version,
    'hiddenTabs': [...hiddenTabs]..sort(),
    'sectionOrder': {
      for (final key in [...sectionOrder.keys]..sort())
        key: [...sectionOrder[key]!],
    },
  };

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<String>('hiddenTabs', hiddenTabs))
      ..add(
        DiagnosticsProperty<Map<String, List<String>>>(
          'sectionOrder',
          sectionOrder,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTabCustomization &&
          setEquals(other.hiddenTabs, hiddenTabs) &&
          other.sectionOrder.length == sectionOrder.length &&
          sectionOrder.entries.every(
            (entry) => listEquals(other.sectionOrder[entry.key], entry.value),
          );

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(hiddenTabs),
    Object.hashAllUnordered([
      for (final MapEntry(:key, :value) in sectionOrder.entries)
        Object.hash(key, Object.hashAll(value)),
    ]),
  );
}

/// Holds the tab customization an app listens to and persists.
class PrismTabCustomizationController
    extends ValueNotifier<PrismTabCustomization> {
  /// Creates a controller starting from [value], or the default.
  new([PrismTabCustomization? value]) : super(value ?? PrismTabCustomization());

  /// Restores the default: every tab shown, every section in its order.
  void reset() => value = PrismTabCustomization();
}

@internal
bool isTabHidden(PrismTab tab, PrismTabCustomization? customization) =>
    customization != null &&
    tab.id != null &&
    customization.hiddenTabs.contains(tab.id);

@internal
List<int> sectionTabOrder(
  List<PrismTab> tabs,
  PrismTabSection section,
  PrismTabCustomization? customization,
) {
  final slots = [
    for (
      var index = section.start;
      index < section.start + section.count;
      index++
    )
      index,
  ];
  final stored = section.id == null
      ? null
      : customization?.sectionOrder[section.id];
  if (stored == null) return slots;
  final movable = <String, int>{
    for (final index in slots) ?tabs[index].id: index,
  };
  final moved = [
    for (final id in stored) ?movable.remove(id),
    ...movable.values,
  ];
  var next = 0;
  return [
    for (final index in slots)
      if (tabs[index].id == null) index else moved[next++],
  ];
}

@internal
typedef SidebarGroup = ({PrismTabSection section, List<int> tabs});

@internal
({List<int> loose, List<SidebarGroup> groups}) sidebarLayout(
  List<PrismTab> tabs,
  List<PrismTabSection> sections,
  PrismTabCustomization? customization,
) {
  final sorted = [...sections]..sort((a, b) => a.start.compareTo(b.start));
  final grouped = <int>{
    for (final section in sorted)
      for (var i = section.start; i < section.start + section.count; i++) i,
  };
  return (
    loose: [
      for (var index = 0; index < tabs.length; index++)
        if (!grouped.contains(index)) index,
    ],
    groups: [
      for (final section in sorted)
        (section: section, tabs: sectionTabOrder(tabs, section, customization)),
    ],
  );
}

@internal
List<int> tabBarOrder(
  List<PrismTab> tabs,
  List<PrismTabSection> sections,
  PrismTabCustomization customization,
) {
  final starts = {for (final section in sections) section.start: section};
  final ordered = <int>[];
  for (var index = 0; index < tabs.length; index++) {
    if (starts[index] case final section?) {
      ordered.addAll(sectionTabOrder(tabs, section, customization));
      index += section.count - 1;
    } else {
      ordered.add(index);
    }
  }
  final hidden = {
    for (final index in ordered)
      if (isTabHidden(tabs[index], customization)) index,
  };
  for (final index in ordered) {
    if (ordered.length - hidden.length >= 2) break;
    hidden.remove(index);
  }
  return [
    for (final index in ordered)
      if (!hidden.contains(index)) index,
  ];
}
