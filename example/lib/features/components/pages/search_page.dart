import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_tab.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/empty_state.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/symbol_tile.dart';

/// A search screen: a plain field under the large title that turns to glass
/// when it sticks or is tapped, with suggestions, and results in the body.
class SearchPage extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  var _searched = '';

  static const _starters = 4;

  void _search(String query) => setState(() => _searched = query.trim());

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final query = _searched;
    final found = searchCatalogue(query);
    return PrismScaffold(
      backgroundColor: colors.systemGroupedBackground,
      title: const Text('Search'),
      largeTitle: const Text('Search'),
      accessory: PrismSearchBar(
        field: PrismSearchField(
          key: const ValueKey('search-page-field'),
          controller: _query,
          placeholder: 'Components and APIs',
          autocorrect: false,
          onSubmitted: _search,
          onCleared: () => _search(''),
          suggestions: PrismSearchSuggestions<ComponentEntry>.load(
            load: (request) => PrismSearchSuggestionsPage([
              if (request.query.isEmpty)
                ...catalogue.take(_starters)
              else
                ...searchCatalogue(request.query),
            ]),
            itemBuilder: (context, entry) => PrismSearchSuggestion(
              title: entry.title,
              subtitle: entry.summary,
              leading: Icon(entry.icon),
              trailing: const PrismSearchSuggestionAction.fill(),
            ),
          ),
        ),
      ),
      body: PageScrollView(
        slivers: [
          if (found.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.only(top: Space.xxl * 2),
              sliver: SliverToBoxAdapter(
                child: EmptyState(
                  icon: CupertinoIcons.search,
                  title: 'No Results for “$query”',
                  message: 'Check the spelling or try a new search.',
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: PrismFormSection(
                header: Text(
                  query.isEmpty ? 'All Components' : 'Results for “$query”',
                ),
                children: [
                  for (final entry in found)
                    LinkRow(
                      leading: SymbolTile(
                        entry.icon,
                        color: entry.color(colors),
                      ),
                      label: entry.title,
                      subtitle: entry.summary,
                      onTap: () => openEntry(context, entry),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
