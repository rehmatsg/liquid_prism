import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/refresh_pages.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/showcase_route.dart';

/// Pull to refresh: from a pull or from code, succeeding or failing.
class RefreshDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<RefreshDemo> createState() => _RefreshDemoState();
}

class _RefreshDemoState extends State<RefreshDemo> {
  final _refresh = PrismRefreshController();
  bool _fail = false;
  int _count = 0;

  static const _window = Size(360, 420);

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  Future<bool> _reload() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted || _fail) return false;
    setState(() => _count++);
    return true;
  }

  void _open(Widget page) =>
      Navigator.of(context)
          .push<void>(showcaseRoute(context, builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'refresh',
      wallpaper: 5,
      previewHeight: 320,
      preview: SizedBox(
        height: 280,
        child: PreviewWindow(
          size: _window,
          child: PrismScaffold(
            key: const ValueKey('refresh-preview'),
            automaticallyImplyLeading: false,
            backgroundColor: colors.groupedBackground,
            title: const Text('Inbox'),
            onRefresh: _reload,
            refreshController: _refresh,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(Space.l),
                sliver: SliverList.builder(
                  itemCount: 8,
                  itemBuilder: (context, index) => Container(
                    height: 52,
                    margin: const EdgeInsets.only(bottom: Space.s),
                    padding: const EdgeInsets.symmetric(horizontal: Space.l),
                    alignment: AlignmentDirectional.centerStart,
                    decoration: ShapeDecoration(
                      color: colors.cell,
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      index == 0 && _count > 0
                          ? 'Refreshed $_count×'
                          : 'Message ${index + 1}',
                      style: AppText.body.copyWith(color: colors.label),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      sections: [
        PrismFormSection(
          header: const Text('Options'),
          footer: const Text(
            'Pull the preview down, or start a refresh from code. A future '
            'that completes with false ends without the check.',
          ),
          children: [
            PrismFormRow(
              key: const ValueKey('refresh-now'),
              label: Text(
                'Refresh Now',
                style: TextStyle(color: PrismTheme.tintOf(context)),
              ),
              onTap: _refresh.refresh,
            ),
            SwitchRow(
              label: 'Make Refreshes Fail',
              value: _fail,
              onChanged: (value) => setState(() => _fail = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Full pages'),
          children: [
            LinkRow(
              key: const ValueKey('open-refresh-feed'),
              label: 'Inbox',
              subtitle: 'Compact or large title, slow and failing refreshes',
              onTap: () => _open(const RefreshFeedPage()),
            ),
            LinkRow(
              key: const ValueKey('open-refresh-island'),
              label: 'From the Dynamic Island',
              subtitle: 'A large title: the drop leaves the island or notch',
              onTap: () => _open(const RefreshFeedPage(compact: false)),
            ),
            LinkRow(
              key: const ValueKey('open-refresh-gallery'),
              label: 'Refresh a Body',
              subtitle: 'Your own scroll view, over dark content',
              onTap: () => _open(const RefreshGalleryPage()),
            ),
          ],
        ),
      ],
    );
  }
}
