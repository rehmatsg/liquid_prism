import 'package:cupertino_ui/cupertino_ui.dart' show InheritedCupertinoTheme;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Theme, ThemeData;

final _belowMaterialTheme = Expando<bool>();

/// The ambient Material theme whose extensions theme Prism, if any.
///
/// Null outside a Cupertino theme or above every Material [Theme]; a context
/// that gets one rebuilds when the Material theme changes.
@internal
ThemeData? prismMaterialThemeOf(BuildContext context) {
  final cupertino = context
      .getInheritedWidgetOfExactType<InheritedCupertinoTheme>();
  if (cupertino == null) return null;
  final themed = _belowMaterialTheme[cupertino] ??=
      context.findAncestorWidgetOfExactType<Theme>() != null;
  return themed ? Theme.of(context) : null;
}
