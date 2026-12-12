import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_badge.dart';

/// Special placement a tab can take in a `PrismTabBar`.
///
/// {@category Navigation & Chrome}
enum PrismTabRole {
  /// Draws the tab as a separate glass circle after the bar's housing.
  prominent,

  /// Marks the search destination; it takes the trailing circle while the
  /// bar is minimized or the scaffold has a `PrismTabBarSearch`.
  search,
}

/// When a scaffold's bottom tab bar collapses to its selected tab.
///
/// {@category Navigation & Chrome}
enum PrismTabBarMinimizeBehavior {
  /// Never collapses the bar.
  never,

  /// Collapses after 65 points of downward scroll in one drag.
  onScrollDown,

  /// Collapses after 65 points of upward scroll in one drag.
  onScrollUp,
}

/// A destination with a label, icons, and optional badge.
///
/// {@category Navigation & Chrome}
@immutable
final class PrismTab with Diagnosticable {
  /// Creates a destination descriptor.
  const new({
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.badge,
    this.role,
  });

  /// Accessible label, also displayed when an icon is omitted.
  final String label;

  /// Icon widget displayed for this action or destination.
  final Widget icon;

  /// Icon displayed for the selected destination; defaults to [icon].
  final Widget? selectedIcon;

  /// Optional status or count badge.
  final PrismBadge? badge;

  /// Special placement of this tab; null is an ordinary tab.
  final PrismTabRole? role;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('label', label))
      ..add(DiagnosticsProperty<Widget>('icon', icon))
      ..add(
        DiagnosticsProperty<Widget>(
          'selectedIcon',
          selectedIcon,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<PrismBadge>('badge', badge, defaultValue: null))
      ..add(EnumProperty<PrismTabRole>('role', role, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTab &&
          other.label == label &&
          other.icon == icon &&
          other.selectedIcon == selectedIcon &&
          other.badge == badge &&
          other.role == role;

  @override
  int get hashCode => Object.hash(label, icon, selectedIcon, badge, role);
}

@internal
bool prismMinimizedTrailing(List<PrismTab> tabs, int selectedIndex) {
  if (tabs.any((tab) => tab.role == PrismTabRole.prominent)) return true;
  final search = tabs.indexWhere((tab) => tab.role == PrismTabRole.search);
  return search >= 0 && search != selectedIndex;
}
