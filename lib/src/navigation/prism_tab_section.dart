import 'package:flutter/foundation.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';

/// A titled run of consecutive tabs that the sidebar lists under a header.
@immutable
final class PrismTabSection with Diagnosticable {
  /// Creates a section of [count] tabs starting at index [start].
  const new({
    required this.title,
    required this.start,
    required this.count,
    this.id,
  }) : assert(start >= 0, 'start must not be negative.'),
       assert(count > 0, 'A section holds at least one tab.');

  /// Header text, also the header's accessible name.
  final String title;

  /// Index in `PrismTabBar.tabs` of the section's first tab.
  final int start;

  /// Number of consecutive tabs in the section.
  final int count;

  /// Stable identifier under which a customization stores the tab order.
  final String? id;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(IntProperty('start', start))
      ..add(IntProperty('count', count))
      ..add(StringProperty('id', id, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTabSection &&
          other.title == title &&
          other.start == start &&
          other.count == count &&
          other.id == id;

  @override
  int get hashCode => Object.hash(title, start, count, id);
}

@internal
bool debugCheckTabs(List<PrismTab> tabs, List<PrismTabSection> sections) {
  final sorted = [...sections]..sort((a, b) => a.start.compareTo(b.start));
  var end = 0;
  for (final section in sorted) {
    if (section.start + section.count > tabs.length) {
      throw FlutterError(
        'PrismTabSection "${section.title}" covers tabs ${section.start} to '
        '${section.start + section.count - 1}, but the tab bar has '
        '${tabs.length} tabs.',
      );
    }
    if (section.start < end) {
      throw FlutterError(
        'PrismTabSection "${section.title}" overlaps the section before it.',
      );
    }
    end = section.start + section.count;
  }
  final ids = <String>{};
  for (final id in [
    for (final tab in tabs) ?tab.id,
    for (final section in sections) ?section.id,
  ]) {
    if (!ids.add(id)) {
      throw FlutterError('The tab and section id "$id" is used twice.');
    }
  }
  return true;
}
