import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_search.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/search.dart';

/// The Components tab: every public component, searchable.
TabPage catalogueTab(
  BuildContext context,
  ScrollController controller,
  TextEditingController query,
) => TabPage(
  title: const Text('Components'),
  search: PrismSearchBar(
    field: PrismSearchField(
      key: CatalogueList.searchKey,
      controller: query,
      placeholder: 'Components and APIs',
      autocorrect: false,
      style: showcaseSearchStyle,
    ),
  ),
  body: CatalogueList(controller: controller, query: query),
);

/// The searchable list of catalogue pages, grouped by section.
class CatalogueList extends StatelessWidget {
  /// Creates the list.
  const new({super.key, required this.query, this.controller});

  /// The tab's scroll controller.
  final ScrollController? controller;

  /// The search text; empty shows every page.
  final TextEditingController query;

  /// The key of the search field.
  static const ValueKey<String> searchKey = ValueKey('components-search');

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: query,
    builder: (context, _) {
      final text = query.text.trim();
      final found = searchCatalogue(text);
      Widget row(ComponentEntry entry) => Semantics(
        identifier: 'catalogue-${entry.id}',
        child: EntryRow(key: ValueKey('catalogue-${entry.id}'), entry: entry),
      );
      return PageScrollView(
        controller: controller,
        slivers: [
          if (found.isEmpty)
            SliverEmptyState(
              child: EmptyState(
                icon: CupertinoIcons.search,
                title: 'No Components',
                message:
                    'Nothing matches “$text”. Try a '
                    'name like “slider” or an API like “PrismGroup”.',
              ),
            )
          else
            SliverList.list(
              children: [
                if (text.isNotEmpty)
                  PrismFormSection(children: found.map(row).toList())
                else
                  for (final group in ComponentGroup.values)
                    PrismFormSection(
                      header: Text(group.title),
                      children: [
                        for (final entry in found)
                          if (entry.group == group) row(entry),
                      ],
                    ),
              ],
            ),
        ],
      );
    },
  );
}
