import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Tells a search bar how far its page has scrolled and where it sticks.
@internal
class SearchBarPin extends InheritedWidget {
  const new({
    super.key,
    required this.offset,
    required this.sticksAt,
    required this.gutter,
    required this.onSearching,
    required super.child,
  });

  final ValueListenable<double> offset;

  /// Scroll offset that takes the large title away; 0 without one.
  final double sticksAt;

  /// Side margin of the page's titles.
  final double gutter;

  /// Tells the scaffold when a search starts and ends in the given bar.
  final void Function(Object bar, {required bool searching}) onSearching;

  /// Whether content is under the bar.
  bool get stuck => offset.value > 0 && offset.value >= sticksAt;

  static SearchBarPin? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchBarPin>();

  @override
  bool updateShouldNotify(SearchBarPin oldWidget) =>
      offset != oldWidget.offset ||
      sticksAt != oldWidget.sticksAt ||
      gutter != oldWidget.gutter ||
      onSearching != oldWidget.onSearching;
}

/// Makes a field a plain fill that turns to glass with [progress].
@internal
class SearchBarGlass extends InheritedWidget {
  const new({
    super.key,
    required this.progress,
    required this.height,
    required this.onEngaged,
    required this.textScaler,
    required super.child,
  });

  final Animation<double> progress;

  /// Height the field keeps at any text size.
  final double height;

  /// Called when the field starts and ends searching: it starts on focus, and
  /// goes on without the keyboard until its text is gone.
  final ValueChanged<bool> onEngaged;

  /// The page's text size, for what the field shows outside the bar.
  final TextScaler textScaler;

  static SearchBarGlass? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SearchBarGlass>();

  @override
  bool updateShouldNotify(SearchBarGlass oldWidget) =>
      progress != oldWidget.progress ||
      height != oldWidget.height ||
      textScaler != oldWidget.textScaler;
}
