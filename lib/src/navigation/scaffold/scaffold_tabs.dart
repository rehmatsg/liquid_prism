part of 'prism_scaffold.dart';

final class _HostedTab {
  PrismScaffold? page;
  bool settled = false;
  double headerExtent = 0;
  double barHidden = 0;
  bool barRevealed = false;
  bool tabBarMinimized = false;
  final reselection = PrismTabReselection();
  final refresh = GlobalKey<PrismRefreshLayerState>();
  final source = GlobalKey<_PrismScrollSourceState>();
  final displacement = ValueNotifier<double>(0);
  final primary = ScrollController();
  ScrollController? pagePrimary;

  ScrollController get statusBarTarget => pagePrimary ?? primary;

  void dispose() {
    reselection.dispose();
    displacement.dispose();
    primary.dispose();
  }
}

class _TabSlot extends InheritedWidget {
  const new({
    required this.host,
    required this.index,
    required this.route,
    required super.child,
  });

  final _PrismScaffoldState host;
  final int index;
  final ModalRoute<Object?>? route;

  @override
  bool updateShouldNotify(_TabSlot old) =>
      host != old.host || index != old.index || route != old.route;
}
