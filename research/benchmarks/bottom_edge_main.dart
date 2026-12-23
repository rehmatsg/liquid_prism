import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'fixture_app.dart';

final List<String> _scene = () {
  final file = File('${Directory.systemTemp.path}/bottom_edge');
  return file.existsSync()
      ? file.readAsStringSync().trim().split('-')
      : const ['two', 'rows', 'mid', 'light'];
}();

/// Flutter twin of `BottomFixture` in
/// `research/probes/native_scroll_edge_probe`: the same content under the same
/// bottom bar. The app's `tmp/bottom_edge` file picks the scene as
/// `<bar>-<content>-<at>-<mode>`, with the values of the native arguments.
Future<void> main() => runFixture(
  const _BottomEdge(),
  brightness: _scene[3] == 'dark' ? Brightness.dark : Brightness.light,
);

class _BottomEdge extends StatefulWidget {
  const _BottomEdge();

  @override
  State<_BottomEdge> createState() => _BottomEdgeState();
}

class _BottomEdgeState extends State<_BottomEdge> {
  final _bar = _scene[0];
  final _content = _scene[1];
  final _at = _scene[2];
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 700), () {
      if (_at == 'mid') _scroll.jumpTo(900);
      if (_at == 'end') _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static void _noop() {}

  @override
  Widget build(BuildContext context) => PrismScaffold(
    title: const Text('Edge'),
    scrollEdgeStyle: const PrismScrollEdgeStyle(
      variant: PrismScrollEdgeVariant.soft,
    ),
    scrollController: _scroll,
    tabBar: _bar == 'tabs'
        ? PrismTabBar(
            selectedIndex: 0,
            onSelected: (_) {},
            tabs: const [
              PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house_fill)),
              PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
              PrismTab(label: 'More', icon: Icon(CupertinoIcons.ellipsis)),
            ],
          )
        : null,
    bottomBar: _bar == 'field'
        ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: PrismSearchField(autofocus: true),
          )
        : _bar == 'tallBar'
        ? const SizedBox(
            height: 140,
            child: Center(
              child: PrismButton(
                label: 'Accessory',
                onPressed: _noop,
                child: Text('Accessory'),
              ),
            ),
          )
        : null,
    toolbar: [
      if (_bar == 'two')
        const PrismToolbarItem(
          icon: Icon(CupertinoIcons.folder),
          label: 'Folder',
          placement: PrismToolbarPlacement.bottomLeading,
          onPressed: _noop,
        ),
      if (_bar == 'two' || _bar == 'one')
        const PrismToolbarItem(
          icon: Icon(CupertinoIcons.square_pencil),
          label: 'Compose',
          placement: PrismToolbarPlacement.bottomTrailing,
          onPressed: _noop,
        ),
    ],
    slivers: [
      if (_content == 'rows')
        SliverList.list(children: [for (var i = 0; i < 40; i++) _Row(i)])
      else
        SliverToBoxAdapter(
          child: SizedBox(
            height: 3000,
            child: CustomPaint(painter: _Fill(stripes: _content == 'stripes')),
          ),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row(this.index);

  final int index;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 64,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: HSVColor.fromAHSV(1, index * 29 % 360, .6, .9).toColor(),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Row $index',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

class _Fill extends CustomPainter {
  const _Fill({required this.stripes});

  final bool stripes;

  @override
  void paint(Canvas canvas, Size size) {
    final black = Paint()..color = const Color(0xFF000000);
    if (!stripes) {
      canvas.drawRect(Offset.zero & size, black);
      return;
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), black);
    }
  }

  @override
  bool shouldRepaint(_Fill oldDelegate) => stripes != oldDelegate.stripes;
}
