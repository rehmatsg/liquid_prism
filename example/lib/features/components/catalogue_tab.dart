import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_scroll_view.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// The Components tab: every public component, searchable.
TabPage catalogueTab(BuildContext context, ScrollController controller) =>
    TabPage(
      title: 'Components',
      body: CatalogueList(controller: controller),
    );

/// Opens the catalogue page for [entry].
void openEntry(BuildContext context, ComponentEntry entry) {
  FocusManager.instance.primaryFocus?.unfocus();
  unawaited(
    Navigator.of(context).push<void>(
      CupertinoPageRoute(
        settings: RouteSettings(name: '/components/${entry.id}'),
        builder: entry.builder,
      ),
    ),
  );
}

/// The searchable list of catalogue pages, grouped by section.
class CatalogueList extends StatefulWidget {
  /// Creates the list.
  const new({super.key, this.controller});

  /// The tab's scroll controller.
  final ScrollController? controller;

  /// The key of the search field.
  static const searchKey = ValueKey('catalogue-search');

  @override
  State<CatalogueList> createState() => _CatalogueListState();
}

class _CatalogueListState extends State<CatalogueList> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return ListenableBuilder(
      listenable: _query,
      builder: (context, _) {
        final query = _query.text;
        final found = [
          for (final entry in catalogue)
            if (entry.matches(query)) entry,
        ];
        return PageScrollView(
          controller: widget.controller,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                Space.page,
                Space.xs,
                Space.page,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: PrismSearchField(
                  key: CatalogueList.searchKey,
                  controller: _query,
                  placeholder: 'Components and APIs',
                ),
              ),
            ),
            if (found.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.only(top: Space.xxl * 2),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    icon: CupertinoIcons.search,
                    title: 'No Components',
                    message:
                        'Nothing matches “${query.trim()}”. Try a '
                        'name like “slider” or an API like “PrismGroup”.',
                  ),
                ),
              )
            else
              SliverList.list(
                children: [
                  for (final group in ComponentGroup.values)
                    if (found.any((entry) => entry.group == group))
                      PrismFormSection(
                        header: Text(group.title),
                        children: [
                          for (final entry in found)
                            if (entry.group == group)
                              Semantics(
                                identifier: 'catalogue-${entry.id}',
                                child: LinkRow(
                                  key: ValueKey('catalogue-${entry.id}'),
                                  leading: SymbolTile(
                                    entry.icon,
                                    color: entry.color(colors),
                                  ),
                                  label: entry.title,
                                  subtitle: entry.summary,
                                  onTap: () => openEntry(context, entry),
                                ),
                              ),
                        ],
                      ),
                ],
              ),
          ],
        );
      },
    );
  }
}
