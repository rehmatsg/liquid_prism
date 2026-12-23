import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/catalogue_search.dart';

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
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: PrismColors.of(context).systemGroupedBackground,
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
          itemBuilder: entrySuggestion,
        ),
      ),
    ),
    body: CatalogueResults(query: _searched),
  );
}
