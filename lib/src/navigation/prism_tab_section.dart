import 'package:flutter/foundation.dart';

/// A titled run of consecutive tabs that the sidebar lists under a header.
@immutable
final class PrismTabSection with Diagnosticable {
  /// Creates a section of [count] tabs starting at index [start].
  const new({required this.title, required this.start, required this.count})
    : assert(start >= 0, 'start must not be negative.'),
      assert(count > 0, 'A section holds at least one tab.');

  /// Header text, also the header's accessible name.
  final String title;

  /// Index in `PrismTabBar.tabs` of the section's first tab.
  final int start;

  /// Number of consecutive tabs in the section.
  final int count;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(IntProperty('start', start))
      ..add(IntProperty('count', count));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTabSection &&
          other.title == title &&
          other.start == start &&
          other.count == count;

  @override
  int get hashCode => Object.hash(title, start, count);
}

@internal
bool debugCheckTabSections(int tabCount, List<PrismTabSection> sections) {
  final sorted = [...sections]..sort((a, b) => a.start.compareTo(b.start));
  var end = 0;
  for (final section in sorted) {
    if (section.start + section.count > tabCount) {
      throw FlutterError(
        'PrismTabSection "${section.title}" covers tabs ${section.start} to '
        '${section.start + section.count - 1}, but the tab bar has '
        '$tabCount tabs.',
      );
    }
    if (section.start < end) {
      throw FlutterError(
        'PrismTabSection "${section.title}" overlaps the section before it.',
      );
    }
    end = section.start + section.count;
  }
  return true;
}

@internal
typedef SidebarGroup = ({PrismTabSection section, List<int> tabs});

@internal
({List<int> loose, List<SidebarGroup> groups}) sidebarLayout(
  int tabCount,
  List<PrismTabSection> sections,
) {
  final sorted = [...sections]..sort((a, b) => a.start.compareTo(b.start));
  final grouped = <int>{
    for (final section in sorted)
      for (
        var index = section.start;
        index < section.start + section.count;
        index++
      )
        index,
  };
  return (
    loose: [
      for (var index = 0; index < tabCount; index++)
        if (!grouped.contains(index)) index,
    ],
    groups: [
      for (final section in sorted)
        (
          section: section,
          tabs: [
            for (var i = section.start; i < section.start + section.count; i++)
              i,
          ],
        ),
    ],
  );
}
