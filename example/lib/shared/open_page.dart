import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// Pushes [page] with the package's page transition.
Future<void> openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(PrismPageRoute(builder: (_) => page));
